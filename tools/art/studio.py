# 첫 화면 그림을 위한 작은 스튜디오. 게임 모형을 블렌더(Cycles)로 가져와 빛의 길을 실제로 따라가며 그린다.
# 다루는 것: 모형(모서리 다듬기) · 재질(칠, 강철, 놋쇠, 유리, 콘크리트, 벽돌, 나무, 고무) · 때와 닳음 · 하늘과 해 · 물 · 땅과 풀과 자갈 · 연기 · 카메라(화각, 심도) · 공기 · 뒷손질
import bpy, math, random, struct, os
import numpy as np
from mathutils import Vector, Matrix, Euler

M = '/home/claude/cyc/m/'
TEX = '/home/claude/repo/assets/textures/'
HAZE = {'len': 1e9, 'color': (.8, .7, .6), 'power': 1.0}
NIGHT = {'glow': 0.0}
FROST = {'k': 0.0}      # 0보다 크면 위를 보는 면에 눈이 쌓이고 결에 서리가 낀다


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    c = s.cycles
    c.device = 'CPU'; c.use_adaptive_sampling = True; c.adaptive_threshold = .03
    c.use_denoising = True; c.denoiser = 'OPENIMAGEDENOISE'
    c.max_bounces = 7; c.diffuse_bounces = 3; c.glossy_bounces = 4; c.transmission_bounces = 4; c.volume_bounces = 1
    c.caustics_reflective = False; c.caustics_refractive = False; c.sample_clamp_indirect = 6
    s.render.use_persistent_data = False
    s.view_settings.view_transform = 'AgX'
    return s


# ───── 노드 도우미
class N:
    def __init__(self, tree): self.t = tree; self.n = tree.nodes; self.l = tree.links
    def new(self, kind, **kw):
        x = self.n.new(kind)
        for k, v in kw.items(): setattr(x, k, v)
        return x
    def put(self, sock, v):
        if hasattr(v, 'is_output') or hasattr(v, 'links'): self.l.new(v, sock)
        else: sock.default_value = v
    def math(self, op, a, b=None, c=None, clamp=False):
        x = self.new('ShaderNodeMath', operation=op, use_clamp=clamp); self.put(x.inputs[0], a)
        if b is not None: self.put(x.inputs[1], b)
        if c is not None: self.put(x.inputs[2], c)
        return x.outputs[0]
    def mix(self, f, a, b, kind='MIX'):
        x = self.new('ShaderNodeMix', data_type='RGBA', blend_type=kind); self.put(x.inputs[0], f)
        self.put(x.inputs[6], a if hasattr(a, 'links') else (*a, 1)[:4]); self.put(x.inputs[7], b if hasattr(b, 'links') else (*b, 1)[:4]); return x.outputs[2]
    def attr(self, name, out='Color'): return self.new('ShaderNodeAttribute', attribute_name=name).outputs[out]
    def noise(self, vec, scale, detail=6, rough=.55, dist=0.):
        x = self.new('ShaderNodeTexNoise'); self.put(x.inputs['Vector'], vec); x.inputs['Scale'].default_value = scale; x.inputs['Detail'].default_value = detail; x.inputs['Roughness'].default_value = rough; x.inputs['Distortion'].default_value = dist
        return x.outputs[0]
    def ramp(self, f, stops):
        x = self.new('ShaderNodeValToRGB'); self.put(x.inputs[0], f); e = x.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for i, (p, c) in enumerate(stops): e[i].position = p; e[i].color = (*c, 1) if len(c) == 3 else c
        return x.outputs[0]
    def step(self, f, a, b):
        x = self.new('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); self.put(x.inputs[0], f); x.inputs[1].default_value = a; x.inputs[2].default_value = b
        return x.outputs[0]
    def bump(self, h, strength, dist, normal=None):
        x = self.new('ShaderNodeBump'); x.inputs['Strength'].default_value = strength; x.inputs['Distance'].default_value = dist; self.put(x.inputs['Height'], h)
        if normal is not None: self.put(x.inputs['Normal'], normal)
        return x.outputs[0]
    def bsdf(self, **kw):
        x = self.new('ShaderNodeBsdfPrincipled')
        for k, v in kw.items(): self.put(x.inputs[k.replace('_', ' ')], v)
        return x
    def image(self, path, vec, color=True, proj='BOX'):
        im = bpy.data.images.load(path, check_existing=True)
        if not color: im.colorspace_settings.name = 'Non-Color'
        x = self.new('ShaderNodeTexImage', image=im, projection=proj)
        if proj == 'BOX': x.projection_blend = .25
        self.put(x.inputs[0], vec); return x.outputs[0]
    # 먼 것일수록 공기 빛깔이 섞인다. 눈에 바로 보이는 빛에만 적용한다
    def finish(self, surf):
        out = self.new('ShaderNodeOutputMaterial')
        if HAZE['len'] < 1e8:
            d = self.new('ShaderNodeCameraData').outputs['View Distance']
            f = self.math('SUBTRACT', 1., self.math('EXPONENT', self.math('MULTIPLY', d, -1. / HAZE['len'])))
            f = self.math('MULTIPLY', self.math('POWER', f, HAZE['power']), self.new('ShaderNodeLightPath').outputs['Is Camera Ray'])
            e = self.new('ShaderNodeEmission'); e.inputs[0].default_value = (*HAZE['color'], 1)
            m = self.new('ShaderNodeMixShader'); self.put(m.inputs[0], f); self.l.new(surf, m.inputs[1]); self.l.new(e.outputs[0], m.inputs[2]); surf = m.outputs[0]
        self.l.new(surf, out.inputs[0]); return out


def mat(name, make):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; m.node_tree.nodes.clear()
    n = N(m.node_tree); n.finish(_frost(n, make(n))); return m


def _frost(n, surf):
    if not FROST['k']: return surf
    g = n.new('ShaderNodeNewGeometry'); z = n.new('ShaderNodeSeparateXYZ'); n.l.new(g.outputs['Normal'], z.inputs[0]); v = g.outputs['Position']
    q = n.noise(v, 2.3, 8, .66, .3); up = n.step(n.math('ADD', z.outputs[2], n.math('MULTIPLY', n.math('SUBTRACT', q, .5), 1.3)), .62, .86); rime = n.math('MULTIPLY', n.step(n.noise(v, 14, 9, .72), .54, .72), .30)
    k = n.math('MULTIPLY', n.math('MAXIMUM', up, rime), FROST['k'], clamp=True); p = n.bsdf(Base_Color=(.80, .84, .90, 1), Roughness=.75); n.l.new(n.bump(n.noise(v, 26, 8, .7), .6, .015), p.inputs['Normal'])
    m = n.new('ShaderNodeMixShader'); n.put(m.inputs[0], k); n.l.new(surf, m.inputs[1]); n.l.new(p.outputs[0], m.inputs[2]); return m.outputs[0]


def _coord(n): return n.new('ShaderNodeTexCoord').outputs['Object']


# 모서리: 옆면까지 살펴 둥글게 이어 준다. 바뀐 만큼이 곧 모서리이므로 닳은 자리를 여기서 얻는다
def _edge(n, radius):
    b = n.new('ShaderNodeBevel'); b.samples = 6; b.inputs[0].default_value = radius
    g = n.new('ShaderNodeNewGeometry').outputs['Normal']
    d = n.new('ShaderNodeVectorMath', operation='DOT_PRODUCT'); n.l.new(b.outputs[0], d.inputs[0]); n.l.new(g, d.inputs[1])
    return b.outputs[0], n.step(d.outputs['Value'], .995, .90)


# 구석: 오목한 데에는 때가 낀다
def _cavity(n, dist=.25):
    a = n.new('ShaderNodeAmbientOcclusion'); a.samples = 6; a.inputs['Distance'].default_value = dist
    return n.step(a.outputs['AO'], .85, .25)


def _glow(n, p):
    # 창마다 켜진 등이 다르다: 셋에 둘은 따뜻하고, 어떤 방은 어둑하다
    v = _coord(n); c = n.new('ShaderNodeVectorMath', operation='SNAP'); n.l.new(v, c.inputs[0]); c.inputs[1].default_value = (3.3, 3.3, 2.9); w = n.new('ShaderNodeTexWhiteNoise'); n.l.new(c.outputs[0], w.inputs[0]); o = n.new('ShaderNodeObjectInfo').outputs['Random']
    q = n.math('FRACT', n.math('ADD', w.outputs['Value'], o)); warm = n.ramp(q, [(0., (1., .60, .28)), (.45, (1., .76, .48)), (.66, (1., .90, .74)), (.80, (.80, .90, 1.)), (1., (.60, .78, 1.))])
    k = n.math('FRACT', n.math('MULTIPLY', q, 7.3)); big = n.step(n.math('MAXIMUM', NIGHT.get('mix', 0.), 0.), 0., 1.) if False else NIGHT.get('mix', 0.)
    n.put(p.inputs['Emission Color'], n.mix(big, n.attr('col'), warm)); n.put(p.inputs['Emission Strength'], n.math('MULTIPLY', n.attr('glow', 'Fac'), n.math('MULTIPLY', NIGHT['glow'], n.math('ADD', 1. - .8 * big, n.math('MULTIPLY', k, .8 * big)))))


def m_paint(n):
    v = _coord(n); nb, edge = _edge(n, .012); cav = _cavity(n)
    fine = n.noise(v, 55, 8, .62); big = n.noise(v, 1.3, 7, .6, .4); streak_v = n.new('ShaderNodeMapping'); n.l.new(v, streak_v.inputs[0]); streak_v.inputs['Scale'].default_value = (7, 7, .55)
    streak = n.noise(streak_v.outputs[0], 1.6, 8, .62)
    base = n.attr('col')
    dirt = n.math('MULTIPLY', n.attr('grime', 'Fac'), n.math('ADD', n.math('MULTIPLY', cav, .9), n.math('MULTIPLY', n.step(streak, .50, .74), .42), clamp=True), clamp=True)
    c = n.mix(n.math('MULTIPLY', n.step(big, .35, .75), .16), base, n.mix(.5, base, (.9, .86, .8)))
    c = n.mix(n.math('MULTIPLY', dirt, .72), c, (.030, .022, .016))
    chip = n.math('MULTIPLY', edge, n.step(n.noise(v, 21, 7, .7), .53, .60))
    c = n.mix(n.math('MULTIPLY', chip, .55), c, (.20, .185, .17))
    r = n.math('ADD', n.attr('rough', 'Fac'), n.math('ADD', n.math('MULTIPLY', dirt, .34), n.math('MULTIPLY', n.math('SUBTRACT', fine, .5), .10)), clamp=True)
    p = n.bsdf(Base_Color=c, Roughness=r, Metallic=n.math('MAXIMUM', n.attr('metal', 'Fac'), n.math('MULTIPLY', chip, .7)), Coat_Weight=n.math('MULTIPLY', n.step(n.attr('rough', 'Fac'), .60, .25), n.math('SUBTRACT', .75, n.math('MULTIPLY', dirt, .7))), Coat_Roughness=.045)
    nn = n.bump(n.noise(v, 9, 3, .5), .045, .02, nb); nn = n.bump(fine, .10, .002, nn)
    n.l.new(nn, p.inputs['Normal']); _glow(n, p); return p.outputs[0]


def m_steel(n):
    v = _coord(n); nb, edge = _edge(n, .008); cav = _cavity(n, .18)
    s = n.new('ShaderNodeMapping'); n.l.new(v, s.inputs[0]); s.inputs['Scale'].default_value = (90, 3, 90)
    brush = n.noise(s.outputs[0], 1.5, 6, .7); rust = n.step(n.noise(v, 6, 9, .66, .3), .54, .70)
    dirt = n.math('MULTIPLY', n.math('ADD', cav, n.math('MULTIPLY', rust, .35), clamp=True), n.math('ADD', .35, n.attr('grime', 'Fac'), clamp=True), clamp=True)
    c = n.mix(n.math('MULTIPLY', dirt, .8), n.attr('col'), n.mix(rust, (.018, .015, .013), (.085, .034, .014)))
    c = n.mix(n.math('MULTIPLY', edge, .55), c, (.62, .60, .57))
    r = n.math('ADD', n.math('MULTIPLY', n.attr('rough', 'Fac'), .85), n.math('ADD', n.math('MULTIPLY', n.math('SUBTRACT', brush, .5), .28), n.math('MULTIPLY', dirt, .35)), clamp=True)
    p = n.bsdf(Base_Color=c, Roughness=r, Metallic=n.math('SUBTRACT', n.attr('metal', 'Fac'), n.math('MULTIPLY', dirt, .55), clamp=True))
    n.l.new(n.bump(brush, .10, .0015, nb), p.inputs['Normal']); _glow(n, p); return p.outputs[0]


def m_glass(n):
    v = _coord(n); nb, _ = _edge(n, .004)
    p = n.bsdf(Base_Color=n.mix(.6, n.attr('col'), (.010, .014, .018)), Roughness=n.math('ADD', .015, n.math('MULTIPLY', n.step(n.noise(v, 14, 7, .7), .55, .8), .10)), Metallic=0., IOR=1.7, Coat_Weight=.5, Coat_Roughness=.01)
    n.l.new(n.bump(n.noise(v, .7, 2, .5), .05, .05, nb), p.inputs['Normal']); _glow(n, p); return p.outputs[0]


def _surface(n, tex, size, depth, rough_add=0., grime=1.):
    v = _coord(n); sc = n.new('ShaderNodeVectorMath', operation='SCALE'); n.l.new(v, sc.inputs[0]); sc.inputs['Scale'].default_value = 1. / size
    base = n.attr('col'); fine = n.noise(v, 18, 9, .66); big = n.noise(v, .5, 8, .6, .5); cav = _cavity(n, .5); nb, edge = _edge(n, .02)
    img = n.image(tex, sc.outputs[0]); bw = n.new('ShaderNodeRGBToBW'); n.l.new(img, bw.inputs[0]); h = bw.outputs[0]
    c = n.mix(.85, base, n.mix(1., base, n.mix(1., img, (1.9, 1.9, 1.9), 'MULTIPLY'), 'MULTIPLY'))
    sm = n.new('ShaderNodeMapping'); n.l.new(v, sm.inputs[0]); sm.inputs['Scale'].default_value = (2.2, 2.2, .16)
    run = n.step(n.noise(sm.outputs[0], 1.4, 8, .62), .50, .72)
    c = n.mix(n.math('MULTIPLY', n.math('ADD', n.math('MULTIPLY', cav, .7), n.math('MULTIPLY', run, .30), clamp=True), .62 * grime), c, (.035, .029, .023))
    c = n.mix(n.math('MULTIPLY', n.step(big, .4, .7), .18), c, n.mix(.5, c, (.62, .58, .52)))
    p = n.bsdf(Base_Color=c, Roughness=n.math('ADD', n.attr('rough', 'Fac'), rough_add, clamp=True), Metallic=n.attr('metal', 'Fac'))
    nn = n.bump(h, .7, depth, nb); nn = n.bump(fine, .28, .006, nn); n.l.new(nn, p.inputs['Normal']); _glow(n, p); return p.outputs[0]


STUFF = {0: ('paint', m_paint), 5: ('steel', m_steel), 6: ('glass', m_glass),
    1: ('brick', lambda n: _surface(n, TEX + 'facade_stone_albedo.png', 3.2, .02)), 2: ('concrete', lambda n: _surface(n, TEX + 'concrete_arch_albedo.png', 4.0, .008)),
    3: ('sheet', lambda n: _surface(n, TEX + 'industrial_metal_albedo.png', 2.4, .012)), 4: ('wood', lambda n: _surface(n, TEX + 'bark_albedo.png', 1.4, .008)), 7: ('grain', lambda n: _surface(n, TEX + 'cliff_albedo.png', 2.2, .006))}
ORDER = [0, 1, 2, 3, 4, 5, 6, 7]


# 게임 재질과 같은 규칙으로 무엇으로 된 면인지 알아낸다
def what_is(c, tag, rough, metal, glow):
    hi = c.max(1); lo = c.min(1); sat = (hi - lo) / np.maximum(hi, .001); r, g, b = c.T; warm = (r > g) & (g > b)
    out = np.where(rough > .93, 7, 2)
    def put(m, k): out[m] = k
    put(warm & (sat > .55) & (rough < .93), 4); put(warm & (sat > .66) & (r > g * 2.3), 1)
    put((g > r * 1.08) & (g > b * 1.25) & (rough > .8), 7); put(hi < .03, 7); put(rough < .55, 0)
    put((metal >= .09) & (rough >= .40), 3); put(metal >= .5, 5); put((glow > 0) | ((tag < .75) & (rough < .45)), 0); put((rough < .13) & (metal < .6), 6)
    return out


_cache = {}
def load(name, livery=(.42, .055, .06), second=(.80, .74, .60), detail=True):
    key = (name, tuple(livery), tuple(second))
    if key in _cache: return _cache[key]
    raw = open(M + name + '.bin', 'rb').read(); n, k = struct.unpack('<II', raw[:8]); f = np.frombuffer(raw, np.float32, n * 14, 8); o = 0
    v = f[o:o + n * 3].reshape(n, 3); o += n * 3; nr = f[o:o + n * 3].reshape(n, 3); o += n * 3; c = f[o:o + n * 4].reshape(n, 4); o += n * 4; uv = f[o:o + n * 2].reshape(n, 2); o += n * 2; u2 = f[o:o + n * 2].reshape(n, 2)
    ix = np.frombuffer(raw, np.int32, k, 8 + n * 56).reshape(-1, 3)[:, ::-1]
    flip = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1)
    v, nr = flip(v), flip(nr); col = c[:, :3].copy(); tag = c[:, 3]
    col[tag < .25] *= np.array(second); m = (tag >= .25) & (tag < .75); col[m] *= np.array(livery)
    me = bpy.data.meshes.new(name); me.vertices.add(n); me.vertices.foreach_set('co', v.ravel()); me.loops.add(k); me.loops.foreach_set('vertex_index', ix.ravel().astype(np.int32)); me.polygons.add(len(ix)); me.polygons.foreach_set('loop_start', np.arange(0, k, 3, dtype=np.int32))
    kind = what_is(c[:, :3], tag, uv[:, 0], uv[:, 1], u2[:, 0])[ix[:, 0]]
    me.update(calc_edges=True)
    a = me.attributes.new('col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.concatenate([col, np.ones((n, 1), np.float32)], 1).astype(np.float32).ravel())
    for nm, arr in (('rough', uv[:, 0]), ('metal', uv[:, 1]), ('glow', u2[:, 0]), ('grime', u2[:, 1])):
        a = me.attributes.new(nm, 'FLOAT', 'POINT'); a.data.foreach_set('value', arr.astype(np.float32).copy())
    used = sorted(set(kind.tolist())); slot = {q: i for i, q in enumerate(used)}
    for q in used: me.materials.append(mat(*STUFF[q]))
    me.polygons.foreach_set('material_index', np.array([slot[q] for q in kind], np.int32))
    me.polygons.foreach_set('use_smooth', np.ones(len(ix), bool)); me.normals_split_custom_set_from_vertices(nr)
    _cache[key] = me; return me


def put(name, at=(0, 0, 0), yaw=0., size=1., **kw):
    o = bpy.data.objects.new(name, load(name, **kw)); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (0, 0, yaw); o.scale = (size,) * 3; return o


def aim(o, at, way, up=(0, 0, 1)):      # 모형의 앞(+Y)을 way로
    y = Vector(way).normalized(); x = y.cross(Vector(up)).normalized(); z = x.cross(y); m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = Vector(at)
    s = o.scale.copy(); o.matrix_world = m @ Matrix.Diagonal((*s, 1)); return o


# 점마다 모형을 놓는다(자갈, 풀, 꽃, 돌). pts: 자리 n×3, rot n×3, scale n
def scatter(name, kinds, pts, rot, scale):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in pts], [], [])
    a = me.attributes.new('rot', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', np.asarray(rot, np.float32).ravel())
    a = me.attributes.new('size', 'FLOAT', 'POINT'); a.data.foreach_set('value', np.asarray(scale, np.float32))
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    coll = bpy.data.collections.new(name + '_kinds')
    for k in kinds: coll.objects.link(k)
    g = bpy.data.node_groups.new(name, 'GeometryNodeTree'); g.interface.new_socket('Geometry', in_out='INPUT', socket_type='NodeSocketGeometry'); g.interface.new_socket('Geometry', in_out='OUTPUT', socket_type='NodeSocketGeometry')
    nd, ln = g.nodes, g.links; i = nd.new('NodeGroupInput'); q = nd.new('NodeGroupOutput'); inst = nd.new('GeometryNodeInstanceOnPoints'); ci = nd.new('GeometryNodeCollectionInfo'); ci.inputs[0].default_value = coll; ci.inputs[1].default_value = True; ci.inputs[2].default_value = True
    def named(nm, t):
        x = nd.new('GeometryNodeInputNamedAttribute'); x.data_type = t; x.inputs[0].default_value = nm; return next(s for s in x.outputs if s.enabled)
    ln.new(i.outputs[0], inst.inputs['Points']); ln.new(ci.outputs[0], inst.inputs['Instance']); inst.inputs['Pick Instance'].default_value = True
    e = nd.new('FunctionNodeEulerToRotation'); ln.new(named('rot', 'FLOAT_VECTOR'), e.inputs[0]); ln.new(e.outputs[0], inst.inputs['Rotation']); ln.new(named('size', 'FLOAT'), inst.inputs['Scale']); ln.new(inst.outputs[0], q.inputs[0])
    o.modifiers.new('put', 'NODES').node_group = g; return o


def obj(name, verts, faces, material, smooth=False, link=True):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.materials.append(material); me.update()
    if smooth: me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool))
    o = bpy.data.objects.new(name, me)
    if link: bpy.context.collection.objects.link(o)
    return o


def grid(name, xs, ys, height, material):
    X, Y = np.meshgrid(xs, ys); Z = height(X, Y); n, m = X.shape; v = np.stack([X, Y, Z], -1).reshape(-1, 3); i = np.arange(n * m).reshape(n, m)
    q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.astype(np.float32).ravel()); me.loops.add(q.size); me.loops.foreach_set('vertex_index', q.astype(np.int32).ravel()); me.polygons.add(len(q)); me.polygons.foreach_set('loop_start', np.arange(0, q.size, 4, dtype=np.int32)); me.update(calc_edges=True)
    me.polygons.foreach_set('use_smooth', np.ones(len(q), bool)); me.materials.append(material); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o


# 부드러운 길
class Path:
    def __init__(self, pts, step=.25):
        p = [Vector(q) for q in pts]; out = []
        for i in range(len(p) - 1):
            a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]; n = max(4, int((c - b).length / step))
            for k in range(n):
                t = k / n; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        out.append(p[-1]); self.p = np.array([tuple(v) for v in out]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(self.p, axis=0), axis=1))]; self.s = s; self.len = s[-1]
    def at(self, s): return np.stack([np.interp(s, self.s, self.p[:, k]) for k in range(3)], -1)
    def way(self, s, e=.4):
        d = self.at(np.asarray(s) + e) - self.at(np.asarray(s) - e); return d / np.linalg.norm(d, axis=-1, keepdims=True)
    def right(self, s):
        d = self.way(s); r = np.stack([d[..., 1], -d[..., 0], np.zeros_like(d[..., 0])], -1); return r / np.linalg.norm(r, axis=-1, keepdims=True)
    def sweep(self, name, cut, material, off=0., step=.5, smooth=False, start=0., end=None):
        ss = np.arange(start, end or self.len, step); P = self.at(ss); R = self.right(ss); v = []; k = len(cut)
        for x, z in cut: v.append(P + R * (x + off) + np.array([0, 0, z]))
        v = np.stack(v, 1).reshape(-1, 3); f = [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for i in range(len(ss) - 1) for j in range(k)]
        return obj(name, v, f, material, smooth)
    def near(self, x, y):
        d = np.full(np.shape(x), 1e9); sd = np.zeros(np.shape(x))
        for q in self.p[::6]:
            e = np.hypot(x - q[0], y - q[1]); m = e < d; d = np.where(m, e, d); sd = np.where(m, x - q[0], sd)
        return d, sd


def noise2(x, y, seed=0, octaves=6, lac=2.03, gain=.5):
    r = np.random.default_rng(seed); T = r.random((256, 256)); out = 0; a = 1; t = 0
    for o in range(octaves):
        xi = np.floor(x).astype(int); yi = np.floor(y).astype(int); fx = x - xi; fy = y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        g = lambda i, j: T[(xi + i + o * 37) & 255, (yi + j + o * 71) & 255]
        out = out + a * ((g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy); t += a; a *= gain; x = x * lac + 5.2; y = y * lac + 1.3
    return out / t * 2 - 1


def rocks(prefix, count, material, seed=0, rough=.35, flat=.7, sub=2):
    import bmesh
    r = np.random.default_rng(seed); out = []
    for i in range(count):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); s = r.uniform(.7, 1.25, 3) * np.array([1, 1, flat]); cuts = [(r.normal(size=3), r.uniform(.55, .85)) for _ in range(9)]
        for v in bm.verts:
            p = np.array(v.co)
            for nrm, d in cuts:
                nn = nrm / np.linalg.norm(nrm); e = p @ nn
                if e > d: p = p - nn * (e - d) * .92
            v.co = p * s * (1 + r.normal() * rough * .12)
        me = bpy.data.meshes.new(f'{prefix}{i}'); bm.to_mesh(me); bm.free(); me.materials.append(material)
        if sub > 3: me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool))
        out.append(bpy.data.objects.new(f'{prefix}{i}', me))
    return out


def m_stone(tones, rough=.9):
    def make(n):
        rnd = n.new('ShaderNodeObjectInfo').outputs['Random']; v = _coord(n); c = n.ramp(rnd, [(i / (len(tones) - 1), t) for i, t in enumerate(tones)])
        f = n.noise(v, 5, 9, .68); c = n.mix(n.math('MULTIPLY', n.step(f, .4, .7), .45), c, n.mix(1., c, (.45, .42, .40), 'MULTIPLY'))
        p = n.bsdf(Base_Color=c, Roughness=rough); n.l.new(n.bump(f, .5, .12), p.inputs['Normal']); return p.outputs[0]
    return make


def m_leaf(tones, light=.5):
    def make(n):
        rnd = n.new('ShaderNodeObjectInfo').outputs['Random']; g = n.new('ShaderNodeNewGeometry').outputs['Random Per Island']; c = n.ramp(n.math('FRACT', n.math('ADD', rnd, g)), [(i / (len(tones) - 1), t) for i, t in enumerate(tones)])
        p = n.bsdf(Base_Color=c, Roughness=.5, Specular_IOR_Level=.35); t = n.new('ShaderNodeBsdfTranslucent'); n.put(t.inputs[0], n.mix(1., c, (1.5, 1.6, .6), 'MULTIPLY')); m = n.new('ShaderNodeMixShader'); m.inputs[0].default_value = light; n.l.new(p.outputs[0], m.inputs[1]); n.l.new(t.outputs[0], m.inputs[2]); return m.outputs[0]
    return make


# 풀 한 포기: 휘어진 잎 여러 장
def tufts(prefix, count, material, blades=26, tall=.5, seed=0, spread=.10, width=.006):
    r = np.random.default_rng(seed); out = []
    for i in range(count):
        v = []; f = []
        for b in range(blades):
            a = r.uniform(0, 6.283); d = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-d[1], d[0], 0]); o = np.array([*r.normal(0, spread, 2), 0]); h = tall * r.uniform(.45, 1.1); lean = r.uniform(.12, .75) * h; w = width * r.uniform(.7, 1.4); k = len(v)
            for q in range(5):
                t = q / 4; c = o + d * lean * t * t + np.array([0, 0, h * (t - .18 * t * t * lean / h)]); ww = w * (1 - t ** 1.6) + .0006; v += [c - s * ww, c + s * ww]
            f += [(k + 2 * q, k + 2 * q + 1, k + 2 * q + 3, k + 2 * q + 2) for q in range(4)]
        out.append(obj(f'{prefix}{i}', v, f, material, True, False))
    return out


def flowers(prefix, material, stem, seed=0, tall=.45, petals=6, size=.022):
    r = np.random.default_rng(seed); out = []
    for i in range(4):
        v = []; f = []; mi = []
        for b in range(5):
            o = np.array([*r.normal(0, .07, 2), 0]); h = tall * r.uniform(.6, 1.1); top = o + np.array([*r.normal(0, .06, 2), h]); k = len(v); v += [o + [.0018, 0, 0], o - [.0018, 0, 0], top - [.0014, 0, 0], top + [.0014, 0, 0]]; f.append((k, k + 1, k + 2, k + 3)); mi.append(1)
            for q in range(petals):
                a = q / petals * 6.283; d = np.array([math.cos(a), math.sin(a), .35]); s = np.array([-math.sin(a), math.cos(a), 0]) * size * .42; k = len(v); v += [top, top + d * size * .6 + s, top + d * size, top + d * size * .6 - s]; f.append((k, k + 1, k + 2, k + 3)); mi.append(0)
        o = obj(f'{prefix}{i}', v, f, material, True, False); o.data.materials.append(stem); o.data.polygons.foreach_set('material_index', np.array(mi, np.int32)); out.append(o)
    return out


# 나무 한 그루: 가지를 갈라 뻗고 끝마다 잎을 단다
def tree(name, bark, leaf, seed=0, tall=11., leaves=26000, leaf_size=.16):
    r = np.random.default_rng(seed); segs = []; tips = []
    def grow(p, d, l, w, lv):
        n = 5; a = p
        for i in range(n):
            d = d + r.normal(0, .10 + .03 * lv, 3) + np.array([0, 0, .05]); d /= np.linalg.norm(d); b = a + d * l / n; segs.append((a, b, w * (1 - i / n * .45), w * (1 - (i + 1) / n * .45))); a = b
            if lv > 0 and lv < 4 or i > 1:
                if lv < 4 and r.random() < (.95 if lv else .85):
                    ax = r.normal(size=3); side = np.cross(d, ax); side /= np.linalg.norm(side); grow(b, d * .55 + side * .85, l * r.uniform(.5, .72), w * .52, lv + 1)
            if lv >= 2: tips.append(b)
        tips.append(a)
    grow(np.zeros(3), np.array([0, 0, 1.]), tall * .52, tall * .026, 0)
    v = []; f = []
    for a, b, wa, wb in segs:
        d = b - a; d = d / np.linalg.norm(d); x = np.cross(d, [.3, .9, .1]); x /= np.linalg.norm(x); y = np.cross(d, x); k = len(v)
        for c, w in ((a, wa), (b, wb)): v += [c + (x * math.cos(q * 1.047) + y * math.sin(q * 1.047)) * w for q in range(6)]
        f += [(k + q, k + (q + 1) % 6, k + 6 + (q + 1) % 6, k + 6 + q) for q in range(6)]
    nb = len(f); t = np.array(tips)[r.integers(0, len(tips), leaves)] + r.normal(0, tall * .040, (leaves, 3)); u = r.normal(size=(leaves, 3)) + [0, 0, .8]; u /= np.linalg.norm(u, axis=1)[:, None]; e = np.cross(u, r.normal(size=(leaves, 3))); e /= np.linalg.norm(e, axis=1)[:, None]; g = np.cross(u, e); s = leaf_size * r.uniform(.6, 1.2, leaves)[:, None]; k = len(v)
    L = np.stack([t - g * s * .5, t + e * s * .32, t + g * s * .5, t - e * s * .32], 1).reshape(-1, 3); v = np.concatenate([np.array(v), L]); f += [(k + 4 * i, k + 4 * i + 1, k + 4 * i + 2, k + 4 * i + 3) for i in range(leaves)]
    o = obj(name, v, f, bark, False, False); o.data.materials.append(leaf); mi = np.ones(len(f), np.int32); mi[:nb] = 0; o.data.polygons.foreach_set('material_index', mi); return o


def camera(at, to, lens=35, fstop=None, focus=None, roll=0.):
    c = bpy.data.cameras.new('cam'); o = bpy.data.objects.new('cam', c); bpy.context.collection.objects.link(o); o.location = at; q = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y'); o.rotation_euler = q.to_euler(); o.rotation_euler.rotate_axis('Z', roll); c.lens = lens; c.clip_end = 60000; bpy.context.scene.camera = o
    c.sensor_fit = 'HORIZONTAL'
    if fstop: c.dof.use_dof = True; c.dof.aperture_fstop = fstop; c.dof.focus_distance = (Vector(focus) - Vector(at)).length; c.dof.aperture_blades = 7
    return o


def sun(way, power, color, size=.6):
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = power; l.color = color; l.angle = math.radians(size); o = bpy.data.objects.new('sun', l); bpy.context.collection.objects.link(o); o.rotation_euler = Vector(way).to_track_quat('Z', 'Y').to_euler(); return o


def area(at, to, power, color, size=3.):
    l = bpy.data.lights.new('area', 'AREA'); l.energy = power; l.color = color; l.size = size; o = bpy.data.objects.new('area', l); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); return o


def lamp(at, power, color, radius=.15):
    l = bpy.data.lights.new('lamp', 'POINT'); l.energy = power; l.color = color; l.shadow_soft_size = radius; o = bpy.data.objects.new('lamp', l); bpy.context.collection.objects.link(o); o.location = at; return o


# 하늘: 공기 산란을 셈한 하늘 위에 높낮이가 다른 구름 두 겹
def world(elev, turn, strength=.12, cloud=.5, cloud_lit=(1., .86, .70), cloud_dark=(.42, .40, .46), dust=1.6, sun_disc=False):
    w = bpy.data.worlds.new('w'); bpy.context.scene.world = w; w.use_nodes = True; t = w.node_tree; t.nodes.clear(); n = N(t)
    s = n.new('ShaderNodeTexSky'); s.sky_type = 'MULTIPLE_SCATTERING' if 'MULTIPLE_SCATTERING' in [e.identifier for e in s.bl_rna.properties['sky_type'].enum_items] else 'NISHITA'
    s.sun_elevation = math.radians(elev); s.sun_rotation = math.radians(turn); s.sun_disc = sun_disc; s.air_density = 1.; s.altitude = 50
    for k in ('aerosol_density', 'dust_density'):
        if hasattr(s, k): setattr(s, k, dust)
    d = n.new('ShaderNodeTexCoord').outputs['Generated']; sp = n.new('ShaderNodeSeparateXYZ'); n.l.new(d, sp.inputs[0]); z = n.math('MAXIMUM', sp.outputs[2], .015)
    def layer(h, sx, sy, lo, hi, seed, warp):
        c = n.new('ShaderNodeCombineXYZ'); q = n.math('ADD', z, h); n.l.new(n.math('MULTIPLY', n.math('DIVIDE', sp.outputs[0], q), sx), c.inputs[0]); n.l.new(n.math('MULTIPLY', n.math('DIVIDE', sp.outputs[1], q), sy), c.inputs[1]); c.inputs[2].default_value = seed
        return n.step(n.noise(c.outputs[0], 1., 12, .60, warp), lo, hi), c.outputs[0]
    a, av = layer(.10, .55, .55, .60 - cloud * .18, .80 - cloud * .10, 3.1, .35); b, _ = layer(.06, .28, 1.3, .52, .86, 8.7, .8)
    col = n.mix(1., s.outputs[0], (strength,) * 3, 'MULTIPLY'); fade = n.step(sp.outputs[2], .0, .16)
    shade = n.step(n.noise(av, 2.2, 10, .62, .3), .35, .70)
    col = n.mix(n.math('MULTIPLY', n.math('MULTIPLY', b, .55), fade), col, cloud_lit); col = n.mix(n.math('MULTIPLY', n.math('MULTIPLY', a, .93), fade), col, n.mix(shade, cloud_dark, cloud_lit))
    bg = n.new('ShaderNodeBackground'); n.l.new(col, bg.inputs[0]); o = n.new('ShaderNodeOutputWorld'); n.l.new(bg.outputs[0], o.inputs[0]); return w


# 연기 덩어리 하나: 둥근 덩어리들을 이은 모양 안에 옅고 짙은 데가 있는 부피를 채운다
def smoke(blobs, density=1.6, color=(.93, .91, .89), scale=1.2, step=.35, glow=None):
    mb = bpy.data.metaballs.new('smoke'); mb.resolution = step; mb.render_resolution = step; mb.threshold = .35; o = bpy.data.objects.new('smoke', mb); bpy.context.collection.objects.link(o)
    for p, r in blobs: e = mb.elements.new(); e.co = p; e.radius = r * 1.5
    def make(n):
        v = n.new('ShaderNodeNewGeometry').outputs['Position']; q = n.noise(v, scale, 9, .66, .5); d = n.math('MULTIPLY', n.step(q, .40, .68), density); s = n.new('ShaderNodeVolumePrincipled'); n.put(s.inputs['Color'], (*color, 1)); n.l.new(d, s.inputs['Density']); s.inputs['Anisotropy'].default_value = .35
        return s.outputs[0]
    m = bpy.data.materials.new('smoke'); m.use_nodes = True; m.node_tree.nodes.clear(); n = N(m.node_tree); out = n.new('ShaderNodeOutputMaterial'); n.l.new(make(n), out.inputs['Volume']); mb.materials.append(m); return o


def water(size=6000, z=0., color=(.010, .045, .060), choppy=.35, scale=.35, rough=.02):
    def make(n):
        v = n.new('ShaderNodeNewGeometry').outputs['Position']; d = n.new('ShaderNodeCameraData').outputs['View Distance']; far = n.step(d, 900, 20)
        a = n.noise(v, scale * .22, 4, .5, .6); b = n.noise(v, scale, 6, .58, .9); c = n.noise(v, scale * 6, 5, .6, .4); h = n.math('ADD', n.math('MULTIPLY', a, 1.2), n.math('ADD', n.math('MULTIPLY', b, .5), n.math('MULTIPLY', c, .06)))
        p = n.bsdf(Base_Color=(*color, 1), Roughness=n.math('ADD', rough, n.math('MULTIPLY', n.step(d, 40, 900), .10)), IOR=1.33, Specular_IOR_Level=.5); n.l.new(n.bump(h, choppy, 1.2), p.inputs['Normal']); return p.outputs[0]
    return obj('sea', [(-size, -size, z), (size, -size, z), (size, size, z), (-size, size, z)], [(0, 1, 2, 3)], mat('water', make))


def simple(name, color, rough=.5, metal=0., bump=None, coat=0., emit=0.):
    def make(n):
        v = _coord(n); f = n.noise(v, 8, 9, .66); c = n.mix(n.math('MULTIPLY', n.step(f, .4, .7), .35), color, tuple(q * .55 for q in color)); p = n.bsdf(Base_Color=c, Roughness=n.math('ADD', rough, n.math('MULTIPLY', n.math('SUBTRACT', f, .5), .25), clamp=True), Metallic=metal, Coat_Weight=coat)
        if emit: p.inputs['Emission Color'].default_value = (*color, 1); p.inputs['Emission Strength'].default_value = emit
        n.l.new(n.bump(f, .3, bump or .004), p.inputs['Normal']); return p.outputs[0]
    return mat(name, make)


# 진짜 철길: 레일 단면, 침목, 체결구, 자갈
def railway(path, off=0., start=0., end=None, stones=70000, seed=1, tone=((.20, .19, .18), (.33, .31, .29), (.13, .125, .125), (.42, .39, .35)), near=70.):
    end = end or path.len - 1
    side = simple('rail_side', (.115, .055, .030), .85, .25); top = simple('rail_top', (.72, .72, .74), .16, 1.)
    prof = [(-.07, -.17), (.07, -.17), (.07, -.155), (.010, -.13), (.010, -.045), (.034, -.030), (.034, -.006), (-.034, -.006), (-.034, -.030), (-.010, -.045), (-.010, -.13), (-.07, -.155)]
    for g in (-.7525, .7525):
        path.sweep('rail', prof, side, off + g, .5, start=start, end=end); path.sweep('railtop', [(-.033, -.007), (.033, -.007), (.030, 0), (-.030, 0)], top, off + g, .5, start=start, end=end)
    s = np.arange(start, min(end, start + 260), .60); r = np.random.default_rng(seed); wood = mat('sleeper', lambda n: _sleeper(n)); P = path.at(s) + path.right(s) * off; W = path.way(s)
    kinds = []
    for i in range(4):
        b = np.array([(x, y, z) for x in (-1.3, 1.3) for y in (-.125, .125) for z in (-.33, -.172)]) + r.normal(0, .008, (8, 3)); kinds.append(obj(f'sl{i}{off}', b, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], wood, False, False))
    yaw = np.arctan2(-W[:, 0], W[:, 1]); scatter(f'sleepers{off}', kinds, P, np.stack([0 * yaw, 0 * yaw, yaw + r.normal(0, .012, len(s))], 1), np.ones(len(s)))
    clip = simple('clip', (.10, .06, .04), .7, .6); cu = [np.array([(x, y, z) for x in (-.05, .05) for y in (-.04, .04) for z in (-.17, -.125)])]
    k = obj(f'cl{off}', cu[0], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], clip, False, False); cp = np.concatenate([P + path.right(s) * (g + e) for g in (-.7525, .7525) for e in (-.10, .10)]); scatter(f'clips{off}', [k], cp, np.tile(np.stack([0 * yaw, 0 * yaw, yaw], 1), (4, 1)), np.ones(len(cp)))
    st = rocks(f'st{off}', 9, mat(f'ballast{seed}', m_stone(tone)), seed, sub=2); n = stones; q = start + (min(end, start + near) - start) * r.random(n) ** 1.7; lat = np.clip(r.normal(0, 1.55, n), -3.7, 3.7); z = -.20 - np.clip(np.abs(lat) - 1.55, 0, 9) * .42 - r.random(n) * .05; on = (np.abs(np.abs(lat) - .7525) < .10)
    pos = path.at(q) + path.right(q) * (off + lat)[:, None]; pos[:, 2] += z; keep = ~on; m = keep.sum(); scatter(f'ballast{off}', st, pos[keep], r.random((m, 3)) * 6.283, r.uniform(.022, .050, m))
    bed = [(-3.6, -.98), (-1.6, -.24), (1.6, -.24), (3.6, -.98)]; path.sweep('bed', [(x, z - .03) for x, z in bed], simple('bed', tuple(np.mean(tone, 0) * .45), .95, 0, .05), off, 1., start=start, end=end)


def _sleeper(n):
    v = _coord(n); m = n.new('ShaderNodeMapping'); n.l.new(v, m.inputs[0]); m.inputs['Scale'].default_value = (.8, 16, 16); f = n.noise(m.outputs[0], 2.2, 10, .70, .25); rnd = n.new('ShaderNodeObjectInfo').outputs['Random']
    c = n.mix(n.step(f, .35, .68), (.030, .022, .017), (.17, .125, .090)); c = n.mix(n.math('MULTIPLY', rnd, .4), c, (.20, .18, .16)); p = n.bsdf(Base_Color=c, Roughness=.86); n.l.new(n.bump(f, .9, .012), p.inputs['Normal']); return p.outputs[0]


def render(out, w, h, samples=64, exposure=0., look='AgX - Medium High Contrast'):
    s = bpy.context.scene; s.render.resolution_x = w; s.render.resolution_y = h; s.cycles.samples = samples; s.view_settings.exposure = exposure
    try: s.view_settings.look = look
    except TypeError: pass
    import sys; cr = next((a[7:] for a in sys.argv if a.startswith('--crop=')), None)      # 한 부분만 다시 그린다: 왼,오른,아래,위(0~1)
    if cr: s.render.use_border = True; s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = map(float, cr.split(','))
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_depth = '16'; s.render.filepath = out; bpy.ops.render.render(write_still=True)


# 산등성이가 날카로운 소음: 접힌 물결을 겹치고 자리를 비틀어 물과 얼음이 깎은 꼴을 만든다
def ridges(x, y, seed=0, octaves=9, warp=.55):
    wx = noise2(x * .7, y * .7, seed + 50, 4); wy = noise2(x * .7 + 9, y * .7, seed + 51, 4); x = x + warp * wx; y = y + warp * wy; out = 0.; a = .5; w = 1.; t = 0.
    for o in range(octaves):
        n = 1. - np.abs(noise2(x, y, seed + o, 1)); n = n * n * w; w = np.clip(n * 1.9, 0, 1); out = out + a * n; t += a; a *= .52; x = x * 2.07 + 3.1; y = y * 2.07 + 7.7
    return out / t


# 눈 덮인 바위: 가파른 데는 바위가 드러나고 턱에는 눈이 얹힌다
def m_alp(snow_at=.62, soft=.16, scale=1.):
    def make(n):
        g = n.new('ShaderNodeNewGeometry'); v = g.outputs['Position']; z = n.new('ShaderNodeSeparateXYZ'); n.l.new(g.outputs['Normal'], z.inputs[0])
        a = n.noise(v, .045 * scale, 12, .66, .5); b = n.noise(v, .9 * scale, 10, .70, .3); mp = n.new('ShaderNodeMapping'); n.l.new(v, mp.inputs[0]); mp.inputs['Scale'].default_value = (.25, .25, 1.6); st = n.noise(mp.outputs[0], .30 * scale, 11, .68, 1.2)
        rock = n.ramp(n.math('ADD', n.math('MULTIPLY', st, .6), n.math('MULTIPLY', b, .4)), [(.30, (.020, .022, .027)), (.48, (.060, .060, .066)), (.60, (.115, .108, .105)), (.75, (.20, .185, .175))])
        k = n.step(n.math('ADD', z.outputs[2], n.math('ADD', n.math('MULTIPLY', n.math('SUBTRACT', a, .5), .55), n.math('MULTIPLY', n.math('SUBTRACT', b, .5), .50))), snow_at - soft, snow_at + soft)
        r = n.bsdf(Base_Color=rock, Roughness=.86); h = n.math('ADD', n.math('MULTIPLY', st, 1.), n.math('MULTIPLY', b, .7)); n.l.new(n.bump(h, 1., 1.1 / scale), r.inputs['Normal'])
        w = n.bsdf(Base_Color=(.82, .86, .92, 1), Roughness=.62, Subsurface_Weight=.12); w.inputs['Subsurface Radius'].default_value = (.12, .18, .26); wind = n.new('ShaderNodeMapping'); n.l.new(v, wind.inputs[0]); wind.inputs['Scale'].default_value = (.5, 2.2, 1.); wind.inputs['Rotation'].default_value = (0, 0, .5)
        n.l.new(n.bump(n.math('ADD', n.noise(wind.outputs[0], 1.6, 7, .6, .7), n.math('MULTIPLY', n.noise(v, 60, 4, .7), .06)), .55, .10), w.inputs['Normal'])
        m = n.new('ShaderNodeMixShader'); n.l.new(k, m.inputs[0]); n.l.new(r.outputs[0], m.inputs[1]); n.l.new(w.outputs[0], m.inputs[2]); return m.outputs[0]
    return make


# 눈 얹힌 전나무
def pine(name, bark, needle, snow, seed=0, tall=15.):
    r = np.random.default_rng(seed); v = []; f = []; mi = []
    def tri(a, b, c, m): f.append((len(v), len(v) + 1, len(v) + 2)); v.extend([a, b, c]); mi.append(m)
    for k in range(9):
        a, b = k * .698, (k + 1) * .698; p = lambda t, h, w: np.array([math.cos(t) * w, math.sin(t) * w, h]); tri(p(a, 0, .22), p(b, 0, .22), np.array([0, 0, tall]), 0)
    h = tall * .10
    while h < tall * .985:
        L = (tall - h) * .27 * r.uniform(.75, 1.1) + .12
        for a in np.arange(int(5 + 5 * (1 - h / tall))) / int(5 + 5 * (1 - h / tall)) * 6.283 + r.random() * 6:
            d = np.array([math.cos(a), math.sin(a), 0]); sd = np.array([-d[1], d[0], 0]); m = int(16 + L * 13); ln = L * r.uniform(.75, 1.1)
            for j in range(m):
                t = (j + r.random()) / m; q = np.array([0, 0, h]) + d * ln * t + np.array([0, 0, -.42 * ln * t ** 1.5]); w = (1 - t * .75) * ln * .30 * r.uniform(.5, 1.1)
                for sg in (-1, 1):
                    e = q + (sd * sg + d * .75) * w + np.array([0, 0, -.30 * w + r.normal(0, .02)]); u = np.cross(e - q, [0, 0, 1.]); u = u / (np.linalg.norm(u) + 1e-6) * .055 * r.uniform(.6, 1.3); tri(q - u, q + u, e, 1)
                    if r.random() < .55: up = np.array([0, 0, .035 + .03 * r.random()]); tri(q - u * 1.7 + up, q + u * 1.7 + up, q + (e - q) * r.uniform(.45, .85) + up, 2)
        h += .28 + .22 * (1 - h / tall)
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], f)
    for x in (bark, needle, snow): me.materials.append(x)
    me.polygons.foreach_set('material_index', np.array(mi, np.int32)); return bpy.data.objects.new(name, me)


def spot(at, to, power, color, angle=24., radius=.08, blend=.5):
    l = bpy.data.lights.new('spot', 'SPOT'); l.energy = power; l.color = color; l.spot_size = math.radians(angle); l.spot_blend = blend; l.shadow_soft_size = radius; o = bpy.data.objects.new('spot', l); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); return o


# 공기 자체에 부피를 준다. 등불 빛줄기와 뒤에서 드는 해가 보인다
def air(lo, hi, density=.004, color=(.80, .87, 1.), lean=.55):
    x0, y0, z0 = lo; x1, y1, z1 = hi; v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; m = bpy.data.materials.new('air'); m.use_nodes = True; m.node_tree.nodes.clear(); n = N(m.node_tree)
    s = n.new('ShaderNodeVolumePrincipled'); s.inputs['Color'].default_value = (*color, 1); s.inputs['Density'].default_value = density; s.inputs['Anisotropy'].default_value = lean; o = n.new('ShaderNodeOutputMaterial'); n.l.new(s.outputs[0], o.inputs['Volume']); return obj('air', v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m)
