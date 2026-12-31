#!/usr/bin/env python3
"""Things to stand on and hang from, made for their places: rock shelves, blocks of an avalanche, a tree with a bough for a vine."""
import math, os, random
from PIL import Image, ImageDraw
from people import ROOT, C, mul, outline
from prologue_art import save
from mountains_art import WALL

CAP = {"night": ("f4faff", "b8cfea"), "evening": ("fff0e0", "e0b4ae"), "cave": ("7fd08a", "3f7a55"), "forest": ("b4e098", "4a8c60"), "day": ("b8e070", "5f9a48"), "gold": ("ffd470", "a08a48"), "lair": ("c07a52", "7a3c34"), "heaven": ("d2ea9a", "6fa860")}
ROCK = {"night": [C(x) for x in ("8490b8", "5c6890", "404c74", "2a3358")], "evening": [C(x) for x in ("c49cb0", "946e92", "6c5078", "46345c")], "cave": [C(x) for x in ("8a8698", "625e74", "464256", "2b2836")], "forest": [C(x) for x in ("8c9cb4", "64708c", "4c5878", "303a58")],
        "day": [C(x) for x in ("b4b0a0", "8f8a80", "6c6664", "443c40")], "gold": [C(x) for x in ("b498a4", "8a6c80", "664c68", "402f4c")], "lair": [C(x) for x in ("7c4a44", "5a3034", "3e2028", "1e0f16")], "heaven": [C(x) for x in ("f4eddc", "d2c8b8", "a89ca4", "746880")]}


def shelf(theme, w, seed):
    """a piece of the cliff that sticks out: flat on top, broken below"""
    q = random.Random(seed); H = 50; im = Image.new("RGBA", (w + 6, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); a, b, c, e = ROCK[theme]; x0, x1 = 3, w + 2
    low = [(x0, 9), (x0 + 3, 17)]; n = 6
    for i in range(1, n): t = i / n; low.append((x0 + w * t + q.uniform(-3, 3), 16 + 25 * math.sin(math.pi * t) ** .8 + q.uniform(-5, 5)))
    low += [(x1 - 3, 16), (x1, 9)]; d.polygon([(x0, 6), (x1, 6)] + low[::-1], fill=b); m = w * q.uniform(.45, .62)
    d.polygon([(x0 + m, 8), (x1, 8)] + [p for p in low[::-1] if p[0] > x0 + m] + [(x0 + m - 4, 30)], fill=c)
    for i in range(1, n, 2): x, y = low[i + 1]; d.polygon([(x - 9, 10), (x + 1, 10), (x - 2, y - 6), (x - 7, y - 12)], fill=a if x < x0 + m else b)
    for i in range(3): x = x0 + w * (.22 + .27 * i); d.line([(x, 11), (x + q.uniform(-4, 4), 19), (x + q.uniform(-3, 6), 27)], fill=e, width=1)
    s, sd = [C(v) for v in CAP[theme]]; d.rectangle([x0, 4, x1, 8], fill=s); d.line([x0, 8, x1, 8], fill=sd)
    for x in range(x0, x1 - 3, 4): h = q.choice((1, 2, 3, 5)); d.rectangle([x, 8, x + 3, 8 + h], fill=s if h > 2 else sd)
    return outline(im, C("161a30") if theme != "evening" else C("2a1c38"))


def slab(k):
    """a block of old snow with stones frozen into it, riding down on the avalanche"""
    q = random.Random(60 + k); w = 104; im = Image.new("RGBA", (w + 6, 44), (0, 0, 0, 0)); d = ImageDraw.Draw(im); W, L, M, D = C("ffffff"), C("d4e6f8"), C("9cbce0"), C("6a88b8")
    body = [(4, 6), (w + 1, 5), (w + 3, 15), (w - 6, 29), (w - 24, 34), (w * .55, 38), (26, 34), (9, 25), (3, 14)]; d.polygon(body, fill=L); d.polygon([(w * .5, 14), (w + 2, 12), (w + 3, 15), (w - 6, 29), (w - 24, 34), (w * .55, 38)], fill=M); d.polygon([(9, 25), (26, 34), (w * .55, 38), (w - 24, 34), (w - 6, 29), (w * .6, 30), (30, 28)], fill=D)
    for _ in range(4): x, y = q.randint(14, w - 14), q.randint(16, 28); r = q.randint(3, 6); d.polygon([(x - r, y), (x - 1, y - r), (x + r, y - 1), (x + 2, y + r)], fill=C("4c5878")); d.line([(x - r + 1, y - 1), (x - 1, y - r + 1)], fill=C("8490b8"))
    d.rectangle([4, 4, w + 1, 9], fill=W)
    for x in range(4, w, 6): d.rectangle([x, 9, x + 5, 9 + q.randint(0, 4)], fill=W)
    return outline(im, C("2a3a60"))


class Shift:
    """draws everything a little to the side"""
    def __init__(s, d, x, y): s.d, s.x, s.y = d, x, y
    def _m(s, p): return [(q[0] + s.x, q[1] + s.y) for q in p] if isinstance(p[0], (tuple, list)) else [v + (s.x if i % 2 == 0 else s.y) for i, v in enumerate(p)]
    def __getattr__(s, n): return lambda p, *a, **k: getattr(s.d, n)(s._m(p), *a, **k)


def pillar(theme, w, H, seed):
    """the rock a shelf stands on: it comes up from far below"""
    q = random.Random(seed); im = Image.new("RGBA", (w + 60, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); a, b, c, e = [mul(x, .82) for x in ROCK[theme]]; X = w // 2 + 30; L, R, M = [], [], []; y = 0
    while y < H + 30: t = min(1, y / 420); k = w * .30 + 26 * t; L.append((X - k + q.uniform(-4, 4), y)); R.append((X + k + q.uniform(-4, 4), y)); M.append((X + q.uniform(-6, 7), y)); y += q.randint(16, 34)
    d.polygon(L + M[::-1], fill=b); d.polygon(M + R[::-1], fill=c)
    for (lx, y), (mx, _), (rx, _) in list(zip(L, M, R))[1:]:
        if q.random() < .8: d.polygon([(lx + 3, y), (lx + 10, y - 3), (lx + 8, y + 18)], fill=a)
        if q.random() < .8: d.polygon([(mx + 4, y), (rx - 3, y + 3), (mx + 8, y + 20)], fill=e)
        d.line([(mx, y), (mx + q.uniform(-7, 3), y + 11)], fill=e)
    im = outline(im, C("161a30") if theme != "evening" else C("2a1c38"))
    if H > 200:                      # lost in the haze below
        px = im.load(); hz = C({"night": "5890a4", "evening": "d88c8c", "cave": "1a1828", "forest": "5890a4", "day": "a4d0c0", "gold": "d88c8c", "lair": "3a1418", "heaven": "cfe4f4"}[theme])
        for y in range(H):
            u = max(0, (y - H * .3) / (H * .7)) * .85
            for x in range(im.width):
                if px[x, y][3]: k = round(u * 9 + ((x + y * 3) % 4) * .22) / 9.6; px[x, y] = tuple(round(px[x, y][i] * (1 - k) + hz[i] * k) for i in range(3)) + (255,)
    return im


def net():
    """a rope net thrown over a wolf, pegged to the ground"""
    w, h = 72, 44; im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); top = lambda x: 4 + int(((x - w / 2) / (w / 2)) ** 2 * 26)
    lines = Image.new("RGBA", (w, h), (0, 0, 0, 0)); q = ImageDraw.Draw(lines)
    for k in range(-h, w + h, 9): q.line([k, 0, k + h, h], fill=C("a8845a")); q.line([k, h, k + h, 0], fill=C("d8b888"))
    for x in range(2, w - 2):
        for y in range(top(x), h - 3): im.putpixel((x, y), lines.getpixel((x, y)))
        im.putpixel((x, top(x)), C("e8cc9c")); im.putpixel((x, top(x) + 1), C("8a6a44"))
    for x in (2, w - 7): d.rectangle([x, h - 12, x + 4, h - 1], fill=C("6b4830")); d.line([x, h - 12, x + 4, h - 12], fill=C("b98a5a"))
    return im


def raft(k):
    """logs tied together, floating down the river"""
    q = random.Random(90 + k); w = 104; im = Image.new("RGBA", (w + 6, 44), (0, 0, 0, 0)); d = ImageDraw.Draw(im); a, b, c, e = [C(x) for x in ("b98a5a", "8f6440", "6b4830", "432c24")]
    d.rounded_rectangle([3, 13, w - 5, 24], 4, fill=c); d.rounded_rectangle([4, 4, w + 1, 16], 5, fill=b); d.line([8, 5, w - 4, 5], fill=a, width=2)
    for _ in range(9): x = q.randint(8, w - 20); y = q.randint(8, 21); d.line([x, y, x + q.randint(6, 16), y], fill=e if y > 13 else c)
    for x in (20, 80): d.rectangle([x, 3, x + 4, 24], fill=C("d8b878")); d.line([x + 4, 3, x + 4, 24], fill=C("9a7a48"))
    d.ellipse([w - 8, 5, w + 2, 15], fill=a); d.ellipse([w - 5, 8, w - 1, 12], outline=c)
    for x in range(6, w, 12): d.line([x, 26 + q.randint(0, 2), x + 7, 26], fill=C("d8f0f4"))
    return outline(im, C("2a1c18"))


def lava_slab(k):
    """a crust of cold stone riding on the river of fire: glowing cracks, a hot edge"""
    q = random.Random(80 + k); w = 104; im = Image.new("RGBA", (w + 6, 44), (0, 0, 0, 0)); d = ImageDraw.Draw(im); T, M, D = C("6a4644"), C("452a30"), C("2a161e"); hot, core = C("ff8a2c"), C("ffd35a")
    body = [(4, 6), (w + 1, 5), (w + 3, 13), (w - 8, 25), (w - 28, 28), (w * .5, 32), (24, 28), (9, 22), (3, 13)]; d.polygon(body, fill=M); d.polygon([(w * .5, 12), (w + 2, 11), (w + 3, 13), (w - 8, 25), (w - 28, 28), (w * .5, 32)], fill=D); d.rectangle([4, 4, w + 1, 8], fill=T)
    for x in range(6, w, 9): d.rectangle([x, 4, x + q.randint(2, 6), 5], fill=C("8f625a"))
    for _ in range(4): x = q.randint(12, w - 14); p = [(x, 9), (x + q.randint(-5, 5), 16), (x + q.randint(-7, 7), 25)]; d.line(p, fill=hot, width=2); d.point((round(p[1][0]), round(p[1][1])), fill=core)
    d.line([(9, 23), (24, 29), (w * .5, 33), (w - 28, 29), (w - 8, 26)], fill=hot, width=2); return outline(im, C("160a10"))


def tree(theme):
    GOLD = theme == "evening"
    """grows out of the ravine; its bough holds a vine. The place for the vine: (106, 126)"""
    W, H = 420, 680; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d0 = ImageDraw.Draw(im); d = Shift(d0, 30, 30); q = random.Random(9)
    dk, md, lt, rim = [C(x) for x in (("241c34", "3c3048", "584660", "9cc4c8") if theme == "night" else (("3a2438", "5c3a44", "8c5c50", "ffc890") if GOLD else ("4f3434", "74503e", "9a7048", "e0b77c")))]; L = [C(x) for x in (("1c4450", "2c6460", "438a72", "8cc890") if theme == "night" else (("4a3a48", "74505a", "b07a5a", "f0b86c") if GOLD else ("24583f", "3a7d49", "66ab52", "b4d968")))]; X = 214
    def leaf(x, y, r, n):
        for i in range(n): a = q.uniform(0, math.tau); k = q.uniform(0, 1) ** .6; u, v = x + math.cos(a) * r * k * 1.35, y + math.sin(a) * r * k * .72; s = q.uniform(5, 10); c = L[0] if v > y + r * .2 else (L[1] if v > y - r * .15 else (L[2] if v > y - r * .45 or q.random() < .6 else L[3])); d.ellipse([u - s * 1.2, v - s * .6, u + s * 1.2, v + s * .6], fill=c)
    leaf(X - 10, 42, 74, 190)
    def limb(p, w0, w1):
        n = 60
        for i in range(n + 1):
            t = i / n; k = t * (len(p) - 1); j = min(len(p) - 2, int(k)); f = k - j; x = p[j][0] + (p[j + 1][0] - p[j][0]) * f; y = p[j][1] + (p[j + 1][1] - p[j][1]) * f; r = (w0 + (w1 - w0) * t) / 2; yield x, y, r
    for x, y, r in limb([(X, 120), (170, 104), (120, 92), (70, 88), (26, 76)], 26, 7): d.ellipse([x - r, y - r, x + r, y + r], fill=md)
    for x, y, r in limb([(X, 120), (170, 104), (120, 92), (70, 88), (26, 76)], 26, 7): d.ellipse([x - r, y - r, x + r, y - r * .3], fill=lt)
    for x, y, r in limb([(X, 150), (250, 122), (286, 96)], 18, 6): d.ellipse([x - r, y - r, x + r, y + r], fill=md)
    for y in range(60, H - 30): t = (y - 60) / (H - 90); w = 17 + 9 * t + 26 * max(0, t - .72) ** 1.4 * 3; bend = math.sin(y * .012) * 6; d.line([X - w + bend, y, X + w + bend, y], fill=md); d.line([X - w + bend, y, X - w * .45 + bend, y], fill=lt); d.line([X + w * .4 + bend, y, X + w + bend, y], fill=dk); d.point((round(X - w + bend), y), fill=rim)
    for _ in range(70): y = q.randint(90, H - 60); x = X + q.randint(-15, 14); d.line([x, y, x + q.randint(-2, 2), y + q.randint(10, 30)], fill=dk if q.random() < .7 else lt)
    d.ellipse([X - 8, 236, X + 6, 256], fill=dk); d.ellipse([X - 5, 240, X + 3, 252], fill=C("120e1e"))
    leaf(34, 66, 26, 40); leaf(118, 74, 24, 34); leaf(280, 84, 26, 44); leaf(X + 6, 30, 48, 90)
    for a in (-6, 0, 6): d.arc([70 + a, 84, 82 + a, 102], 0, 360, fill=C("5a8f4a"), width=2)      # the vine is wound round the bough
    return outline(im, C("120e20"))


if __name__ == "__main__":
    for t in ROCK:
        for k, w in enumerate((62, 84)): save(shelf(t, w, 5 + k), "objects/shelf_%s_%d.png" % (t, w))
        if t != "cave": save(pillar(t, 62, 460, 7), "objects/pillar_%s.png" % t)
    save(pillar("cave", 84, 84, 9), "objects/pillar_cave.png")
    save(net(), "objects/wolf_net.png")
    cat = Image.open(os.path.join(ROOT, "assets", "sprites", "npcs/cat/sit.png")).convert("RGBA").crop((0, 0, 32, 26)).crop((3, 0, 29, 26)); save(cat, "portraits/cat.png")
    for k in range(2): save(slab(k), "objects/snow_slab_%d.png" % k); save(lava_slab(k), "objects/lava_slab_%d.png" % k); save(raft(k), "objects/river_slab_%d.png" % k)
    save(tree("night"), "objects/vine_tree.png"); save(tree("day"), "objects/vine_tree_day.png"); save(tree("evening"), "objects/vine_tree_evening.png")
