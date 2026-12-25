#!/usr/bin/env python3
"""The inside of the tavern (640x360, the floor at y = 300), the arm wrestling table, the axe target, the flying axe, faces 2x are drawn by the game."""
import math, random
from PIL import Image, ImageDraw, ImageFilter
from people import C, mul, outline
from prologue_art import save
from outpost_art import new, post, beam, W, K, L, H
from build_art import door

R = random.Random(21)


def bottle(d, x, y, c):
    d.rectangle([x, y - 9, x + 4, y], fill=c); d.rectangle([x + 1, y - 13, x + 3, y - 9], fill=c); d.line([x + 1, y - 8, x + 1, y - 2], fill=mul(c, 1.5)); d.point((x + 2, y - 14), fill=C("c9a35c"))


def mug(d, x, y):
    d.rectangle([x, y - 7, x + 6, y], fill=C("9a6a42")); d.line([x, y - 5, x + 6, y - 5], fill=C("5a5a68")); d.rectangle([x, y - 9, x + 6, y - 7], fill=C("fff2d8")); d.rectangle([x + 7, y - 6, x + 9, y - 2], outline=C("9a6a42"))


def table(d, x, y, w):
    d.rectangle([x, y - 26, x + w, y - 21], fill=C("8a5a3a")); d.line([x, y - 26, x + w, y - 26], fill=H); d.line([x, y - 21, x + w, y - 21], fill=K)
    for q in (x + 6, x + w - 11): post(d, q, y - 20, y, 5)


def room():
    im = Image.new("RGBA", (640, 360), C("1a1216")); d = ImageDraw.Draw(im); F = 300
    # log walls
    for y in range(46, F, 12):
        c = C("7a5236") if (y // 12) % 2 else C("6e4930"); d.rectangle([0, y, 639, y + 11], fill=c); d.line([0, y, 639, y], fill=mul(c, 1.22)); d.line([0, y + 11, 639, y + 11], fill=mul(c, .5)); d.line([0, y + 10, 639, y + 10], fill=mul(c, .75))
        for _ in range(14):
            x = R.randrange(0, 620); d.line([x, y + R.randrange(3, 9), x + R.randrange(6, 22), y + R.randrange(3, 9)], fill=mul(c, .84))
    # ceiling
    d.rectangle([0, 0, 639, 45], fill=C("2c1e1e"))
    for x in range(-20, 640, 92): d.polygon([(x, 0), (x + 16, 0), (x + 16, 46), (x, 46)], fill=C("4a3228")); d.line([x, 0, x, 46], fill=C("6b4a36"))
    beam(d, 0, 639, 42, 10)
    for x in (4, 150, 330, 492, 626): post(d, x, 52, F, 10)
    # floor
    for y in range(F, 360, 10):
        d.rectangle([0, y, 639, y + 9], fill=C("6b4630") if (y // 10) % 2 else C("61402c")); d.line([0, y, 639, y], fill=C("8f6242") if y == F else C("4a3024"))
        for x in range((y * 7) % 60, 640, 74): d.line([x, y, x, y + 9], fill=C("4a3024"))
    # window with the evening behind it
    for x in (62, 362):
        d.rectangle([x, 98, x + 66, 160], fill=K); d.rectangle([x + 4, 102, x + 62, 156], fill=(255, 0, 255, 255))
        d.line([x + 33, 102, x + 33, 156], fill=W, width=3); d.line([x + 4, 129, x + 62, 129], fill=W, width=3); d.rectangle([x - 4, 160, x + 70, 165], fill=L); d.line([x - 4, 160, x + 70, 160], fill=H)
    # fireplace
    s = C("77747f"); d.rectangle([168, 52, 246, F], fill=s)
    for y in range(54, F, 10):
        for x in range(168 + (y // 10 % 2) * 8, 246, 16): d.rectangle([x, y, min(246, x + 14), y + 8], fill=mul(s, R.uniform(.82, 1.1))); d.line([x, y + 9, min(246, x + 15), y + 9], fill=mul(s, .5))
    d.rectangle([158, 216, 256, 225], fill=C("8a5a3a")); d.line([158, 216, 256, 216], fill=H); d.pieslice([182, 232, 232, 292], 180, 360, fill=C("16100f")); d.rectangle([182, 262, 232, F - 1], fill=C("16100f")); d.line([186, F - 3, 228, F - 6], fill=C("5a3a28"), width=5)
    for x, c in ((172, "5a8a6a"), (240, "9a4a3a")): bottle(d, x, 215, C(c))
    d.polygon([(196, 214), (207, 196), (218, 214)], fill=C("c8b078")); d.ellipse([200, 176, 214, 192], fill=C("8a6242")); d.ellipse([197, 174, 203, 180], fill=C("8a6242")); d.ellipse([211, 174, 217, 180], fill=C("8a6242")); d.rectangle([205, 185, 209, 189], fill=C("3a2a22"))
    # the bar on the left
    for y in (190, 216):
        beam(d, 12, 140, y, 5)
        for x in range(20, 134, 9):
            if R.random() < .8: bottle(d, x, y - 1, C(R.choice(("5a8a6a", "9a4a3a", "c08a3a", "4a6a8a", "7a5a8a"))))
    d.rectangle([14, 258, 140, F], fill=C("6b4630")); d.rectangle([8, 250, 146, 258], fill=C("8a5a3a")); d.line([8, 250, 146, 250], fill=H)
    for x in range(20, 140, 20): d.rectangle([x, 264, x + 14, 294], outline=C("4a3024"))
    for x in (30, 52, 104): mug(d, x, 249)
    # barrels and small tables
    for x in (274, 300): d.ellipse([x, 262, x + 26, 300], fill=C("8a5a3a")); d.line([x + 1, 272, x + 25, 272], fill=C("4a4a58"), width=2); d.line([x + 1, 288, x + 25, 288], fill=C("4a4a58"), width=2); d.line([x + 8, 264, x + 8, 298], fill=C("6b4630")); d.line([x + 17, 264, x + 17, 298], fill=C("6b4630"))
    door(d, 455, F - 1, 32, 62)
    # the axe corner: boards behind the target, trophies, garland
    d.rectangle([500, 120, 622, F], fill=C("5a3a28"))
    for x in range(500, 622, 14): d.line([x, 120, x, F], fill=C("432c24")); d.line([x + 1, 120, x + 1, F], fill=C("7a5236"))
    for x in range(156, 624, 26): 
        y = 62 + int(8 * math.sin((x - 156) / 170 * math.pi) ** 2); d.line([x, y, x + 26, 62 + int(8 * math.sin((x - 130) / 170 * math.pi) ** 2)], fill=C("3a2a22")); d.polygon([(x + 8, y + 1), (x + 18, y + 1), (x + 13, y + 11)], fill=C(R.choice(("c86a4e", "e0a84a", "4d7d8c", "7fa05a"))))
    # warm light pools, soft vignette
    lit = Image.new("L", (160, 90), 90); g = ImageDraw.Draw(lit)
    for x, y, r in ((52, 66, 40), (100, 26, 34), (28, 40, 26), (138, 46, 28), (84, 60, 40)): g.ellipse([x - r, y - r, x + r, y + r], fill=235)
    lit = lit.filter(ImageFilter.GaussianBlur(14)).resize((640, 360), Image.BILINEAR); px, lp = im.load(), lit.load(); B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    for y in range(360):
        for x in range(640):
            k = .55 + .6 * (math.floor(lp[x, y] / 255 * 6 + B[(y & 3) * 4 + (x & 3)] / 16) / 6); p = px[x, y]
            if p[:3] == (255, 0, 255): px[x, y] = (0, 0, 0, 0); continue
            px[x, y] = (min(255, int(p[0] * k * 1.05)), min(255, int(p[1] * k)), min(255, int(p[2] * k * .95)), 255)
    return im


def target(n=132):
    im, d = new(n, n); c = n / 2 - .5
    for r, col in ((64, "4a3024"), (60, "c9a06a"), (47, "a8503c"), (34, "e0c48c"), (21, "a8503c"), (9, "f2cf6b")):
        d.ellipse([c - r, c - r, c + r, c + r], fill=C(col))
    for r in (60, 47, 34, 21, 9): d.ellipse([c - r, c - r, c + r, c + r], outline=C("5a3a28"))
    px = im.load()
    for y in range(n):
        for x in range(n):
            if px[x, y][3] and (x // 22 + 1) * 22 == x + 1 and math.hypot(x - c, y - c) < 60: px[x, y] = mul(px[x, y], .7)
    for _ in range(60):
        a, r = R.random() * 6.28, R.random() * 56; x, y = int(c + r * math.cos(a)), int(c + r * math.sin(a)); d.line([x, y, x, y + R.randrange(2, 6)], fill=mul(px[x, y], .78))
    return outline(im)


def axe(n=44):
    im, d = new(n, n); d.line([(10, 38), (29, 9)], fill=C("5a3a28"), width=5); d.line([(10, 37), (28, 9)], fill=C("a8794a"), width=2); d.polygon([(22, 6), (34, 2), (42, 14), (36, 24), (29, 17)], fill=C("7f87a0")); d.polygon([(34, 2), (42, 14), (36, 24), (38, 14)], fill=C("e6ecf4")); return outline(im)


def arm_table(broken):
    im, d = new(96, 40)
    if broken:
        d.polygon([(4, 12), (46, 28), (44, 34), (2, 18)], fill=C("8a5a3a")); d.polygon([(92, 12), (52, 28), (54, 34), (94, 18)], fill=C("8a5a3a")); d.line([(4, 12), (46, 28)], fill=H); d.line([(92, 12), (52, 28)], fill=H)
        for x in (10, 80): post(d, x, 20, 39, 6)
        for x, y in ((48, 36), (38, 38), (60, 37)): d.line([x, y, x + 6, y - 3], fill=L)
        return outline(im)
    d.rectangle([2, 8, 93, 15], fill=C("8a5a3a")); d.line([2, 8, 93, 8], fill=H); d.line([2, 15, 93, 15], fill=K)
    for x in (10, 80): post(d, x, 16, 39, 6)
    d.line([16, 34, 80, 20], fill=W, width=3); return outline(im)


if __name__ == "__main__":
    save(room(), "objects/tavern_room.png"); save(target(), "objects/axe_target.png"); save(axe(), "objects/axe_fly.png"); save(arm_table(0), "objects/arm_table_0.png"); save(arm_table(1), "objects/arm_table_1.png")
