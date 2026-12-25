#!/usr/bin/env python3
"""The she-wolf of the hunt (140x92, feet at the lower edge), her cub, and what they leave behind."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline, bone
from prologue_art import save, sheet
from outpost_art import new

R = random.Random(12)
FUR, DK, LI, BELLY = C("4d5468"), C("2f3446"), C("7b849c"), C("b9c0cc")


def wolf(anim, i, n, W, H, s, pup=False):
    im, d = new(W, H); a = i / n * math.tau; gy = H - 3
    fur, dk, li, belly = (FUR, DK, LI, BELLY) if not pup else (C("8c93a6"), C("646b80"), C("b8bfce"), C("e2e6ec"))
    X = lambda x: x * s + (W - 52 * s) / 2; Y = lambda y: gy - (32 - y) * s
    by, hx, hy, op, tail, legs = 17.0, 39.5, 10.0, 0.0, 0.0, [(0, 0)] * 4
    if anim in ("idle", "lie"): b = [0, 0, .5, .5, .8, .5][i % 6]; by += b; hy += b * 1.3
    if anim == "run":
        legs = [(8 * math.cos(a + o), 5.5 * max(0, -math.sin(a + o))) for o in (0, .7, math.pi, math.pi + .7)]; by -= 1.4 * math.sin(a * 2); hy += 2 - math.sin(a * 2); tail = -2
    if anim == "windup": by += 4; hx -= 2; hy += 8; legs = [(-3, 0), (-3, 0), (4, 0), (4, 0)]; op = 1.5; tail = 2 + (i % 2)
    if anim == "leap": by -= 1; hx += 4; hy += 1; op = 4.5; legs = [(-10, 4), (-9, 2), (9, 7), (10, 6)]; tail = -3 + i
    if anim == "bite": by += [1, 0, 0, 1][i]; hx += [-2, 7, 8, 3][i]; hy += [2, 4, 4, 3][i]; op = [5, 4, 0, 0][i]; legs = [(-3, 0), (-4, 0), (3, 0), (5, 0)]
    if anim == "howl": hx -= 1; hy -= 5 + (i % 2) * .6; op = 3
    if anim == "hurt": hx -= 4; hy += 5; by += 2; legs = [(2, 0), (1, 0), (-2, 0), (-3, 0)]
    lie = anim == "lie"
    if lie: by += 9; hy += 13
    th = lambda q: max(2, round(q * s))
    base = [13, 17, 31, 35]
    if lie:
        for x0, x1, c in ((17, 8, dk), (33, 44, dk), (31, 42, fur)): bone(d, (X(x0), Y(28)), (X(x1), Y(30.5)), th(3), c)
    else:
        for q in (1, 3, 0, 2):
            col = dk if q in (1, 3) else fur; x = base[q]; fx, fy = x + legs[q][0], 32 - legs[q][1]
            kx, ky = (x + fx) / 2 + (-3 if q < 2 else 1.6), (by + 3 + fy) / 2 + .5
            bone(d, (X(x), Y(by + 3)), (X(kx), Y(ky)), th(5.4 if q < 2 else 4.4), col); bone(d, (X(kx), Y(ky)), (X(fx), Y(fy - 1)), th(2.8), col)
            d.rounded_rectangle([X(fx - 1.4), Y(fy - 1.8), X(fx + 3), Y(fy)], 2, fill=col)
            if not pup:
                for t in (0.6, 1.7, 2.8): d.line([X(fx + t), Y(fy - .6), X(fx + t), Y(fy)], fill=belly)
    t = math.sin(a) * 1.6 + tail
    d.polygon([(X(12), Y(by - 4)), (X(5), Y(by - 5 + t)), (X(-1), Y(by + 1 + t)), (X(-3), Y(by + 6 + t)), (X(3), Y(by + 5 + t)), (X(11), Y(by + 3))], fill=dk)
    d.polygon([(X(-1), Y(by + 1 + t)), (X(2), Y(by + 1 + t)), (X(1), Y(by + 5 + t)), (X(-3), Y(by + 6 + t))], fill=li)
    d.rounded_rectangle([X(9), Y(by - 6), X(37), Y(by + 6)], round(6 * s), fill=fur)
    d.polygon([(X(12), Y(by + 3)), (X(34), Y(by + 3)), (X(31), Y(by + 7)), (X(16), Y(by + 6))], fill=belly if not lie else li)
    # the mane, tuft by tuft
    d.polygon([(X(25), Y(by - 7)), (X(hx - 1), Y(hy - 6)), (X(hx + 2), Y(hy + 6)), (X(33), Y(by + 9)), (X(26), Y(by + 5))], fill=li)
    if not pup:
        for q in range(9):
            x, y = 24 + q * 1.7, by - 6 - q * .75
            d.polygon([(X(x), Y(y + 2)), (X(x - 3.2), Y(y - 3)), (X(x + 2), Y(y + .5))], fill=dk if q % 2 else mul(fur, .85))
        for q in range(4): x = 28 + q * 2; d.polygon([(X(x), Y(by + 4 + q * .4)), (X(x + .4), Y(by + 10)), (X(x + 2), Y(by + 4))], fill=belly)
        for x in range(12, 30, 3): d.line([X(x), Y(by - 2 + x % 2), X(x - 1.8), Y(by + x % 2)], fill=mul(fur, .78), width=2)
        d.line([X(19), Y(by - 4), X(23), Y(by + 1)], fill=C("b98a86"), width=2); d.line([X(22), Y(by - 4), X(25), Y(by)], fill=C("b98a86"), width=2)      # old scars
    d.line([X(12), Y(by - 6), X(27), Y(by - 7)], fill=dk, width=th(1.6))
    up = -.75 if anim == "howl" else 0
    def H2(x, y):
        c, q = math.cos(up), math.sin(up); return (X(hx + x * c - y * q), Y(hy + x * q + y * c))
    d.polygon([H2(-1, 4), H2(9, 4 + op), H2(7, 6 + op), H2(-2, 7)], fill=belly)
    if op: d.polygon([H2(1, 3), H2(9, 3), H2(8, 4 + op * .8), H2(1, 5)], fill=C("7a2430"))
    c = H2(-1, 0); r = 5.4 * s; d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=fur)
    d.polygon([H2(1, -2.5), H2(10.5, .8), H2(11.5, 3), H2(1, 4.4)], fill=li); d.polygon([H2(1, -2.5), H2(10.5, .8), H2(6, 1)], fill=fur)
    e = H2(11, 1.4); d.ellipse([e[0] - s, e[1] - s, e[0] + s, e[1] + s], fill=C("1c1420"))
    if op:
        for q in (3, 5.5, 8.5): p0 = H2(q, 3.6); p1 = H2(q + .6, 5.6); d.line([p0, p1], fill=C("ffffff"), width=max(1, round(s * .6)))
    for o, col in ((-5.5, dk), (-1.5, fur)):
        d.polygon([H2(o - 2.4, -3), H2(o - 1.6, -10.5), H2(o + 3, -4)], fill=col)
        if o > -3: d.polygon([H2(o - 1.2, -4), H2(o - 1, -8.6), H2(o + 1.6, -4.4)], fill=C("b98a86"))
    e = H2(2.4, -1)
    if anim in ("hurt", "lie", "howl"): d.line([H2(1.2, -1), H2(3.8, -.6)], fill=C("1c1420"), width=max(1, round(s * .6)))
    else: d.ellipse([e[0] - s * .9, e[1] - s * .9, e[0] + s * .9, e[1] + s * .7], fill=C("ffd24a")); d.point((round(e[0]), round(e[1])), fill=C("1c1420"))
    if pup:      # the cord with the shard round his neck
        d.line([H2(-5, 5), H2(0, 7)], fill=C("7a4a30")); q = H2(-1, 8); d.rectangle([q[0] - 1, q[1] - 1, q[0] + 1, q[1] + 1], fill=C("ff5a4a"))
    return outline(im)


def paw():
    im, d = new(18, 9); c = C("1e1820", 150); d.ellipse([5, 3, 12, 8], fill=c)
    for x, y in ((2, 2), (6, 0), (10, 0), (14, 2)): d.ellipse([x, y, x + 2, y + 2], fill=c)
    return im


def covered():
    im, d = new(58, 18); c = C("8a4a44")
    d.polygon([(2, 17), (5, 10), (13, 6), (20, 9), (34, 7), (46, 10), (54, 17)], fill=c); d.polygon([(5, 10), (13, 6), (16, 17), (2, 17)], fill=mul(c, 1.2)); d.line([22, 10, 24, 16], fill=mul(c, .7)); d.line([36, 9, 38, 16], fill=mul(c, .7))
    d.rectangle([52, 13, 57, 17], fill=C("4a3026")); d.ellipse([28, 2, 32, 6], fill=C("f0e6c0")); d.ellipse([33, 3, 36, 6], fill=C("e8a0b0")); d.line([30, 6, 31, 9], fill=C("4f8a5a"))
    return outline(im)


def nest():
    im, d = new(96, 22)
    for _ in range(190):
        x = R.gauss(48, 20); y = 21 - R.random() * 13 * max(0, 1 - ((x - 48) / 48) ** 2); q = R.uniform(-9, 9); d.line([x - q, y + R.uniform(-1, 2), x + q, y], fill=C(R.choice(("a88a4c", "c9a85e", "80683a", "dcc27c"))))
    d.polygon([(30, 20), (34, 11), (52, 9), (66, 13), (70, 20)], fill=C("4f7f8a")); d.line([34, 11, 52, 9, 66, 13], fill=C("8ab8bd")); d.line([44, 12, 47, 20], fill=C("3a606a"))
    return outline(im)


def bones():
    im, d = new(34, 12)
    for a, b in (((3, 9), (18, 6)), ((10, 10), (28, 8)), ((20, 4), (30, 10))): d.line([a, b], fill=C("e6dcc4"), width=2); [d.ellipse([p[0] - 2, p[1] - 2, p[0] + 1, p[1] + 1], fill=C("e6dcc4")) for p in (a, b)]
    return outline(im)


def sapling(k=0):
    """The wizard's tree after one, two and three shards"""
    W, H = ((40, 48), (72, 92), (112, 140))[k]; im, d = new(W, H); q = random.Random(5 + k); c0 = W // 2
    d.ellipse([c0 - 12 - k * 4, H - 6, c0 + 12 + k * 4, H + 6], fill=C("5a4030")); w, top = (3, 7, 12)[k], (22, 40, 58)[k]
    d.polygon([(c0 - w * .8, H - 3), (c0 + w * .8, H - 3), (c0 + w * .35, top), (c0 - w * .35, top)], fill=C("7a5234")); d.line([c0 - w * .3, H - 4, c0 - w * .15, top], fill=C("a87a4c"), width=max(1, k))
    tips = [((20, 16, 7), (28, 20, 5), (14, 14, 5)), ((36, 24, 15), (16, 36, 10), (56, 34, 11), (28, 14, 9)), ((56, 32, 24), (24, 52, 15), (88, 50, 16), (36, 26, 14), (78, 24, 15))][k]
    for x, y, r in tips: d.line([c0, top + 12 + k * 6, x, y], fill=C("7a5234"), width=2 + k)
    for x, y, r in tips: d.ellipse([x - r, y - r * .85, x + r, y + r * .85], fill=C("2f8a62"))
    for x, y, r in tips:
        d.ellipse([x - r * .85, y - r * .85, x + r * .55, y + r * .4], fill=C("4fae7a"))
        for _ in range(int(r * 1.6)):
            a, m = q.random() * math.tau, q.random() ** .5 * r * .85; lx, ly = x + math.cos(a) * m, y + math.sin(a) * m * .8; d.line([lx, ly, lx + 2, ly - 1], fill=C(q.choice(("8ff0b8", "6cd096", "c8ffd8", "3f9a6c"))))
    for i in range(k + 1):
        y = H - 14 - i * (10 + k * 4); d.polygon([(c0, y - 3), (c0 + 2, y), (c0, y + 4), (c0 - 2, y)], fill=C("ff6a55"))
    return outline(im)


def shard():
    im, d = new(14, 18); d.arc([2, -4, 11, 8], 0, 180, fill=C("7a4a30")); d.polygon([(4, 7), (10, 6), (11, 11), (7, 16), (3, 11)], fill=C("ff5a4a")); d.line([5, 8, 7, 14], fill=C("ffc0a0")); return outline(im)


if __name__ == "__main__":
    N = {"idle": 6, "run": 8, "windup": 3, "leap": 2, "bite": 4, "howl": 4, "hurt": 2, "lie": 6}
    for a, n in N.items(): save(sheet([wolf(a, i, n, 140, 92, 2.1) for i in range(n)]), "enemies/she_wolf/%s.png" % a)
    for a in ("idle", "run"): save(sheet([wolf(a, i, N[a], 40, 28, .62, True) for i in range(N[a])]), "npcs/wolf_cub/%s.png" % a)
    for k in range(3): save(sapling(k), "objects/wizard_tree_%d.png" % k)
    for f in (paw, covered, nest, bones, shard): save(f(), "objects/%s.png" % {"covered": "covered_man", "paw": "paw_print", "nest": "wolf_nest", "shard": "pendant_shard"}.get(f.__name__, f.__name__))
