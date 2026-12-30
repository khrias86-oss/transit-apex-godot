# 넷째 그림: 달 기지. 공기가 없어 그림자는 칼같고, 하늘은 검고, 지구가 떠 있다
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from studio import *
tall = '--tall' in sys.argv; scale = float(next((a[4:] for a in sys.argv if a.startswith('--k=')), 1)); spp = int(next((a[6:] for a in sys.argv if a.startswith('--spp=')), 64)); out = next(a[6:] for a in sys.argv if a.startswith('--out='))
s = reset(); NIGHT['glow'] = 7.; r = np.random.default_rng(7)
sun((-.72, -.60, .40), 4.6, (1., .965, .92), .53)
area((60, 160, 120), (0, 30, 0), 26000, (.36, .55, 1.), 60)      # 지구가 되비추는 푸른 빛
P = Path([(1.6, -34, 0), (.4, -8, 0), (-3.4, 16, 0), (-13, 48, 0), (-24, 92, 0), (-24, 150, 0), (-2, 215, 0), (60, 300, 0), (150, 360, 0)])
pits = []
for i in range(520):
    a = r.uniform(-1.1, 1.1); d = 5 + r.random() ** 1.5 * 620; pits.append((math.sin(a) * d + 4, math.cos(a) * d, min(2.4 / r.random() ** .62 * .45, 7 + d * .06)))
def ground(x, y):
    d, _ = P.near(x, y); h = noise2(x * .018, y * .018, 2) * 2.6 + noise2(x * .11, y * .11, 3) * .42 + noise2(x * .9, y * .9, 4, 5) * .05
    for px, py, q in pits:
        m = (np.abs(x - px) < q * 2.4) & (np.abs(y - py) < q * 2.4)
        if not m.any(): continue
        e = np.hypot(x[m] - px, y[m] - py) / q; h[m] += np.where(e < 1, -(1 - e * e) * q * .20, 0) + np.exp(-((e - 1.02) / .20) ** 2) * q * .065 + np.where(e > 1, np.exp(-(e - 1) * 3.2) * q * .03, 0)
    yard = np.clip((np.hypot(x - 42, (y - 128) * .8) - 72) / 50, 0, 1); h = h * (.10 + .90 * yard); far = np.clip((np.hypot(x, y) - 300) / 600, 0, 1); far = far * far * (3 - 2 * far)
    ridge = 1 - np.abs(noise2(x * .0042 + 3, y * .0042, 11, 7, 2.1, .52)); h = h + far * (ridge ** 3 * 150 + 30 * noise2(x * .02, y * .02, 12))
    k = np.clip((d - 2.8) / 7, 0, 1); k = k * k * (3 - 2 * k); return -1.95 * (1 - k) + (h - .5) * k
def _dust(n):
    v = n.new('ShaderNodeNewGeometry').outputs['Position']; a = n.noise(v, .035, 9, .6, .4); b = n.noise(v, 2.4, 11, .74); c0 = n.noise(v, 26, 8, .75); vo = n.new('ShaderNodeTexVoronoi'); n.l.new(v, vo.inputs['Vector']); vo.inputs['Scale'].default_value = 3.1; pit = n.step(vo.outputs[0], .30, .02)
    c = n.mix(n.step(a, .3, .7), (.115, .110, .105), (.205, .196, .186)); c = n.mix(n.math('MULTIPLY', n.step(b, .4, .72), .4), c, (.085, .081, .078)); h = n.math('ADD', n.math('ADD', n.math('MULTIPLY', b, 1.), n.math('MULTIPLY', c0, .16)), n.math('MULTIPLY', pit, -.22))
    p = n.bsdf(Base_Color=c, Roughness=1., Specular_IOR_Level=.12); n.l.new(n.bump(h, .85, .10), p.inputs['Normal']); return p.outputs[0]
dust = mat('dust', _dust); near = np.linspace(0, 1, 620)
grid('near', np.linspace(-34, 40, 720), np.linspace(-7, 70, 760), ground, dust)
grid('mid', np.concatenate([np.linspace(-420, -35, 230), np.linspace(-34, 40, 90), np.linspace(41, 460, 230)]), np.concatenate([np.linspace(69.9, 400, 260)]), ground, dust)
grid('side', np.concatenate([np.linspace(-240, -33.9, 60)]), np.linspace(-7, 70, 60), ground, dust); grid('side2', np.linspace(39.9, 240, 60), np.linspace(-7, 70, 60), ground, dust)
grid('far', np.linspace(-1500, 1500, 640), np.linspace(399, 1900, 420), ground, dust)
st = rocks('rk', 9, mat('rock', m_stone([(.13, .125, .12), (.20, .19, .18), (.09, .088, .085)], 1.)), 3, .5, .75, 3)
def sow(n, lo, hi, w, p, a, b):
    y = lo + (hi - lo) * r.random(n) ** p; x = r.uniform(-w, w, n) * (.5 + y / 40) + 3; q = np.stack([x, y, ground(x, y)], 1); ok = P.near(x, y)[0] > 3.4; q = q[ok]; m = len(q); k = np.minimum(a / r.random(m) ** .55, b); q[:, 2] += k * .15; scatter('rk%d' % n, st, q, r.random((m, 3)) * 6.28, k)
sow(26000, -3, 60, 20, 1.8, .008, .10); sow(1500, 2, 150, 24, 1.5, .05, .75); sow(160, 14, 300, 40, 1., .35, 3.2)
# 발자국과 바퀴 자국 대신: 우주인 곁의 다져진 흙은 잔돌로만 나타낸다
# 자기 부상 선로
white = simple('guide', (.62, .63, .65), .42, .1, .003, .3); dark = simple('coil', (.05, .055, .06), .35, .8); P.sweep('guide', [(-1.95, -.62), (-1.95, -.10), (-1.05, -.10), (-1.05, -.36), (1.05, -.36), (1.05, -.10), (1.95, -.10), (1.95, -.62), (.95, -1.25), (.75, -2.4), (-.75, -2.4), (-.95, -1.25)], white, 0, .8); P.sweep('coil', [(-.95, -.352), (.95, -.352), (.95, -.340), (-.95, -.340)], dark, 0, .8)
blue = simple('led', (.10, .55, 1.), .4, 0, .0, 0, 26.)
for e in (-1.965, 1.945): P.sweep('led', [(e, -.32), (e + .02, -.32), (e + .02, -.25), (e, -.25)], blue, 0, .8)
q = np.arange(18, 260, 4.); joint = simple('joint', (.12, .125, .13), .5, .6); W = P.way(q); yaw = np.arctan2(-W[:, 0], W[:, 1]); jb = [np.array([(x, y, z) for x in (-1.99, 1.99) for y in (-.03, .03) for z in (-.64, -.085)])]
scatter('joints', [obj('jt', jb[0], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], joint, False, False)], P.at(q), np.stack([0 * yaw, 0 * yaw, yaw], 1), np.ones(len(q)))
# 열차
at = 53.5 if not tall else 54.; body = (.80, .82, .85); acc = (.95, .42, .06)
def car(name, s0, half, **kw):
    a = P.at(s0 - half); b = P.at(s0 + half); aim(put(name, **kw), (a + b) / 2, a - b)
c = at
for k in ('space_loco', 'space_car', 'space_car', 'space_tank', 'space_flat', 'space_tank', 'space_car', 'space_car', 'space_car'): car(k, c, 6., livery=body, second=acc); c += 17.2
n0 = P.at(at - 9.6); w = -P.way(at - 9.6)
for e in (-1, 1):
    l = bpy.data.lights.new('head', 'SPOT'); l.energy = 5200; l.color = (.86, .94, 1.); l.spot_size = .8; l.spot_blend = .6; l.shadow_soft_size = .08; o = bpy.data.objects.new('head', l); bpy.context.collection.objects.link(o); p = n0 + P.right(at) * e * .9 + np.array([0, 0, 1.3]); o.location = p; o.rotation_euler = Vector(w + np.array([0, 0, -.14])).to_track_quat('-Z', 'Y').to_euler()
# 기지
town = [('colony_dome_c', 26, 100, 1.9), ('colony_hub', 47, 116, 1.7), ('colony_dome_a', 70, 108, 2.1), ('colony_garden', 44, 86, 1.6), ('colony_terrace_a', 12, 134, 1.8), ('colony_tower', 36, 152, 1.9), ('colony_tower', 61, 170, 2.5), ('colony_tower', 5, 184, 1.6), ('colony_dome_b', 92, 138, 2.3), ('colony_dome_c', 90, 186, 2.6), ('colony_plaza_a', 23, 116, 1.4), ('colony_dome_a', 126, 176, 2.4), ('antenna_array_a', -46, 158, 2.), ('colony_tower', 112, 220, 2.3), ('colony_dome_b', 36, 210, 2.6), ('colony_dome_c', 150, 240, 2.8), ('ind_moon_foundry', -84, 240, 1.), ('reactor_a', -62, 200, 1.6), ('colony_garden', 74, 84, 1.5), ('ind_habitat_yard', 150, 130, .9)]
gz = lambda x, y: float(ground(np.array([[float(x)]]), np.array([[float(y)]]))[0, 0])
for k, x, y, z in town:
    if os.path.exists(M + k + '.bin'): put(k, (x, y, gz(x, y) - .25), r.uniform(-.3, .3), z, livery=(.70, .72, .75), second=(.78, .12, .08))
    lamp((x + r.uniform(-6, 6), y - 15, 4.5), 1500, (1., .72, .42) if r.random() < .7 else (.6, .82, 1.), .3)
for i in range(6): put('solar_field_a', (-50, 72 + 17 * i, gz(-50, 72 + 17 * i)), .5, 1.15)
# 로켓
pad = np.array([-38., 262., 0]) if not tall else np.array([-25., 250., 0]); pad[2] = gz(*pad[:2]); put('launch_tower_a', tuple(pad + [17, 6, -.3]), .3, 1.9); up = 78 if not tall else 108; put('space_hopper', tuple(pad + [0, 0, up]), .4, 1.9, livery=(.82, .84, .87), second=(.8, .1, .06))
fl = mat('flame', lambda n: _fl(n))if False else simple('flame', (1., .55, .20), .5, 0, 0, 0, 60.); v = []; f = []
for i in range(13):
    t = i / 12; rr = 3.0 * (1 - t) ** .7 * (1 + .12 * math.sin(i * 2.6)); v += [tuple(pad + [math.cos(a) * rr, math.sin(a) * rr, up - 1 - 24 * t]) for a in np.arange(16) * math.pi / 8]
f = [(16 * i + j, 16 * i + (j + 1) % 16, 16 * i + 16 + (j + 1) % 16, 16 * i + 16 + j) for i in range(12) for j in range(16)]; obj('flame', v, f, fl, True); lamp(tuple(pad + [0, -6, up - 14]), 700000, (1., .62, .28), 3.)
smoke([(tuple(pad + np.array([*r.normal(0, 1.5 + 5 * t, 2), up - 20 - (up - 22) * t])), 3.2 + 7.5 * t ** 1.5) for t in np.linspace(0, 1, 26)] + [(tuple(pad + np.array([r.normal(0, 26), r.normal(0, 14), 3 + r.random() * 8])), r.uniform(5, 11)) for _ in range(26)], .16, (.80, .78, .76), .11, 2.2)
# 사람과 탐사차
for i, (x, y, a) in enumerate([(7.3, 11.2, 2.75), (9.2, 13.4, 2.35)] if not tall else [(4.6, 11.2, 2.8), (6.0, 13.6, 2.4)]): put('astronaut_a', (x, y, gz(x, y) - .03), a, 1.1, livery=(.80, .30, .05))
x, y = (15.5, 24) if not tall else (7.6, 25); put('rover_small_a', (x, y, gz(x, y)), 2.2, 1.35, livery=(.82, .40, .05)); x, y = 30, 52; put('rover_hauler', (x, y, gz(x, y)), 1.2, 1.2, livery=(.82, .40, .05))
# 별과 지구: 그려 둔 하늘을 카메라 뒤판에 세운다
c = camera((5.2, -4.2, 1.75) if not tall else (3.2, -5.2, 1.7), (3.4, 30, 5.6) if not tall else (2.2, 30, 9.2), 34 if not tall else 36, 5.6, tuple(P.at(at - 7) + np.array([0, 0, 1.5])))
def _sky(n):
    v = n.new('ShaderNodeTexCoord').outputs['UV']; im = bpy.data.images.load('/home/claude/art/sky_moon.png'); x = n.new('ShaderNodeTexImage', image=im); n.l.new(v, x.inputs[0]); e = n.new('ShaderNodeEmission'); n.l.new(x.outputs[0], e.inputs[0]); e.inputs[1].default_value = 1.25; return e.outputs[0]
D = 12000.; asp = 1920 / 1080 if not tall else 1080 / 1920; fw = D * 36 / c.data.lens; wid = max(fw, fw / asp * 3540 / 2400) * (1.05 if not tall else 1.02); hei = wid * 2400 / 3540; sx, sy = (0, -.13) if not tall else (-.105 * wid / fw * 1.0, -.02)
me = bpy.data.meshes.new('sky'); q = [(-wid / 2 + sx * fw, -hei / 2 + sy * hei, -D), (wid / 2 + sx * fw, -hei / 2 + sy * hei, -D), (wid / 2 + sx * fw, hei / 2 + sy * hei, -D), (-wid / 2 + sx * fw, hei / 2 + sy * hei, -D)]; me.from_pydata(q, [], [(0, 1, 2, 3)]); u = me.uv_layers.new(); u.data.foreach_set('uv', [0, 0, 1, 0, 1, 1, 0, 1]); me.materials.append(mat('sky', _sky)); o = bpy.data.objects.new('sky', me); bpy.context.collection.objects.link(o); o.parent = c
for k in ('visible_diffuse', 'visible_shadow'): setattr(o, k, False)
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND'); bg.inputs[0].default_value = (.02, .03, .06, 1); bg.inputs[1].default_value = .12
W, H = (1920, 1080) if not tall else (1080, 1920); render(out, int(W * scale), int(H * scale), spp, .25)
