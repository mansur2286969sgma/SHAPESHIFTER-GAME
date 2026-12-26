#!/usr/bin/env python3
"""The lynx: long legs, high rump, bob tail, ear tufts, cheek ruff. Frame 64x56, feet at the lower edge, faces right.
Drawn 6 times larger and brought down by the most common colour of each block, so the pixels stay clean."""
import math, os, sys
from collections import Counter
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save, sheet

W, H, Z = 64, 56, 6
G = 54.0
FUR, LI, DK, FAR = C("c99a6b"), C("e3bf92"), C("94653f"), C("9a7050")
CREAM, SPOT, INK, PINK, EYE = C("f6ead2"), C("6d472e"), C("241a20"), C("c98078"), C("b9e04a")


class Pen:
    def __init__(s): s.im = Image.new("RGBA", (W * Z, H * Z), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im)
    def poly(s, p, c): s.d.polygon([(x * Z, y * Z) for x, y in p], fill=c)
    def oval(s, x, y, rx, ry, c): s.d.ellipse([(x - rx) * Z, (y - ry) * Z, (x + rx) * Z, (y + ry) * Z], fill=c)
    def limb(s, a, b, wa, wb, c):       # a tapering bone
        n = 24
        for i in range(n + 1): t = i / n; s.oval(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, (wa + (wb - wa) * t) / 2, (wa + (wb - wa) * t) / 2, c)
    def small(s):
        o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); px, q = s.im.load(), o.load()
        for y in range(H):
            for x in range(W):
                c = Counter(px[x * Z + i, y * Z + j] for i in range(0, Z, 1) for j in range(0, Z, 1)); k, n = c.most_common(1)[0]
                if k[3] == 0 and c[k] < Z * Z * .55: del c[k]; k = c.most_common(1)[0][0]
                q[x, y] = k
        return o


def two(a, b, l1, l2, side):
    """the joint between a and b"""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(.01, min(math.hypot(dx, dy), l1 + l2 - .05)); u = math.atan2(dy, dx)
    k = max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))); return (a[0] + math.cos(u + side * math.acos(k)) * l1, a[1] + math.sin(u + side * math.acos(k)) * l1)


def hind(p, hip, foot, far):
    c = FAR if far else FUR; knee = (hip[0] + 3.5 + (foot[0] - hip[0]) * .25, hip[1] + 7.5 + (foot[1] - G) * .35); hock = two(knee, (foot[0] - 1.0, foot[1] - 1.2), 7.0, 7.4, 1)
    p.limb((hip[0], hip[1] + 1), knee, 10.5, 6.6, c); p.limb(knee, hock, 5.6, 3.4, c); p.limb(hock, (foot[0] - .8, foot[1] - 1.4), 3.3, 3.2, c); paw(p, foot, c, far)
    if not far: [p.oval(x + hip[0], y + hip[1], 1.0, .8, SPOT) for x, y in ((-2, 2), (1.5, 4.5), (2, .5))]


def fore(p, sh, foot, far):
    c = FAR if far else FUR; el = two(sh, (foot[0] - .4, foot[1] - 1.4), 9.8, 10.4, 1)
    p.limb(sh, el, 7.2, 4.4, c); p.limb(el, (foot[0] - .6, foot[1] - 1.5), 4.2, 3.5, c); paw(p, foot, c, far)
    if not far: p.oval(el[0] + .4, el[1] - 2, .9, .7, SPOT); p.oval(el[0] - .3, el[1] + 3.2, .9, .6, SPOT)


def paw(p, f, c, far):       # broad soft snow-shoe paws
    p.oval(f[0] + 1.1, f[1] - 1.6, 3.5, 1.9, mul(CREAM, .74) if far else CREAM)


def lynx(hip=(18, 32), sh=(38, 34), head=(47, 24.5), hinds=((15, G), (19.5, G)), fores=((37.5, G), (41, G)), sag=0.0, tail=0.0, tilt=0.0, mouth=0.0, eye=1, ears=0.0):
    p = Pen()
    hind(p, (hip[0] + 1.5, hip[1]), hinds[1], True); fore(p, (sh[0] + 2, sh[1]), fores[1], True)
    t0 = (hip[0] - 4.5, hip[1] - 3); t1 = (t0[0] - 4.8, t0[1] - 1.5 + tail); p.limb(t0, t1, 4.6, 4.2, FUR); p.oval(t1[0] - 1.4, t1[1] - .2, 2.3, 2.2, INK)
    mid = ((hip[0] + sh[0]) / 2, (hip[1] + sh[1]) / 2 + sag)
    p.limb(hip, mid, 12.6, 10.8, FUR); p.limb(mid, sh, 10.8, 13.0, FUR)
    p.limb((hip[0] + 3, hip[1] + 4.6), (mid[0], mid[1] + 3.9), 2.6, 3.0, CREAM); p.limb((mid[0], mid[1] + 3.9), (sh[0] + 1, sh[1] + 4.2), 3.0, 4.2, CREAM)
    p.limb((hip[0], hip[1] - 5.6), (mid[0], mid[1] - 4.6), 1.6, 1.6, DK); p.limb((mid[0], mid[1] - 4.6), (sh[0] - 1, sh[1] - 5.6), 1.6, 1.6, DK)
    for t, y in ((.12, -1.8), (.3, 1.2), (.38, -2.2), (.55, 1.0), (.64, -2.2), (.8, .8), (.88, -2.4)):
        x = hip[0] + (sh[0] - hip[0]) * t; yy = hip[1] + (sh[1] - hip[1]) * t + sag * (1 - abs(2 * t - 1)); p.oval(x, yy + y, 1.15, .85, SPOT)
    p.limb((sh[0] + 1, sh[1] - 2), (head[0] - 2, head[1] + 2), 10.6, 8.4, FUR); p.limb((sh[0] + 4, sh[1] + 2), (head[0], head[1] + 4.5), 5.5, 5.0, CREAM)
    hind(p, hip, hinds[0], False); fore(p, sh, fores[0], False)
    ca, sa = math.cos(tilt), math.sin(tilt); h = lambda x, y: (head[0] + x * ca - y * sa, head[1] + x * sa + y * ca); P = lambda pts, c: p.poly([h(*q) for q in pts], c)
    e = ears
    P([(1.5, -4), (3.2 - e * 4, -11 + e * 3), (5.6 - e, -3.5)], FAR); P([(3.0 - e * 4, -10 + e * 3), (3.0 - e * 6, -14.5 + e * 5), (4.2 - e * 4, -10 + e * 3)], INK)
    q = h(0, 0); p.oval(q[0], q[1], 6.6, 6.0, FUR)
    P([(-5.6, -2), (-4.6 - e * 4, -11.5 + e * 4), (1.2, -4.8)], FUR); P([(-4.0, -4.2), (-3.9 - e * 3, -9 + e * 3), (-.6, -5)], PINK); P([(-5.4 - e * 4, -10 + e * 4), (-5.6 - e * 6, -15.5 + e * 6), (-3.8 - e * 4, -10 + e * 4)], INK)
    # cheek ruff
    P([(-5.5, 0), (-7.6, 5.0), (-4.6, 4.2), (-4.4, 8.4), (-1.6, 5.6), (.6, 7.6), (2.6, 3), (0, 1)], CREAM); P([(-5.2, 1.0), (-6.4, 4.4), (-4.4, 3.0)], INK); P([(-3.4, 4.0), (-3.9, 7.2), (-1.6, 4.8)], DK)
    if mouth: P([(2.4, 3), (8, 3), (7, 3.6 + mouth), (3, 4.4 + mouth)], C("7a2430")); P([(2.4, 3.6 + mouth * .8), (7.2, 3.4 + mouth), (6, 5 + mouth), (2, 5 + mouth * .6)], CREAM); P([(5.6, 2.8), (6.9, 2.8), (6.3, 5.2)], C("ffffff"))
    q = h(5.4, 1.8); p.oval(q[0], q[1], 3.5, 2.3, CREAM); P([(7.0, -.6), (9.3, -.2), (8.6, 1.4)], C("7a4238"))
    P([(-1.0, -5.4), (3.6, -4.6), (4.0, -3.8), (-1, -4.4)], DK)
    if eye: P([(1.4, -1.9), (5.0, -2.4), (4.8, .3), (2.2, .3)], EYE); P([(3.3, -2.3), (4.5, -2.4), (4.4, .3), (3.4, .3)], INK)
    else: P([(1.6, -.8), (5.0, -.6), (5.0, .3), (1.6, .3)], INK)
    return outline(p.small())


def frame(a, i, n):
    w = i / n * math.tau; s, c = math.sin(w), math.cos(w)
    if a == "idle":
        b = .55 * (1 - c) / 2 * 1.6; return lynx(sh=(38, 34 + b), head=(47, 24.5 + b * 1.4), sag=b * .6, tail=-1.2 * s, eye=0 if i == n - 1 else 1)
    if a == "climb":                     # up a steep slope (the game turns her along it): paws dig in, one side after the other
        st = lambda o: (8.5 * math.cos(w + o), max(0.0, -math.sin(w + o)) * 5.0); f0, f1, h0, h1 = st(0), st(math.pi * .8), st(math.pi * 1.05), st(math.pi * 1.85); y = abs(s) * 1.2
        return lynx(hip=(18 + s, 36.5 + y), sh=(38 - s, 37.5 - y), head=(50.5 - s * .6, 34 - y), hinds=((15 + h0[0], G - h0[1]), (18 + h1[0], G - h1[1])), fores=((44 + f0[0], G - f0[1]), (45 + f1[0], G - f1[1])), sag=.8 - y, tail=2 + s, tilt=.16, ears=.6)
    if a in ("run",):            # gallop: gathers under itself, then stretches out
        g = c; k = .72 if a == "climb" else 1; st = lambda o: (12.5 * k * math.cos(w + o), max(0.0, -math.sin(w + o)) * 6.0)
        f0, f1, h0, h1 = st(0), st(.55), st(math.pi + .2), st(math.pi + .75); y = -1.6 * math.sin(w + .6)
        return lynx(hip=(18 + 1.8 * -g, 32.5 + y - .8 * g), sh=(38 + 1.6 * g, 33.8 + y + .8 * g), head=(47.5 + 2.2 * g, 26 + y + .6 * g), sag=-2.6 * (1 - g) / 2 + .6, hinds=((17 + h0[0], G - h0[1]), (19 + h1[0], G - h1[1])), fores=((40 + f0[0], G - f0[1]), (42 + f1[0], G - f1[1])), tail=-1.5 + 1.5 * s, ears=.35 if a == "run" else .15)
    if a == "jump": k = min(1, i / 2); return lynx(hip=(18, 35 - k), sh=(38, 29 - k), head=(48, 20 - k), hinds=((8 - k * 2, 53 - k), (12 - k * 2, 53.5 - k)), fores=((47, 42 - k * 3), (50, 39 - k * 3)), tail=1.5, tilt=-.15, ears=.25)
    if a == "fall": return lynx(hip=(18, 28 + s), sh=(38, 32), head=(48, 25), hinds=((14, 46 + s), (19, 47 - s)), fores=((44, 50 + s), (48, 48 - s)), sag=-1, tail=-4 + s, tilt=.12, ears=.1)
    if a == "land": k = [1, .8, .45, .15][i]; return lynx(hip=(17, 32 + 5 * k), sh=(37, 34 + 6 * k), head=(47, 24.5 + 8 * k), hinds=((14, G), (18, G)), fores=((40 + 2 * k, G), (44 + 2 * k, G)), sag=1.5 * k, tail=-2 * k)
    if a in ("attack", "cut"):
        k = i / (n - 1); pw = [(35, 34), (48, 24), (57, 34), (50, 47)][min(3, int(k * 3.99))]; r = [0, 1, .7, .3][min(3, int(k * 3.99))]
        return lynx(hip=(17 + r * 2, 34), sh=(38 + r * 3, 33 - r * 2), head=(47 + r * 2.5, 24 - r), hinds=((12, G), (17, G)), fores=(pw, (42, G)), tail=2 * r, mouth=2.6 if 0 < i < n - 1 else 0, ears=.55)
    if a == "hurt": return lynx(hip=(19, 34), sh=(37, 36), head=(44, 30 + i % 2), hinds=((18, G), (22, G)), fores=((34, G), (38, G)), sag=-2.5, tail=4, tilt=.3, eye=0, mouth=1.6, ears=.8)
    if a == "transform_intro": return frame("idle", i % 6, 6)


ANIMS = {"idle": 6, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 5, "cut": 5, "hurt": 4, "climb": 8, "transform_intro": 6}


if __name__ == "__main__":
    for a, n in ANIMS.items(): save(sheet([frame(a, i, n) for i in range(n)]), "lynx/%s.png" % a)
