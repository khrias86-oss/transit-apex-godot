# 첫째 그림: 1950년 해 질 녘, 증기 급행이 바닷가 굽은 선로를 돌아 나온다
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from studio import *
tall = '--tall' in sys.argv; scale = float(next((a[4:] for a in sys.argv if a.startswith('--k=')), 1)); spp = int(next((a[6:] for a in sys.argv if a.startswith('--spp=')), 64)); out = next(a[6:] for a in sys.argv if a.startswith('--out='))
s = reset(); HAZE.update(len=1500., color=(.92, .66, .46), power=1.15); NIGHT['glow'] = 5.
SUN = Vector((.80, .62, .185)).normalized()          # 오른쪽 뒤에서 낮게 비춘다
sun(SUN, 5.2, (1., .70, .42), .7); world(10.5, math.degrees(math.atan2(SUN.x, SUN.y)), .13, .55, (1.15, .78, .55), (.36, .33, .42))
r = np.random.default_rng(3)
# 카메라 앞(+Y)으로 길이 뻗고, 열차는 왼쪽에서 다가온다
P = Path([(1.0, -30, 0), (-.6, -6, 0), (-3.4, 22, 0), (-8, 52, 0), (-8, 92, 0), (4, 140, 0), (40, 200, 0), (110, 260, 0)])
railway(P, 0., 18, 230, 110000); railway(P, -4.6, 18, 230, 60000, 5)
def ground(x, y):
    d, sd = P.near(x + 2.3 * 0, y); d2 = np.minimum(d, P.near(x + 4.6, y)[0]); h = noise2(x * .06, y * .06, 2) * .9 + noise2(x * .5, y * .5, 4, 5) * .10
    left = sd < 0; far = np.clip((d2 - 6) / 90, 0, 1); h = np.where(left, h + far ** 1.2 * (26 + 16 * noise2(x * .02, y * .02, 7)), h - np.clip((d - 13 + 5 * noise2(x * .09, y * .09, 9)) / 10, 0, 1) * 5.6)
    k = np.clip((d2 - 3.2) / 5, 0, 1); return -.98 * (1 - k) + (h - .35) * k
def _land(n):
    v = n.new('ShaderNodeNewGeometry').outputs['Position']; a = n.noise(v, .05, 8, .6, .5); b = n.noise(v, 1.6, 9, .7); z = n.new('ShaderNodeSeparateXYZ'); n.l.new(v, z.inputs[0])
    c = n.mix(n.step(a, .35, .65), (.052, .068, .014), (.15, .135, .040)); c = n.mix(n.math('MULTIPLY', n.step(b, .45, .7), .5), c, (.090, .066, .036)); c = n.mix(n.step(z.outputs[2], -2.4, -3.6), c, (.30, .24, .16)); p = n.bsdf(Base_Color=c, Roughness=.95); n.l.new(n.bump(b, .8, .12), p.inputs['Normal']); return p.outputs[0]
soil = mat('land', _land)
grid('land', np.concatenate([np.linspace(-150, -20, 90), np.linspace(-19.6, 32, 260), np.linspace(33, 160, 60)]), np.concatenate([np.linspace(-16, 60, 330), np.linspace(61, 420, 160)]), ground, soil)
water(9000, -4.4, (.012, .040, .050), .30, .30)
# 풀, 들꽃
green = mat('blade', m_leaf([(.055, .085, .016), (.105, .135, .026), (.20, .185, .050), (.30, .235, .085)], .45)); t = tufts('g', 7, green, 34, .42, 1); t2 = tufts('h', 4, mat('straw', m_leaf([(.34, .26, .11), (.22, .20, .07)], .4)), 16, .72, 5, .07, .004)
def sow(n, lo, hi, x0, x1, power=1.8):
    y = lo + (hi - lo) * r.random(n) ** power; x = r.uniform(x0, x1, n) * (1 + y / 60); d = np.minimum(P.near(x, y)[0], P.near(x + 4.6, y)[0]); z = ground(x, y); ok = (d > 3.0 + r.random(n) * 1.2) & (z > -3.9); return np.stack([x, y, z], 1)[ok]
q = sow(210000, -9, 85, -13, 17); m = len(q); scatter('grass', t, q, np.stack([r.normal(0, .12, m), r.normal(0, .12, m), r.random(m) * 6.28], 1), r.uniform(.55, 1.25, m) * (1 + q[:, 1] / 110))
q = sow(16000, -9, 80, -13, 17); m = len(q); scatter('straw', t2, q, np.stack([r.normal(0, .1, m), r.normal(0, .1, m), r.random(m) * 6.28], 1), r.uniform(.6, 1.2, m))
q = sow(130000, 40, 210, -34, 22, 1.1); m = len(q); scatter('far', t, q, np.stack([r.normal(0, .15, m), r.normal(0, .15, m), r.random(m) * 6.28], 1), r.uniform(1.3, 2.6, m))
stem = mat('stem', m_leaf([(.08, .13, .03), (.12, .16, .04)]))
for i, tone in enumerate([(.85, .62, .06), (.80, .80, .76), (.62, .10, .09), (.36, .20, .62)]):
    q = sow([11000, 9000, 6000, 6000][i], -9, 60, -13, 17, 1.4); q = q[noise2(q[:, 0] * .16 + i * 9, q[:, 1] * .16, 20 + i) > .05]; m = len(q); scatter(f'fl{i}', flowers(f'f{i}', mat(f'petal{i}', m_leaf([tone, tuple(c * .8 for c in tone)], .35)), stem, i), q, np.stack([r.normal(0, .15, m), r.normal(0, .15, m), r.random(m) * 6.28], 1), r.uniform(1.1, 1.9, m))
q = sow(900, -8, 60, -13, 17); m = len(q); scatter('stones', rocks('b', 6, mat('field', m_stone([(.30, .28, .25), (.20, .19, .18), (.38, .34, .28)])), 8), q, r.random((m, 3)) * 6.28, r.uniform(.05, .22, m))
# 나무
bark = simple('bark', (.085, .060, .042), .95, 0, .05); trees = [tree(f't{i}', bark, mat(f'leaf{i}', m_leaf([[(.050, .082, .014), (.10, .13, .022), (.17, .16, .03)], [(.085, .10, .018), (.21, .17, .03), (.30, .17, .035)], [(.045, .075, .018), (.08, .115, .025)]][i], .5)), i + 4, [12, 10, 14][i], 30000, .19) for i in range(3)]
q = []
for _ in range(900):
    y = r.uniform(26, 330); x = P.at(np.interp(y, P.p[:, 1], P.s))[0] - r.uniform(15, 130) if y < 260 else r.uniform(-120, 40); d = min(P.near(np.array(x), np.array(y))[0], P.near(np.array(x + 4.6), np.array(y))[0])
    if d > 12 and (y > 60 or x < -26): q.append((x, y, 0))
q = np.array(q[:260]); q[:, 2] = ground(q[:, 0], q[:, 1]) - .2; m = len(q); scatter('wood', trees, q, np.stack([0 * q[:, 0], 0 * q[:, 0], r.random(m) * 6.28], 1), r.uniform(.7, 1.25, m))
# 열차
red = (.36, .018, .022); cream = (.80, .70, .48); at = 41.5
def car(name, s0, half, **kw):
    a = P.at(s0 - half); b = P.at(s0 + half); aim(put(name, **kw), (a + b) / 2, a - b)
car('steam_loco', at, 4., livery=red, second=cream); car('steam_tender', at + 10.2, 2.4, livery=red, second=cream); c = at + 24.4
for k in ('coach_1950', 'coach_1950_b', 'coach_1950', 'coach_1950_c', 'coach_1950', 'coach_1950_b'): car(k, c, 7., livery=red, second=cream); c += 20.6
nose = P.at(at - 6.4); w = P.way(at - 6.4); lamp(nose - w * .5 + np.array([0, 0, 3.1]), 90, (1., .74, .42), .12)
# 전봇대와 줄
pole = simple('pole', (.12, .085, .06), .9, 0, .02); wire = simple('wire', (.02, .02, .02), .5, .6); tops = []
for i in range(9):
    e = 24 + i * 30.; b = P.at(e) + P.right(e) * 5.4; b[2] = ground(np.array(b[0]), np.array(b[1])) - .3; rg = P.right(e); v = []; f = []
    for h, wd in ((0, .15), (8.4, .10)): v += [b + np.array([math.cos(a) * wd, math.sin(a) * wd, h]) for a in np.arange(8) * .785]
    f = [(j, (j + 1) % 8, 8 + (j + 1) % 8, 8 + j) for j in range(8)]
    for zz in (7.9, 7.2):
        k = len(v); u = P.way(e); v += [b + rg * x + u * y + np.array([0, 0, zz + zd]) for x in (-1.1, 1.1) for y in (-.05, .05) for zd in (0, .11)]; f += [(k, k + 1, k + 3, k + 2), (k + 4, k + 6, k + 7, k + 5), (k, k + 4, k + 5, k + 1), (k + 2, k + 3, k + 7, k + 6), (k, k + 2, k + 6, k + 4), (k + 1, k + 5, k + 7, k + 3)]
    obj('pole', v, f, pole); tops.append([b + rg * x + np.array([0, 0, zz + .2]) for zz in (7.9, 7.2) for x in (-1., -.45, .45, 1.)])
for a, b in zip(tops, tops[1:]):
    for p, q2 in zip(a, b):
        L = [p + (q2 - p) * k / 14 - np.array([0, 0, 1]) * (.55 * 4 * (k / 14) * (1 - k / 14)) for k in range(15)]; v = [x + np.array(e) for x in L for e in ((.012, 0, 0), (-.006, 0, .010), (-.006, 0, -.010))]; obj('wire', v, [(3 * k + j, 3 * k + (j + 1) % 3, 3 * k + 3 + (j + 1) % 3, 3 * k + 3 + j) for k in range(14) for j in range(3)], wire)
# 증기
ch = P.at(at - 4.8) + np.array([0, 0, 4.5]); bl = []; back = -P.way(at - 4.8)
for i in range(46):
    t = (i / 45) ** 1.15; bl.append((tuple(ch + (-back * -1) * 0 + P.way(at) * 34 * t + np.array([-3.5 * t, 0, 11.5 * t ** .55]) + r.normal(0, .5 + 1.5 * t, 3) * [1, 1, .7]), .55 + 3.4 * t ** .8 * r.uniform(.7, 1.15)))
smoke(bl, 1.1, (.95, .93, .91), .62, .45)
bl = [(tuple(P.at(at - 4.5 + r.random() * 3) + P.right(at) * (1.5 + r.random() * 3.0) + np.array([0, 0, .05 + r.random() * .6])), r.uniform(.22, .55)) for _ in range(26)]; smoke(bl, .55, (.97, .96, .95), 1.6, .16)
# 바다 건너 도시와 배
city = ['b1950_townhall_a', 'b1950_office_a', 'b1950_office_b', 'b1950_office_c', 'b1950_hotel_a', 'b1950_hotel_b', 'b1950_tenement_a', 'b1950_church_a', 'b1950_warehouse_a', 'b1950_tenement_c', 'b1950_shop_a', 'opera_a', 'museum_a', 'b1950_row_a']
for i in range(230):
    a = r.random(); x = 40 + a * 420; y = 560 + r.random() * 190 - a * 130; put(city[r.integers(len(city))], (x, y, -3.6 + max(0, y - 600) * .09), r.integers(4) * 1.571 + .2, r.uniform(1., 1.35) * (1 + .5 * math.exp(-((a - .42) / .2) ** 2)), livery=tuple(r.uniform(.2, .6, 3)))
obj('quay', [(20, 540, -3.4), (480, 400, -3.4), (560, 900, 26), (20, 900, 26)], [(0, 1, 2, 3)], simple('quay', (.22, .20, .17), .9, 0, .05))
aim(put('steamer_a', size=1.) if os.path.exists(M + 'steamer_a.bin') else put('ship_1950_cargo'), (70, 230, -4.2), (-.95, -.3, 0)); put('sailboat_a', (24, 74, -4.4), .8); put('sailboat_a', (46, 130, -4.4), 2.1); put('lighthouse_a', (150, 330, -4.2), 0, 1.5)
camera((3.15, -4.4, 1.05) if not tall else (2.6, -5.4, 1.0), (-1.55, 20, 3.25) if not tall else (-2.2, 20, 5.2), 33 if not tall else 35, 4., tuple(P.at(at - 6.5) + np.array([0, 0, 2])))
W, H = (1920, 1080) if not tall else (1080, 1920); render(out, int(W * scale), int(H * scale), spp, .35)
