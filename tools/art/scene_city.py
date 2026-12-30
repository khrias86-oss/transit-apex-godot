# 둘째와 셋째 그림: 낮의 항구 도시(--day)와 불 켜진 도시로 들어오는 고속열차(--night)
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from studio import *
tall = '--tall' in sys.argv; night = '--night' in sys.argv; scale = float(next((a[4:] for a in sys.argv if a.startswith('--k=')), 1)); spp = int(next((a[6:] for a in sys.argv if a.startswith('--spp=')), 64)); out = next(a[6:] for a in sys.argv if a.startswith('--out='))
s = reset(); r = np.random.default_rng(21)
if night:
    HAZE.update(len=1500., color=(.055, .060, .115), power=1.1); NIGHT['glow'] = 1.5; NIGHT['mix'] = .85
else:
    HAZE.update(len=2600., color=(.50, .31, .22), power=1.2); NIGHT.update(glow=.9, mix=.8)
LOW = ['b2000_condo_a', 'b2000_condo_b', 'b2000_condo_c', 'b2020_condo_a', 'b2020_condo_b', 'b2000_office_a', 'b2000_office_b', 'b1975_tower_a', 'b1975_tower_b', 'b2020_eco_a', 'b2020_eco_b', 'b2000_office_c', 'b1975_office_a', 'b2000_hotel_a']
HIGH = ['b2020_tower_a', 'b2020_tower_b', 'b2020_tower_c', 'b2035_tower_a', 'b2035_tower_b', 'b2035_tower_c', 'b1975_tower_c']
SMALL = ['b1950_office_a', 'b1950_hotel_a', 'b1975_office_b', 'b1975_office_c', 'b2020_shop_a', 'b2000_shop_a', 'b1950_townhall_a', 'market_hall_a', 'library_a', 'b2020_lab_a']
def _road(n):
    v = n.new('ShaderNodeNewGeometry').outputs['Position']; f = n.noise(v, 6, 9, .7); g = n.noise(v, .08, 7, .6, .6); p = n.bsdf(Base_Color=n.mix(n.step(g, .4, .7), (.040, .041, .044), (.075, .074, .072)), Roughness=n.math('SUBTRACT', .85, n.math('MULTIPLY', n.step(g, .52, .68), .55 if night else .25))); n.l.new(n.bump(f, .3, .01), p.inputs['Normal']); return p.outputs[0]
def _wet(n):
    v = n.new('ShaderNodeNewGeometry').outputs['Position']; g = n.noise(v, .55, 7, .6, .5); f = n.noise(v, 14, 8, .7); k = n.step(g, .42, .58); p = n.bsdf(Base_Color=n.mix(k, (.16, .16, .17), (.045, .047, .055)), Roughness=n.math('SUBTRACT', .55, n.math('MULTIPLY', k, .50))); n.l.new(n.bump(n.math('MULTIPLY', f, n.math('SUBTRACT', 1., k)), .4, .01), p.inputs['Normal']); return p.outputs[0]
asphalt = mat('road', lambda n: _road(n)); walk = simple('walk', (.40, .39, .37), .85, 0, .01); line = simple('line', (.75, .75, .72), .7)
bark = simple('bark', (.085, .060, .042), .95, 0, .05); TREES = [tree(f't{i}', bark, mat(f'leaf{i}', m_leaf([[(.040, .080, .014), (.08, .13, .022), (.12, .16, .03)], [(.05, .085, .018), (.10, .15, .03)]][i % 2], .45)), i + 4, [9, 11, 8][i], 9000, .30) for i in range(3)]
CARS = [('car_2020', 1), ('car_2000', 1), ('car_2000_suv', 1), ('car_2020_ev', 1), ('car_2000_van', 1), ('car_1975_taxi', 1), ('bus_2020', 1), ('bus_2000', 1)]
slabs = []; boxes = []; tr = []; cars = {}; lamps = []
def city(x0, y0, nx, ny, core, z, keep=lambda x, y: True, spread=150., grow=1.0):
    B, S = 40., 16.; W = B + S
    for i in range(nx):
        for j in range(ny):
            cx, cy = x0 + i * W, y0 + j * W
            if not keep(cx, cy): continue
            slabs.append((cx, cy, B / 2)); k = math.exp(-((cx - core[0]) ** 2 + (cy - core[1]) ** 2) / spread ** 2)
            if r.random() < .07 and k < .6:
                for _ in range(14): tr.append((cx + r.uniform(-17, 17), cy + r.uniform(-17, 17), z + .2, r.uniform(.8, 1.3)))
            else:
                for a in (-10, 10):
                    for b in (-10, 10):
                        h = HIGH if r.random() < k * 1.15 - .15 else (LOW if r.random() < .55 + k else SMALL); name = h[r.integers(len(h))]; q = r.uniform(.92, 1.08) * (1 + (.55 * k * grow if h is HIGH else .15 * k)); tint = [(.45, .47, .50), (.52, .42, .32), (.30, .36, .44), (.60, .57, .52), (.36, .24, .19)][r.integers(5)]
                        put(name, (cx + a, cy + b, z + .18), r.integers(4) * 1.5708, q, livery=tint)
            for t in np.arange(-15, 16, 10.):
                for dx, dy in ((t, 18.4), (t, -18.4), (18.4, t), (-18.4, t)):
                    if r.random() < .62: tr.append((cx + dx, cy + dy, z + .2, r.uniform(.55, .85)))
                    elif r.random() < .5: lamps.append((cx + dx, cy + dy, z + .2, math.atan2(-dx if abs(dx) > 18 else 0, dy if abs(dy) > 18 else 0)))
            for lane, way in ((B / 2 + 5.0, 0), (B / 2 + 11., math.pi)):
                for t in np.arange(-26, 26, 9.):
                    if r.random() < .5: cars.setdefault(int(r.integers(len(CARS))), []).append((cx + lane, cy + t + r.uniform(-2, 2), z + .02, way)); 
                    if r.random() < .5: cars.setdefault(int(r.integers(len(CARS))), []).append((cx + t + r.uniform(-2, 2), cy + lane, z + .02, way + 1.5708))
def finish_city(z):
    v = []; f = []
    for cx, cy, h in slabs:
        k = len(v); v += [(cx + x * h, cy + y * h, z + q) for q in (0, .18) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f += [(k + 4, k + 5, k + 6, k + 7)] + [(k + a, k + (a + 1) % 4, k + 4 + (a + 1) % 4, k + 4 + a) for a in range(4)]
    obj('walks', v, f, walk); v = []; f = []
    for cx, cy, h in slabs:
        for t in np.arange(-25, 26, 6.):
            for hor in (0, 1):
                a, b = (cx + h + 8, cy + t) if not hor else (cx + t, cy + h + 8); k = len(v); w, l = (.10, 1.5) if not hor else (1.5, .10); v += [(a - w, b - l, z + .015), (a + w, b - l, z + .015), (a + w, b + l, z + .015), (a - w, b + l, z + .015)]; f.append((k, k + 1, k + 2, k + 3))
        for e in (-1, 1):
            for q in np.arange(-6, 7, 1.5): k = len(v); a, b = cx + h + 8 + q, cy + e * (h + 1.8); v += [(a - .35, b - 1.4, z + .016), (a + .35, b - 1.4, z + .016), (a + .35, b + 1.4, z + .016), (a - .35, b + 1.4, z + .016)]; f.append((k, k + 1, k + 2, k + 3))
    obj('lines', v, f, line); q = np.array(tr); m = len(q); scatter('street', TREES, q[:, :3], np.stack([0 * q[:, 0], 0 * q[:, 0], r.random(m) * 6.28], 1), q[:, 3])
    for i, L in cars.items():
        for tone in range(3):
            P0 = [p for n, p in enumerate(L) if n % 3 == tone]
            if not P0: continue
            q = np.array(P0); m = len(q); o = bpy.data.objects.new(f'c{i}{tone}', load(CARS[i][0], livery=[(.62, .63, .65), (.05, .055, .07), (.42, .04, .035)][tone] if i < 5 else [(.80, .55, .04), (.10, .30, .55), (.08, .38, .22)][tone])); scatter(f'cars{i}{tone}', [o], q[:, :3], np.stack([0 * q[:, 0], 0 * q[:, 0], q[:, 3]], 1), np.ones(m))
    q = np.array(lamps); m = len(q); scatter('lamps', [bpy.data.objects.new('lp', load('lamp_2000'))], q[:, :3], np.stack([0 * q[:, 0], 0 * q[:, 0], q[:, 3]], 1), np.ones(m) * 1.1)
def car(P, name, s0, half, dz=0., **kw):
    a = P.at(s0 - half) + [0, 0, dz]; b = P.at(s0 + half) + [0, 0, dz]; aim(put(name, **kw), (a + b) / 2, a - b)

if night:
    # 푸른 저녁: 해가 막 진 뒤의 하늘
    sun((-.5, -.55, .55), .08, (.55, .68, 1.), 6.); world(-1.8, 15, .34, .85, (.62, .27, .22), (.045, .052, .10), 2.4)
    water(9000, 0., (.006, .014, .030), .16, .22, .015); Z = 3.0
    city(-430, 470, 20, 9, (130, 610), Z, spread=210., grow=1.4); obj('land', [(-520, 432, Z), (760, 432, Z), (760, 1060, Z), (-520, 1060, Z)], [(0, 1, 2, 3)], asphalt); obj('wall', [(-520, 432, -2), (760, 432, -2), (760, 432, Z + .9), (-520, 432, Z + .9)], [(0, 1, 2, 3)], walk); finish_city(Z)
    put('tv_tower_a', (10, 446, Z), 0, 2.15); put('ferris_a', (182, 446, Z), 0, 2.); put('ferris_wheel_a', (182, 446, Z), 0, 2.) if os.path.exists(M + 'ferris_wheel_a.bin') else None
    for x in np.arange(-500, 740, 24.): lamp((x, 436, Z + 5.5), 1500, (1., .66, .34), .3); put('lamp_2000', (x, 435, Z), 0, 1.2)
    for _ in range(90): i = r.integers(len(slabs)); lamp((slabs[i][0] + 28, slabs[i][1] + r.uniform(-20, 20), Z + 5), 2600, (1., .70, .40) if r.random() < .7 else (.65, .80, 1.), .4)
    # 고가 선로
    P = Path([(4., -40, 11), (.6, 10, 11), (-7, 50, 11), (-24, 100, 11), (-34, 170, 11), (-24, 250, 11), (20, 340, 11), (90, 420, 11), (150, 520, 11)]); deck = simple('deck', (.30, .31, .33), .62, 0, .006); steel = simple('rail_top', (.72, .72, .74), .14, 1.); edge = simple('strip', (1., .66, .30), .4, 0, 0, 0, 9.)
    P.sweep('deck', [(-3.5, .75), (-3.25, .75), (-3.2, -.32), (7.8, -.32), (7.85, .75), (8.1, .75), (8.15, -.9), (4.9, -2.7), (-.3, -2.7), (-3.55, -.9)], deck, 0, 1.); slab = mat('slab', lambda n: _wet(n))
    for c in (0, 4.6):
        P.sweep('slab', [(c - 1.35, -.33), (c - 1.35, -.17), (c + 1.35, -.17), (c + 1.35, -.33)], slab, 0, 1.)
        for g in (-.7525, .7525): P.sweep('rail', [(c + g - .035, -.17), (c + g - .035, 0), (c + g + .035, 0), (c + g + .035, -.17)], steel, 0, .5)
    for x in (-3.19, 7.76): P.sweep('strip', [(x, .40), (x + .03, .40), (x + .03, .48), (x, .48)], edge, 0, 1.)
    q = np.arange(30, 420, .65); W = P.way(q); yaw = np.arctan2(-W[:, 0], W[:, 1]); bx = np.array([(x, y, z) for x in (-.16, .16) for y in (-.09, .09) for z in (-.17, -.12)]); F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    pts = np.concatenate([P.at(q) + P.right(q) * (c + g) for c in (0, 4.6) for g in (-.7525, .7525)]); scatter('pads', [obj('pad', bx, F, simple('pad', (.05, .05, .055), .7), False, False)], pts, np.tile(np.stack([0 * yaw, 0 * yaw, yaw], 1), (4, 1)), np.ones(len(pts)))
    for e in np.arange(98, 560, 36.):
        b = P.at(e) + P.right(e) * 2.3; t = P.way(e); g = P.right(e); v = []; f = []
        for h, w1, w2 in ((-14, 1.9, 1.3), (-3.6, 1.7, 1.2), (-2.6, 3.4, 1.4)): v += [b + g * x * w1 + t * y * w2 + np.array([0, 0, h]) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = [(4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j) for i in range(2) for j in range(4)]; obj('pier', v, f, deck)
        a = P.at(e) + g * 7.6; v = [a + np.array([x, y, z]) for z in (-.3, 7.2) for x, y in ((-.12, -.12), (.12, -.12), (.12, .12), (-.12, .12))]; k = 8; c1 = a + np.array([0, 0, 6.7]); v += [c1 + g * x + np.array([0, y, z]) for x in (0, -8.6) for y in (-.06, .06) for z in (0, .16)]; obj('mast', v, [(j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j) for j in range(4)] + [tuple(k + i for i in ff) for ff in F], simple('mast', (.30, .32, .34), .45, .8))
    for c in (0, 4.6): P.sweep('wire', [(c - .012, 5.35), (c + .012, 5.35), (c, 5.375)], simple('wire', (.05, .045, .04), .4, .9), 0, 2.); P.sweep('wire2', [(c - .014, 6.4), (c + .014, 6.4), (c, 6.43)], simple('wire', (.05, .045, .04), .4, .9), 0, 2.)
    at = 61. if not tall else 58.
    for i in range(10): car(P, 'hsr_head' if i == 0 else 'hsr_car', at + 25.3 * i, 9., livery=(.86, .88, .90), second=(.02, .16, .46))
    n0 = P.at(at - 12.8); w = -P.way(at - 12.8)
    for e in (-1, 1):
        l = bpy.data.lights.new('head', 'SPOT'); l.energy = 42000 if not tall else 9000; l.color = (.86, .93, 1.); l.spot_size = .50; l.spot_blend = .7; l.shadow_soft_size = .06; o = bpy.data.objects.new('head', l); bpy.context.collection.objects.link(o); o.location = n0 + P.right(at) * e * .75 + np.array([0, 0, 1.1]) + w * .3; o.rotation_euler = Vector(w + np.array([0, 0, -.10])).to_track_quat('-Z', 'Y').to_euler()
    aim(put('cruise_a', size=.80, livery=(.03, .10, .26)), (96, 330, .3), (-1, .10, 0)); put('yacht_a', (52, 190, 0), 2.2, 1.3); put('sailboat_a', (36, 120, 0), .8, 1.1)
    for x in np.linspace(40, 150, 9): lamp((x, 316, 9), 1600, (1., .78, .5), .5)
    j = np.array([58, 210, 78.]) if not tall else np.array([20, 210, 96.]); aim(put('plane_1975_wide', livery=(.10, .28, .58)), j, (-.86, -.50, -.05), (.10, .02, 1)); lamp(j + np.array([-3, -6, -4]), 3000, (1., .95, .85), .2)
    camera((8.6, -6, 13.1) if not tall else (7.4, -7, 13.3), (3.4, 40, 14.9) if not tall else (-1.2, 40, 17.6), 31 if not tall else 46, 4.5, tuple(P.at(at - 11)))
    # 빗줄기, 바퀴 물보라, 젖은 공기
    cam = np.array((8.6, -6, 13.1) if not tall else (7.4, -7, 13.3)); k = 15000; dist = 1.8 + 60 * r.random(k) ** 1.25; pts = cam + np.stack([r.uniform(-.8, .8, k) * dist - .1 * dist, dist, r.uniform(-.5, .95, k) * dist * .8], 1); v = []; f = []; way = np.array((-.24, -.12, -1.)); way /= np.linalg.norm(way)
    for q0, L in zip(pts, (.05 + .10 * r.random(k)) * (.5 + dist / 10)): j0 = len(v); a = np.array([.0016, 0, 0]) * r.uniform(.6, 1.5); v += [q0 - a, q0 + a, q0 + way * L + a, q0 + way * L - a]; f.append((j0, j0 + 1, j0 + 2, j0 + 3))
    def _drop(n): e = n.bsdf(Base_Color=(.75, .82, .95, 1), Roughness=.15, Alpha=.55); return e.outputs[0]
    obj('rain', v, f, mat('rain', _drop)); nz = P.at(at - 12)
    smoke([(tuple(P.at(at - 12 + r.random() * 34) + P.right(at) * r.normal(0, 1.6) + np.array([0, 0, .0 + abs(r.normal(0, .55))])), r.uniform(.3, .9)) for _ in range(90)], .35, (.86, .90, 1.), 1.1, .25)
    air((-40, -20, 4), (30, 190, 46), .0045, (.80, .88, 1.), .6)
    ex = .35; look = 'AgX - High Contrast'
else:
    S = Vector((.10, .95, .17)).normalized(); sun(S, 8., (1., .52, .22), .8); world(9.5, math.degrees(math.atan2(S.x, S.y)), .070, .95, (.95, .46, .22), (.055, .070, .11), 1.8)
    water(9000, 0., (.008, .034, .046), .75, .13, .02); Z = 2.6
    # 만을 낀 도시: 왼쪽과 뒤는 땅, 오른쪽 앞은 바다
    coast = lambda y: 40 + 46 * math.sin(y * .008 + .6) + 20 * math.sin(y * .021) + np.clip((y - 420) * .5, 0, 400)
    city(-520, 60, 18, 16, (-90, 330), Z, lambda x, y: x + 32 < coast(y) - 6, 190., 1.2)
    ys = np.arange(-140, 1500, 8.); v = []; f = []
    for i, y in enumerate(ys): c = coast(y); v += [(-1800, y, Z), (c, y, Z), (c + 3, y, Z - .3), (c + 9, y, -1.2)]
    f = [(4 * i, 4 * i + 1, 4 * i + 5, 4 * i + 4) for i in range(len(ys) - 1)]; f2 = [(4 * i + a, 4 * i + a + 1, 4 * i + a + 5, 4 * i + a + 4) for i in range(len(ys) - 1) for a in (1, 2)]
    def _ground(n):
        p0 = n.new('ShaderNodeNewGeometry').outputs['Position']; a = n.noise(p0, .02, 8, .6, .5); b = n.noise(p0, .9, 9, .7); sx = n.new('ShaderNodeSeparateXYZ'); n.l.new(p0, sx.inputs[0]); town = n.math('MULTIPLY', n.step(sx.outputs[0], -560, -548), n.math('MULTIPLY', n.step(sx.outputs[1], 28, 34), n.step(sx.outputs[1], 966, 958)))
        g = n.mix(n.step(a, .35, .65), (.055, .080, .018), (.125, .125, .035)); g = n.mix(n.math('MULTIPLY', n.step(b, .45, .7), .4), g, (.05, .06, .02)); c = n.mix(town, g, n.mix(n.step(b, .4, .7), (.050, .051, .054), (.075, .074, .072))); p = n.bsdf(Base_Color=c, Roughness=.9); n.l.new(n.bump(b, .5, .05), p.inputs['Normal']); return p.outputs[0]
    obj('land', v, f, mat('ground', _ground)); obj('beach', v, f2, simple('beach', (.46, .38, .26), .95, 0, .06)); finish_city(Z)
    hills = grid('hills', np.linspace(-2600, 2600, 300), np.linspace(1050, 3600, 200), lambda x, y: -4 + np.clip((y - 1100) / 700, 0, 1) * (120 + 190 * noise2(x * .0016, y * .0016, 5)) + 14 * noise2(x * .012, y * .012, 6), mat('hill', lambda n: _hill(n))) if False else None
    q = [(r.uniform(-1300, -560), r.uniform(20, 1500), Z) for _ in range(2600)] + [(r.uniform(-1000, 120), r.uniform(970, 1700), Z) for _ in range(2600)]; q = np.array([p for p in q if p[0] < coast(p[1]) - 14 and noise2(np.array(p[0] * .006), np.array(p[1] * .006), 3) > -.12]); m = len(q); scatter('woods', TREES, q, np.stack([0 * q[:, 0], 0 * q[:, 0], r.random(m) * 6.28], 1), r.uniform(.8, 1.5, m))
    q = np.array([(coast(y) - r.uniform(2, 9), y, Z) for y in np.arange(150, 900, 5.)]); m = len(q); scatter('shore', TREES, q, np.stack([0 * q[:, 0], 0 * q[:, 0], r.random(m) * 6.28], 1), r.uniform(.6, .9, m))
    # 부두: 넓은 콘크리트 마당, 크레인, 컨테이너 더미, 큰 배
    X0, X1, Y0, Y1 = 20, 150, -10, 92; con = simple('pier', (.36, .355, .34), .8, 0, .01); v = [(x, y, z) for z in (-3, Z + .1) for x, y in ((X0, Y0), (X1, Y0), (X1, Y1), (X0, Y1))]; obj('pier', v, [(4, 5, 6, 7)] + [(a, (a + 1) % 4, 4 + (a + 1) % 4, 4 + a) for a in range(4)], con)
    for i, y in enumerate((6, 34, 62)): put('gantry_small_a', (X1 - 7, y, Z + .1), -1.5708, 2.7, livery=(.03, .16, .55)) if os.path.exists(M + 'gantry_small_a.bin') else None
    tones = [(.45, .06, .04), (.04, .17, .40), (.05, .28, .14), (.62, .30, .03), (.50, .50, .48), (.10, .33, .38), (.62, .48, .06)]
    for i in range(46): put(['container_stack_a', 'container_stack_b'][i % 2], (X0 + 16 + (i % 7) * 13.5, Y0 + 10 + (i // 7) * 14., Z + .1), 0 if i % 5 else 1.5708, 1.0, livery=tones[r.integers(7)], second=tones[r.integers(7)])
    for i in range(9): put(['reach_truck_a', 'forklift_a', 'truck_00_container'][i % 3], (X0 + 12 + r.uniform(0, 100), Y0 + 4 + r.uniform(0, 90), Z + .1), r.random() * 6.28, 1., livery=(.75, .42, .03))
    aim(put('ship_2000_container', size=.62, livery=(.03, .12, .32)), (X1 + 15.5, 42, .2), (0, -1, 0)); aim(put('ship_1975_container', size=.55, livery=(.35, .05, .04)), (330, 250, .2), (-.75, -.66, 0)); aim(put('cruise_a', size=.62, livery=(.04, .12, .30)), (420, 560, .2), (-.95, .3, 0))
    for k, x, y, a, z in (('tug_a', 215, 96, 2.3, 1.2), ('sailboat_a', 190, 172, .6, 1.2), ('sailboat_a', 232, 205, .9, 1.1), ('yacht_a', 205, 22, 1.9, 1.3), ('sailboat_a', 270, 330, .4, 1.2), ('fishboat_a', 245, 118, 1.2, 1.3)): put(k, (x, y, 0.), a, z)
    # 부두로 들어오는 화물 열차와 고가
    P = Path([(230, -170, 9), (150, -96, 9), (70, -44, 9), (6, -20, 9), (-60, 6, 9), (-150, 24, 9), (-300, 30, 9), (-620, 30, 9)]); P.sweep('via', [(-3.4, .6), (-3.15, .6), (-3.1, -.35), (3.1, -.35), (3.15, .6), (3.4, .6), (3.4, -.9), (1.6, -2.4), (-1.6, -2.4), (-3.4, -.9)], simple('via', (.42, .415, .40), .75, 0, .008), 0, 2.)
    for g in (-.75, .75): P.sweep('rail', [(g - .035, -.35), (g - .035, 0), (g + .035, 0), (g + .035, -.35)], simple('rail_top', (.72, .72, .74), .2, 1.), 0, 2.)
    for e in np.arange(10, P.len - 10, 30.):
        b = P.at(e); v = [b + np.array([x, y, z]) for z in (-12, -2.2) for x, y in ((-1.3, -1), (1.3, -1), (1.3, 1), (-1.3, 1))]; obj('col', v, [(j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j) for j in range(4)], simple('via', (.42, .415, .40), .75))
    c = 118.; car(P, 'electric_loco_c', c, 5., livery=(.60, .05, .04)); c += 19
    for i in range(18): car(P, 'wagon_container', c, 5., livery=(.12, .12, .13)); 
    c = 137.
    for i in range(18):
        lid = [q0 for q0 in ('load_m_containers',) if os.path.exists(M + q0 + '.bin')]
        car(P, 'wagon_container', c + i * 15.6, 5., livery=(.12, .12, .13))
        if lid: car(P, lid[0], c + i * 15.6, 5., 1.27, livery=tones[r.integers(7)], second=tones[r.integers(7)])
    j = np.array([62, 40, 84.]) if not tall else np.array([84, 60, 112.]); aim(put('plane_2000_cargo' if False else 'plane_1975_wide', livery=(.70, .10, .05)), j, (.62, .74, .16), (.12, -.10, 1))
    put('tv_tower_a', (-34, 250, Z), 0, 1.9) if False else None
    for x, y in ((X1 + 6, -20), (X1 + 6, 20), (X1 + 6, 60)): lamp((x, y, 24), 9000, (1., .74, .42), .6)
    area((330, -200, 60), (165, 0, 12), 90000, (.45, .62, 1.), 60); air((-200, -140, 0), (420, 760, 170), .00020, (1., .84, .70), .60)
    camera((214, -118, 5.2) if not tall else (204, -128, 5.2), (128, 60, 26) if not tall else (156, 30, 27), 30 if not tall else 54, None); ex = -.35; look = 'AgX - High Contrast'
W, H = (1920, 1080) if not tall else (1080, 1920); render(out, int(W * scale), int(H * scale), spp, ex, look)
