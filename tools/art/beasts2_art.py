#!/usr/bin/env python3
"""The fox, the tiger, the flying squirrel, the mole and the fish, drawn like the lynx and the bear.
Fox and tiger move on the lynx's skeleton (lynx_art.frame gives the pose). All face right."""
import math, sys
from collections import Counter
from PIL import Image, ImageDraw
import lynx_art as LA
from people import C, mul, outline
from prologue_art import save, sheet

Z = 6; G = 54.0
INK, WHITE, MARK, MARK2 = C("241a20"), C("fff8ec"), C("6fe6ff"), C("b8f6ff")


class Pen:
    """draws in the lynx's coordinates (ground at 54), scaled by k into a frame w x h"""
    def __init__(s, w, h, k=1.0, ox=0.0, pad=2.0): s.w, s.h, s.k, s.ox, s.gy = w, h, k, ox, h - pad; s.im = Image.new("RGBA", (w * Z, h * Z), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im)
    def at(s, x, y): return ((x * s.k + s.ox) * Z, (s.gy + (y - G) * s.k) * Z)
    def poly(s, p, c): s.d.polygon([s.at(*q) for q in p], fill=c)
    def oval(s, x, y, rx, ry, c): X, Y = s.at(x, y); r, q = rx * s.k * Z, ry * s.k * Z; s.d.ellipse([X - r, Y - q, X + r, Y + q], fill=c)
    def limb(s, a, b, wa, wb, c):
        for i in range(25): t = i / 24; r = (wa + (wb - wa) * t) / 2; s.oval(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, r, r, c)
    def curve(s, pts, w, c):            # a tail: widths along the points
        for i in range(len(pts) - 1): s.limb(pts[i], pts[i + 1], w[i], w[i + 1], c)
    def line(s, a, b, w, c): A, B = s.at(*a), s.at(*b); s.d.line([A, B], fill=c, width=max(1, int(w * s.k * Z)))
    def small(s):
        o = Image.new("RGBA", (s.w, s.h), (0, 0, 0, 0)); px, q = s.im.load(), o.load()
        for y in range(s.h):
            for x in range(s.w):
                c = Counter(px[x * Z + i, y * Z + j] for i in range(Z) for j in range(Z)); k, n = c.most_common(1)[0]
                if k[3] == 0 and n < Z * Z * .58: del c[k]; k = c.most_common(1)[0][0]
                q[x, y] = k
        return o


def mark(im, x, y):
    """the vessel's mark: a few cold sparks on the shoulder"""
    for dx, dy, c in ((0, 0, MARK2), (1, -1, MARK), (-1, 1, MARK), (2, 1, MARK), (1, 2, MARK2), (-1, -2, MARK)):
        if 0 <= x + dx < im.width and 0 <= y + dy < im.height and im.getpixel((x + dx, y + dy))[3]: im.putpixel((x + dx, y + dy), c)
    return im


def pose(a, i, n):
    keep = LA.lynx; LA.lynx = lambda **k: k
    try: r = LA.frame(a, i, n)
    finally: LA.lynx = keep
    d = dict(hip=(18, 32), sh=(38, 34), head=(47, 24.5), hinds=((15, G), (19.5, G)), fores=((37.5, G), (41, G)), sag=0.0, tail=0.0, tilt=0.0, mouth=0.0, eye=1, ears=0.0); d.update(r); return d


# ------------------------------------------------------------------ fox and tiger

FOX = dict(fur=C("e8743a"), li=C("f79a55"), dk=C("b04a26"), far=C("a8482a"), cream=C("fbeedd"), sock=C("4a2a2a"), thick=.86)
TIG = dict(fur=C("eb9a38"), li=C("ffc062"), dk=C("b5651f"), far=C("b3661f"), cream=C("fff0d8"), sock=None, thick=1.34)


def leg_h(p, S, hip, foot, far):
    c = S["far"] if far else S["fur"]; t = S["thick"]; knee = (hip[0] + 3.5 + (foot[0] - hip[0]) * .25, hip[1] + 7.5 + (foot[1] - G) * .35); hock = LA.two(knee, (foot[0] - 1.0, foot[1] - 1.2), 7.0, 7.4, 1)
    p.limb((hip[0], hip[1] + 1), knee, 10.8 * (t * .5 + .5), 6.6 * t, c); p.limb(knee, hock, 5.4 * t, 3.4 * t, c); low = S["sock"] or c; low = mul(low, .75) if far and S["sock"] else low
    p.limb(hock, (foot[0] - .8, foot[1] - 1.4), 3.3 * t, 3.2 * t, low); foot_(p, S, foot, far)


def leg_f(p, S, sh, foot, far):
    c = S["far"] if far else S["fur"]; t = S["thick"]; el = LA.two(sh, (foot[0] - .4, foot[1] - 1.4), 9.8, 10.4, 1); low = S["sock"] or c; low = mul(low, .75) if far and S["sock"] else low
    p.limb(sh, el, 7.4 * (t * .6 + .4), 4.4 * t, c); p.limb(el, (foot[0] - .6, foot[1] - 1.5), 4.2 * t, 3.5 * t, low); foot_(p, S, foot, far)
    if S is TIG and not far: [p.line((el[0] - 2.8, el[1] + y), (el[0] + 1.2, el[1] + y + .6), 1.25, INK) for y in (-4.5, -.5, 3.2)]


def foot_(p, S, f, far): c = S["sock"] or S["cream"]; p.oval(f[0] + 1.1, f[1] - 1.6, 3.1 * (S["thick"] * .5 + .5), 1.8, mul(c, .72) if far else c)


def body(p, S, q):
    hip, sh = q["hip"], q["sh"]; t = S["thick"] * .45 + .55; mid = ((hip[0] + sh[0]) / 2, (hip[1] + sh[1]) / 2 + q["sag"])
    p.limb(hip, mid, 12.6 * t, 10.4 * t, S["fur"]); p.limb(mid, sh, 10.4 * t, 13.4 * t, S["fur"])
    p.limb((hip[0] + 3, hip[1] + 4.6 * t), (mid[0], mid[1] + 3.9 * t), 2.4, 2.8, S["cream"]); p.limb((mid[0], mid[1] + 3.9 * t), (sh[0] + 1, sh[1] + 4.4 * t), 2.8, 4.4, S["cream"])
    p.limb((hip[0], hip[1] - 5.1 * t), (mid[0], mid[1] - 4.1 * t), 2.0, 1.8, S["li"]); p.limb((mid[0], mid[1] - 4.1 * t), (sh[0], sh[1] - 5.4 * t), 1.8, 2.2, S["li"])
    return mid


def fox(q, spin=0.0):
    p = Pen(70, 44, .8, 13.0); S = FOX; hip, sh, H = q["hip"], q["sh"], (q["head"][0] + 1, q["head"][1] + 3.5)
    leg_h(p, S, (hip[0] + 1.5, hip[1]), q["hinds"][1], True); leg_f(p, S, (sh[0] + 2, sh[1]), q["fores"][1], True)
    r = q["tail"] * 1.6; a = (hip[0] - 4, hip[1] - 2); b = (hip[0] - 11, hip[1] + 1 + r * .5); c = (hip[0] - 18, hip[1] - 1 + r); d = (hip[0] - 24.5, hip[1] - 5.5 + r * 1.3)   # the brush
    p.curve([a, b, c, d], [4.6, 8.4, 9.8, 5.2], S["fur"]); p.curve([(a[0], a[1] - 1), (b[0], b[1] - 2.6), (c[0], c[1] - 3)], [1.6, 2.2, 2.0], S["li"]); p.curve([(b[0], b[1] + 2.6), (c[0], c[1] + 3)], [1.6, 2.4], S["dk"])
    p.curve([((c[0] + d[0]) / 2 - 1.0, (c[1] + d[1]) / 2), d, (d[0] - 2.4, d[1] - 1.8)], [7.0, 5.2, 1.6], S["cream"])
    body(p, S, q)
    p.limb((sh[0] + 1, sh[1] - 1.5), (H[0] - 2, H[1] + 1.5), 9.4, 7.0, S["fur"]); p.limb((sh[0] + 4, sh[1] + 2), (H[0] + .5, H[1] + 4), 5.8, 4.4, S["cream"])
    leg_h(p, S, hip, q["hinds"][0], False); leg_f(p, S, sh, q["fores"][0], False)
    ca, sa = math.cos(q["tilt"]), math.sin(q["tilt"]); h = lambda x, y: (H[0] + x * ca - y * sa, H[1] + x * sa + y * ca); P = lambda pts, c: p.poly([h(*z) for z in pts], c); e = q["ears"]
    P([(1.0, -3.4), (3.6 - e * 6, -11.8 + e * 4), (5.0 - e, -2.8)], S["dk"])                                          # far ear
    o = h(0, 0); p.oval(o[0], o[1], 6.0, 5.0, S["fur"]); P([(1, -4.0), (12.2, 1.2), (11.4, 3.0), (2, 4.6)], S["fur"])  # skull, muzzle
    P([(-5.4, -1.4), (-3.8 - e * 6, -12.8 + e * 5), (1.6, -4.0)], S["fur"]); P([(-3.9, -3.6), (-3.2 - e * 5, -9.6 + e * 4), (-.2, -4.2)], S["sock"])
    if q["mouth"]: m = q["mouth"]; P([(3, 3), (10.6, 2.6), (9.4, 3.2 + m), (3, 4.4 + m)], C("8a2a34")); P([(3, 3.8 + m * .8), (9.2, 3.0 + m), (8, 4.6 + m), (2, 5.2 + m * .6)], S["cream"])
    P([(-5.6, 1.0), (-6.4, 5.6), (-3, 4.8), (-1.2, 6.6), (2.6, 4.6), (11.2, 3.0), (6.4, 1.6), (0, 1.6)], S["cream"])
    o = h(12.0, 1.8); p.oval(o[0], o[1], 1.25, 1.15, INK)
    P([(-1, -4.2), (4.4, -3.4), (5.4, -2.0), (0, -3)], S["li"])
    if q["eye"]: P([(1.8, -1.6), (4.6, -1.2), (4.2, .5), (2.4, .4)], INK); P([(2.3, -1.2), (3.2, -1.1), (3.1, -.3), (2.4, -.3)], C("ffd873"))
    else: P([(1.6, -.5), (4.8, -.2), (4.7, .5), (1.6, .3)], INK)
    im = p.small(); X, Y = p.at(sh[0] - 2, sh[1] - .5); return mark(outline(im), int(X / Z), int(Y / Z))


def tiger(q):
    p = Pen(86, 58, 1.0, 15.0); S = TIG; hip, sh, H = q["hip"], q["sh"], (q["head"][0] + 3.0, q["head"][1] + 4.0); hip = (hip[0] - 2, hip[1]); sh = (sh[0] + 1, sh[1])
    leg_h(p, S, (hip[0] + 1.5, hip[1]), q["hinds"][1], True); leg_f(p, S, (sh[0] + 2, sh[1]), q["fores"][1], True)
    r = q["tail"]; T = [(hip[0] - 5, hip[1] - 2), (hip[0] - 11, hip[1] + 3 + r * .6), (hip[0] - 17, hip[1] + 5 + r), (hip[0] - 22, hip[1] + 1 + r * 1.6), (hip[0] - 23.5, hip[1] - 5 + r * 2)]
    p.curve(T, [5.2, 4.4, 4.0, 3.8, 3.4], S["fur"]); p.oval(T[4][0], T[4][1], 2.2, 2.6, INK)
    for t in (T[1], T[2], T[3]): p.line((t[0] - .5, t[1] - 2.2), (t[0] + .8, t[1] + 2.2), 1.6, INK)
    mid = body(p, S, q | dict(hip=hip, sh=sh))
    for t in (.04, .2, .36, .52, .68, .84):          # the stripes run down from the back and end in a point
        x = hip[0] + (sh[0] - hip[0]) * t; y = hip[1] + (sh[1] - hip[1]) * t + q["sag"] * (1 - abs(2 * t - 1)); p.poly([(x - 1.0, y - 7.4), (x + 1.3, y - 7.4), (x + .6, y - 2.4), (x - 1.3, y + 2.2)], INK)
    p.limb((sh[0] + 1, sh[1] - 1), (H[0] - 2, H[1] + 1), 13.4, 11.4, S["fur"]); p.limb((sh[0] + 5, sh[1] + 3.5), (H[0], H[1] + 5.5), 6.6, 6.0, S["cream"])
    for t in (.35, .75): x = sh[0] + (H[0] - sh[0]) * t; y = sh[1] + (H[1] - sh[1]) * t; p.poly([(x - 1.8, y - 6.6), (x + .4, y - 6.8), (x - .4, y + 1.4), (x - 1.6, y)], INK)
    leg_h(p, S, hip, q["hinds"][0], False); leg_f(p, S, sh, q["fores"][0], False)
    [p.poly([(hip[0] - 5 + x, hip[1] + y), (hip[0] - .5 + x, hip[1] + y + .4), (hip[0] + 1.4 + x, hip[1] + y + 1.6), (hip[0] - 3.6 + x, hip[1] + y + 1.6)], INK) for x, y in ((0, .2), (.8, 3.8))]
    ca, sa = math.cos(q["tilt"]), math.sin(q["tilt"]); h = lambda x, y: (H[0] + (x * ca - y * sa) * .86, H[1] + (x * sa + y * ca) * .86); P = lambda pts, c: p.poly([h(*z) for z in pts], c); O = lambda x, y, a, b, c: p.oval(*h(x, y), a * .86, b * .86, c); e = q["ears"]
    O(3.6 - e, -6.6 + e * 1.4, 2.5, 2.7, S["far"]); O(0, 0, 8.2, 7.4, S["fur"]); O(-3.4 - e * 1.6, -6.4 + e * 1.6, 2.9, 3.0, S["fur"]); O(-3.4 - e * 1.6, -6.0 + e * 1.6, 1.5, 1.6, INK)
    P([(-6.6, 0), (-9.2, 5.6), (-5.6, 5.2), (-5.0, 9.2), (-1.2, 7.0), (3.4, 6.6), (2, 2)], S["cream"])                         # ruff
    if q["mouth"]: m = q["mouth"] * 1.3; P([(2.6, 4), (9.8, 3.6), (8.6, 4.4 + m), (3, 5.4 + m)], C("7a2430")); P([(2.8, 4.6 + m * .8), (8.8, 4.2 + m), (7.4, 6 + m), (2, 6.2 + m * .7)], S["cream"]); P([(6.8, 3.6), (8.2, 3.6), (7.5, 6.4)], WHITE)
    O(6.4, 2.6, 4.2, 2.9, S["cream"]); P([(8.2, -.6), (11.0, -.2), (10.0, 1.8)], C("c4605a")); p.line(h(9.9, 1.8), h(8.8, 4.0), .8, C("7a4238"))
    P([(1.6, -2.4), (6.2, -2.8), (5.8, .2), (2.4, .2)], WHITE); 
    if q["eye"]: P([(2.6, -2.0), (5.6, -2.2), (5.4, 0), (3.0, 0)], C("b9d84a")); P([(4.0, -2.2), (5.2, -2.3), (5.0, 0), (4.1, 0)], INK)
    else: P([(1.6, -2.6), (6.2, -2.8), (5.8, .2), (2.4, .2)], S["fur"]); P([(1.8, -1.0), (6, -1.0), (6, -.1), (1.8, -.1)], INK)
    for pts in ([(-.5, -7.6), (.8, -7.8), (1.4, -4.2)], [(2, -7.6), (3.2, -7.2), (3.0, -4.0)], [(-7.6, -2.8), (-2.6, -1.6), (-7.8, -1.2)], [(-7.6, 1.4), (-2.8, 1.8), (-7.6, 3.0)]): P(pts, INK)
    im = p.small(); X, Y = p.at(sh[0] - 3, sh[1] - 1); return mark(outline(im), int(X / Z), int(Y / Z))


# ------------------------------------------------------------------ the flying squirrel: a round body, a brush over its back, a skin between the paws

SQ = dict(fur=C("8a6e5a"), li=C("b0917a"), dk=C("5f4a3e"), cream=C("f4e6d0"), skin=C("c9a68c"))


def sq_head(p, x, y, tilt=0.0, eye=1, mouth=0, ears=0.0):
    S = SQ; ca, sa = math.cos(tilt), math.sin(tilt); h = lambda a, b: (x + a * ca - b * sa, y + a * sa + b * ca); P = lambda pts, c: p.poly([h(*q) for q in pts], c); O = lambda a, b, r, q, c: p.oval(*h(a, b), r, q, c)
    P([(1.6, -4), (2.8 - ears * 3, -9.4 + ears * 2), (4.6, -3.4)], S["dk"]); O(0, 0, 6.4, 5.6, S["fur"]); O(4.4, 1.5, 3.4, 2.7, S["fur"]); O(3.0, 3.0, 4.2, 2.3, S["cream"]); O(-.6, -3.4, 4.2, 1.6, S["li"])
    P([(-4.4, -3), (-3.2 - ears * 3, -10.2 + ears * 3), (.4, -4.4)], S["fur"]); P([(-3.2, -4.4), (-2.7 - ears * 2, -8 + ears * 2), (-.8, -4.8)], C("d89a8a"))
    O(7.6, .6, 1.0, .9, INK)
    if mouth: P([(3.6, 3.2), (7.2, 2.8), (5.6, 5.6)], C("7a2430")); P([(6.0, 2.6), (7.0, 2.6), (6.6, 4.4)], WHITE)
    if eye: O(2.2, -.9, 2.1, 2.2, INK); O(2.8, -1.7, .75, .75, WHITE)
    else: P([(.4, -.8), (4, -.6), (4, .2), (.4, .2)], INK)


def squirrel(a, i, n):
    S = SQ; p = Pen(56, 44, .8, 3.0); w = i / n * math.tau; s, c = math.sin(w), math.cos(w)
    def brush(pts, ws): p.curve(pts, ws, S["dk"]); p.curve([(x + .8, y - .6) for x, y in pts], [v * .68 for v in ws], S["fur"]); p.curve([(x + 1.4, y - 1.4) for x, y in pts], [v * .3 for v in ws], S["li"])
    if a == "glide":
        y = s * .8; brush([(20, 38 + y), (11, 36 + y + s), (3, 38 - s * 2 + y)], [5, 9, 6])
        p.poly([(14, 45 + y), (24, 33 + y), (44, 32 + y), (53, 41 + y), (44, 42.5 + y + s), (30, 44 + y - s)], S["skin"]); p.poly([(16, 43.6 + y), (25, 34 + y), (43, 33 + y), (51, 40 + y), (40, 38.5 + y), (28, 40 + y)], S["fur"])
        p.limb((22, 36.5 + y), (43, 35 + y), 8, 8.4, S["fur"]); p.limb((24, 33.6 + y), (42, 32.2 + y), 1.8, 1.8, S["li"]); p.oval(14, 45 + y, 2, 1.4, S["cream"]); p.oval(54, 41.4 + y, 2, 1.4, S["cream"]); sq_head(p, 48, 31 + y, -.05, 1, 0, .5)
        im = p.small(); X, Y = p.at(36, 34 + y); return mark(outline(im), int(X / Z), int(Y / Z))
    if a in ("run", "jump", "fall", "dash"):
        if a == "run": st = c; lift = max(0, s) * 5
        elif a == "jump": st = .9; lift = 5
        else: st = .4 + .1 * s; lift = 4
        tilt = {"run": -.12 * s, "jump": -.35, "fall": .22}.get(a, 0); up = {"jump": -5, "fall": 2}.get(a, 0); y = 43 - lift; hx, sx = 22 - st * 2, 36 + st * 2.4
        brush([(hx - 3, y - 1), (hx - 10, y - 4 - s), (hx - 16, y - 8 + s * 1.5 + (6 if a == "jump" else 0))], [5.5, 10.5, 7])
        p.limb((hx + 1, y + 3), (hx + 2 - st * 8, min(G - 1, y + 10)), 5.6, 3.2, S["dk"]); p.limb((sx, y + 2), (sx + st * 8, min(G - 1, y + 10 + up)), 4.6, 2.8, S["dk"])
        p.limb((hx, y), (sx, y - 1 + up * .5), 13, 10.6, S["fur"]); p.limb((hx + 2, y + 4.4), (sx, y + 3 + up * .5), 3.6, 4, S["cream"]); p.limb((hx, y - 5), (sx - 2, y - 4.8 + up * .5), 2.2, 2, S["li"])
        p.limb((hx, y + 2.6), (hx - 1 - st * 8, min(G - 1.2, y + 11)), 6.6, 3.4, S["fur"]); p.limb((sx + 1, y + 2 + up * .5), (sx + 2 + st * 9, min(G - 1.2, y + 10.5 + up)), 5, 3, S["fur"]); p.oval(hx - 1.4 - st * 8, min(G - 1.2, y + 11), 2.6, 1.5, S["cream"]); p.oval(sx + 3 + st * 9, min(G - 1.2, y + 10.5 + up), 2.2, 1.4, S["cream"])
        sq_head(p, sx + 8, y - 6.5 + up, tilt, 1, 0, .35); im = p.small(); X, Y = p.at(sx - 1, y + up * .4); return mark(outline(im), int(X / Z), int(Y / Z))
    # sitting up
    b = (1 - c) * .45; sq = {"land": [4, 3, 1.6, .4][min(i, 3)], "hurt": 2}.get(a, 0); lunge = [0, 6, 8, 3][min(3, int(i / max(1, n - 1) * 3.99))] if a == "attack" else 0
    x = 25 + lunge; top = 33 + b + sq
    brush([(18 + lunge * .6, 50), (10 + lunge * .4, 45), (8 + s * .8 + lunge * .3, 34 + b), (13 + s * 1.4 + lunge * .3, 25 + b), (19 + s + lunge * .3, 26 + b)], [6, 11, 12, 10, 5.5])
    p.limb((x - 2, 46), (x + 6, top + 5), 15, 10.5, S["fur"]); p.limb((x + 5, 47), (x + 9, top + 8), 6, 5, S["cream"]); p.limb((x - 1, 48), (x + 5, 52.4), 9, 3.4, S["fur"]); p.oval(x + 6.5, 52.7, 4, 1.5, S["cream"])
    arm = (x + 13 + lunge * .7, top + (8 if a != "attack" else 5 - lunge * .3)); p.limb((x + 7, top + 6), arm, 4.4, 2.8, S["fur"]); p.oval(arm[0] + .8, arm[1], 1.8, 1.6, S["cream"])
    sq_head(p, x + 9, top - 1, .25 if a == "hurt" else 0, 0 if (a == "hurt" or a == "idle" and i == n - 1) else 1, a == "attack" and 0 < i < n - 1, .7 if a == "hurt" else 0)
    im = p.small(); X, Y = p.at(x + 2, top + 9); return mark(outline(im), int(X / Z), int(Y / Z))


# ------------------------------------------------------------------ the mole: a velvet sack with a pink star of a nose and two spades for hands

MO = dict(fur=C("5e4e5e"), li=C("83707f"), dk=C("3f3442"), pink=C("e89a96"), pk2=C("b96a70"), claw=C("f6ead2"))


def mole(a, i, n):
    S = MO; p = Pen(56, 36, .84, 2.0); w = i / n * math.tau; s, c = math.sin(w), math.cos(w); b = 0; tilt = 0; sq = 0; hx = 0; reach = [(47, 51), (44, 51)]; back = [(18, G - 1), (22, G - 1)]; mouth = 0; eye = 1
    if a == "idle": b = (1 - c) * .4
    elif a == "run": reach = [(46 + c * 5, 51 - max(0, -s) * 4), (44 - c * 5, 51 - max(0, s) * 4)]; back = [(19 - c * 4, G - 1 - max(0, s) * 2.5), (21 + c * 4, G - 1 - max(0, -s) * 2.5)]; b = abs(s) * -.8
    elif a == "jump": tilt = -.22; reach = [(52, 38), (48, 40)]; back = [(13, 52), (17, 53)]; b = -2
    elif a == "fall": tilt = .1; reach = [(51, 46 + s), (47, 48 - s)]; back = [(14, 49), (19, 50)]; b = -2
    elif a == "land": sq = [3, 2.2, 1, .3][i]
    elif a == "attack": k = [(34, 34), (52, 36), (57, 45), (50, 51)][i]; reach = [k, (42, 51)]; hx = [0, 2, 3, 1][i]; mouth = i in (1, 2)
    elif a == "dig": reach = [(52 + c * 5, 44 + s * 6), (52 - c * 5, 44 - s * 6)]; hx = 2 + s; b = s * .8
    elif a == "hurt": tilt = .15; b = 1.5; eye = 0; mouth = 1
    y = 43 + b + sq
    def spade(sh, f, far): col = S["dk"] if far else S["fur"]; pk = S["pk2"] if far else S["pink"]; p.limb(sh, f, 6.4, 5, col); u = math.atan2(f[1] - sh[1], f[0] - sh[0]); p.oval(f[0], f[1], 4.0, 3.3, pk); [p.limb((f[0] + math.cos(u + t) * 3, f[1] + math.sin(u + t) * 2.6), (f[0] + math.cos(u + t * .8) * 7, f[1] + math.sin(u + t * .8) * 6), 2.0, .9, mul(S["claw"], .75) if far else S["claw"]) for t in (-.65, -.1, .45)]
    p.limb((12, y + 3), (5, y + 1 + s * 1.2), 2.4, 1.5, S["pk2"]); [p.oval(x, z, 3.6, 1.7, S["pk2"]) for x, z in back[1:]]; spade((36 + hx, y + 3), reach[1], True)
    P = lambda t: (14 + 28 * t + hx * t, y + (t - .4) * 26 * math.tan(tilt) - math.sin(t * math.pi) * 2.4)
    p.curve([P(0), P(.33), P(.66), P(1)], [13 + sq * .4, 21 - sq * 1.2, 20 - sq * 1.2, 13], S["fur"]); p.curve([(P(.1)[0], P(.1)[1] - 5), (P(.4)[0], P(.4)[1] - 7.6 + sq * .5), (P(.75)[0], P(.75)[1] - 6.4 + sq * .5)], [2, 3.2, 2.2], S["li"]); p.curve([(P(.15)[0], P(.15)[1] + 6), (P(.6)[0], P(.6)[1] + 7.6)], [2.4, 3], S["dk"])
    nose = (P(1)[0] + 9.5, P(1)[1] + 1.5 + 12 * math.tan(tilt)); p.limb(P(1), nose, 12, 5, S["fur"]); p.limb((P(1)[0] + 2, P(1)[1] + 4), (nose[0] - 1, nose[1] + 1.6), 3, 2, S["li"])
    if mouth: p.poly([(nose[0] - 5, nose[1] + 2.4), (nose[0], nose[1] + 2), (nose[0] - 2.6, nose[1] + 5.4)], C("7a2430")); p.poly([(nose[0] - 2.4, nose[1] + 2), (nose[0] - 1.2, nose[1] + 2), (nose[0] - 1.8, nose[1] + 3.9)], WHITE)
    for t in range(6): u = t / 6 * math.tau + (w * .3 if a != "hurt" else 0); p.oval(nose[0] + 1.6 + math.cos(u) * 2.2, nose[1] + math.sin(u) * 2.4, 1.15, 1.15, S["pink"])
    p.oval(nose[0] + 1.6, nose[1], 1.4, 1.4, S["pk2"]); e = (P(1)[0] + 2.4, P(1)[1] - 2.6 + 3 * math.tan(tilt))
    if eye: p.oval(e[0], e[1], 1.35, 1.35, INK); p.oval(e[0] + .4, e[1] - .5, .55, .55, WHITE)
    else: p.line((e[0] - 1.8, e[1]), (e[0] + 1.8, e[1] + .4), 1.1, INK)
    p.oval(back[0][0], back[0][1], 4.2, 1.9, S["pink"]); spade((35 + hx, y + 4), reach[0], False)
    im = p.small(); X, Y = p.at(P(.55)[0], P(.55)[1] - 1); return mark(outline(im), int(X / Z), int(Y / Z))


# ------------------------------------------------------------------ the fish: a quick pike-like hunter, light below, dark above

FI = dict(back=C("22707e"), fur=C("35a5a4"), li=C("7fdccb"), belly=C("eef7dc"), fin=C("e88a4a"), fin2=C("b85a34"), band=C("1e5a6a"))


def fish(a, i, n):
    S = FI; W, H = 60, 36; p = Pen(W, H, 1.0, 0.0, 0.0); w = i / n * math.tau; s = math.sin; base = G - 12   # the body lies low in the frame, so on land it lies on the ground
    amp = {"idle": 1.1, "swim": 2.6, "run": 2.0, "flop": 3.4, "attack": 2.4, "hurt": 1.4}.get(a, 1.4); land = a in ("run", "flop", "idle", "land", "hurt") and a != "swim"
    y0 = base; bend = lambda t: y0 + s(w - t * 3.0) * amp * (t ** 1.4) + ((-1) ** i * 2.6 * (abs(t - .45) * 2) if a == "flop" else 0)
    X = lambda t: 50 - t * 38                                       # t: 0 the nose, 1 the root of the tail
    prof = lambda t: 2.0 + 6.4 * math.sin(min(1, t * 1.25 + .08) * math.pi * .94) ** .75 if t < .74 else 3.6 - (t - .74) * 5
    R = [t / 40 for t in range(41)]
    tb = bend(1.0); tt = bend(1.35); x = X(1.0); f = abs(s(w)) * 1.6
    p.poly([(x + 2, tb - 1), (x - 6, tt - 8 + f), (x - 9.5, tt - 9 + f), (x - 6.4, tt), (x - 9.5, tt + 9 - f), (x - 6, tt + 8 - f), (x + 2, tb + 1)], S["fin"]); p.poly([(x + 1, tb), (x - 7.6, tt - 6 + f), (x - 5.4, tt), (x - 7.6, tt + 6 - f)], S["fin2"])
    p.poly([(X(.34), bend(.34) - 6), (X(.52), bend(.5) - 12.4), (X(.62), bend(.62) - 11.6), (X(.72), bend(.72) - 4)], S["fin"]); [p.line((X(t), bend(t) - 5), (X(t + .07), bend(t) - 11), .8, S["fin2"]) for t in (.45, .55)]
    p.poly([(X(.6), bend(.6) + 5), (X(.74), bend(.74) + 10), (X(.8), bend(.8) + 9), (X(.82), bend(.82) + 2)], S["fin"])
    for t in R: p.oval(X(t), bend(t), 1.6, max(.8, prof(t)), S["fur"])
    for t in R: r = max(.8, prof(t)); p.oval(X(t), bend(t) - r * .62, 1.6, r * .4, S["back"]); p.oval(X(t), bend(t) + r * .6, 1.6, r * .42, S["belly"])
    for t in (.36, .48, .6, .72, .84): r = prof(t); p.poly([(X(t) - .9, bend(t) - r * .9), (X(t) + 1.1, bend(t) - r * .9), (X(t) + .2, bend(t) + r * .35)], S["band"])
    [p.oval(X(t), bend(t) - prof(t) * .1, 1.0, .55, S["li"]) for t in (.3, .42, .54, .66, .78)]
    k = s(w) * 2.4; p.poly([(X(.27), bend(.27) + 2), (X(.46), bend(.4) + 7.6 + k), (X(.5), bend(.42) + 5 + k), (X(.36), bend(.36) + .6)], S["fin"])
    p.d.arc([*p.at(X(.24) - 3, bend(.24) - 5), *p.at(X(.24) + 2.4, bend(.24) + 5.4)], 100, 260, fill=S["band"], width=int(1.1 * Z))
    m = 3.4 if a == "attack" and i in (1, 2) else (1.6 if a == "hurt" else 0)
    if m: p.poly([(X(.12), bend(0) + 1), (X(-.03), bend(0) - .4), (X(-.01), bend(0) + 1 + m), (X(.08), bend(0) + 2 + m)], C("7a2430")); [p.poly([(X(.0) - q, bend(0)), (X(.0) - q - 1.1, bend(0)), (X(.0) - q - .5, bend(0) + 1.7)], WHITE) for q in (0, 1.9)]
    else: p.line((X(.0) + 1, bend(0) + 1.2), (X(.12), bend(.1) + 2), .9, S["band"])
    e = (X(.13), bend(.13) - 1.8); p.oval(e[0], e[1], 2.2, 2.2, C("ffe08a")); p.oval(e[0] + .3, e[1], 1.35, 1.5, INK if a != "hurt" else S["back"]); p.oval(e[0] + .8, e[1] - .8, .55, .55, WHITE)
    im = p.small(); return mark(outline(im), int(X(.3)), int(H - G + bend(.3) - 1))


FRAMES = {
    "fox": (lambda a, i, n: fox(pose({"dash": "jump"}.get(a, a), 2 + i % 2 if a == "dash" else i, n) | (dict(hip=(18, 35), sh=(39, 36), head=(49.5, 29.5), hinds=((6, 50 + i % 2), (9, 51)), fores=((56, 48 - i % 2), (59, 46)), ears=.8, tail=1.5 - i % 2, tilt=0) if a == "dash" else {})),
            {"idle": 6, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 5, "hurt": 4, "dash": 4, "transform_intro": 6}),
    "tiger": (lambda a, i, n: tiger(pose(a, i, n)), {"idle": 6, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 5, "cut": 5, "hurt": 4, "climb": 8, "transform_intro": 6}),
    "squirrel": (squirrel, {"idle": 6, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "glide": 4, "transform_intro": 6}),
    "mole": (mole, {"idle": 6, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "dig": 6, "transform_intro": 6}),
    "fish": (fish, {"idle": 6, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "swim": 8, "flop": 4, "transform_intro": 6}),
}

if __name__ == "__main__":
    for k in sys.argv[1:] or FRAMES:
        fn, anims = FRAMES[k]
        for a, n in anims.items(): save(sheet([fn("idle" if a == "transform_intro" else a, i, n) for i in range(n)]), "%s/%s.png" % (k, a))
