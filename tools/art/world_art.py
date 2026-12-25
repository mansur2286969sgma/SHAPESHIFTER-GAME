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


def sawmill(fixed=False):
    """fixed: the roof is whole, the blade is a picture of its own (it turns)
    200x150: an open shed, a flat roof one can stand on (its top at y = 40), a saw and boards"""
    im, d = new(200, 150)
    d.rectangle([26, 52, 172, 149], fill=C("3a2a2e"))
    for x in range(26, 172, 12): d.line([x, 52, x, 149], fill=C("4a3634"), width=5)
    for x in (18, 92, 170): post(d, x, 44, 149, 8)
    beam(d, 14, 184, 96, 6); d.line([(26, 96), (60, 56)], fill=W, width=4); d.line([(168, 96), (134, 56)], fill=W, width=4)
    for y, c in ((38, H), (42, L), (46, W), (50, K)): d.rectangle([6, y, 192, y + 3], fill=c)
    for x in range(14, 190, 14): d.line([x, 38, x, 49], fill=K)
    if not fixed: d.polygon([(136, 38), (158, 38), (152, 54), (141, 54)], fill=(0, 0, 0, 0))
    # table with the big saw
    beam(d, 40, 160, 122, 6); post(d, 50, 128, 149, 6); post(d, 146, 128, 149, 6); cx, cy = 100, 121
    for q in range(0 if fixed else 20):
        a = q / 20 * math.tau; d.polygon([(cx + 19 * math.cos(a), cy + 19 * math.sin(a)), (cx + 23 * math.cos(a + .1), cy + 23 * math.sin(a + .1)), (cx + 19 * math.cos(a + .3), cy + 19 * math.sin(a + .3))], fill=C("9aa0b4"))
    if not fixed: d.ellipse([cx - 19, cy - 19, cx + 19, cy + 19], fill=C("b8bccb")); d.ellipse([cx - 13, cy - 13, cx + 13, cy + 13], fill=C("9aa0b4")); d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=C("5a5c70"))
    if fixed: d.ellipse([cx - 23, cy - 23, cx + 23, cy + 23], fill=(0, 0, 0, 0))
    d.rectangle([40, 122, 160, 127], fill=W); d.line([40, 122, 160, 122], fill=H)
    d.rectangle([42, 114, 80, 121], fill=C("c09a6a")); d.line([42, 114, 80, 114], fill=C("e0bf8c"))
    for k in range(5): d.rectangle([112, 145 - k * 4, 144 - k * 2, 148 - k * 4], fill=C("c09a6a")); d.line([112, 145 - k * 4, 144 - k * 2, 145 - k * 4], fill=C("e0bf8c"))
    if fixed:
        for x in (136, 146): d.rectangle([x, 38, x + 9, 49], fill=C("c09a6a")); d.line([x, 38, x + 9, 38], fill=C("e8cc98")); d.point((x + 2, 41), fill=K); d.point((x + 7, 41), fill=K)
        d.line([(120, 60), (150, 92)], fill=W, width=4); d.rectangle([84, 58, 112, 74], fill=L); d.rectangle([86, 60, 110, 72], fill=C("4a3224")); d.line([90, 66, 106, 66], fill=C("e6ecf4"), width=2)
        for q in range(90, 107, 3): d.point((q, 68), fill=C("e6ecf4"))
        for k in range(7): d.rectangle([112, 145 - k * 4, 144, 148 - k * 4], fill=C("c09a6a")); d.line([112, 145 - k * 4, 144, 145 - k * 4], fill=C("e8cc98"))
        return outline(im)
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


def blade(k=46):
    im, d = new(k, k); c = k / 2 - .5
    for q in range(20):
        a = q / 20 * math.tau; d.polygon([(c + (c - 5) * math.cos(a), c + (c - 5) * math.sin(a)), (c + (c - 1) * math.cos(a + .1), c + (c - 1) * math.sin(a + .1)), (c + (c - 5) * math.cos(a + .3), c + (c - 5) * math.sin(a + .3))], fill=C("9aa0b4"))
    e = c - 4; d.ellipse([c - e, c - e, c + e, c + e], fill=C("c4c8d6")); e *= .68; d.ellipse([c - e, c - e, c + e, c + e], fill=C("9aa0b4")); d.pieslice([c - e, c - e, c + e, c + e], 200, 260, fill=C("e6ecf4")); d.ellipse([c - 4, c - 4, c + 4, c + 4], fill=C("5a5c70")); return outline(im)


def plane():
    im, d = new(30, 18); d.polygon([(2, 16), (2, 9), (22, 9), (28, 13), (28, 16)], fill=C("a8794a")); d.line([2, 9, 22, 9], fill=H); d.line([(5, 9), (8, 3), (11, 3), (10, 9)], fill=W, width=2); d.polygon([(15, 9), (18, 2), (21, 3), (19, 9)], fill=C("c4c8d6")); return outline(im)


def grindstone():
    im, d = new(26, 26); d.ellipse([2, 2, 23, 23], fill=C("8a8490")); d.ellipse([5, 5, 20, 20], fill=C("a29ca8")); d.ellipse([10, 10, 15, 15], fill=C("3a3440")); d.arc([4, 4, 21, 21], 190, 280, fill=C("d0ccd6")); return outline(im)


def big_log(w=170, h=58):
    im, d = new(w, h); d.rectangle([14, 3, w - 18, h - 6], fill=C("7a5236"))
    for y in range(3, h - 6, 4):
        c = mul(C("7a5236"), 1.3 - y / h * .8)
        d.rectangle([14, y, w - 18, y + 3], fill=c)
        for x in range(16 + R.randrange(9), w - 24, 21): d.line([x, y + 1, x + R.randrange(5, 14), y + 1], fill=mul(c, .72))
    d.ellipse([w - 34, 2, w - 3, h - 5], fill=C("d9b27c"))
    for e in (5, 10, 15): d.ellipse([w - 34 + e * .55, 2 + e, w - 3 - e * .55, h - 5 - e], outline=C("b08250"))
    d.pieslice([2, 3, 28, h - 6], 90, 270, fill=C("5a3a28")); return outline(im)


def two_man_saw(w=240, h=30):
    im, d = new(w, h); d.rectangle([14, 8, w - 15, 17], fill=C("b8bccb")); d.line([14, 8, w - 15, 8], fill=C("f2f6ff"))
    for x in range(14, w - 15, 6): d.polygon([(x, 17), (x + 6, 17), (x + 3, 23)], fill=C("9aa0b4"))
    for x in (6, w - 13): d.rectangle([x, 1, x + 6, 27], fill=C("8a5a3a")); d.line([x, 1, x, 27], fill=H)
    return outline(im)


def bridge(w=408, h=44):
    """a whole bridge: the deck is at y = 24"""
    im, d = new(w, h)
    for x in range(4, w - 4, 40): post(d, x, 2, 28, 5)
    d.rectangle([2, 6, w - 3, 9], fill=C("a8794a")); d.line([2, 6, w - 3, 6], fill=C("e0bf8c"))
    for x in range(0, w, 12): c = C(R.choice(("c09a6a", "b48c5c", "caa574"))); d.rectangle([x, 24, x + 10, 30], fill=c); d.line([x, 24, x + 10, 24], fill=mul(c, 1.2)); d.line([x + 11, 24, x + 11, 30], fill=K)
    d.rectangle([0, 31, w - 1, 35], fill=W); d.line([0, 35, w - 1, 35], fill=K); return outline(im)


if __name__ == "__main__":
    im, d = new(14, 12)
    for k in range(3): d.polygon([(1, 9 - k * 3), (9, 9 - k * 3), (12, 7 - k * 3), (4, 7 - k * 3)], fill=C("caa574")); d.line([1, 10 - k * 3, 9, 10 - k * 3], fill=C("8a6448"))
    save(outline(im), "objects/icon_boards.png")
    for n, im in dict(sawmill_1=sawmill(True), saw_blade=blade(), lost_blade=blade(30), lost_plane=plane(), lost_stone=grindstone(), big_log=big_log(), two_man_saw=two_man_saw(), bridge_whole=bridge()).items(): save(im, "objects/%s.png" % n)
    save(campfire(), "objects/campfire.png")
    for t, c in dict(day=("9adcd2", "2f8f98", "d8f4e4", "6cc4c0"), evening=("f0a08c", "6a4a86", "ffdca4", "c87894"), night=("5a98b4", "1c3868", "b4dcdc", "3c6c98")).items():
        sea(*c).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/backgrounds/forest/%s/sea.png" % t))
    for n, im in dict(pine_0=pine(1), pine_1=pine(5), stump=stump(), ore_0=rock(0), ore_1=rock(1), ore_2=rock(2), icon_wood=icon("wood"), icon_stone=icon("stone"), sawmill=sawmill(), signpost=sign(), old_boat=boat(), stone_arch=arch()).items(): save(im, "objects/%s.png" % n)
