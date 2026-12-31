#!/usr/bin/env python3
"""The stone giant of the DLC: a hill that stood up. Boulders, violet light in the cracks, moss and small pines on
its shoulders, a smooth mask of stone for a face. Behind the mask is the spirit: the heart. Faces the viewer."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save, sheet
from outpost_art import new
import golem_art as GA

HI, S, DK, DD = C("a8a4b4"), C("767284"), C("514d60"), C("2a2734")
GLOW, CORE, VIO = C("b45cff"), C("f6e2ff"), C("6a2fa0")
MOSS, MOSS2, PINE, PINE2 = C("6f8f52"), C("4c6a42"), C("2f6a52"), C("1f4a40")


def rock(d, x, y, rx, ry, seed, k=1.0, turn=0.0, n=10):
    """a big boulder: light from above, two shades below, chips"""
    q = random.Random(seed); p = []
    for i in range(n): a = i / n * math.tau + turn + q.uniform(-.14, .14); r = q.uniform(.88, 1.06); p.append((x + math.cos(a) * rx * r, y + math.sin(a) * ry * r))
    d.polygon(p, fill=DD); g = [(x + (a - x) * .955, y + (b - y) * .955) for a, b in p]; d.polygon(g, fill=mul(S, k))
    low = sorted([v for v in g if v[1] > y - ry * .05], key=lambda v: v[0]); mid = [(x + rx * .62, y + ry * .2), (x + rx * .1, y + ry * .42), (x - rx * .6, y + ry * .22)]
    if len(low) > 1: d.polygon(low + mid, fill=mul(DK, k))
    top = sorted([v for v in g if v[1] < y - ry * .1], key=lambda v: v[0])
    if len(top) > 1: d.polygon(top + [(x + rx * .5, y - ry * .38), (x - rx * .1, y - ry * .5), (x - rx * .6, y - ry * .25)], fill=mul(HI, k))
    for _ in range(int(rx * ry / 130)): u, v = x + q.uniform(-.65, .65) * rx, y + q.uniform(-.55, .65) * ry; l = q.randint(2, 6); d.line([(u, v), (u + l, v + q.randint(-1, 2))], fill=mul(DK if v < y else DD, k))


def crack(d, pts, w=3): d.line(pts, fill=VIO, width=w + 2); d.line(pts, fill=GLOW, width=w); d.line(pts, fill=CORE, width=max(1, w - 2))


def moss(d, x0, x1, y, seed, drop=6):
    q = random.Random(seed); x = x0
    while x < x1: h = q.randint(5, 9); d.ellipse([x, y(x) - h * .5, x + q.randint(8, 13), y(x) + h], fill=MOSS if q.random() > .35 else MOSS2); (d.line([x + 4, y(x) + 3, x + 4, y(x) + 5 + q.randint(0, drop)], fill=MOSS2) if q.random() > .5 else None); x += q.randint(5, 8)


def pine(d, x, y, h):
    d.rectangle([x - 1, y - h * .3, x + 1, y + 2], fill=C("5a3e2c"))
    for i in range(4): t = i / 4; w = h * (.34 - t * .26); yy = y - h * .15 - t * h * .72; d.polygon([(x - w, yy), (x, yy - h * .36), (x + w, yy)], fill=PINE2); d.polygon([(x - w * .8, yy - 1), (x, yy - h * .36), (x + w * .1, yy - 2)], fill=PINE)


def body():
    """chest and shoulders, 520 x 340: the ribs are arches of stone, the light burns behind them"""
    im, d = new(520, 340); X = 260
    d.ellipse([X - 96, 92, X + 96, 300], fill=C("1c1726")); d.ellipse([X - 62, 120, X + 62, 262], fill=C("33195a")); d.ellipse([X - 40, 140, X + 40, 236], fill=C("5a2a8c"))
    for sd in (-1, 1):
        rock(d, X + sd * 176, 128, 74, 60, 11 if sd < 0 else 12, .92); rock(d, X + sd * 112, 112, 52, 46, 13 if sd < 0 else 14, .84); rock(d, X + sd * 128, 246, 56, 74, 15 if sd < 0 else 16, .74)
        for i in range(4):          # ribs
            y = 150 + i * 36; w = 92 - i * 6
            d.line([(X + sd * w, y - 10), (X + sd * w * .62, y + 10), (X + sd * 12, y + 14)], fill=DD, width=22); d.line([(X + sd * w, y - 11), (X + sd * w * .62, y + 9), (X + sd * 13, y + 13)], fill=mul(S, .9), width=17); d.line([(X + sd * w, y - 16), (X + sd * w * .62, y + 4), (X + sd * 14, y + 8)], fill=mul(HI, .92), width=5)
    for i in range(6): rock(d, X, 122 + i * 34, 17, 15, 40 + i, 1.0 - i * .04, n=7)
    crack(d, [(X - 196, 92), (X - 176, 122), (X - 186, 158)]); crack(d, [(X + 160, 90), (X + 190, 126), (X + 172, 164)]); crack(d, [(X - 120, 214), (X - 138, 252), (X - 124, 296)], 2); crack(d, [(X + 122, 220), (X + 140, 262)], 2)
    for sd, a, b in ((-1, X - 238, X - 84), (1, X + 84, X + 236)): c = X + sd * 168; moss(d, a, b, lambda x, c=c: 72 + ((x - c) / 74) ** 2 * 30, 5 + sd, 12)
    for x, y, h in ((X - 214, 84, 54), (X - 186, 72, 74), (X - 148, 74, 46), (X + 150, 74, 62), (X + 188, 72, 44), (X + 214, 84, 66)): pine(d, x, y, h)
    im = outline(im)
    # it comes out of the dark below
    px = im.load()
    for y in range(230, 340):
        k = 1 - (y - 230) / 110
        for x in range(520):
            r, g, b, a = px[x, y]
            if a and (x * 7 + y * 13) % 16 / 16 > k: px[x, y] = (22, 18, 32, a)
    return im


def head(i):
    """0 the mask is closed, 1 it opens, 2 wide open with the heart in it, 3 the same, hurt. 190 x 180, the chin near the lower edge"""
    im, d = new(190, 180); X, Y = 95, 92; o = [0, 10, 24, 24][i]; q = random.Random(3)
    for sd in (-1, 1):       # stone antlers: broken trees of rock
        base = (X + sd * 40, Y - 52); tip = (X + sd * 70, Y - 86); d.line([base, (X + sd * 62, Y - 62), tip], fill=DD, width=15); d.line([base, (X + sd * 62, Y - 62), tip], fill=S, width=10); d.line([(X + sd * 60, Y - 62), (X + sd * 84, Y - 66)], fill=DD, width=10); d.line([(X + sd * 60, Y - 62), (X + sd * 83, Y - 66)], fill=mul(S, .85), width=6); d.line([(base[0], base[1] - 3), (X + sd * 60, Y - 66), (tip[0] - sd * 2, tip[1])], fill=HI, width=2)
    rock(d, X, Y - 4, 70, 72, 21, .72); rock(d, X, Y + 58, 46, 22, 22, .8)        # the skull and the jaw behind the mask
    if i:
        d.ellipse([X - 46, Y - 50, X + 46, Y + 52], fill=C("160f20")); r = 30 + (2 if i == 3 else 0)
        for k, c in ((1.35, "33195a"), (1.1, "6a2fa0"), (.86, "b45cff" if i < 3 else "ffffff"), (.5, "f6e2ff")): e = r * k * (.55 if i == 1 else 1); d.polygon([(X + math.cos(a / 12 * math.tau) * e * (1 if a % 2 else .78), Y + math.sin(a / 12 * math.tau) * e * 1.12 * (1 if a % 2 else .78)) for a in range(12)], fill=C(c))
    for sd in (-1, 1):       # two halves of the mask
        ox = sd * o; oy = o * .2; p = lambda x, y: (X + ox + sd * x, Y + oy + y)
        half = [p(0, -64), p(28, -62), p(50, -44), p(57, -12), p(50, 24), p(32, 50), p(14, 64), p(0, 68)]; d.polygon(half, fill=DD); inn = [p(1, -61), p(27, -59), p(47, -42), p(53, -12), p(47, 22), p(30, 47), p(13, 60), p(1, 64)]; d.polygon(inn, fill=mul(HI, .96 if sd < 0 else .84))
        d.polygon([p(1, 26), p(38, 20), p(46, 24), p(30, 47), p(13, 60), p(1, 64)], fill=mul(S, 1.02 if sd < 0 else .9)); d.polygon([p(6, -30), p(44, -36), p(48, -26), p(8, -20)], fill=mul(S, .9))   # brow
        d.polygon([p(10, -18), p(40, -24), p(38, -8), p(16, -6)], fill=DD); e = [p(17, -15), p(34, -19), p(32, -11), p(19, -10)]
        if i < 2: d.polygon(e, fill=GLOW); d.polygon([p(23, -15), p(30, -17), p(29, -13), p(24, -12)], fill=CORE)
        d.polygon([p(0, -14), p(6, -14), p(9, 14), p(0, 18)], fill=mul(S, .95)); d.line([p(3, 38), p(24, 34)], fill=DD, width=3); d.line([p(8, 34), p(8, 43)], fill=DD, width=2); d.line([p(17, 33), p(17, 41)], fill=DD, width=2)
        for _ in range(9): u, v = q.randint(8, 44), q.randint(-52, 50); d.line([p(u, v), p(u + q.randint(-5, 5), v + q.randint(2, 7))], fill=mul(S, .8))
    crack(d, [(X - o - 34, Y - 56 + o * .2), (X - o - 22, Y - 30), (X - o - 30, Y - 4), (X - o - 16, Y + 22)], 2)
    if i == 0: d.line([(X, Y - 62), (X, Y + 64)], fill=DD, width=1)
    moss(d, X - 52, X + 44, lambda x: Y - 70 + ((x - X) / 50) ** 2 * 18, 9, 4); return outline(im)


def fist(i):
    """0 whole, 1 cracked, 2 broken. 132 x 112, knuckles down: it falls like a hammer"""
    im, d = new(132, 112); X = 66; k = 1.0
    rock(d, X, 26, 34, 24, 31, .8); rock(d, X, 56, 56, 38, 32, .98)
    for j in range(4): rock(d, X - 40 + j * 26.5, 84 - (j in (1, 2)) * -3, 15.5, 21, 50 + j, 1.02 - j * .04, n=8)
    rock(d, X - 48, 58, 14, 24, 60, .9, n=8)
    crack(d, [(X - 6, 18), (X + 6, 36), (X - 4, 54)], 2)
    if i: crack(d, [(X - 38, 40), (X - 22, 54), (X - 30, 74), (X - 18, 92)], 3); crack(d, [(X + 40, 38), (X + 24, 56), (X + 32, 78)], 3); crack(d, [(X - 4, 54), (X + 10, 70), (X + 4, 96)], 2)
    if i == 2: d.polygon([(X + 4, 30), (X + 26, 42), (X + 14, 62), (X - 8, 54)], fill=C("1c1726")); d.polygon([(X + 8, 36), (X + 20, 44), (X + 12, 56), (X - 1, 50)], fill=GLOW); d.polygon([(X + 9, 42), (X + 15, 46), (X + 10, 51), (X + 4, 48)], fill=CORE)
    moss(d, X - 26, X + 24, lambda x: 4 + ((x - X) / 30) ** 2 * 8, 8, 5); return outline(im)


def arm(k):
    im, d = new(70, 62); rock(d, 35, 31, 31, 27, 80 + k, .82 + k * .06); crack(d, [(26, 14), (36, 30), (28, 46)], 2); return outline(im)


def crystal(k):
    q = random.Random(k); im, d = new(30, 64); d.polygon([(15, 63), (4, 34), (9, 6), (17, 1), (25, 12), (26, 36)], fill=VIO); d.polygon([(15, 58), (9, 34), (12, 9), (17, 4), (19, 34)], fill=GLOW); d.polygon([(15, 40), (13, 28), (15, 12), (17, 28)], fill=CORE); return outline(im)


def seal(i):
    """a seal of the summoning: a ring of stones around a violet heart. 0 whole, 1 cracked, 2 broken"""
    im, d = new(96, 104)
    d.polygon([(20, 103), (28, 86), (68, 86), (76, 103)], fill=DD); d.polygon([(23, 102), (30, 88), (66, 88), (73, 102)], fill=S); d.polygon([(30, 88), (66, 88), (63, 92), (32, 92)], fill=HI)
    if i < 2:
        for k, c in ((1.0, "33195a"), (.8, "6a2fa0"), (.6, "b45cff"), (.32, "f6e2ff")): d.polygon([(48 + math.cos((a + .5) / 12 * math.tau) * 28 * k * (1 if a % 2 else .76), 46 + math.sin((a + .5) / 12 * math.tau) * 34 * k * (1 if a % 2 else .76)) for a in range(12)], fill=C(c))
    n = 9
    for a in range(n):
        if i == 2 and a not in (4, 5): continue
        u = a / n * math.tau - math.pi / 2; rock(d, 48 + math.cos(u) * 36, 46 + math.sin(u) * 40, 10, 9, 90 + a, .95, u, n=7)
    if i == 1: crack(d, [(34, 24), (46, 42), (38, 60), (52, 74)], 2); crack(d, [(62, 28), (50, 46)], 2)
    return outline(im)


def mask():
    im, d = new(28, 30); d.polygon([(4, 5), (14, 1), (24, 5), (25, 16), (14, 28), (3, 16)], fill=C("e8e4ee")); d.polygon([(14, 1), (24, 5), (25, 16), (14, 28)], fill=C("c4bccf")); d.polygon([(6, 11), (12, 12), (11, 15), (7, 15)], fill=DD); d.polygon([(22, 11), (16, 12), (17, 15), (21, 15)], fill=DD); d.line([(10, 21), (18, 21)], fill=DK); d.line([(8, 3), (10, 9)], fill=GLOW); return outline(im)


if __name__ == "__main__":
    save(body(), "enemies/giant/body.png"); save(sheet([head(i) for i in range(4)]), "enemies/giant/head.png"); save(sheet([fist(i) for i in range(3)]), "enemies/giant/fist.png"); save(sheet([arm(i) for i in range(3)]), "enemies/giant/arm.png")
    save(sheet([crystal(i) for i in range(2)]), "enemies/giant/crystal.png"); save(sheet([seal(i) for i in range(3)]), "objects/seal.png"); save(mask(), "objects/necro_mask.png")
