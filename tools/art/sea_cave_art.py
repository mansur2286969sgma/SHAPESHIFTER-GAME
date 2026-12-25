#!/usr/bin/env python3
"""The cave under the sea: the necromancer's thorns that drink the blue dragon's power, corals, crystals, the crack in the sea bed, portraits."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline, ROOT
from prologue_art import save
from outpost_art import new
import os

R = random.Random(31)


def thorn(broken):
    """56x96: a black spike with ribs of bone round a glass heart full of blue light"""
    im, d = new(56, 96); G = 95; m, hi, dk = C("3a3444"), C("6a6078"), C("221c2a")
    d.polygon([(8, G), (14, 84), (42, 84), (48, G)], fill=dk); d.line([14, 84, 42, 84], fill=hi)
    for x in (12, 27, 42): d.rectangle([x, 88, x + 2, 90], fill=C("b98a4c"))
    if broken:
        d.polygon([(18, 84), (20, 60), (26, 66), (30, 54), (34, 68), (38, 84)], fill=m); d.line([20, 60, 21, 84], fill=hi)
        for x, y in ((10, 82), (44, 81), (15, 79)): d.polygon([(x, y), (x + 4, y - 5), (x + 7, y)], fill=C("8fd4ff"))
        return outline(im)
    for s in (-1, 1):
        d.line([(28 + s * 8, 84), (28 + s * 17, 62), (28 + s * 14, 38), (28 + s * 4, 26)], fill=C("cfc4ae"), width=3); d.line([(28 + s * 9, 84), (28 + s * 18, 62), (28 + s * 15, 40)], fill=mul(C("cfc4ae"), .6))
    d.ellipse([16, 40, 40, 72], fill=C("1c3a5c")); d.ellipse([18, 44, 38, 70], fill=C("3f9be0")); d.ellipse([21, 48, 32, 62], fill=C("9fe0ff")); d.ellipse([23, 50, 27, 55], fill=C("ffffff"))
    d.rectangle([20, 70, 36, 84], fill=m); d.line([20, 70, 20, 84], fill=hi)
    d.polygon([(20, 40), (28, 2), (36, 40)], fill=m); d.polygon([(20, 40), (28, 2), (27, 40)], fill=hi)
    d.ellipse([25, 28, 31, 34], fill=C("ff4a3a")); d.point((27, 30), fill=C("ffd0a0"))
    return outline(im)


def coral(k):
    im, d = new(44, 46); c = C(("e0667a", "e0a04c", "7a6ad0")[k])
    def br(x, y, a, l, w):
        if l < 4: d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=mul(c, 1.35)); return
        x2, y2 = x + math.cos(a) * l, y + math.sin(a) * l; d.line([x, y, x2, y2], fill=c, width=max(1, round(w))); br(x2, y2, a - R.uniform(.25, .6), l * .7, w * .75); br(x2, y2, a + R.uniform(.25, .6), l * .7, w * .75)
    br(22, 45, -math.pi / 2, 13, 5); return outline(im)


def crystal(k):
    im, d = new(48, 60); n = [(24, 4, 9), (13, 22, 7), (35, 18, 7), (42, 36, 5)][: 3 + k]
    for x, y, w in n[::-1]:
        q = x + (x - 24) * .1; b = C(("4a9ad8", "5fc4d0")[k]); d.polygon([(q - w, 59), (x - w * .8, y + 12), (x, y), (x + w * .8, y + 12), (q + w, 59)], fill=b); d.polygon([(q - w, 59), (x - w * .8, y + 12), (x, y), (x - 1, 59)], fill=mul(b, 1.35)); d.line([x, y, x - 1, 58], fill=C("d8f6ff"))
    return outline(im)


def weed():
    im, d = new(30, 60)
    for x, h in ((6, 40), (14, 56), (22, 34)):
        p = [(x + math.sin(q * .55 + x) * 3, 59 - q * h / 9) for q in range(10)]; d.line(p, fill=C("2f7a5a"), width=4); d.line(p, fill=C("4fae7a"), width=1)
        for q in range(2, 9, 2): d.ellipse([p[q][0] - 5, p[q][1] - 2, p[q][0], p[q][1] + 2], fill=C("3f9a6c"))
    return outline(im)


def crack():
    im, d = new(72, 40); s = C("4a4458"); d.polygon([(0, 39), (6, 22), (18, 10), (36, 4), (54, 9), (66, 24), (71, 39)], fill=s); d.polygon([(6, 22), (18, 10), (36, 4), (30, 12), (16, 24)], fill=mul(s, 1.4))
    d.polygon([(20, 39), (26, 22), (37, 14), (48, 24), (52, 39)], fill=C("0c1020")); d.polygon([(28, 39), (33, 28), (38, 23), (43, 30), (45, 39)], fill=C("2a6ea8")); d.polygon([(33, 39), (37, 30), (41, 39)], fill=C("8fd4ff"))
    return outline(im)


def portrait(src, box, name):
    im = Image.open(os.path.join(ROOT, "assets", "sprites", src)).convert("RGBA").crop(box); w, h = im.size; k = 26 / max(w, h); im = im.resize((round(w * k), round(h * k)), Image.LANCZOS if k < 1 else 0)
    o = Image.new("RGBA", (26, 26), (0, 0, 0, 0)); o.alpha_composite(im, ((26 - im.width) // 2, 26 - im.height)); a = o.getchannel("A").point(lambda v: 255 if v > 110 else 0); o.putalpha(a); save(o, "portraits/%s.png" % name)


if __name__ == "__main__":
    save(thorn(False), "objects/thorn_0.png"); save(thorn(True), "objects/thorn_1.png"); save(weed(), "objects/sea_weed.png"); save(crack(), "objects/sea_crack.png")
    for k in range(3): save(coral(k), "objects/coral_%d.png" % k)
    for k in range(2): save(crystal(k), "objects/sea_crystal_%d.png" % k)
    portrait("npcs/blue_dragon/sit.png", (78, 12, 124, 58), "blue_dragon")
    portrait("objects/dragon.png", (134, 48, 184, 98), "red_dragon")
