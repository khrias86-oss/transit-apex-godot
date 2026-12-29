#!/usr/bin/env python3
"""게임의 음악과 소리를 모두 코드로 만든다. 외부 음원을 쓰지 않는다.
실행: python3 tools/audio/make_audio.py [이름 ...]   결과: assets/audio/*.ogg (ffmpeg 필요)"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)


def t_of(sec): return np.arange(int(sec * SR)) / SR
def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def noise(n): return rng.standard_normal(n)
def filt(x, kind, f, order=2):
    return sosfilt(butter(order, np.array(f) / (SR / 2), kind, output="sos"), x)


def reverb(x, sec=1.8, wet=0.25, dark=4200):
    n = int(sec * SR)
    out = []
    for _ in range(2):
        ir = noise(n) * np.exp(-np.arange(n) / SR * 6.9 / sec)
        ir = filt(ir, "low", dark)
        ir /= np.sqrt(np.sum(ir ** 2))
        out.append(fftconvolve(x, ir)[: len(x)])
    return np.stack([x * (1 - wet) + out[0] * wet, x * (1 - wet) + out[1] * wet])


def loop(x, fade=1.5):
    """끝을 앞에 겹쳐 이음매를 없앤다"""
    x = np.atleast_2d(x)
    n = int(fade * SR)
    r = np.linspace(0, 1, n)
    y = x[:, :-n].copy()
    y[:, :n] = y[:, :n] * np.sqrt(r) + x[:, -n:] * np.sqrt(1 - r)
    return y


def save(name, x, peak=0.8, q=4):
    x = np.atleast_2d(x)
    x = x / max(1e-9, np.max(np.abs(x))) * peak
    os.makedirs(OUT, exist_ok=True)
    tmp = f"/tmp/{name}.wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x.T * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], check=True)
    print(name, f"{x.shape[1] / SR:.1f}s", os.path.getsize(f"{OUT}/{name}.ogg") // 1024, "KB")


# ===== 악기 =====
def env(n, a, r, s=1.0):
    e = np.ones(n) * s
    na, nr = min(n, int(a * SR)), min(n, int(r * SR))
    e[:na] *= np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def epiano(m, sec, v=1.0):
    t = t_of(sec); f = hz(m)
    idx = 1.6 * np.exp(-t * 5) * v
    x = np.sin(2 * np.pi * f * t + idx * np.sin(2 * np.pi * f * t)) + 0.18 * np.sin(2 * np.pi * f * 14 * t) * np.exp(-t * 22)
    x *= 1 + 0.12 * np.sin(2 * np.pi * 4.6 * t)
    return x * np.exp(-t * 1.3) * env(len(t), 0.004, 0.08) * v


def piano(m, sec, v=1.0):
    t = t_of(sec); f = hz(m); x = 0
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + 0.0004 * k * k)
        if fk > SR * 0.45: break
        x = x + np.sin(2 * np.pi * fk * t + k) * (0.62 ** (k - 1)) * np.exp(-t * (0.9 + 0.55 * k) * (f / 262) ** 0.4)
    x = x + filt(noise(len(t)), "low", 1800) * np.exp(-t * 60) * 0.12
    return x * env(len(t), 0.002, 0.06) * v


def pad(m, sec, v=1.0, bright=1400):
    t = t_of(sec); x = 0
    for d in (-0.09, 0.0, 0.08):
        ph = (t * hz(m + d) + rng.random()) % 1
        x = x + (2 * ph - 1)
    return filt(x, "low", bright) * env(len(t), min(1.2, sec * 0.35), min(1.4, sec * 0.35)) * v * 0.33


def bass(m, sec, v=1.0):
    t = t_of(sec); f = hz(m)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) * np.exp(-t * 5) + 0.12 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9)
    return x * np.exp(-t * 1.6) * env(len(t), 0.006, 0.05) * v


def clar(m, sec, v=1.0):
    t = t_of(sec); f = hz(m) * (1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 2))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.42 * np.sin(3 * ph) + 0.16 * np.sin(5 * ph) + 0.05 * np.sin(7 * ph)
    return (x + filt(noise(len(t)), "band", [900, 3000]) * 0.03) * env(len(t), 0.05, 0.09) * v


def pluck(m, sec, v=1.0, bright=0.5):
    n = int(sec * SR); p = max(2, int(SR / hz(m)))
    buf = rng.uniform(-1, 1, p); out = np.empty(n)
    buf = bright * buf + (1 - bright) * np.roll(buf, 1)
    i = 0
    while i < n:
        k = min(p, n - i); out[i:i + k] = buf[:k]
        buf = 0.4985 * (buf + np.roll(buf, 1)); i += p
    return out * env(n, 0.001, 0.05) * v


def bell(m, sec, v=1.0):
    t = t_of(sec); f = hz(m)
    return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 1.4), (2.01, .5, 2.2), (2.76, .32, 3.4), (5.4, .16, 6))) * env(len(t), 0.002, 0.1) * v


def kick(v=1.0):
    t = t_of(0.3); return np.sin(2 * np.pi * (48 * t + 60 * (1 - np.exp(-t * 38)) / 38)) * np.exp(-t * 13) * v
def snare(v=1.0):
    t = t_of(0.22); return (filt(noise(len(t)), "band", [900, 7000]) * 0.5 * np.exp(-t * 22) + np.sin(2 * np.pi * 190 * t) * 0.4 * np.exp(-t * 28)) * v
def hat(v=1.0, d=70):
    t = t_of(0.12); return filt(noise(len(t)), "high", 7000) * np.exp(-t * d) * v * 0.35
def brush(v=1.0):
    t = t_of(0.3); return filt(noise(len(t)), "band", [2200, 9000]) * np.minimum(1, t * 30) * np.exp(-t * 11) * v * 0.3
def shaker(v=1.0):
    t = t_of(0.1); return filt(noise(len(t)), "band", [4500, 11000]) * np.minimum(1, t * 60) * np.exp(-t * 45) * v * 0.3


class Song:
    def __init__(self, bpm, bars, beats=4, tail=3.0):
        self.b = 60.0 / bpm; self.beats = beats; self.bars = bars
        self.dry = np.zeros((2, int((bars * beats * self.b + tail) * SR)))
        self.wet = np.zeros_like(self.dry); self.tail = tail

    def add(self, x, beat, pan=0.0, vol=1.0, send=0.3):
        i = int(beat * self.b * SR); n = min(len(x), self.dry.shape[1] - i)
        if n <= 0: return
        l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        s = np.stack([x[:n] * l, x[:n] * r]) * vol
        self.dry[:, i:i + n] += s * (1 - send * 0.5); self.wet[:, i:i + n] += s * send

    def done(self, name, room=2.4, dark=3800, swell=0.7):
        w = reverb(self.wet.mean(0), room, 1.0, dark)
        x = self.dry + w * swell
        x = filt(x, "high", 35)
        x = np.tanh(x / np.percentile(np.abs(x), 99.7) * 0.85)
        n = int(self.bars * self.beats * self.b * SR); y = x[:, :n].copy(); k = x.shape[1] - n
        y[:, :k] += x[:, n:]            # 잔향 꼬리를 처음에 얹어 이어지게 한다
        save(name, y, 0.72, 4)


# 주제 가락 "세기의 노선": 다섯 음이 올라가다 한 번 쉬는 모양. 모든 곡이 조금씩 나눠 쓴다
MOTIF = [(0, 67, 1), (1, 72, 1), (2, 74, .5), (2.5, 76, 1.5), (4, 79, 2), (6, 76, 1), (7, 74, 1), (8, 72, 1.5), (9.5, 74, .5), (10, 69, 2), (12, 67, 3)]


def title():
    s = Song(76, 16)
    ch = [[48, 55, 64, 67, 71], [45, 52, 60, 64, 67], [41, 53, 60, 64, 69], [43, 53, 59, 62, 69]] * 4
    for i, c in enumerate(ch):
        for m in c[1:]: s.add(pad(m, 4.2 * s.b, 0.5, 1100 + 80 * i), i * 4, rng.uniform(-.6, .6), 0.34, 0.6)
        s.add(bass(c[0] - 12 if c[0] > 45 else c[0], 3.8 * s.b), i * 4, 0, 0.5, 0.1)
        for k, m in enumerate([c[1], c[2], c[3], c[4], c[3], c[2], c[3], c[4]]): s.add(piano(m + 12 * (k % 4 == 3), 1.6, 0.5), i * 4 + k * .5, -0.25 + .07 * k, 0.26, 0.5)
    for rep, off in ((0, 16), (1, 32), (2, 48)):
        for b, m, d in MOTIF:
            s.add((clar if rep == 1 else piano)(m + (12 if rep == 2 else 0), d * s.b + .5, .8), off + b, 0.15, 0.34 if rep == 1 else .5, 0.5)
    s.done("music_title", 3.2)


def era1():
    """1950: 빗자루 드럼과 걷는 베이스, 클라리넷"""
    s = Song(108, 24)
    ch = [(60, (64, 67, 69, 74)), (57, (61, 67, 70, 76)), (62, (65, 69, 72, 76)), (55, (65, 69, 71, 76))] * 4 + [(65, (69, 72, 76, 79)), (66, (69, 72, 75, 78)), (60, (67, 71, 74, 76)), (57, (67, 70, 73, 76)), (62, (66, 69, 72, 76)), (55, (65, 69, 71, 74)), (60, (64, 67, 69, 74)), (55, (65, 69, 71, 76))]
    for i, (r, c) in enumerate(ch):
        nx = ch[(i + 1) % len(ch)][0]
        walk = [r, r + 4 if i % 2 else r + 3 + (i % 3 == 0), r + 7, nx + (1 if nx < r else -1)]
        for k, m in enumerate(walk):
            s.add(bass(m - 24, s.b * .95), i * 4 + k, 0, 0.62, 0.08)
            s.add(brush(1.0 if k % 2 else .6), i * 4 + k, .3, .5, .2); s.add(brush(.45), i * 4 + k + .66, .35, .5, .2)
            if k % 2: s.add(hat(.8), i * 4 + k, .4, .4, .1)
        for b in ((0, 1.66) if i % 2 == 0 else (1, 2.66)):
            for m in c: s.add(piano(m, .5, .5), i * 4 + b, -.35, .2, .25)
    for off in (0, 32, 64):
        for b, m, d in MOTIF:
            sw = .16 if b % 1 else 0
            s.add(clar(m - (0 if off != 32 else 0), d * s.b * .92, .8), off + b + sw, .1, .27, .35)
        for b, m, d in ((16, 76, .66), (16.66, 74, .34), (17, 72, 1), (18.66, 69, 1), (20, 70, .66), (20.66, 73, .34), (21, 76, 2), (24, 77, .66), (24.66, 76, .34), (25, 74, .66), (25.66, 72, 1), (28, 71, 1), (29, 74, .66), (29.66, 77, 1.6)):
            if off < 64: s.add(clar(m, d * s.b * .9, .7), off + b, .1, .24, .35)
    s.done("music_era1", 1.5, 3000, .5)


def era2():
    """1975: 전기 피아노와 느긋한 박자"""
    s = Song(92, 20)
    ch = [(53, (57, 60, 64, 67)), (52, (55, 59, 62, 67)), (50, (53, 57, 60, 64)), (55, (59, 62, 65, 69)), (48, (55, 59, 62, 64))] * 4
    for i, (r, c) in enumerate(ch):
        for b in (0, 1.5, 2.75):
            for m in c: s.add(epiano(m, 1.3 * s.b, .75 if b == 0 else .5), i * 4 + b, -.3, .19, .35)
        for b, m, d in ((0, r, 1), (1.5, r, .4), (2, r + 7, .5), (2.75, r + 12, .3), (3.5, r + 10, .4)): s.add(bass(m - 12, d * s.b + .05), i * 4 + b, 0, .62, .05)
        for b in (0, 1.75, 2.5): s.add(kick(.8), i * 4 + b, 0, .55, .05)
        for b in (1, 3): s.add(snare(.6), i * 4 + b, .05, .42, .25)
        for k in range(16): s.add(shaker(.9 if k % 4 == 2 else .5), i * 4 + k * .25, .45, .42, .1)
        for m in c[1:]: s.add(pad(m + 12, 4 * s.b, .3, 900), i * 4, .4, .16, .6)
    for off in (20, 60):
        for b, m, d in MOTIF: s.add(pluck(m - 12, d * s.b + .6, .9, .7), off + b, .3, .42, .45)
    for off in (40,):
        for b, m, d in MOTIF: s.add(epiano(m + 12, d * s.b + .5, .8), off + b, .25, .3, .5)
    s.done("music_era2", 1.9, 4200, .55)


def era3():
    """2000: 맑은 신시사이저와 빠른 아르페지오"""
    s = Song(116, 28)
    ch = [(57, (64, 67, 72, 76)), (53, (64, 69, 72, 76)), (48, (64, 67, 71, 74)), (55, (62, 67, 71, 74))] * 7
    for i, (r, c) in enumerate(ch):
        full = 4 <= i < 26
        for k in range(16):
            m = c[(k * 3) % 4] + (12 if k % 8 > 4 else 0)
            s.add(bell(m, .7, .5), i * 4 + k * .25, .6 * np.sin(k), .13, .5)
        for m in c: s.add(pad(m, 4.1 * s.b, .5, 1700), i * 4, rng.uniform(-.5, .5), .22, .5)
        for k in range(8): s.add(bass(r - 12 + (12 if k % 4 == 3 else 0), .4 * s.b), i * 4 + k * .5, 0, .5 if full else .3, .05)
        if full:
            for k in range(4): s.add(kick(.8), i * 4 + k, 0, .5, .03); s.add(hat(.9, 45), i * 4 + k + .5, .3, .42, .1)
            for k in (1, 3): s.add(snare(.45), i * 4 + k, 0, .38, .35)
    for off in (32, 64, 80):
        for b, m, d in MOTIF: s.add(epiano(m + (12 if off > 60 else 0), d * s.b + .5, .8), off + b, .1, .32, .55)
    s.done("music_era3", 2.2, 5200, .6)


def era4():
    """2020: 가야금처럼 뜯는 현과 넓은 화음"""
    s = Song(88, 20)
    ch = [(50, (57, 62, 66, 69)), (47, (54, 59, 62, 66)), (43, (55, 59, 62, 66)), (45, (57, 61, 64, 69))] * 5
    for i, (r, c) in enumerate(ch):
        for m in c: s.add(pad(m, 4.4 * s.b, .5, 1300), i * 4, rng.uniform(-.7, .7), .26, .7)
        for k, b in enumerate((0, .5, .75, 1.5, 2, 2.5, 2.75, 3.5)): s.add(pluck(c[(k + i) % 4] + 12 * ((k + i) % 3 == 0), 1.4, .8, .55), i * 4 + b, -.5 + .14 * k, .34, .5)
        s.add(bass(r - 12, 2.4 * s.b), i * 4, 0, .55, .1); s.add(bass(r - 5, 1.2 * s.b), i * 4 + 2.5, 0, .42, .1)
        if i >= 4:
            s.add(kick(.7), i * 4, 0, .5, .05); s.add(kick(.5), i * 4 + 2.5, 0, .45, .05)
            for k in range(8): s.add(shaker(.8 if k % 2 else .45), i * 4 + k * .5, .4, .4, .2)
            s.add(snare(.35), i * 4 + 2, 0, .35, .6)
    for off, f in ((16, 0), (48, 12)):
        for b, m, d in MOTIF: s.add(piano(m + 2 + f, d * s.b + .8, .8), off + b, .1, .42, .6)
    s.done("music_era4", 3.0, 4600, .7)


def space():
    """우주: 느린 화음과 먼 종소리"""
    s = Song(60, 20, 4, 5.0)
    ch = [(38, (57, 62, 64, 69)), (34, (57, 62, 65, 70)), (41, (60, 64, 67, 72)), (36, (59, 62, 67, 71)), (33, (57, 60, 64, 71))] * 4
    for i, (r, c) in enumerate(ch):
        for m in c: s.add(pad(m, 5.6, .6, 700 + 60 * (i % 7)), i * 4, rng.uniform(-.9, .9), .34, .9); s.add(pad(m + 12, 5.6, .3, 1600), i * 4 + .5, rng.uniform(-.9, .9), .12, 1)
        s.add(bass(r, 4), i * 4, 0, .5, .2)
        for k in range(3): s.add(bell(c[rng.integers(4)] + 12, 3, .5), i * 4 + rng.choice([0, .5, 1, 1.5, 2, 2.5, 3]), rng.uniform(-.8, .8), .15, .95)
    for off in (16, 48):
        for b, m, d in MOTIF: s.add(bell(m + 5, d + 2.5, .8), off + b * 1.0, .1, .24, .9)
    s.done("music_space", 4.5, 3000, .95)


# ===== 주변 소리 =====
def wobble(sec, f, lo, hi):
    n = int(sec * SR); k = max(4, int(sec * f)); p = rng.uniform(lo, hi, k + 1); p[-1] = p[0]
    return np.interp(np.linspace(0, k, n), np.arange(k + 1), p)


def chirps(sec, count, f0, f1):
    x = np.zeros((2, int(sec * SR)))
    for _ in range(count):
        at = rng.uniform(0, sec - 1.2); pan = rng.uniform(-1, 1); vol = rng.uniform(.15, 1)
        base = rng.uniform(f0, f1); reps = rng.integers(2, 7); gap = rng.uniform(.07, .16); up = rng.uniform(-900, 1300)
        for k in range(reps):
            t = t_of(rng.uniform(.04, .09)); f = base + up * t / t[-1] + 260 * np.sin(2 * np.pi * 30 * t)
            c = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / t[-1]) ** 2 * vol
            i = int((at + k * gap) * SR); x[0, i:i + len(c)] += c * (1 - pan) / 2; x[1, i:i + len(c)] += c * (1 + pan) / 2
    return x


def ambience():
    sec = 32
    n = int(sec * SR)
    wind = np.stack([filt(noise(n), "low", 420) * wobble(sec, .3, .3, 1) for _ in range(2)])
    leaves = np.stack([filt(noise(n), "band", [1800, 6000]) * wobble(sec, .35, .1, .8) for _ in range(2)])
    b = chirps(sec, 34, 2600, 5200); wetb = np.stack([reverb(b[0], 1.2, .35)[0], reverb(b[1], 1.2, .35)[1]])
    save("amb_nature", loop(wind * .5 + leaves * .10 + wetb * .16), .5, 3)
    cr = np.zeros((2, n)); t = t_of(sec)
    for f, r, p in ((4300, 17, .2), (4720, 14.3, .8), (3900, 19.5, .5)):
        c = np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * r * t), 0, 1) ** 2 * (np.sin(2 * np.pi * t * .31 * p + p * 9) > -.3)
        c = filt(c, "low", 7000); cr[0] += c * (1 - p); cr[1] += c * p
    save("amb_night", loop(wind * .35 + cr * .035), .4, 3)
    hum = np.stack([filt(noise(n), "band", [60, 420]) * wobble(sec, .4, .5, 1) for _ in range(2)])
    cars = np.zeros((2, n))
    for _ in range(16):
        d = rng.uniform(2.5, 5); tt = t_of(d); e = np.sin(np.pi * tt / d) ** 3; c = filt(noise(len(tt)), "band", [140, rng.uniform(900, 1900)]) * e
        i = int(rng.uniform(0, sec - d) * SR); pan = np.linspace(0, 1, len(tt)); pan = pan if rng.random() < .5 else 1 - pan
        cars[0, i:i + len(c)] += c * (1 - pan); cars[1, i:i + len(c)] += c * pan
    talk = np.stack([filt(noise(n), "band", [300, 1500]) * wobble(sec, 5, .1, 1) * wobble(sec, .5, .3, 1) for _ in range(2)])
    honk = np.zeros((2, n))
    for _ in range(4):
        tt = t_of(rng.uniform(.18, .4)); f = rng.uniform(330, 460); c = (np.sign(np.sin(2 * np.pi * f * tt)) + np.sign(np.sin(2 * np.pi * f * 1.26 * tt))) * env(len(tt), .01, .05); c = filt(c, "low", 1500)
        i = int(rng.uniform(1, sec - 2) * SR); honk[:, i:i + len(c)] += c * rng.uniform(.1, .3)
    honk = np.stack([reverb(honk[0], 1.6, .7, 1500)[k] for k in range(2)])
    save("amb_city", loop(hum * .5 + cars * .45 + talk * .10 + honk * .10), .5, 3)
    waves = np.zeros((2, n))
    for k in range(9):
        d = 6.5; tt = t_of(d); e = np.interp(tt, [0, 1.6, 2.6, 6.5], [0, 1, .7, 0]) ** 1.5; c = filt(noise(len(tt)), "band", [180, 3800]) * e
        i = int(((k * 3.5 + rng.uniform(-.5, .5)) % (sec - d)) * SR); p = rng.uniform(.2, .8); waves[0, i:i + len(c)] += c * p; waves[1, i:i + len(c)] += c * (1 - p)
    gull = chirps(sec, 5, 1300, 1900)
    save("amb_sea", loop(waves * .5 + wind * .4 + gull * .05), .5, 3)
    rain = np.stack([filt(noise(n), "high", 900) * wobble(sec, .6, .8, 1) + filt(noise(n) * (rng.random(n) < .002) * 14, "band", [900, 5000]) for _ in range(2)])
    save("amb_rain", loop(rain), .45, 3)
    tt = t_of(sec); sp = sum(np.sin(2 * np.pi * f * tt + a) * wobble(sec, .2, .2, 1) for f, a in ((55, 0), (82.5, 1), (110.3, 2), (164.6, 3)))
    save("amb_space", loop(np.stack([sp * .3 + wind[0] * .12, np.roll(sp, SR // 3) * .3 + wind[1] * .12])), .4, 3)
    fac = np.zeros(n)
    for k in range(int(sec / .8)):
        c = filt(noise(int(.25 * SR)), "band", [200, 1800]) * np.exp(-t_of(.25) * 18); i = int(k * .8 * SR); fac[i:i + len(c)] += c * (1 if k % 4 else 1.8)
    save("amb_factory", loop(np.stack([hum[0] * .6 + fac * .5 + np.sin(2 * np.pi * 60 * tt) * .06, hum[1] * .6 + fac * .42 + np.sin(2 * np.pi * 60 * tt) * .06])), .5, 3)


# ===== 차량 소리(제자리에서 되풀이, 게임이 속도에 맞춰 높낮이를 바꾼다) =====
def vehicles():
    sec = 4.0; n = int(sec * SR); t = t_of(sec)
    # 증기: 한 바퀴에 네 번 내뿜는 소리
    x = np.zeros(n)
    for k in range(16):
        c = t_of(.24); puff = filt(noise(len(c)), "band", [160, 2300]) * np.minimum(1, c * 90) * np.exp(-c * (15 + 3 * (k % 4 == 0))); puff += filt(noise(len(c)), "low", 170) * np.exp(-c * 20) * 1.4
        i = int(k * .25 * SR); m = min(len(puff), n - i); x[i:i + m] += puff[:m] * (1.25 if k % 4 == 0 else .85 + .1 * (k % 2))
    save("veh_steam", x + filt(noise(n), "high", 3500) * .03, .8, 4)
    eng = lambda f, k: sum(np.sin(2 * np.pi * f * h * t + h * h) / h ** .8 for h in range(1, k))
    # 정수 번 반복되는 주파수만 써서 이음매가 없다
    save("veh_diesel", np.tanh(eng(27.5, 22) * .5) * (1 + .22 * np.sin(2 * np.pi * 13.75 * t)) + filt(noise(n), "band", [300, 1600]) * .12, .8, 4)
    save("veh_truck", np.tanh(eng(36.0, 18) * .5) * (1 + .3 * np.sin(2 * np.pi * 18 * t)) + filt(noise(n), "band", [500, 2600]) * .10, .7, 4)
    save("veh_electric", eng(120, 4) * .2 + np.sin(2 * np.pi * 730 * t) * .10 + np.sin(2 * np.pi * 1095 * t) * .05 + filt(noise(n), "band", [250, 1200]) * .25, .6, 4)
    save("veh_ship", np.tanh(eng(14.0, 16) * .5) * .8 + filt(noise(n), "band", [120, 900]) * .35 * (1 + .3 * np.sin(2 * np.pi * 1.75 * t)), .7, 4)
    save("veh_prop", np.tanh(eng(62.5, 16) * .6) * (1 + .3 * np.sin(2 * np.pi * 2.5 * t)), .7, 4)
    save("veh_jet", filt(noise(n), "band", [200, 4200]) * .8 + np.sin(2 * np.pi * 1850 * t) * .06, .7, 4)
    # 레일 이음매: 두 축씩 딸깍딸깍
    y = filt(noise(n), "band", [90, 700]) * .10
    for k in range(4):
        for d in (0, .085, .36, .445):
            c = t_of(.12); h = (np.sin(2 * np.pi * 210 * c) * .5 + filt(noise(len(c)), "band", [500, 3200])) * np.exp(-c * 55); i = int((k + d) * SR); y[i:i + len(h)] += h * (.9 if d in (0, .36) else .7)
    save("veh_rail", y, .7, 4)


def effects():
    def chord(ms, sec, inst, gap=0.0):
        x = np.zeros(int((sec + gap * len(ms) + .8) * SR))
        for k, m in enumerate(ms): c = inst(m, sec); i = int(k * gap * SR); x[i:i + len(c)] += c
        return x
    save("sfx_click", filt(noise(int(.03 * SR)), "band", [1500, 5000]) * np.exp(-t_of(.03) * 160) + np.sin(2 * np.pi * 880 * t_of(.03)) * np.exp(-t_of(.03) * 110) * .6, .5)
    save("sfx_cash", reverb(chord([88, 93], .5, bell, .07), .8, .2), .6)
    save("sfx_station", reverb(chord([72, 76, 79, 84], .9, bell, .16), 1.6, .3), .6)
    save("sfx_goal", reverb(chord([67, 72, 74, 76, 79], 1.6, bell, .11) + chord([55, 60, 64, 67, 72], 2.0, piano, .0)[: len(chord([67, 72, 74, 76, 79], 1.6, bell, .11))] if False else chord([67, 72, 74, 76, 79, 84], 1.8, bell, .11), 2.0, .35), .7)
    save("sfx_error", chord([50, 46], .22, epiano, .12), .5)
    x = np.zeros(int(1.0 * SR))
    for k in range(4):
        c = t_of(.2); h = (np.sin(2 * np.pi * 640 * c) * .5 + np.sin(2 * np.pi * 1730 * c) * .3 + filt(noise(len(c)), "band", [400, 3000]) * .5) * np.exp(-c * 30); i = int(k * .19 * SR); x[i:i + len(h)] += h * (1 - .12 * k)
    save("sfx_build", reverb(x, .7, .2), .7)
    d = t_of(1.1); r = filt(noise(len(d)), "low", 700) * np.exp(-d * 4) + filt(noise(len(d)) * (rng.random(len(d)) < .01) * 8, "band", [300, 2500]) * np.exp(-d * 3)
    save("sfx_bulldoze", r, .7)
    # 기적: 증기(세 음 휘슬), 디젤 경적, 전기 경적, 뱃고동
    def horn(fs, sec, breath, bend=0.0, hard=1.0):
        q = t_of(sec); e = np.interp(q, [0, .09, sec - .35, sec], [0, 1, .9, 0]); x = 0
        for f in fs:
            ph = 2 * np.pi * np.cumsum(f * (1 + bend * np.exp(-q * 9) * -1)) / SR; x = x + sum(np.sin(ph * h) * hard ** h / h for h in range(1, 7))
        return reverb((x / len(fs) + filt(noise(len(q)), "band", [900, 5200]) * breath) * e, 2.6, .35, 3000)
    save("horn_steam", horn((392, 466, 587, 698), 1.9, .35, .05, .45), .75)
    save("horn_diesel", horn((311, 370, 415, 494), 1.5, .05, .02, .95), .75)
    save("horn_electric", horn((370, 660), 1.1, .03, .01, .8), .7)
    save("horn_ship", horn((87, 110), 2.8, .06, .02, .95), .8)
    save("horn_truck", horn((262, 330), .8, .03, .01, .95), .7)
    d = t_of(4.0); th = filt(noise(len(d)), "low", 180) * np.interp(d, [0, .05, .4, 4], [0, 1, .6, 0]) * wobble(4, 6, .3, 1) + filt(noise(len(d)), "band", [200, 1800]) * np.exp(-d * 6) * .4
    save("sfx_thunder", reverb(th, 2.5, .3, 900), .8)
    save("sfx_brake", filt(noise(int(1.4 * SR)), "band", [2400, 5200]) * env(int(1.4 * SR), .3, .6) * .5 + np.sin(2 * np.pi * 3100 * t_of(1.4)) * env(int(1.4 * SR), .4, .5) * .1, .35)


ALL = [title, era1, era2, era3, era4, space, ambience, vehicles, effects]
if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want:
            rng = np.random.default_rng(7)
            f()
