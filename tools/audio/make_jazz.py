#!/usr/bin/env python3
"""재즈 곡 만들기. 악기 소리는 CC0 녹음(VCSL, VSCO 2 CE: github.com/sgossner), 곡과 연주는 이 파일이 짓는다.
사용: python3 tools/audio/make_jazz.py <샘플 폴더> <나갈 폴더> [곡 이름...]
샘플 폴더에는 VCSL 과 VSCO-2-CE 가 들어 있어야 한다.
"""
import glob, os, re, subprocess, sys
import numpy as np

SR = 44100
NAMES = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
FLAT = {'Db': 'C#', 'Eb': 'D#', 'Gb': 'F#', 'Ab': 'G#', 'Bb': 'A#', 'Cb': 'B'}


def read(path, mono=False):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-ac', '1' if mono else '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.float32).reshape(-1, 1 if mono else 2).astype(np.float32)
    env = np.abs(a).max(1)
    on = np.argmax(env > env.max() * 0.03)
    a = a[max(0, on - 60):].copy()
    a[:60] *= np.linspace(0, 1, 60)[:, None]
    return a


def pitch(a, guess):
    """이름의 옥타브 표기가 묶음마다 달라, 녹음에서 재서 옥타브를 정한다"""
    m = a[2000:2000 + 32768].mean(1)
    if len(m) < 8192:
        m = np.pad(a.mean(1), (0, 32768))[:32768]
    s = np.abs(np.fft.rfft(m * np.hanning(len(m)), 131072))
    f = np.fft.rfftfreq(131072, 1 / SR)
    best = (0, guess)
    for o in (-24, -12, 0, 12, 24):
        f0 = 440 * 2 ** ((guess + o - 69) / 12)
        if f0 < 28 or f0 > 4300:
            continue
        score = 0.0
        for h in range(1, 9):
            i = int(f0 * h / f[1])
            w = max(2, int(i * 0.02))
            if i + w < len(s):
                score += s[i - w:i + w].max() / h ** 0.3
            j = int(f0 * (h - 0.5) / f[1])
            if j + w < len(s):
                score -= 0.9 * s[max(0, j - w):j + w].max() / h ** 0.3
        best = max(best, (score, guess + o))
    return best[1]


class Inst:
    def __init__(self, pattern, vel='', offset=None):
        self.map = {}
        got = []
        for p in sorted(glob.glob(pattern), key=lambda p: (0 if not vel or vel in p else 1, p)):
            m = re.search(r'_([A-G]#?)(-?\d)_', os.path.basename(p))
            if m:
                got.append((NAMES[m[1]] + 12 * (int(m[2]) + 1), p))
        if offset is None:
            # 묶음마다 옥타브 표기가 다르다. 여러 음을 재어 가장 많이 나온 차이를 쓴다
            votes = [pitch(read(p), g) - g for g, p in got[:24]]
            offset = max(set(votes), key=votes.count)
        self.offset = offset
        for g, p in got:
            if g + offset in self.map:
                continue
            a = read(p)
            self.map[g + offset] = a / (np.sqrt((a[:SR // 2] ** 2).mean()) + 1e-6) * 0.1
        assert self.map, pattern
        self.keys = sorted(self.map)

    def note(self, midi, dur, vel=0.8, attack=0.004, release=0.12, bend=0.0, bright=1.0):
        k = min(self.keys, key=lambda x: abs(x - midi))
        a = self.map[k]
        rate = 2 ** ((midi - k) / 12)
        n = int((dur + release) * SR)
        pos = np.arange(n) * rate
        if bend:
            # 아래에서 밀어 올리는 소리내기
            t = np.arange(n) / SR
            r = rate * 2 ** (-bend * np.exp(-t / 0.045) / 12)
            pos = np.cumsum(r)
        pos = pos[pos < len(a) - 2]
        i = pos.astype(int)
        fr = (pos - i)[:, None].astype(np.float32)
        out = a[i] * (1 - fr) + a[i + 1] * fr
        e = np.ones(len(out), np.float32)
        at = int(attack * SR)
        e[:at] = np.linspace(0, 1, at)[:len(e[:at])]
        rs = int(dur * SR)
        if len(e) > rs:
            e[rs:] *= np.exp(-np.arange(len(e) - rs) / (release * SR * 0.28))
        tail = min(len(e), 400)
        e[-tail:] *= np.linspace(1, 0, tail)
        out = out * e[:, None] * vel
        if vel < 0.62 or bright < 1.0:
            # 여리게 칠수록 어둡다
            c = np.clip(0.25 + vel * 0.75, 0.2, 1.0) * bright
            out = lowpass(out, 900 + 9000 * c)
        return out


def lowpass(x, fc):
    n = len(x)
    if n < 16:
        return x
    m = 1 << int(np.ceil(np.log2(n + 512)))
    f = np.fft.rfftfreq(m, 1 / SR)
    h = 1 / np.sqrt(1 + (f / fc) ** 4)
    return np.fft.irfft(np.fft.rfft(x, m, 0) * h[:, None], m, 0)[:n].astype(np.float32)


def band(x, lo, hi):
    m = 1 << int(np.ceil(np.log2(len(x) + 512)))
    f = np.fft.rfftfreq(m, 1 / SR)
    h = 1 / np.sqrt(1 + (f / hi) ** 4) * (1 - 1 / np.sqrt(1 + (f / lo) ** 4))
    return np.fft.irfft(np.fft.rfft(x, m, 0) * h[:, None], m, 0)[:len(x)].astype(np.float32)


# ---------- 화성 ----------
QUAL = {   # 화음 → [구성음], [음계], [왼손 소리(근음 없이)]
    'maj7': ([0, 4, 7, 11, 14], [0, 2, 4, 6, 7, 9, 11], [4, 7, 11, 14]),
    '6': ([0, 4, 7, 9, 14], [0, 2, 4, 6, 7, 9, 11], [4, 7, 9, 14]),
    'm7': ([0, 3, 7, 10, 14], [0, 2, 3, 5, 7, 9, 10], [3, 7, 10, 14]),
    'm6': ([0, 3, 7, 9, 14], [0, 2, 3, 5, 7, 9, 11], [3, 7, 9, 14]),
    '7': ([0, 4, 7, 10, 14], [0, 2, 4, 5, 7, 9, 10], [4, 9, 10, 14]),
    '7b9': ([0, 4, 7, 10, 13], [0, 1, 3, 4, 6, 8, 10], [4, 8, 10, 13]),
    'm7b5': ([0, 3, 6, 10, 14], [0, 2, 3, 5, 6, 8, 10], [3, 6, 10, 12]),
    'dim': ([0, 3, 6, 9], [0, 2, 3, 5, 6, 8, 9, 11], [3, 6, 9, 12]),
}


def parse(sym):
    m = re.match(r'([A-G][b#]?)(.*)', sym)
    r = FLAT.get(m[1], m[1])
    return NAMES[r], m[2] or '6'


def chart(text):
    """'Fm7 Bb7 | Ebmaj7' → 마디마다 [(시작 박의 비율, 근음, 종류)]"""
    bars = []
    for b in text.split('|'):
        c = b.split()
        if c:
            bars.append([(i / len(c),) + parse(s) for i, s in enumerate(c)])
    return bars


class Band:
    def __init__(self, song, kit, seed):
        self.s = song
        self.k = kit
        self.r = np.random.default_rng(seed)
        self.beat = 60 / song['bpm']
        self.n = song.get('beats', 4)
        self.swing = song.get('swing', 0.64)
        self.bars = song['form']
        self.total = len(self.bars)
        self.buf = {k: np.zeros((int((self.total * self.n * self.beat + 7) * SR), 2), np.float32) for k in ('piano', 'bass', 'lead', 'drum')}
        self.voice = None

    def at(self, bar, b):
        """박을 초로. 엇박은 스윙만큼 늦춘다"""
        w = np.floor(b)
        f = b - w
        f = f / 0.5 * self.swing if f <= 0.5 else self.swing + (f - 0.5) / 0.5 * (1 - self.swing)
        return (bar * self.n + w + f) * self.beat + 0.05

    def put(self, part, t, snd, pan=0.0):
        i = max(0, int(t * SR))
        o = self.buf[part]
        n = min(len(snd), len(o) - i)
        if n > 0:
            g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)], np.float32) * 1.414
            o[i:i + n] += snd[:n] * g

    def chord(self, bar, b):
        c = self.bars[bar % self.total]
        now = c[0]
        for x in c:
            if x[0] * self.n <= b + 1e-6:
                now = x
        return now[1], now[2]

    # ---- 피아노: 앞 화음에서 가장 조금 움직이는 자리로 ----
    def voicing(self, root, q):
        base = [(root + x) % 12 for x in QUAL[q][2]]
        best = None
        for inv in range(len(base)):
            for start in range(50, 63):
                v = []
                p = start
                for x in base[inv:] + base[:inv]:
                    while p % 12 != x:
                        p += 1
                    v.append(p)
                    p += 1
                if v[-1] > 74 or v[0] < 50:
                    continue
                mid = sum(v) / 4
                cost = abs(mid - 61.5) * 0.6 + (sum(abs(a - b) for a, b in zip(v, self.voice)) if self.voice else 0)
                if v[1] - v[0] == 1 and v[0] < 55:
                    cost += 4
                if best is None or cost < best[0]:
                    best = (cost, v)
        self.voice = best[1]
        return best[1]

    def comp(self):
        style = self.s['style']
        inst = self.k[self.s.get('keys', 'piano')]
        pats = {
            'swing': [[(0, .4), (1.5, .4)], [(1.5, .5), (3.5, .6)], [(0, 1.2), (2.5, .4)], [(1, .3), (2.5, .5)], [(0.5, .4), (3, .5)], [(0, 2.6)]],
            'ballad': [[(0, 3.6)], [(0, 1.9), (2, 1.8)], [(0, 1.4), (2.5, 1.3)]],
            'bossa': [[(0, .8), (1.5, .6), (3, .6)], [(0.5, .6), (2, .8), (3.5, .5)], [(0, 1.3), (2.5, 1.0)]],
            'waltz': [[(0, 2.6)], [(1, .6), (2, .6)], [(0, 1.3), (1.5, 1.0)]],
            'lofi': [[(0, 1.4), (2.5, 1.2)], [(0, 2.4), (3, .7)], [(0.5, 1.2), (2, 1.6)]],
        }[style]
        for bar in range(self.total - 1):
            pat = pats[self.r.integers(len(pats))]
            if len(self.bars[bar]) > 1 and style != 'waltz':
                pat = [(0, 1.6), (2, 1.6)] if self.r.random() < 0.6 else [(0, .5), (2, 1.2)]
            for b, d in pat:
                if b >= self.n:
                    continue
                look_bar, look = (bar, b) if b < self.n - 0.6 else (bar + 1, 0)   # 마지막 엇박은 다음 화음을 당겨 친다
                v = self.voicing(*self.chord(min(look_bar, self.total - 1), look))
                vel = (0.42 if b % 1 else 0.36) * self.r.uniform(0.85, 1.12) * self.s.get('comp', 1.0)
                t = self.at(bar, b) + self.r.uniform(-0.006, 0.01)
                roll = 0.012 if style in ('ballad', 'waltz') else 0.003
                for j, m in enumerate(v):
                    self.put('piano', t + j * roll, inst.note(m, d * self.beat, vel * (1.12 if j == 3 else 0.9), release=0.22), -0.25 + 0.1 * j)

    # ---- 베이스 ----
    def walk(self):
        inst = self.k['bass']
        style = self.s['style']
        low, high = 28, 48
        last = 36
        near = lambda pc, to: min((p for p in range(low, high + 1) if p % 12 == pc % 12), key=lambda p: abs(p - to))
        for bar in range(self.total - 1):
            r0, q0 = self.chord(bar, 0)
            nr, _ = self.chord(bar + 1, 0)
            line = []
            if style == 'swing' and self.s.get('feel', 'four') == 'four':
                two = len(self.bars[bar]) > 1
                r1, q1 = self.chord(bar, 2)
                a = near(r0, last)
                target = near(nr, a)
                app = target + self.r.choice([-1, 1, -2, 2], p=[.38, .34, .14, .14])
                if two:
                    c = near(r1, a)
                    line = [(0, a), (1, near(r0 + QUAL[q0][0][self.r.integers(1, 3)], a)), (2, c), (3, app)]
                else:
                    up = target >= a
                    sc = [p for p in range(low, high + 1) if (p - r0) % 12 in QUAL[q0][1]]
                    ct = [p for p in range(low, high + 1) if (p - r0) % 12 in [x % 12 for x in QUAL[q0][0][:4]]]
                    b2 = min(sc if self.r.random() < .5 else ct, key=lambda p: abs(p - (a + (3 if up else -3))) + (9 if p == a else 0))
                    b3 = min(ct, key=lambda p: abs(p - (a + (6 if up else -5))) + (9 if p == b2 else 0))
                    line = [(0, a), (1, b2), (2, b3), (3, int(np.clip(app, low, high)))]
                line = [(b, m, 0.93) for b, m in line]
                if self.r.random() < 0.12:
                    line.append((3.5, line[-1][1], 0.3))
            elif style in ('bossa', 'lofi'):
                a = near(r0, 36)
                f = near(r0 + (6 if q0 == 'm7b5' else 7), a)
                r1, _ = self.chord(bar, 2)
                line = [(0, a, 1.3), (1.5, a if style == 'lofi' else f, .45), (2, near(r1, a) if len(self.bars[bar]) > 1 else f, 1.3), (3.5, near(nr, a), .45)]
            elif style == 'waltz':
                a = near(r0, last)
                line = [(0, a, 1.8), (2, near(nr, a) + self.r.choice([-1, 1]), .9)] if self.r.random() < .6 else [(0, a, .95), (1, near(r0 + QUAL[q0][0][1], a), .95), (2, near(r0 + 7, a), .95)]
            else:
                r1, _ = self.chord(bar, self.n / 2)
                a = near(r0, 36)
                line = [(0, a, 1.8), (2, near(r1 if len(self.bars[bar]) > 1 else r0 + 7, a), 1.6)]
                if self.r.random() < .4:
                    line.append((3.5, near(nr, a) + self.r.choice([-1, 1]), .45))
            for b, m, d in line:
                last = m
                self.put('bass', self.at(bar, b) + self.r.uniform(-0.004, 0.006), inst.note(int(m), d * self.beat, self.r.uniform(0.82, 0.98), release=0.09), 0.05)

    # ---- 북: 심벌, 발 하이햇, 빗자루 ----
    def drums(self):
        d = self.k['drum']
        style = self.s['style']
        r = self.r
        hit = lambda t, name, v, pan: self.put('drum', t + r.uniform(-0.004, 0.005), d[name][r.integers(len(d[name]))] * v, pan)

        def brush(t, dur, v):
            n = int(dur * SR)
            x = np.repeat(r.standard_normal((n, 1)).astype(np.float32), 2, 1)
            e = np.sin(np.linspace(0, np.pi, n)) ** 1.5
            self.put('drum', t, band(x, 1600, 6500) * e[:, None] * v, -0.1)

        for bar in range(self.total - 1):
            fill = bar % 8 == 7
            for b in range(self.n):
                t = self.at(bar, b)
                if style == 'swing':
                    hit(t, 'ride', 0.50 if b % 2 else 0.40, 0.35)
                    if b % 2:
                        hit(self.at(bar, b + .5), 'ride', 0.24, 0.35)
                        hit(t, 'foot', 0.42, -0.3)
                    hit(t, 'kick', 0.10, 0)
                    if r.random() < (0.45 if fill else 0.14):
                        hit(self.at(bar, b + .5), 'ghost', r.uniform(0.12, 0.34), -0.1)
                elif style in ('ballad', 'waltz'):
                    brush(t - 0.02, self.beat * 0.95, 0.030 if b % 2 else 0.022)
                    if (b % 2 and style == 'ballad') or (style == 'waltz' and b in (1, 2)):
                        hit(t, 'foot', 0.22, -0.3)
                    if style == 'waltz':
                        hit(t, 'ride', 0.34 if b == 0 else 0.22, 0.35)
                        if b == 1:
                            hit(self.at(bar, 1.5), 'ride', 0.16, 0.35)
                elif style == 'bossa':
                    for h in (0, .5):
                        hit(self.at(bar, b + h), 'hat', 0.22 if h == 0 else 0.15, 0.3)
                    if b in (0, 2):
                        hit(t, 'kick', 0.34, 0)
                        hit(self.at(bar, (b - .5) % 4) if b else self.at(bar, 3.5), 'kick', 0.2, 0)
                elif style == 'lofi':
                    for h in (0, .5):
                        hit(self.at(bar, b + h), 'hat', 0.24 if h == 0 else 0.14, 0.3)
                    if b in (1, 3):
                        hit(t + 0.012, 'snare', 0.30, 0)
                    if b == 0 or (b == 2 and bar % 2):
                        hit(t, 'kick', 0.50, 0)
                    if b == 2:
                        hit(self.at(bar, 2.5), 'kick', 0.36, 0)
            if style == 'bossa':
                # 림 클릭: 두 마디 클라베
                for b in ([0, 1.5, 3] if bar % 2 == 0 else [1, 2.5]):
                    hit(self.at(bar, b), 'rim', 0.30, -0.25)
        if style != 'lofi':
            hit(self.at(self.total - 1, 0), 'ride', 0.55, 0.3)

    # ---- 가락 ----
    CELLS = {
        4: [[(0, 1.5), (1.5, .5), (2, 2)], [(.5, .5), (1, 1), (2, .5), (2.5, 1.5)], [(0, 1), (1, .5), (1.5, 1), (2.5, 1.5)], [(1, .5), (1.5, .5), (2, 1), (3, 1)], [(0, 2), (2, 1), (3, .5), (3.5, .5)], [(0, 3)], [(.5, 1), (1.5, 2)], [(0, .5), (.5, .5), (1, 1.5), (2.5, 1.2)]],
        3: [[(0, 2), (2, 1)], [(0, 1), (1, 1), (2, 1)], [(0, 1.5), (1.5, .5), (2, 1)], [(0, 2.8)], [(.5, .5), (1, 2)]],
    }

    def tones(self, bar, b, lo, hi, strong):
        r, q = self.chord(bar, b)
        pcs = [x % 12 for x in (QUAL[q][0][1:] if strong else QUAL[q][1])]
        return [p for p in range(lo, hi + 1) if (p - r) % 12 in pcs]

    def head(self, first, bars, motif, lead, vel=0.78):
        """주제: 두 마디 말을 하고 두 마디로 답한다. 같은 갈래는 같은 가락꼴을 다시 쓴다"""
        lo, hi = lead['range']
        cells, moves, start = motif
        p = start
        i = 0
        notes = []
        for k in range(bars):
            cell = cells[k % 4]
            for b, d in cell:
                want = p + moves[i % len(moves)]
                i += 1
                strong = d >= 1 or b % 1 == 0
                ts = self.tones(first + k, b, lo, hi, strong)
                want = np.clip(want, lo + 2, hi - 2)
                q = min(ts, key=lambda x: abs(x - want) + (0.6 if x == p and d < 2 else 0))
                notes.append([first + k, b, d, q])
                p = q
            if k % 8 == 7:
                p = start
        self.sing(notes, lead, vel)

    def solo(self, first, bars, lead, dense=0.75, vel=0.74):
        """즉흥: 여덟 분음표 줄. 마디 끝에서 반음으로 다음 화음 소리에 닿는다"""
        lo, hi = lead['range']
        p = (lo + hi) // 2
        way = 1
        notes = []
        k = 0
        while k < bars:
            span = int(self.r.choice([1, 2, 2, 3]))
            t0 = self.r.choice([0, .5, 1, 1.5])
            for j in range(span):
                if k + j >= bars:
                    break
                bar = first + k + j
                b = t0 if j == 0 else 0
                end = self.n - (self.r.choice([.5, 1, 1.5]) if j == span - 1 else 0)
                while b < end - 0.01:
                    long = self.r.random() > dense
                    d = 1.0 if long and b % 1 == 0 else 0.5
                    if self.r.random() < 0.10 and b % 1 == 0 and self.s['bpm'] < 150:
                        d = 1.5
                    if p > hi - 4: way = -1
                    if p < lo + 4: way = 1
                    if self.r.random() < 0.22: way = -way
                    strong = b % 1 == 0
                    ts = self.tones(bar, b, lo, hi, strong)
                    step = self.r.choice([2, 2, 3, 4]) * way
                    q = min(ts, key=lambda x: abs(x - (p + step)) + (3 if x == p else 0))
                    if b >= self.n - 0.5 and j < span - 1:
                        nt = self.tones(bar + 1, 0, lo, hi, True)
                        q = min(nt, key=lambda x: abs(x - p)) + (1 if way < 0 else -1)
                    notes.append([bar, b, min(d, end - b), q])
                    p = q
                    b += d
            k += span
            if self.r.random() < 0.45:
                k += 1
        self.sing(notes, lead, vel)

    def sing(self, notes, lead, vel):
        inst = self.k[lead['inst']]
        wind = lead['inst'] in ('sax', 'trumpet')
        for i, (bar, b, d, m) in enumerate(notes):
            t = self.at(bar, b) + (0.018 if wind else 0.0) + self.r.uniform(-0.006, 0.012)
            t1 = self.at(bar, b + d) if b + d <= self.n else self.at(bar, b) + d * self.beat
            dur = max(0.08, (t1 - t) * (0.95 if d >= 1 else 0.88))
            if inst is self.k.get('vibes'):
                dur += 0.5
            v = vel * self.r.uniform(0.86, 1.06) * (1.06 if b % 1 else 0.98) * lead.get('gain', 1.0)
            bend = 0.9 if wind and d >= 1.5 and self.r.random() < .5 else 0.0
            self.put('lead', t, inst.note(int(m), dur, v, attack=0.018 if wind else 0.003, release=0.10 if wind else 0.28, bend=bend, bright=lead.get('bright', 1.0)), lead.get('pan', 0.1))

    def ending(self):
        bar = self.total - 1
        root, q = self.chord(bar, 0)
        keys = self.k[self.s.get('keys', 'piano')]
        t = self.at(bar, 0)
        for j, m in enumerate(self.voicing(root, q)):
            self.put('piano', t + 0.05 * j, keys.note(m, 3.6, 0.42, release=1.2), -0.2 + .1 * j)
        low = [p for p in range(28, 41) if p % 12 == root][0]
        self.put('bass', t, self.k['bass'].note(low, 3.0, 0.9, release=0.6))
        lead = self.s['leads'][0]
        lo, hi = lead['range']
        top = min(self.tones(bar, 0, lo, hi, True), key=lambda p: abs(p - (lo + hi) / 2 - 2))
        self.sing([[bar, 0, min(self.n, 3), top]], lead, 0.6)

    def mix(self):
        s = self.s
        wet = sum(self.buf[k] * v for k, v in (('piano', .22), ('lead', .34), ('drum', .12), ('bass', .03)))
        n = int(2.0 * SR)
        rng = np.random.default_rng(1)
        ir = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / SR * 3.6)[:, None]
        ir = lowpass(ir.astype(np.float32), 4200)
        ir[:int(.012 * SR)] = 0
        ir /= np.sqrt((ir ** 2).sum(0))
        m = 1 << int(np.ceil(np.log2(len(wet) + n)))
        rev = np.fft.irfft(np.fft.rfft(wet, m, 0) * np.fft.rfft(ir, m, 0), m, 0)[:len(wet)]
        g = s.get('mix', {})
        out = self.buf['piano'] * g.get('piano', 1.0) + self.buf['bass'] * g.get('bass', 1.0) + self.buf['lead'] * g.get('lead', 1.15) + self.buf['drum'] * 1.7 * g.get('drum', 1.0) + rev
        out = out / np.sqrt((out[SR:-6 * SR] ** 2).mean()) * 0.125
        out = np.tanh(out * 1.05) / 1.05
        end = int((self.at(self.total - 1, 0) + 5.0) * SR)
        out = out[:end]
        f = int(2.2 * SR)
        out[-f:] *= np.linspace(1, 0, f)[:, None] ** 1.6
        return out


def kit(root):
    v, w = root + '/VCSL', root + '/VSCO-2-CE'
    one = lambda pat, n=9: [x for x in (read(p) for p in sorted(glob.glob(pat))[:n])]
    norm = lambda xs, cut=None: [(x[:cut] if cut else x) / (np.abs(x).max() + 1e-6) * 0.5 for x in xs]

    def fade(xs, sec):
        out = []
        for x in xs:
            n = min(len(x), int(sec * SR))
            y = x[:n].copy()
            y *= np.exp(-np.arange(n) / (sec * SR) * 4.5)[:, None]
            out.append(y)
        return out
    cym = one(v + '/Idiophones/Struck Idiophones/Suspended Cymbal 1/susCymb1_hit_stick_[mp]*.wav')
    hh = v + '/Idiophones/Struck Idiophones/Hi-Hat Cymbal/'
    sn = v + '/Membranophones/Struck Membranophones/Snare Drum, Modern 1/'
    ride = [band(x, 2600, 13000) for x in fade(cym, 0.75)]
    return {
        'sax': Inst(v + '/Aerophones/Reed Aerophones/Tenor Saxophone/Vibrato/*.wav'),
        'piano': Inst(v + '/Chordophones/Zithers/Grand Piano, Steinway B/Sus/*Close*.wav', '_vl2_'),
        'fm': Inst(v + '/Electrophones/TX81Z/FM Piano/*.wav', '_vl1'),
        'vibes': Inst(v + '/Idiophones/Struck Idiophones/Vibraphone/Soft Mallets/*.wav', '_v2_'),
        'trumpet': Inst(w + '/Brass/Trumpet/harmonM-sus/*.wav', '_v1_'),
        'bass': Inst(w + '/Strings/Solo Contrabass/Pizz/*.wav', '_v3_'),
        'drum': {
            'ride': norm(ride), 'foot': norm(fade(one(hh + 'HiHat_Close*'), .25)), 'hat': norm(fade(one(hh + 'HiHat_HitC_v2*'), .16)),
            'snare': norm(fade(one(sn + 'Snare2_HitSN_v5*'), .3)), 'ghost': norm(fade(one(sn + 'Snare2_HitSN_v3*'), .22)),
            'rim': norm(fade(one(sn + 'Snare2_stick*'), .14)),
            'kick': norm([lowpass(x, 900) for x in fade(one(w + '/VSCO 1 Percussion/drums/bass/bdrum_muted_mf*'), .4)]),
        },
    }


SAX = {'inst': 'sax', 'range': [50, 72], 'pan': 0.12}
TPT = {'inst': 'trumpet', 'range': [58, 76], 'pan': -0.12, 'gain': 0.85}
VIB = {'inst': 'vibes', 'range': [57, 81], 'pan': 0.2, 'gain': 0.95}
PNO = {'inst': 'piano', 'range': [64, 88], 'pan': 0.05, 'gain': 0.8}
FMP = {'inst': 'fm', 'range': [62, 84], 'pan': 0.1, 'gain': 0.8}

# 화성 진행은 재즈에서 널리 쓰는 흐름(투-파이브, 블루스, 순환)으로 새로 짰다. 가락은 씨앗으로 짓는다
SONGS = {
    'jazz_dawn_platform': dict(ko='새벽 승강장', bpm=68, style='ballad', leads=[SAX], seed=11, mix={'drum': 1.1},
        A='Ebmaj7 | Cm7 | Fm7 | Bb7 | Gm7 C7b9 | Fm7 Bb7 | Ebmaj7 Abmaj7 | Fm7 Bb7', B='Abmaj7 | Am7b5 D7b9 | Gm7 | C7b9 | Fm7 | Abm6 | Gm7 C7b9 | Fm7 Bb7', plan='AAB', end='Ebmaj7'),
    'jazz_last_express': dict(ko='마지막 급행', bpm=176, style='swing', swing=.61, leads=[SAX, PNO], seed=23,
        A='F6 Dm7 | Gm7 C7 | Am7 D7b9 | Gm7 C7 | F6 F7 | Bb6 Bdim | Am7 D7b9 | Gm7 C7', B='A7 | A7 | D7 | D7 | G7 | G7 | C7 | C7', plan='AABA' + 'aaba' + 'BA', end='F6'),
    'jazz_rainy_hall': dict(ko='비 오는 대합실', bpm=74, style='ballad', leads=[TPT], seed=7, mix={'drum': 1.15},
        A='Cm7 | Am7b5 | Abmaj7 | G7b9 | Cm7 Bb7 | Ebmaj7 | Dm7b5 G7b9 | Cm6', B='Fm7 | Bb7 | Ebmaj7 | Abmaj7 | Dm7b5 | G7b9 | Cm7 F7 | Dm7b5 G7b9', plan='AABA', end='Cm6'),
    'jazz_harbor_bossa': dict(ko='항구의 보사노바', bpm=126, style='bossa', swing=.5, leads=[VIB, SAX], seed=31,
        A='Gmaj7 | Gmaj7 | A7 | A7 | Am7 | D7 | Gmaj7 E7b9 | Am7 D7', B='Cmaj7 | Cm6 | Bm7 | E7b9 | Am7 | D7 | Bm7 E7b9 | Am7 D7', plan='AABA' + 'aaba' + 'A', end='Gmaj7'),
    'jazz_railway_blues': dict(ko='철길 블루스', bpm=118, style='swing', swing=.67, leads=[PNO, SAX], seed=5,
        A='Bb7 | Eb7 | Bb7 | Fm7 Bb7 | Eb7 | Edim | Bb7 | Dm7 G7b9 | Cm7 | F7 | Bb7 G7b9 | Cm7 F7', B='', plan='AAaaaA', end='Bb7'),
    'jazz_window_seat': dict(ko='창가 자리', bpm=146, beats=3, style='waltz', leads=[VIB, PNO], seed=17,
        A='Abmaj7 | Abmaj7 | Bbm7 | Eb7 | Cm7 | F7b9 | Bbm7 | Eb7', B='Dbmaj7 | Dbm6 | Cm7 | F7b9 | Bbm7 | Eb7 | Abmaj7 F7b9 | Bbm7 Eb7', plan='AABA' + 'aaba' + 'BA', end='Abmaj7'),
    'jazz_night_freight': dict(ko='심야 화물', bpm=132, style='swing', swing=.65, leads=[TPT, SAX], seed=41,
        A='Dm7 | Em7b5 A7b9 | Dm7 | Dm7 | Gm7 | C7 | Fmaj7 | Em7b5 A7b9', B='Bbmaj7 | A7b9 | Dm7 | G7 | Gm7 | C7 | Em7b5 | A7b9', plan='AABA' + 'aaba', end='Dm7'),
    'jazz_cup_of_coffee': dict(ko='커피 한 잔', bpm=82, style='lofi', swing=.59, keys='fm', leads=[PNO, VIB], seed=13, mix={'drum': 1.0},
        A='Dbmaj7 | C7b9 | Fm7 | Eb7 | Dbmaj7 | C7b9 | Fm7 | Bbm7 Eb7', B='Bbm7 | Eb7 | Abmaj7 | Dbmaj7 | Gm7b5 | C7b9 | Fm7 | Bbm7 Eb7', plan='AaBA', end='Dbmaj7'),
    'jazz_cloud_lounge': dict(ko='구름 위 라운지', bpm=112, style='bossa', swing=.5, keys='fm', leads=[SAX, FMP], seed=29,
        A='Dmaj7 | Bm7 | Em7 | A7 | F#m7 | B7b9 | Em7 | A7', B='Gmaj7 | C7 | F#m7 | B7b9 | Em7 | Gm6 | Dmaj7 B7b9 | Em7 A7', plan='AABA' + 'aba' + 'A', end='Dmaj7'),
    'jazz_moonlit_track': dict(ko='달빛 선로', bpm=96, beats=3, style='waltz', leads=[PNO], seed=3,
        A='Fmaj7 | Dm7 | Gm7 | C7 | Am7 | D7b9 | Gm7 | C7', B='Bbmaj7 | Bbm6 | Am7 | D7b9 | Gm7 | C7 | Fmaj7 D7b9 | Gm7 C7', plan='AABA' + 'aA', end='Fmaj7'),
}


def make(name, k):
    s = dict(SONGS[name])
    parts = {'A': chart(s['A']), 'B': chart(s['B']) if s['B'] else []}
    form, marks = [], []
    for c in s['plan']:
        marks.append((c, len(form), len(parts[c.upper()])))
        form += parts[c.upper()]
    form += chart(s['end'])
    s['form'] = form
    b = Band(s, k, s['seed'])
    b.comp(); b.walk(); b.drums()
    cells = Band.CELLS[b.n]
    motif = {}
    for c in 'AB':
        mv = b.r.permutation([2, -1, 3, -2, 4, -3, -2, 1, 2, -4])
        pick = [cells[i] for i in b.r.permutation(len(cells) - 1)[:3]]
        rest = [(0, 3)] if b.n == 4 else [(0, 2.8)]
        lo, hi = s['leads'][0]['range']
        motif[c] = ([pick[0], pick[1], pick[0], rest], list(mv), (lo + hi) // 2 + (0 if c == 'A' else 5))
    solos = [m for m in marks if m[0].islower()]
    for c, first, n in marks:
        if c.isupper():
            b.head(first, n, motif[c], s['leads'][0])
        else:
            who = s['leads'][1 % len(s['leads'])] if solos.index((c, first, n)) < max(1, len(solos) // 2) or len(s['leads']) == 1 else s['leads'][0]
            b.solo(first, n, who, 0.8 if s['bpm'] > 100 else 0.6)
    b.ending()
    return b.mix()


def main():
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    k = kit(src)
    for i in ('sax', 'piano', 'fm', 'vibes', 'trumpet', 'bass'):
        print(i, k[i].offset, k[i].keys)
    for name in sys.argv[3:] or SONGS:
        a = make(name, k)
        p = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'pcm_s16le', f'{out}/{name}.wav'], stdin=subprocess.PIPE)
        p.communicate(a.astype(np.float32).tobytes())
        print('%s %.0f초 최대 %.2f' % (name, len(a) / SR, np.abs(a).max()))


if __name__ == '__main__':
    main()
