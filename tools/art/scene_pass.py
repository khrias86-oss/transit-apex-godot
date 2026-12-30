# 첫째 그림: 눈보라 치는 고갯길. 증기 급행이 절벽을 끼고 돌아 나온다
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from studio import *
tall = '--tall' in sys.argv; scale = float(next((a[4:] for a in sys.argv if a.startswith('--k=')), 1)); spp = int(next((a[6:] for a in sys.argv if a.startswith('--spp=')), 64)); out = next(a[6:] for a in sys.argv if a.startswith('--out='))
s = reset(); s.cycles.volume_bounces = 1; HAZE.update(len=1500., color=(.36, .42, .52), power=1.25); NIGHT.update(glow=2.6, mix=.75); FROST['k'] = 0.
SUN = Vector((.62, .74, .20)).normalized(); r = np.random.default_rng(4)
sun(SUN, 8.5, (1., .56, .28), 1.); world(8., math.degrees(math.atan2(SUN.x, SUN.y)), .075, .95, (1.05, .66, .42), (.10, .125, .17), 2.4)
P = Path([(1.4, -30, 0), (-.2, -6, 0), (-2.6, 18, 0), (-3.4, 44, 0), (2, 76, 0), (18, 112, 0), (46, 150, 0), (90, 186, 0), (150, 210, 0)])
railway(P, 0., 18, 230, 60000)
alp = mat('alp', m_alp(.62)); near = mat('near', m_alp(.50, .12, 3.2))
def ground(x, y):
    d, sd = P.near(x, y); left = np.clip((-sd - 3.6) / 13, 0, 9); right = np.clip((sd - 4.2) / 9, 0, 9)
    crag = ridges(x * .035, y * .035, 3, 8); lump = noise2(x * .22, y * .22, 5, 6); fine = ridges(x * .16, y * .16, 9, 6)
    bank = .55 * np.clip((d - 1.9) / 1.6, 0, 1) + .22 * lump * np.clip((d - 2) / 2, 0, 1)
    h = bank + np.where(left > 0, (left ** .78) * (9 + 34 * crag) * np.clip(left * 2, 0, 1) + fine * 3.2 * np.clip(left * 3, 0, 1), 0) - np.where(right > 0, right ** 1.15 * (6 + 20 * crag) * np.clip(right * 1.5, 0, 1) - fine * .9 * np.clip(right - .4, 0, 1), 0)
    return np.where(d < 1.95, -.17 + .05 * lump - .16 * (np.abs(d) < 1.35), h - .16)
grid('pass', np.concatenate([np.linspace(-150, -24, 170), np.linspace(-23.8, 22, 420), np.linspace(22.4, 190, 170)]), np.concatenate([np.linspace(-14, 70, 520), np.linspace(70.6, 300, 260)]), ground, near)
def far(x, y):
    q = np.hypot(x, y); h = ridges(x * .00068 + 4.3, y * .00068 + 1.7, 21, 9, .5); g = np.exp(-((x - 260 - y * .16) / (190 + y * .12)) ** 2)   # 가운데로 트인 골짜기
    return -70 + (h ** 1.75) * 2100 * np.clip((q - 230) / 1200, 0, 1) * (1 - .86 * g) + 20 * ridges(x * .012, y * .012, 30, 6) * np.clip((q - 230) / 500, 0, 1)
grid('alps', np.linspace(-3600, 4200, 900), 200 + 5200 * np.linspace(0, 1, 620) ** 1.5, far, alp)
# 바위와 전나무
stone = mat('boulder', m_alp(.38, .10, 2.)); q = []
def lay(k, lo, hi, x0, x1, gap):
    y = lo + (hi - lo) * r.random(k) ** 1.5; x = r.uniform(x0, x1, k); d = P.near(x, y)[0]; ok = d > gap; x, y = x[ok], y[ok]; return np.stack([x, y, ground(x, y)], 1)
q = lay(420, -9, 60, -12, 13, 3.0); q = q[(q[:, 1] > 3.5) | (q[:, 0] < -4)]; m = len(q); scatter('boulders', rocks('bo', 8, stone, 4, .5, .8, 4), q, r.random((m, 3)) * 6.28, .12 + .75 * r.random(m) ** 4)
bark = simple('pbark', (.040, .028, .022), .95, 0, .04); need = mat('needle', m_leaf([(.012, .024, .016), (.022, .038, .022)], .15)); white = simple('psnow', (.80, .84, .90), .7, 0, .02)
pines = [pine(f'p{i}', bark, need, white, i, [13, 17, 10][i]) for i in range(3)]
q = lay(900, 14, 230, -70, 90, 8.5); q = q[(q[:, 2] > -60) & (q[:, 2] < 60)][:300]; m = len(q); q[:, 2] -= .3; scatter('pines', pines, q, np.stack([r.normal(0, .03, m), r.normal(0, .03, m), r.random(m) * 6.28], 1), r.uniform(.5, 1.1, m))
# 열차: 눈을 뒤집어쓴다
FROST['k'] = .92; red = (.20, .012, .014); cream = (.62, .50, .30); at = 41.
def car(name, s0, half, **kw):
    a = P.at(s0 - half); b = P.at(s0 + half); return aim(put(name, **kw), (a + b) / 2, a - b)
loco = car('steam_loco', at, 4., livery=red, second=cream); car('steam_tender', at + 10.2, 2.4, livery=red, second=cream); c = at + 24.4
for k in ('coach_1950', 'coach_1950_b', 'coach_1950', 'coach_1950_c', 'coach_1950', 'coach_1950_b', 'coach_1950'): car(k, c, 7., livery=red, second=cream); c += 20.6
FROST['k'] = 0.; nose = P.at(at - 6.4); w = P.way(at - 6.4); side = P.right(at - 6.4); up = np.array([0, 0, 1.])
# 앞면 못머리: 둥근 문을 따라 두 줄
bpy.context.view_layer.update(); v = np.array([tuple(loco.matrix_world @ x.co) for x in loco.data.vertices]); f = (v - nose) @ -w * -1
for hgt, sx in ((4.05, 0.), (1.35, .92), (1.35, -.92)):
    a = nose + side * sx + up * hgt - w * .75; spot(a, a - w * 30 - up * (2.0 if hgt > 3 else .6), 24000 if hgt > 3 else 9000, (1., .70, .36), 30 if hgt > 3 else 40, .10); lamp(a, 30, (1., .72, .40), .09)
lamp(P.at(at + 4.6) + up * 2.9, 260, (1., .42, .12), .3)                               # 화실 불빛
for k in range(3): lamp(P.at(at + 1.5 + k * 1.6) + side * 1.2 + up * .35, 26, (1., .40, .12), .2)
# 증기와 석탄 연기: 바람에 뒤로 눕는다
ch = P.at(at - 4.8) + up * 4.6; bl = []
for i in range(60):
    t = (i / 59) ** 1.1; bl.append((tuple(ch + P.way(at) * 46 * t + np.array([-12. * t, 0, 15 * t ** .60]) + r.normal(0, .4 + 2.3 * t, 3) * [1, 1, .7]), .6 + 4.6 * t ** .8 * r.uniform(.7, 1.2)))
smoke(bl, 1.25, (.62, .62, .64), .42, .50)
bl = [(tuple(P.at(at - 5 + r.random() * 9) + side * (1.3 + abs(r.normal(0, 1.5))) * (1 if r.random() < .7 else -1) + up * (.1 + r.random() * .9)), r.uniform(.25, .85)) for _ in range(60)]; smoke(bl, .75, (.92, .94, .98), 1.4, .18)
air((-60, -13, -40), (90, 150, 60), .0042)
# 불티와 눈발: 셔터가 열린 동안 흐른 만큼 길다
def streaks(name, pts, way, long, wide, material):
    v = []; f = []; way = np.array(way) / np.linalg.norm(way)
    for p, L in zip(pts, long):
        d = way + r.normal(0, .12, 3); a = np.cross(d, [0, 1, .2]); a /= np.linalg.norm(a); k = len(v); g = wide * r.uniform(.6, 1.5); v += [p - a * g, p + a * g, p + d * L + a * g * .6, p + d * L - a * g * .6]; f.append((k, k + 1, k + 2, k + 3))
    obj(name, v, f, material)
def glowing(color, power):
    def make(n): e = n.new('ShaderNodeEmission'); e.inputs[0].default_value = (*color, 1); e.inputs[1].default_value = power; return e.outputs[0]
    return make
k = 420; t = r.random(k) ** 1.6; pts = ch + P.way(at)[None] * (20 * t)[:, None] + np.stack([-3 * t, 0 * t, 7 * t ** .6], 1) + r.normal(0, 1, (k, 3)) * (.25 + 2.2 * t)[:, None]; streaks('spark', pts, P.way(at) + up * .35, r.uniform(.05, .32, k), .011, mat('spark', glowing((1., .36, .07), 60)))
k = 130; pts = P.at(at - 3 + r.random(k) * 7) + side * (.75 + r.random((k, 1)) * 1.4) + up * (r.random((k, 1)) ** 2 * .7); streaks('grit', pts, P.way(at) + up * .5 + side * .6, r.uniform(.04, .2, k), .006, mat('spark', None))
cam = np.array((3.5, -3.2, .95) if not tall else (3.0, -5.2, .80)); cam[2] = float(ground(np.array(cam[0]), np.array(cam[1]))) + (.62 if not tall else .55); print('눈높이', cam); k = 9000; dist = 1.6 + 45 * r.random(k) ** 1.3; pts = cam + np.stack([r.uniform(-.75, .75, k) * dist, dist, r.uniform(-.35, 1.0, k) * dist * .8], 1); streaks('flakes', pts, (-1., .35, -.42), (.012 + .05 * r.random(k)) * (.4 + dist / 14), .0022, simple('flake', (.86, .90, .96), .6))
# 가장자리를 살리는 차가운 빛
area((-9, 4, 9), tuple(nose + up * 2), 900, (.42, .62, 1.), 6)
camera(tuple(cam), (-1.5, 20, 4.1) if not tall else (-1.75, 20, 6.0), 31 if not tall else 50, 3.5, tuple(nose + up * 2.4 - side * .3))
W, H = (1920, 1080) if not tall else (1080, 1920); render(out, int(W * scale), int(H * scale), spp, .45, 'AgX - High Contrast')
