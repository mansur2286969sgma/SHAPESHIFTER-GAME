#!/usr/bin/env python3
"""Art for the camp: black cat with a mark, tall grass, crates, mine gate."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline, bone
from prologue_art import save, sheet


def cat(anim, i, n):
    """32x26, faces right"""
    im = Image.new("RGBA", (32, 26), (0, 0, 0, 0)); d = ImageDraw.Draw(im); b, h, li = C("26222e"), C("3a3546"), C("4e4860"); a = i / n * math.tau; gy = 24
    if anim == "sit":
        t = math.sin(a) * 2
        d.line([(9, gy - 1), (5, gy - 4), (4 + t * .5, gy - 9), (6 + t, gy - 12)], fill=b, width=2)
        d.ellipse([8, 12, 19, 25], fill=b); d.ellipse([12, 9, 20, 21], fill=b); d.line([18, 16, 18, 24], fill=h, width=2); d.line([15, 24, 20, 24], fill=h, width=1)
        hx, hy = 18, 8 + (i == 2)
    else:
        f = lambda q: (4 * math.cos(q), 3 * max(0, -math.sin(q)))
        for x, q in ((8, a), (11, a + .7), (19, a + math.pi), (22, a + math.pi + .7)):
            dx, dy = f(q); bone(d, (x, 16), (x + dx, gy - dy), 2, b if q in (a, a + math.pi) else h)
        d.line([(6, 13), (2, 11 + math.sin(a)), (0, 7 + 2 * math.sin(a))], fill=b, width=2); d.ellipse([5, 10, 25, 18], fill=b); d.line([9, 11, 20, 11], fill=h)
        hx, hy = 25, 10
    d.ellipse([hx - 5, hy - 4, hx + 4, hy + 4], fill=b)
    for o in (-4, 1): d.polygon([(hx + o - 1, hy - 2), (hx + o, hy - 7), (hx + o + 3, hy - 3)], fill=b)
    d.point((hx + 4, hy + 1), fill=C("8a6a78"))
    blink = anim == "sit" and i == 3
    for x in (hx - 1, hx + 2): d.line([x, hy - 1, x, hy + (0 if not blink else -1)], fill=C("ffe04a") if not blink else h)
    mx, my = (13, 16) if anim == "sit" else (13, 13)
    for x, y in ((0, 0), (1, -2), (2, 1), (-1, 2)): d.point((mx + x, my + y), fill=C("7df0ff"))
    return outline(im, C("0e0b14"))


def grass(k, pal):
    """tall grass, 64x34: the hero disappears in it"""
    im = Image.new("RGBA", (64, 34), (0, 0, 0, 0)); px = im.load(); R = random.Random(k + 5)
    for _ in range(74):
        x0 = R.randrange(2, 62); h = int((20 + R.random() * 13) * (1 - abs(x0 - 32) / 32 * .3)); bend = R.uniform(-5, 5); c = R.choice((0, 0, 1, 1, 2))
        for q in range(h):
            t = q / h; x = int(x0 + bend * t * t); y = 33 - q; w = 2 if t < .5 else 1
            for j in range(w):
                if 0 <= x + j < 64: px[x + j, y] = (*pal[min(3, c + (t > .55) + (t > .9))], 255)
    return im


def crate():
    im = Image.new("RGBA", (34, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im); w, k, l = C("7a5238"), C("553626"), C("a07450")
    d.rectangle([1, 1, 32, 29], fill=w)
    for x in (9, 17, 25): d.line([x, 3, x, 28], fill=k)
    d.rectangle([1, 1, 32, 5], fill=l); d.rectangle([1, 25, 32, 29], fill=mul(w, .85)); d.line([3, 24, 30, 6], fill=l, width=3); d.line([4, 25, 31, 7], fill=k)
    return outline(im)


def gate():
    """mine entrance, 110x96"""
    im = Image.new("RGBA", (110, 96), (0, 0, 0, 0)); d = ImageDraw.Draw(im); w, k, l = C("6b4a36"), C("432c24"), C("96704e")
    d.rectangle([14, 14, 96, 95], fill=C("0a0810")); 
    for x in (8, 90): d.rectangle([x, 8, x + 11, 95], fill=w); d.line([x + 1, 8, x + 1, 95], fill=l); d.line([x + 9, 8, x + 9, 95], fill=k, width=2)
    d.rectangle([0, 4, 109, 17], fill=w); d.line([0, 5, 109, 5], fill=l, width=2); d.line([0, 16, 109, 16], fill=k, width=2)
    d.line([20, 18, 32, 34], fill=w, width=5); d.line([89, 18, 77, 34], fill=w, width=5)
    for x in (13, 55, 95): d.rectangle([x, 9, x + 2, 11], fill=C("b8b2a4"))
    return outline(im)


if __name__ == "__main__":
    for a, n in (("sit", 4), ("run", 6)): save(sheet([cat(a, i, n) for i in range(n)]), "npcs/cat/%s.png" % a)
    P = {"day": ("2f6b3c", "4a8f46", "7cbb52", "bfe077"), "evening": ("3a4a4c", "5c6c4c", "98904c", "e0b860"), "night": ("1c4048", "2c6458", "4c8c64", "98cc8c")}
    for t, p in P.items():
        for k in range(2): save(grass(k, [C(c)[:3] for c in p]), "objects/tall_grass_%s_%d.png" % (t, k))
    save(crate(), "objects/crate.png"); save(gate(), "objects/mine_gate.png")
