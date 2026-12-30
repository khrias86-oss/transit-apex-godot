#!/usr/bin/env python3
"""건물과 차량의 표면 그림을 직접 만든다(남의 사진을 쓰지 않는다). 상하좌우로 이어진다.
층마다 두 장: a = 색을 곱하는 그림(0.5가 그대로, 알파만큼은 곱하지 않고 제 색을 쓴다: 줄눈·이끼), n = 기울기 xy, 틈의 그늘, 거칠기.
실행: python3 tools/make_surfaces.py"""
import numpy as np
from PIL import Image
N = 512
OUT = 'assets/textures/surf/'
rng = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N] / N

def noise(beta=1.6, sx=1.0, sy=1.0, lo=0, hi=1e9, seed=0):
    """이어지는 잡음. beta가 크면 부드럽고, sx·sy로 한쪽으로 늘인다"""
    r = np.random.default_rng(seed)
    fx = np.fft.fftfreq(N) * N * sx; fy = np.fft.fftfreq(N)[:, None] * N * sy
    f = np.hypot(fx, fy); f[0, 0] = 1
    a = f ** (-beta); a[(f < lo) | (f > hi)] = 0; a[0, 0] = 0
    z = np.fft.ifft2(np.fft.fft2(r.standard_normal((N, N))) * a).real
    z -= z.min(); return z / z.max()

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(x): return (x - x.mean()) / (x.std() + 1e-9)
def blur(z, s):
    fx = np.fft.fftfreq(N) * N; fy = fx[:, None]
    return np.fft.ifft2(np.fft.fft2(z) * np.exp(-(fx ** 2 + fy ** 2) * (s * np.pi / N) ** 2 * 2)).real

def save(i, name, col, h, rough, depth, ao=None, own=None):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * depth
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * depth
    if ao is None: ao = np.clip(1 + (h - blur(h, 7)) * 1.6, 0.35, 1.08)
    nx = np.clip(0.5 + gx, 0, 1); ny = np.clip(0.5 - gy, 0, 1)      # 그림의 아래가 v의 0
    n = np.dstack([nx, ny, np.clip(ao / 1.08, 0, 1), np.clip(rough, 0, 1)])
    a = np.dstack([np.clip(col, 0, 1), np.zeros((N, N)) if own is None else np.clip(own, 0, 1)])
    # v가 위로 커지도록 뒤집어 저장한다
    Image.fromarray((a[::-1] * 255).astype('uint8'), 'RGBA').save(OUT + f'{i}_{name}_a.png')
    Image.fromarray((n[::-1] * 255).astype('uint8'), 'RGBA').save(OUT + f'{i}_{name}_n.png')

def tint(v, warm=0.0):
    return np.dstack([v * (1 + warm), v, v * (1 - warm)])

def cells(cx, cy, shift=0.5, seed=0):
    """벽돌처럼 엇갈린 칸: 칸 안 좌표(0~1)와 칸마다 다른 수 셋"""
    row = np.floor(Y * cy).astype(int) % cy
    x = X * cx + shift * (row % 2)
    c = np.floor(x).astype(int) % cx
    r = np.random.default_rng(seed).random((cy, cx, 3))
    return x % 1, (Y * cy) % 1, r[row, c]

fine = noise(0.6, seed=1); mid = noise(1.2, seed=2); wide = noise(2.0, seed=3)
speck = noise(0.15, seed=4)

# 0 벽돌 2.0 × 2.04m (가로 8장, 세로 24줄)
u, v, r = cells(8, 24, 0.5, 11)
wob = (noise(1.0, seed=5) - 0.5)
ex = np.minimum(u, 1 - u) * 25 + wob * 1.1; ey = np.minimum(v, 1 - v) * 8.5 + wob * 1.1
edge = np.minimum(ex, ey)
face = ss(0.35, 0.95, edge)
h = face * (0.72 + 0.16 * r[..., 0]) + (fine - 0.5) * 0.22 * face + (speck - 0.5) * 0.10
pit = ss(0.70, 0.82, noise(0.5, seed=6)) * face; h -= pit * 0.18
lum = 0.50 * (0.70 + 0.55 * r[..., 1]) * (0.86 + 0.28 * mid) * (1 - 0.22 * pit)
burnt = ss(0.88, 0.93, r[..., 2])[..., None]
col = np.dstack([lum * 1.03, lum * (0.90 + 0.22 * r[..., 0]), lum * (0.88 + 0.26 * r[..., 0])])
col = col * (1 - burnt) + col * np.array([0.52, 0.56, 0.66]) * burnt
mort = 0.62 * (0.80 + 0.35 * fine)
col = col * face[..., None] + np.dstack([mort * 0.92, mort * 0.88, mort * 0.80]) * (1 - face[..., None])
save(0, 'brick', col, h, 0.86 + 0.12 * (1 - face) - 0.05 * r[..., 0], 5.0, own=1 - face)

# 1 회벽·콘크리트 4m
crack = np.abs(noise(1.5, seed=8) - 0.5); line = 1 - ss(0.0, 0.006, crack); line *= ss(0.55, 0.7, noise(1.8, seed=9))
trow = noise(1.3, 1.0, 2.2, lo=3, seed=10)
h = 0.5 + (trow - 0.5) * 0.5 + (fine - 0.5) * 0.35 + (speck - 0.5) * 0.16 - line * 0.5
hole = ss(0.80, 0.86, noise(0.45, lo=20, seed=12)); h -= hole * 0.35
drip = noise(1.4, 3.5, 0.25, seed=13)
lum = 0.50 * (0.84 + 0.18 * wide + 0.10 * fine + 0.08 * (trow - 0.5)) * (1 - 0.45 * line) * (1 - 0.30 * hole) * (1 - 0.20 * ss(0.58, 0.85, drip))
save(1, 'stucco', np.dstack([lum * 1.02, lum, lum * 0.96]), h, 0.90 + 0.08 * fine, 3.4)

# 2 다듬은 돌 4.8 × 4.8m (1.2 × 0.6)
u, v, r = cells(4, 8, 0.5, 21)
ex = np.minimum(u, 1 - u) * 120; ey = np.minimum(v, 1 - v) * 60
edge = np.minimum(ex, ey) + (mid - 0.5) * 1.6
face = ss(0.8, 3.0, edge)
h = face * (0.66 + 0.10 * r[..., 0]) + (fine - 0.5) * 0.20 + (noise(1.1, 1, 2.6, seed=22) - 0.5) * 0.16 * face
lum = 0.50 * (0.82 + 0.26 * r[..., 1]) * (0.86 + 0.24 * wide + 0.08 * fine) * (0.52 + 0.48 * face)
lum *= 1 - 0.22 * ss(0.55, 0.85, drip)
col = np.dstack([lum * (1.0 + 0.06 * r[..., 2]), lum, lum * (0.99 - 0.09 * r[..., 2])])
save(2, 'ashlar', col, h, 0.80 + 0.14 * fine, 5.0)

# 3 나무판 1.9m (가로로 10장)
u, v, r = cells(1, 10, 0.0, 31)
row = np.floor(Y * 10).astype(int)
g = noise(0.9, 0.10, 2.6, seed=32); ring = 0.5 + 0.5 * np.sin((noise(1.7, 0.16, 1.0, seed=33) * 34 + r[..., 0] * 9) * 2)
gap = ss(0.0, 0.055, v) * ss(0.0, 0.03, 1 - v)
joint = 1 - ss(0.0015, 0.004, np.abs(((X + r[..., 1]) % 1) - 0.5))
h = gap * (0.55 + 0.32 * (1 - v)) + (g - 0.5) * 0.22 + (ring - 0.5) * 0.06 - joint * 0.5
nail = np.minimum(np.hypot(((X * 4) % 1 - 0.5) * 47.5, (v - 0.3) * 19), 9); nl = 1 - ss(0.35, 0.7, nail)
lum = 0.50 * (0.74 + 0.42 * r[..., 2]) * (0.72 + 0.30 * g + 0.22 * ring) * (0.35 + 0.65 * gap) * (1 - 0.7 * joint) * (1 - 0.55 * nl)
peel = ss(0.66, 0.74, noise(1.1, 0.5, 1.6, seed=34))
col = np.dstack([lum * 1.04, lum, lum * 0.92]); col = col * (1 - 0.35 * peel[..., None]) + 0.35 * peel[..., None] * np.array([0.40, 0.36, 0.33])
save(3, 'wood', col, h, 0.74 + 0.2 * g, 4.2)

# 4 슬레이트 지붕 3.2 × 3.2m (가로 10, 세로 12줄)
u, v, r = cells(10, 12, 0.5, 41)
t = 1 - v                                        # 아래 끝이 두껍다(그림의 아래)
side = ss(0.0, 0.05, np.minimum(u, 1 - u)); low = ss(0.0, 0.05, v)
h = (0.25 + 0.65 * v) * side + 0.08 * r[..., 0] + (noise(1.0, 1.8, 0.7, seed=42) - 0.5) * 0.18
shade = 0.62 + 0.38 * ss(0.0, 0.22, v)
lum = 0.50 * (0.66 + 0.50 * r[..., 1]) * (0.80 + 0.30 * mid) * shade * (0.45 + 0.55 * side)
moss = ss(0.66, 0.80, noise(1.5, seed=43)) * (1 - v) * 0.6
col = np.dstack([lum * (0.97 + 0.08 * r[..., 2]), lum, lum * (1.03 - 0.06 * r[..., 2])])
col = col * (1 - moss[..., None]) + np.array([0.30, 0.37, 0.20]) * moss[..., None]
save(4, 'slate', col, h, 0.62 + 0.25 * mid, 4.0, own=moss)

# 5 기와 2.6 × 2.88m (가로 10골, 세로 8줄)
u, v, r = cells(10, 8, 0.0, 51)
arch = np.sqrt(np.clip(1 - ((u - 0.5) * 2.1) ** 2, 0, 1))
h = arch * 0.75 + v * 0.30 + 0.05 * r[..., 0] + (fine - 0.5) * 0.10
shade = 0.48 + 0.52 * ss(0.0, 0.18, v)
lum = 0.50 * (0.72 + 0.44 * r[..., 1]) * (0.80 + 0.32 * mid) * shade * (0.40 + 0.60 * ss(0.0, 0.5, arch))
soot = ss(0.60, 0.80, noise(1.6, seed=52))
col = np.dstack([lum * 1.03, lum * (0.90 + 0.28 * r[..., 2]), lum * (0.88 + 0.30 * r[..., 2])]) * (1 - 0.40 * soot[..., None])
save(5, 'tile', col, h, 0.72 + 0.2 * mid, 4.6)

# 6 칠한 쇠 3m: 이음매, 리벳, 물결, 긁힘, 바닥에서 올라온 먼지
u = (X * 2) % 1; v = (Y * 2) % 1
seam = 1 - ss(0.002, 0.006, np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)))
du = np.minimum(u, 1 - u) - 0.022; dv = ((v * 14) % 1 - 0.5) / 14
riv = 1 - ss(0.0042, 0.0062, np.hypot(du, dv))
du2 = ((u * 14) % 1 - 0.5) / 14; dv2 = np.minimum(v, 1 - v) - 0.022
riv = np.maximum(riv, 1 - ss(0.0042, 0.0062, np.hypot(du2, dv2)))
wave = noise(2.4, hi=9, seed=61)
scr = ss(0.80, 0.90, noise(0.35, 0.06, 3.0, seed=62)) * ss(0.5, 0.8, mid)
h = 0.5 + (wave - 0.5) * 1.6 + riv * 0.22 - seam * 0.35 + (fine - 0.5) * 0.03
lum = 0.50 * (0.94 + 0.08 * wide + 0.04 * fine) * (1 - 0.5 * seam) * (1 + 0.16 * scr)
save(6, 'metal', tint(lum), h, 0.42 + 0.30 * mid + 0.25 * scr + 0.2 * seam, 2.6, np.clip(1 - 0.4 * seam, 0, 1.08))

# 7 평지붕 4m: 자갈 깐 방수지, 이음매, 물 고인 자국
gr = noise(0.25, lo=30, seed=71)
sheet = 1 - ss(0.002, 0.007, np.abs((X * 4) % 1 - 0.5) / 4)
pond = ss(0.55, 0.80, noise(2.0, seed=72)); rim = pond * (1 - ss(0.70, 0.76, noise(2.0, seed=72)))
h = 0.5 + (gr - 0.5) * 0.8 + sheet * 0.35
lum = 0.50 * (0.60 + 0.40 * gr + 0.14 * wide) * (1 - 0.28 * sheet) * (1 - 0.13 * pond) * (1 - 0.05 * rim)
save(7, 'roof', np.dstack([lum * 1.03, lum, lum * 0.95]), h, 0.95 - 0.35 * pond, 3.0)
print('표면 8가지')
