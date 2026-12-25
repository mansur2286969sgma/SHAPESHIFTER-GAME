#!/usr/bin/env python3
"""Art for chapter three: wild boar, meat, boulders."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline, bone, tint
from prologue_art import save, sheet


# ---------------------------------------------------------------- boar (64x40, faces right)
def boar(anim, i, n):
    im = Image.new("RGBA", (64, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    fur, dk, li, sn, tusk = C("6e4a38"), C("452c28"), C("94694a"), C("c08a78"), C("f0e6cc")
    a = i / n * math.tau; gy = 38; by, hx, hy = 21.0, 43.0, 21.0; legs = [(0, 0)] * 4; lean = 0
    if anim == "idle": by += [0, 0, 1, 1][i % 4]; hy += [0, 1, 1, 0][i % 4]
    elif anim == "run":
        legs = [(6 * math.cos(a + o), 5 * max(0, -math.sin(a + o))) for o in (0, .8, math.pi, math.pi + .8)]; by -= 1.2 * math.sin(a * 2); hy += 1 + math.sin(a * 2)
    elif anim == "windup": hx -= 3; hy += 5; by += 1; legs = [(-3, 0), (-3, 0), ([0, 4, -4][i % 3], [0, 3, 0][i % 3]), (2, 0)]
    elif anim == "attack": hx += 3; hy += [5, 4, 5, 4][i]; legs = [(9 * math.cos(a + o), 6 * max(0, -math.sin(a + o))) for o in (0, .4, math.pi, math.pi + .4)]
    elif anim == "hurt": hx -= 2; hy -= 3; by += 2; legs = [(-3, 0), (-2, 0), (4, 0), (5, 0)]
    base = [15, 20, 33, 38]
    for q in (1, 3, 0, 2):
        col = dk if q in (1, 3) else mul(fur, .85); x = base[q]; fx, fy = x + legs[q][0], gy - legs[q][1]
        bone(d, (x, by + 5), ((x + fx) / 2 + (-1.5 if q < 2 else 1), (by + 6 + fy) / 2), 6, col); bone(d, ((x + fx) / 2 + (-1.5 if q < 2 else 1), (by + 6 + fy) / 2), (fx, fy - 1), 4, col)
        d.rectangle([fx - 1, fy - 1, fx + 2, fy], fill=C("241a1c"))
    t = math.sin(a) * 1.5
    d.line([(9, by - 2), (5, by - 4 + t), (6, by + 1 + t)], fill=dk, width=1)
    d.ellipse([7, by - 9, 35, by + 10], fill=fur); d.ellipse([22, by - 12, 45, by + 9], fill=fur)
    d.ellipse([10, by + 2, 34, by + 10], fill=mul(fur, .8))
    d.line([13, by - 7, 26, by - 9], fill=li, width=2)
    for q in range(9):                                      # bristles along the back
        x = 14 + q * 3.2; h = 3 + (q > 3) * 2 + (q % 2); y = by - 7 - max(0, min(1, (x - 18) / 12)) * 4
        d.polygon([(x - 2, y + 2), (x - 1 - (anim == "run"), y - h), (x + 2, y + 2)], fill=dk)
    d.ellipse([hx - 9, hy - 8, hx + 5, hy + 8], fill=fur)
    d.polygon([(hx, hy - 5), (hx + 12, hy + 1), (hx + 12, hy + 7), (hx - 1, hy + 8)], fill=li)
    d.rectangle([hx + 11, hy + 0, hx + 14, hy + 7], fill=sn); d.point((int(hx) + 13, int(hy) + 2), fill=dk); d.point((int(hx) + 13, int(hy) + 5), fill=dk)
    d.polygon([(hx - 7, hy - 6), (hx - 8, hy - 14), (hx - 2, hy - 8)], fill=dk); d.polygon([(hx - 3, hy - 7), (hx - 3, hy - 13), (hx + 2, hy - 6)], fill=li)
    d.line([(hx + 5, hy + 8), (hx + 9, hy + 6), (hx + 10, hy + 1)], fill=tusk, width=2)
    if anim == "hurt": d.line([hx + 1, hy - 3, hx + 4, hy], fill=C("241a1c")); d.line([hx + 4, hy - 3, hx + 1, hy], fill=C("241a1c"))
    else: d.rectangle([hx + 2, hy - 3, hx + 3, hy - 2], fill=C("ff6a4a") if anim in ("windup", "attack") else C("1a1014"))
    if anim == "windup" and i:
        for q in range(3): d.point((int(hx) + 16 + q, int(hy) + 3 - q * (i % 2)), fill=C("ffffff"))
    im = outline(im)
    return tint(im, (255, 90, 90), .35) if anim == "hurt" else im


def meat():
    im = Image.new("RGBA", (40, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    bone(d, (8, 31), (16, 23), 5, C("f0e6cc")); d.ellipse([4, 28, 9, 33], fill=C("f0e6cc")); d.ellipse([7, 31, 12, 36], fill=C("f0e6cc"))
    d.ellipse([12, 6, 34, 27], fill=C("a8483c")); d.ellipse([14, 7, 32, 22], fill=C("c8604a")); d.ellipse([18, 9, 28, 15], fill=C("e88a68"))
    d.arc([15, 10, 31, 25], 20, 130, fill=C("7a2c2c"), width=2)
    return outline(im)


def boulder(k):
    R = random.Random(k * 7 + 1); w, h = ((56, 44), (72, 52), (44, 34))[k]
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = 12; pts = []
    for q in range(m):
        t = q / m * math.tau; pts.append((w / 2 + (w / 2 - 2) * math.cos(t) * R.uniform(.9, 1), h * .56 + (h * .54) * math.sin(t) * R.uniform(.88, 1)))
    d.polygon(pts, fill=C("6f7883")); px = im.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3]:
                l = (x / w - .5) * .7 + (.5 - y / h) * 1.5 + .16 * math.sin(x * .5 + y * .35 + k) + .1 * math.sin(x * .23 - y * .6)
                px[x, y] = C("aab3b4") if l > .52 else C("8a939a") if l > .16 else C("6a7380") if l > -.3 else C("4c5464")
    for q in range(3):
        x, y = R.uniform(w * .3, w * .7), R.uniform(h * .3, h * .6); d.line([(x, y), (x + R.uniform(-5, 5), y + 7), (x + R.uniform(-8, 8), y + 13)], fill=C("4c5464"))
    for q in range(16):
        x = R.randrange(int(w * .2), int(w * .75)); col = [y for y in range(h) if px[x, y][3]]
        if col: d.line([x, col[0], x + 2, col[0] + R.randrange(1, 4)], fill=C("6a9a4c") if q % 3 else C("9cc860"))
    d.rectangle([0, h - 1, w, h], fill=(0, 0, 0, 0))
    return outline(im)


if __name__ == "__main__":
    for a, n in {"idle": 4, "run": 8, "windup": 3, "attack": 4, "hurt": 3}.items():
        save(sheet([boar(a, i, n) for i in range(n)]), "enemies/wild_boar/%s.png" % a)
    save(meat(), "weapons/meat/icon.png")
    for k in range(3): save(boulder(k), "objects/boulder_%d.png" % k)
