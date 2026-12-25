#!/usr/bin/env python3
"""Buildings that go up in the open world, in three stages each: foundation, walls, finished.
house2_0..2 (200x216), tavern_0..2 (240x176); also the rubble, a bundle of shingles, a carried log, the hammer."""
import random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save
from outpost_art import new, post, beam, W, K, L, H

R = random.Random(11)
STONE, WALL, DOOR = C("7d7a86"), C("d2ba90"), C("5a3a28")


def base(d, x0, x1, y, h=14):
    d.rectangle([x0, y - h, x1, y], fill=STONE)
    for r in range(h // 7):
        yy = y - h + r * 7; d.line([x0, yy, x1, yy], fill=mul(STONE, 1.25))
        for x in range(x0 + (r % 2) * 7, x1, 14): d.line([x, yy, x, yy + 6], fill=mul(STONE, .62))
        d.line([x0, yy + 6, x1, yy + 6], fill=mul(STONE, .62))


def wall(d, x0, x1, y0, y1, c=WALL):
    d.rectangle([x0, y0, x1, y1], fill=c); d.rectangle([x0, y0, x1, y0 + 4], fill=mul(c, .78))
    for _ in range((x1 - x0) * (y1 - y0) // 220):
        x, y = R.randrange(x0, x1 - 6), R.randrange(y0 + 6, y1 - 2); d.line([x, y, x + R.randrange(3, 7), y], fill=mul(c, R.choice((.88, 1.08))))


def window(d, x, y, w=18, h=18, box=False):
    d.rectangle([x, y, x + w, y + h], fill=W); d.rectangle([x + 2, y + 2, x + w - 2, y + h - 2], fill=C("ffd883")); d.rectangle([x + 2, y + 2, x + w - 2, y + 5], fill=C("ffeeb4"))
    d.line([x + w // 2, y + 2, x + w // 2, y + h - 2], fill=W); d.line([x + 2, y + h // 2, x + w - 2, y + h // 2], fill=W); d.line([x - 1, y + h + 1, x + w + 1, y + h + 1], fill=H)
    if box:
        d.rectangle([x, y + h + 2, x + w, y + h + 5], fill=C("8a5a3a"))
        for k in range(x + 1, x + w, 3): d.point((k, y + h + 1), fill=R.choice((C("e8625a"), C("f2cf6b"), C("7fc06a")))); d.point((k, y + h), fill=C("4a9a62"))


def door(d, x, y, w=24, h=38):
    d.rectangle([x - 3, y - h - 3, x + w + 3, y], fill=W); d.rectangle([x, y - h, x + w, y], fill=DOOR)
    for k in range(x + 5, x + w, 6): d.line([k, y - h, k, y], fill=mul(DOOR, .7))
    for k in (y - h + 7, y - 9): d.line([x, k, x + w - 6, k], fill=C("3a3440"), width=2)
    d.rectangle([x + w - 5, y - 19, x + w - 3, y - 17], fill=C("f2cf6b")); d.line([x - 3, y - h - 3, x + w + 3, y - h - 3], fill=H)


def roof(d, x0, x1, y0, y1, c, inset):
    """tiles from the eaves (y1) to the ridge (y0)"""
    n = (y1 - y0) // 6
    for r in range(n):
        y = y1 - r * 6; a, b = x0 + inset * r / n, x1 - inset * r / n; cc = mul(c, 1.0 + .07 * (r % 2) + .12 * r / n)
        d.rectangle([a, y - 6, b, y], fill=cc); d.line([a, y, b, y], fill=mul(c, .58)); d.line([a, y - 6, b, y - 6], fill=mul(cc, 1.14))
        for x in range(int(a) + (r % 2) * 4, int(b), 9): d.line([x, y - 5, x, y - 1], fill=mul(c, .72))
        for _ in range(3):
            x = R.randrange(int(a) + 2, int(b) - 8); d.rectangle([x, y - 4, x + 6, y - 2], fill=mul(cc, R.choice((.88, 1.12))))
    d.rectangle([x0 + inset - 3, y0 - 3, x1 - inset + 3, y0 + 1], fill=W); d.line([x0 + inset - 3, y0 - 3, x1 - inset + 3, y0 - 3], fill=H)


def chimney(d, x, y, h=26):
    d.rectangle([x, y - h, x + 13, y], fill=STONE); d.rectangle([x - 2, y - h, x + 15, y - h + 4], fill=mul(STONE, 1.2)); d.line([x - 2, y - h + 5, x + 15, y - h + 5], fill=mul(STONE, .6))
    for k in range(y - h + 9, y, 6): d.line([x, k, x + 13, k], fill=mul(STONE, .65))


def frame(d, x0, x1, y0, y1, step):
    for x in range(x0, x1, step): post(d, x, y0, y1, 6)
    post(d, x1 - 5, y0, y1, 6)


def house2(s):
    im, d = new(200, 216); g = 215
    base(d, 22, 178, g)
    if s == 0:
        for x in (22, 98, 173): post(d, x, g - 34, g - 14, 5)
        d.rectangle([56, g - 20, 92, g - 15], fill=L); d.rectangle([60, g - 25, 96, g - 21], fill=W); return outline(im)
    if s == 1:
        wall(d, 24, 176, g - 76, g - 15, C("bfa67e")); frame(d, 22, 178, g - 142, g - 15, 38); beam(d, 18, 182, g - 80, 7); beam(d, 18, 182, g - 144, 6)
        d.rectangle([88, g - 53, 112, g - 14], fill=C("241c2c")); d.line([(28, g - 84), (60, g - 138)], fill=L, width=4); d.line([(172, g - 84), (140, g - 138)], fill=L, width=4); return outline(im)
    wall(d, 24, 176, g - 142, g - 15); frame(d, 22, 178, g - 142, g - 15, 38); beam(d, 14, 186, g - 82, 8)
    for a, b in (((30, g - 20), (56, g - 72)), ((170, g - 20), (144, g - 72))): d.line([a, b], fill=W, width=4); d.line([(a[0] - 1, a[1]), (b[0] - 1, b[1])], fill=L)
    door(d, 88, g - 1); window(d, 34, g - 60, box=True); window(d, 148, g - 60, box=True)
    for x in (34, 72, 110, 148): window(d, x, g - 122, 18, 22, x in (72, 110))
    roof(d, 6, 194, 20, 74, C("4d7d8c"), 44)
    chimney(d, 148, 46, 36)
    d.polygon([(82, 74), (100, 40), (118, 74)], fill=WALL); d.line([(80, 75), (100, 38), (120, 75)], fill=W, width=4); window(d, 93, 54, 14, 14)
    return outline(im)


def tavern(s):
    im, d = new(240, 176); g = 175
    base(d, 20, 220, g)
    if s == 0:
        for x in (20, 88, 150, 215): post(d, x, g - 34, g - 14, 5)
        for x, y in ((110, 24), (116, 29), (121, 24)): d.ellipse([x - 4, g - y - 1, x + 5, g - y + 8], fill=C("d9b27c")); d.ellipse([x - 2, g - y + 1, x + 3, g - y + 6], outline=C("a8794a"))
        return outline(im)
    if s == 1:
        wall(d, 22, 218, g - 62, g - 15, C("b98d5e")); frame(d, 20, 220, g - 84, g - 15, 40); beam(d, 14, 226, g - 88, 7)
        d.rectangle([98, g - 56, 130, g - 14], fill=C("241c2c")); d.line([(24, g - 90), (120, g - 146)], fill=L, width=5); d.line([(216, g - 90), (120, g - 146)], fill=L, width=5); post(d, 117, g - 144, g - 88, 6); return outline(im)
    # log walls: a warmer, lower building
    for k, y in enumerate(range(g - 84, g - 15, 9)):
        c = C("a8764a") if k % 2 else C("9a6a42"); d.rectangle([22, y, 218, y + 8], fill=c); d.line([22, y, 218, y], fill=mul(c, 1.3)); d.line([22, y + 8, 218, y + 8], fill=mul(c, .55))
        for e in (18, 222): d.ellipse([e - 4, y, e + 4, y + 8], fill=C("d9b27c")); d.ellipse([e - 2, y + 2, e + 2, y + 6], outline=C("a8794a"))
    door(d, 98, g - 1, 32, 44); window(d, 38, g - 62, 40, 24, True); window(d, 152, g - 62, 40, 24, True)
    roof(d, 4, 236, 28, 92, C("a4503a"), 46)
    chimney(d, 172, 54, 42)
    # porch roof and the sign with a mug
    for x in (84, 140): post(d, x, g - 62, g, 5)
    d.polygon([(76, g - 58), (154, g - 58), (144, g - 74), (86, g - 74)], fill=C("8a4030")); d.line([76, g - 58, 154, g - 58], fill=C("5a2a24"), width=2); d.line([86, g - 74, 144, g - 74], fill=C("c86a4e"))
    beam(d, 196, 236, g - 94, 4); d.line([214, g - 90, 214, g - 84], fill=K); d.line([230, g - 90, 230, g - 84], fill=K)
    d.rectangle([207, g - 84, 237, g - 60], fill=C("6b4630")); d.rectangle([209, g - 82, 235, g - 62], fill=C("3a2630"))
    d.rectangle([215, g - 77, 225, g - 65], fill=C("e0a84a")); d.rectangle([214, g - 80, 226, g - 76], fill=C("fff2d8")); d.rectangle([227, g - 75, 230, g - 68], outline=C("e0a84a")); d.line([218, g - 74, 218, g - 67], fill=C("ffd883"))
    return outline(im)


def rubble(k):
    im, d = new(46, 30); r = random.Random(k)
    for _ in range(5):
        x, y = r.randrange(6, 40), r.randrange(16, 28); a = r.uniform(-.6, .6); x1 = x + r.choice((-1, 1)) * r.randrange(10, 20); y1 = y - r.randrange(3, 14)
        d.line([(x, y), (max(3, min(43, x1)), max(2, y1))], fill=r.choice((C("2c2024"), C("3f3036"), C("4a3a3a"))), width=4)
    d.polygon([(2, 29), (12, 20), (26, 23), (36, 19), (44, 29)], fill=C("3a3036")); d.line([(12, 20), (26, 23)], fill=C("5a4a50"))
    for _ in range(4): d.point((r.randrange(8, 38), r.randrange(21, 28)), fill=C("e8783c"))
    return outline(im)


def log():
    im, d = new(44, 12); d.rectangle([4, 2, 38, 9], fill=C("8a5a3a")); d.line([4, 2, 38, 2], fill=C("b07a4c")); d.line([4, 9, 38, 9], fill=C("5a3a28")); d.ellipse([34, 1, 42, 10], fill=C("d9b27c")); d.ellipse([36, 3, 40, 8], outline=C("a8794a"))
    for x in (10, 20, 27): d.line([x, 5, x + 5, 5], fill=C("6b4630"))
    return outline(im)


def shingles():
    im, d = new(26, 18)
    for k in range(4): d.rectangle([3 + k % 2, 13 - k * 3, 21 + k % 2, 15 - k * 3], fill=mul(C("b86048"), 1 + .1 * (k % 2))); d.line([3 + k % 2, 15 - k * 3, 21 + k % 2, 15 - k * 3], fill=C("6b3428"))
    d.rectangle([10, 3, 12, 16], fill=C("d8bd84")); return outline(im)


def hammer():
    im, d = new(48, 48); d.line([(12, 42), (30, 18)], fill=C("6b4630"), width=6); d.line([(11, 41), (29, 17)], fill=C("a8794a"), width=2)
    d.polygon([(18, 10), (28, 3), (44, 20), (34, 28)], fill=C("7f87a0")); d.line([(18, 10), (28, 3)], fill=C("e6ecf4"), width=2); d.line([(20, 13), (35, 27)], fill=C("4a5068"), width=2); return outline(im)


def nail():
    im, d = new(16, 40); d.rectangle([6, 5, 9, 38], fill=C("8d95ac")); d.line([6, 5, 6, 38], fill=C("d8deec")); d.rectangle([2, 1, 13, 5], fill=C("a8b0c4")); d.line([2, 1, 13, 1], fill=C("f2f6ff")); return outline(im)


if __name__ == "__main__":
    for s in range(3): save(house2(s), "objects/house2_%d.png" % s); save(tavern(s), "objects/tavern_%d.png" % s)
    for k in range(3): save(rubble(k), "objects/rubble_%d.png" % k)
    for n, f in dict(carry_log=log, carry_shingles=shingles, ui_hammer=hammer, ui_nail=nail).items(): save(f(), "objects/%s.png" % n)
    # the post in the ruins where the wizard kept the bear man: whole, cracked, broken
    for k in range(3):
        im, d = new(56, 92); s = C("565a74")
        if k < 2:
            d.polygon([(20, 91), (22, 8), (28, 3), (35, 8), (38, 91)], fill=s); d.polygon([(30, 4), (35, 8), (38, 91), (31, 91)], fill=mul(s, .74)); d.line([(22, 8), (28, 3)], fill=mul(s, 1.5), width=2)
            for y in (26, 48): d.rectangle([18, y, 39, y + 4], fill=C("3a3440")); d.line([18, y, 39, y], fill=C("8d95ac"))
            for x, y in ((26, 14), (28, 38), (26, 62)): d.line([x, y, x + 4, y + 5], fill=C("c86aff"))
        if k == 1: d.line([(22, 20), (30, 33), (24, 44), (34, 58), (27, 72)], fill=C("16121e"), width=2)
        if k == 2: d.polygon([(20, 91), (21, 70), (27, 63), (31, 72), (36, 66), (38, 91)], fill=s); d.polygon([(31, 72), (36, 66), (38, 91), (31, 91)], fill=mul(s, .74))
        for a, b in (((18, 50), (4, 88)), ((39, 50), (52, 88))):
            for i in range(9 if k < 2 else 4):
                t = i / 8 if k < 2 else .75 + i / 12; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + 5 * (t - t * t) * 4; d.ellipse([x - 2, min(89, y) - 2, x + 2, min(89, y) + 1], outline=C("8d95ac"))
        save(outline(im), "objects/chain_post_%d.png" % k)
