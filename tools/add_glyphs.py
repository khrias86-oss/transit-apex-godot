#!/usr/bin/env python3
"""글꼴에 없는 기호를 직접 그려 넣는다(★ ☆ ● ○ ✓ ‹ › 그리고 보이지 않는 이음표 U+2060).
웹에는 대신 쓸 글꼴이 없어 빠진 글자는 네모로 나온다. 실행: python3 tools/add_glyphs.py"""
import math, sys
from fontTools.ttLib import TTFont
from fontTools.pens.t2CharStringPen import T2CharStringPen

def star(cx, cy, r, inner=0.42):
    return [(cx + (r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / 5), cy + (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / 5)) for i in range(10)]

def poly(pen, pts, rev=False):
    pts = [(round(x), round(y)) for x, y in (reversed(pts) if rev else pts)]
    pen.moveTo(pts[0])
    for p in pts[1:]: pen.lineTo(p)
    pen.closePath()

def ring(pen, cx, cy, r, rev=False):
    k = 0.5523 * r
    seg = [((cx + r, cy), None), ((cx, cy + r), ((cx + r, cy + k), (cx + k, cy + r))), ((cx - r, cy), ((cx - k, cy + r), (cx - r, cy + k))),
           ((cx, cy - r), ((cx - r, cy - k), (cx - k, cy - r))), ((cx + r, cy), ((cx + k, cy - r), (cx + r, cy - k)))]
    pts = seg if not rev else [((x, 2 * cy - y), None if c is None else tuple((a, 2 * cy - b) for a, b in c)) for (x, y), c in seg]
    pen.moveTo(tuple(map(round, pts[0][0])))
    for p, c in pts[1:]:
        pen.curveTo(tuple(map(round, c[0])), tuple(map(round, c[1])), tuple(map(round, p)))
    pen.closePath()

def stroke(pen, pts, w):
    """꺾인 선 하나를 두께 w로"""
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        a = pts[max(0, i - 1)]; b = pts[min(len(pts) - 1, i + 1)]
        d1 = (x - a[0], y - a[1]) if i else (b[0] - x, b[1] - y)
        d2 = (b[0] - x, b[1] - y) if i < len(pts) - 1 else d1
        n = []
        for d in (d1, d2):
            l = math.hypot(*d); n.append((-d[1] / l, d[0] / l))
        m = (n[0][0] + n[1][0], n[0][1] + n[1][1]); l = math.hypot(*m); m = (m[0] / l, m[1] / l)
        k = w / 2 / max(0.35, m[0] * n[0][0] + m[1] * n[0][1])
        left.append((x + m[0] * k, y + m[1] * k)); right.append((x - m[0] * k, y - m[1] * k))
    poly(pen, right + left[::-1])

def run(path, bold):
    font = TTFont(path)
    cmap = font.getBestCmap()
    u = font['head'].unitsPerEm; cap = font['OS/2'].sCapHeight or round(u * 0.71); mid = cap / 2
    w = u * (0.115 if bold else 0.085)
    cff = font['CFF '].cff; top = cff.topDictIndex[0]
    if hasattr(top, 'FDSelect'): priv = top.FDArray[0].Private
    else: priv = top.Private
    def put(code, name, adv, draw):
        if code in cmap: return False
        pen = T2CharStringPen(adv - getattr(priv, 'nominalWidthX', 0), None)
        draw(pen)
        cs = pen.getCharString(private=priv, globalSubrs=cff.GlobalSubrs)
        order = font.getGlyphOrder()
        if hasattr(top, 'ROS'):   # 번호로 부르는 글꼴은 이름도 번호여야 한다
            name = 'cid%05d' % (max(int(n[3:]) for n in order if n.startswith('cid') and n[3:].isdigit()) + 1)
        if name not in order:
            order = list(order) + [name]
            top.CharStrings.charStringsIndex.append(cs)
            top.CharStrings.charStrings[name] = len(top.CharStrings.charStringsIndex) - 1
            if hasattr(top, 'FDSelect'): top.FDSelect.append(0)
            if top.charset is not font.getGlyphOrder(): top.charset = order
            font.setGlyphOrder(order)
        font['hmtx'][name] = (adv, 0)
        if 'vmtx' in font: font['vmtx'][name] = (u, 0)
        for t in font['cmap'].tables:
            if t.isUnicode(): t.cmap[code] = name
        return True
    r = u * 0.40
    done = [
        put(0x2605, 'uni2605', round(u * .92), lambda p: poly(p, star(u * .46, mid, r), True)),
        put(0x2606, 'uni2606', round(u * .92), lambda p: (poly(p, star(u * .46, mid, r), True), poly(p, star(u * .46, mid, r - w * 1.25)))),
        put(0x25CF, 'uni25CF', round(u * .80), lambda p: ring(p, u * .40, mid, u * .27)),
        put(0x25CB, 'uni25CB', round(u * .80), lambda p: (ring(p, u * .40, mid, u * .27), ring(p, u * .40, mid, u * .27 - w * .8, True))),
        put(0x2713, 'uni2713', round(u * .80), lambda p: stroke(p, [(u * .12, mid * .95), (u * .32, mid * .38), (u * .70, mid * 1.75)], w)),
        put(0x2039, 'uni2039', round(u * .42), lambda p: stroke(p, [(u * .29, mid * 1.55), (u * .12, mid), (u * .29, mid * .45)], w)),
        put(0x203A, 'uni203A', round(u * .42), lambda p: stroke(p, [(u * .13, mid * 1.55), (u * .30, mid), (u * .13, mid * .45)], w)),
        put(0x2060, 'uni2060', 0, lambda p: None)]
    font['maxp'].numGlyphs = len(font.getGlyphOrder())
    font.save(path)
    print(path, sum(done), '글자 추가')

for name, bold in (('Medium', False), ('Bold', True)):
    run('assets/fonts/TransitSans-%s.otf' % name, bold)
