#!/usr/bin/env python3
"""Art for the open world: trees and rocks to gather, the sawmill, sign, boat, stone arch, icons."""
import math, os, random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save, sheet
from outpost_art import new, post, beam, masonry, W, K, L, H

R = random.Random(7)
G = [C("1f5a4a"), C("2f7a58"), C("4a9a62"), C("7fc06a")]


def pine(seed):
    """a young pine, 56x104"""
    r = random.Random(seed); im, d = new(56, 104); d.rectangle([25, 60, 30, 103], fill=W); d.line([25, 60, 25, 103], fill=L); d.line([30, 60, 30, 103], fill=K)
    for y in range(66, 100, 9): d.line([27, y, 28, y + 3], fill=K)
    for k in range(6):
        top, w = 4 + k * 13, 8 + k * 3.6
        for y in range(20):
            half = w * (y / 19) ** .8 + r.uniform(-.8, .8)
            for x in range(int(28 - half), int(28 + half) + 1):
                e = abs(x - 28) / (half + .1); c = G[1] if e < .55 else G[0]
                if x < 28 and .35 < e < .85 and (x + y) % 3: c = G[2]
                if x < 28 and e > .8 and y > 9: c = G[3] if (x + y) % 2 else G[2]
                if y > 16 and (x + k) % 4 == 0: continue
                im.putpixel((x, top + y), c)
    return outline(im)


def stump():
    im, d = new(24, 14); d.rectangle([6, 4, 17, 13], fill=W); d.line([6, 4, 6, 13], fill=L); d.line([17, 4, 17, 13], fill=K); d.polygon([(6, 13), (2, 13), (6, 9)], fill=W); d.polygon([(17, 13), (21, 13), (17, 9)], fill=K)
    d.ellipse([5, 1, 18, 7], fill=C("d9b27c")); d.ellipse([8, 2, 15, 6], outline=C("a8794a")); d.point((11, 4), fill=C("a8794a")); return outline(im)


def rock(k):
    """a grey boulder with light veins, whole / cracked / rubble, 48x36"""
    im, d = new(48, 36); a, b, c, e = C("7f87a0"), C("5f6680"), C("a8b0c4"), C("e6ecf4")
    if k == 2:
        for x, y, r in ((8, 30, 5), (20, 31, 4), (33, 30, 5), (42, 32, 3)): d.ellipse([x - r, y - r, x + r, y + r - 1], fill=a); d.line([x - r + 2, y - r + 1, x, y - r], fill=c)
        return outline(im)
    d.polygon([(4, 34), (2, 24), (8, 12), (19, 4), (32, 3), (42, 12), (46, 25), (44, 34)], fill=a); d.polygon([(32, 3), (42, 12), (46, 25), (44, 34), (30, 34), (34, 18)], fill=b); d.polygon([(8, 12), (19, 4), (32, 3), (26, 11), (13, 16)], fill=c)
    d.line([(10, 24), (16, 20), (21, 23)], fill=e, width=2); d.line([(27, 28), (33, 24), (38, 26)], fill=c, width=2); d.line([(22, 13), (24, 17)], fill=e)
    if k == 1: d.line([(20, 5), (23, 13), (19, 20), (25, 27), (23, 34)], fill=C("3a4058"), width=2); d.line([(19, 20), (11, 28)], fill=C("3a4058")); d.line([(25, 27), (35, 31)], fill=C("3a4058"))
    return outline(im)


def icon(k):
    im, d = new(14, 12)
    if k == "wood":
        for x, y in ((0, 6), (7, 6), (3, 1)): d.ellipse([x, y, x + 5, y + 5], fill=W); d.ellipse([x + 1, y + 1, x + 4, y + 4], fill=C("d9b27c"))
    else: d.polygon([(1, 10), (1, 6), (5, 2), (9, 2), (12, 6), (12, 10)], fill=C("7f87a0")); d.polygon([(1, 6), (5, 2), (9, 2), (6, 5)], fill=C("b8c0d2"))
    return outline(im)


def sawmill():
    """200x150: an open shed, a flat roof one can stand on (its top at y = 40), a saw and boards"""
    im, d = new(200, 150)
    d.rectangle([26, 52, 172, 149], fill=C("3a2a2e"))
    for x in range(26, 172, 12): d.line([x, 52, x, 149], fill=C("4a3634"), width=5)
    for x in (18, 92, 170): post(d, x, 44, 149, 8)
    beam(d, 14, 184, 96, 6); d.line([(26, 96), (60, 56)], fill=W, width=4); d.line([(168, 96), (134, 56)], fill=W, width=4)
    for y, c in ((38, H), (42, L), (46, W), (50, K)): d.rectangle([6, y, 192, y + 3], fill=c)
    for x in range(14, 190, 14): d.line([x, 38, x, 49], fill=K)
    # hole in the roof
    d.polygon([(136, 38), (158, 38), (152, 54), (141, 54)], fill=(0, 0, 0, 0))
    # table with the big saw
    beam(d, 40, 160, 122, 6); post(d, 50, 128, 149, 6); post(d, 146, 128, 149, 6); cx, cy = 100, 121
    for q in range(20):
        a = q / 20 * math.tau; d.polygon([(cx + 19 * math.cos(a), cy + 19 * math.sin(a)), (cx + 23 * math.cos(a + .1), cy + 23 * math.sin(a + .1)), (cx + 19 * math.cos(a + .3), cy + 19 * math.sin(a + .3))], fill=C("9aa0b4"))
    d.ellipse([cx - 19, cy - 19, cx + 19, cy + 19], fill=C("b8bccb")); d.ellipse([cx - 13, cy - 13, cx + 13, cy + 13], fill=C("9aa0b4")); d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=C("5a5c70")); d.rectangle([40, 122, 160, 127], fill=W); d.line([40, 122, 160, 122], fill=H)
    d.rectangle([42, 114, 80, 121], fill=C("c09a6a")); d.line([42, 114, 80, 114], fill=C("e0bf8c"))
    for k in range(5): d.rectangle([112, 145 - k * 4, 144 - k * 2, 148 - k * 4], fill=C("c09a6a")); d.line([112, 145 - k * 4, 144 - k * 2, 145 - k * 4], fill=C("e0bf8c"))
    # moss and a broken board: nobody has worked here for long
    for _ in range(60):
        x = R.choice((R.randrange(8, 134), R.randrange(160, 190))); im.putpixel((x, 38 + R.randrange(3)), R.choice((G[1], G[2])))
    d.line([(120, 60), (132, 92)], fill=L, width=4); return outline(im)


def sign():
    im, d = new(40, 42); post(d, 17, 8, 41, 5); d.polygon([(6, 4), (30, 4), (37, 10), (30, 16), (6, 16)], fill=L); d.line([6, 4, 30, 4], fill=H); d.line([6, 16, 30, 16], fill=K); d.polygon([(34, 20), (12, 20), (4, 25), (12, 30), (34, 30)], fill=W); d.line([12, 20, 34, 20], fill=L); d.line([12, 30, 34, 30], fill=K)
    for x0, x1, y in ((10, 26, 9), (10, 22, 12), (13, 28, 24), (13, 24, 27)): d.line([x0, y, x1, y], fill=K)
    return outline(im)


def boat():
    im, d = new(100, 46); d.polygon([(4, 20), (96, 14), (86, 40), (18, 42)], fill=W); d.polygon([(4, 20), (96, 14), (95, 18), (5, 24)], fill=H)
    for y in (28, 35): d.line([(9 + (y - 20) * .5, y), (92 - (y - 18) * .5, y - 4)], fill=K)
    d.polygon([(46, 30), (62, 28), (60, 38), (48, 39)], fill=C("241c2c")); d.line([(30, 16), (60, 2)], fill=L, width=3); return outline(im)


def arch():
    im, d = new(150, 130); masonry(d, 10, 34, 40, 129, 5); masonry(d, 108, 50, 138, 129, 6); masonry(d, 6, 20, 96, 40, 7); masonry(d, 4, 118, 46, 129, 8); masonry(d, 102, 118, 144, 129, 9)
    for k in range(5): d.rectangle([40 + k * 5, 40, 45 + k * 5, 52 - k * 3], fill=C("404059"))
    for _ in range(120):
        x, y = R.randrange(4, 146), R.randrange(18, 128)
        if im.getpixel((x, y))[3]: d.line([x, y, x + R.randrange(1, 4), y], fill=R.choice((C("3c6a58"), C("5f9a6a"))))
    return outline(im)


def campfire():
    """a ring of stones and crossed logs, 48x18; the fire itself is drawn by the game"""
    im, d = new(48, 18)
    d.line([(12, 13), (34, 5)], fill=W, width=4); d.line([(36, 13), (14, 5)], fill=C("6b4630"), width=4); d.line([(12, 11), (33, 4)], fill=L); d.line([(20, 12), (28, 12)], fill=C("ff9a3c"), width=2)
    for x, r, c in ((5, 4, "7f87a0"), (13, 3, "5f6680"), (20, 3, "8d95ac"), (28, 3, "6a7188"), (35, 3, "7f87a0"), (42, 4, "5f6680")):
        d.ellipse([x - r, 16 - r * 2 + 1, x + r, 17], fill=C(c)); d.line([x - r + 2, 16 - r * 2 + 2, x, 16 - r * 2 + 2], fill=C("b8c0d2"))
    return outline(im)


def sea(top, low, glint, shine):
    """the far sea, tiles at 960; its horizon is the first line"""
    im = Image.new("RGBA", (960, 330)); r = random.Random(3); a, b = C(top), C(low); B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    for y in range(330):
        for x in range(960):
            k = min(1, y / 150); k = min(1, math.floor(k * 7 + B[(y & 3) * 4 + (x & 3)] / 16) / 7); im.putpixel((x, y), tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3)) + (255,))
    d = ImageDraw.Draw(im); d.line([0, 0, 959, 0], fill=C(glint))
    for _ in range(620):
        y = int(3 + 200 * r.random() ** 1.7); w = 3 + y // 9 + r.randrange(6); x = r.randrange(960 - w - 2); d.line([x, y, x + w, y], fill=C(glint) if r.random() < .5 else C(shine))
    return im


if __name__ == "__main__":
    save(campfire(), "objects/campfire.png")
    for t, c in dict(day=("9adcd2", "2f8f98", "d8f4e4", "6cc4c0"), evening=("f0a08c", "6a4a86", "ffdca4", "c87894"), night=("5a98b4", "1c3868", "b4dcdc", "3c6c98")).items():
        sea(*c).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/backgrounds/forest/%s/sea.png" % t))
    for n, im in dict(pine_0=pine(1), pine_1=pine(5), stump=stump(), ore_0=rock(0), ore_1=rock(1), ore_2=rock(2), icon_wood=icon("wood"), icon_stone=icon("stone"), sawmill=sawmill(), signpost=sign(), old_boat=boat(), stone_arch=arch()).items(): save(im, "objects/%s.png" % n)
