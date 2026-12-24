#!/usr/bin/env python3
"""Art for the prologue: dragon, wolf, burnt houses, bandit camp."""
import math
import os
import random
from PIL import Image, ImageDraw
from people import ROOT, C, mul, outline, bone, tint


def save(img, rel):
    p = os.path.join(ROOT, "assets", "sprites", rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def sheet(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.alpha_composite(f, (i * w, 0))
    return s


# ---------------------------------------------------------------- dragon (200x200, faces right)
def dragon(i, n, roar=False):
    S = Image.new("RGBA", (200, 200), (0, 0, 0, 0))
    a = i / n * math.tau
    flap = math.sin(a)
    by = 100 - flap * 5
    body, dk, belly, mem = C("7c2433"), C("4e1626"), C("e08a45"), C("a83a3a")

    def wing(far):
        im = Image.new("RGBA", S.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        k = 0.62 if far else 1.0
        x0, y0 = (112 if far else 100), by - 12
        up = 52 * flap
        el = (x0 - 14, y0 - 16 - up * 0.45)
        wr = (x0 + (6 if far else 2), y0 - 28 - up * 0.72)
        tips = [(wr[0] - 24 - q * 19, wr[1] + 4 + q * (13 + 7 * (1 - flap)) - up * (0.25 - q * 0.07)) for q in range(4)]
        poly = [(x0, y0), el, wr]
        prev = wr
        for t in tips:
            m = ((prev[0] + t[0]) / 2 + 3, (prev[1] + t[1]) / 2 + 6)
            if prev is not wr:
                poly.append(m)
            poly.append(t)
            prev = t
        poly += [((prev[0] + x0 - 30) / 2, (prev[1] + y0 + 12) / 2 - 6), (x0 - 30, y0 + 12)]
        d.polygon(poly, fill=mul(mem, k * 0.8))
        for t in tips:
            d.line([wr, t], fill=mul(dk, k * 1.2), width=2)
        bone(d, (x0, y0), el, 6, mul(body, k)); bone(d, el, wr, 5, mul(body, k))
        d.line([wr[0], wr[1], wr[0] + 5, wr[1] - 5], fill=C("e8dcc0"), width=2)
        S.alpha_composite(outline(im))
    wing(True)
    im = Image.new("RGBA", S.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # tail
    pts = [(82 - q * 7.5, by + 2 + math.sin(a - q * 0.55) * q * 0.9 + q * 0.6) for q in range(10)]
    for q in range(9):
        bone(d, pts[q], pts[q + 1], max(2, 15 - int(q * 1.5)), body)
    tx, ty = pts[-1]
    d.polygon([(tx + 3, ty), (tx - 7, ty - 7), (tx - 11, ty), (tx - 7, ty + 6)], fill=dk)
    # hind legs tucked
    bone(d, (90, by + 8), (80, by + 20), 7, dk); bone(d, (80, by + 20), (70, by + 19), 4, dk)
    # body
    d.ellipse([74, by - 14, 126, by + 15], fill=body)
    d.chord([80, by - 8, 122, by + 15], 10, 170, fill=belly)
    for q in range(5):
        d.line([88 + q * 7, by + 6, 86 + q * 7, by + 13], fill=mul(belly, 0.75))
    # front leg
    bone(d, (116, by + 8), (122, by + 19), 6, mul(body, 0.85)); bone(d, (122, by + 19), (116, by + 24), 4, mul(body, 0.85))
    for q in (-3, 0, 3):
        d.line([115 + q, by + 25, 114 + q, by + 29], fill=C("e8dcc0"))
    # neck
    nk = [(118, by - 3), (130, by - 11), (141, by - 21 - flap), (152, by - 26 - flap * 1.5)]
    for q in range(3):
        bone(d, nk[q], nk[q + 1], 15 - q * 2, body)
    for q in range(3):
        d.line([nk[q][0] + 3, nk[q][1] + 5, nk[q + 1][0] + 2, nk[q + 1][1] + 5], fill=belly, width=3)
    # head
    hx, hy = nk[3]
    o = 7 if roar else 1
    d.polygon([(hx - 5, hy - 8), (hx + 8, hy - 9), (hx + 25, hy - 2), (hx + 26, hy + 2), (hx + 4, hy + 5), (hx - 6, hy + 6)], fill=body)
    d.polygon([(hx - 2, hy + 5), (hx + 5, hy + 4), (hx + 22, hy + 4 + o), (hx + 20, hy + 7 + o), (hx + 2, hy + 9)], fill=mul(body, 0.8))
    for q in range(4):
        d.line([hx + 9 + q * 4, hy + 3, hx + 9 + q * 4, hy + 5], fill=C("fff6e0"))
    d.polygon([(hx - 2, hy - 8), (hx - 18, hy - 17), (hx - 6, hy - 3)], fill=C("d8c8a4"))
    d.polygon([(hx + 3, hy - 8), (hx - 9, hy - 20), (hx, hy - 6)], fill=C("e8dcc0"))
    d.rectangle([hx + 7, hy - 5, hx + 10, hy - 4], fill=C("ffd84a")); d.point((int(hx) + 9, int(hy) - 4), fill=C("2a0a10"))
    d.point((int(hx) + 23, int(hy) - 1), fill=dk)
    if roar:
        d.ellipse([hx + 14, hy + 4, hx + 24, hy + 10], fill=C("ffb33a"))
    # back spikes
    line = [(q * 1.0, None) for q in range(0)]
    for x, y in [(148, nk[2][1] - 9), (138, nk[1][1] - 15), (127, by - 21), (116, by - 17), (106, by - 17), (94, by - 16), (84, by - 12)] + [(p[0], p[1] - 7 + q * 0.5) for q, p in enumerate(pts[1:7])]:
        d.polygon([(x - 3, y + 4), (x - 5, y - 4), (x + 3, y + 3)], fill=dk)
    S.alpha_composite(outline(im))
    wing(False)
    return S


# ---------------------------------------------------------------- wolf (52x34, faces right)
def wolf(anim, i, n):
    im = Image.new("RGBA", (52, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    fur, dk, li, belly = C("6d7488"), C("474c60"), C("98a0b2"), C("c6cbd4")
    a = i / n * math.tau
    gy = 32
    by, hx, hy, open_ = 18.0, 39.0, 12.0, 0
    legs = [(0, 0)] * 4
    if anim == "idle":
        by += [0, 0, 1, 1][i % 4]; hy += [0, 0, 1, 1][i % 4]
    elif anim == "run":
        legs = [(7 * math.cos(a + o), 5 * max(0, -math.sin(a + o))) for o in (0, 0.7, math.pi, math.pi + 0.7)]
        by -= 1.5 * math.sin(a * 2); hy += 1 - math.sin(a * 2)
    elif anim == "windup":
        by += 4; hx -= 3; hy += 7; legs = [(-2, 0), (-2, 0), (4, 0), (4, 0)]; open_ = 1
    elif anim == "attack":
        by -= [1, 4, 4, 1][i]; hx += 4; hy += 0; open_ = [4, 5, 2, 0][i]
        legs = [(-9, 3), (-8, 2), (8, 6), (9, 5)]
    elif anim == "hurt":
        hx -= 3; hy += 3; by += 1
    base = [13, 17, 31, 35]
    for q in (1, 3, 0, 2):
        col = dk if q in (1, 3) else fur
        x = base[q]
        fx, fy = x + legs[q][0], gy - legs[q][1]
        kx, ky = (x + fx) / 2 + (-2.5 if q < 2 else 1.5), (by + 3 + fy) / 2
        bone(d, (x, by + 3), (kx, ky), 5 if q < 2 else 4, col); bone(d, (kx, ky), (fx, fy - 1), 3, col)
        d.line([fx - 1, fy, fx + 2, fy], fill=col, width=2)
    s = math.sin(a) * 2
    d.polygon([(11, by - 3), (3, by - 4 + s), (0, by + 2 + s), (4, by + 4 + s), (12, by + 3)], fill=dk)
    d.polygon([(0, by + 2 + s), (3, by + 0 + s), (4, by + 4 + s)], fill=li)
    d.rounded_rectangle([9, by - 6, 37, by + 6], 6, fill=fur)
    d.line([14, by + 6, 30, by + 6], fill=belly, width=2)
    d.polygon([(26, by - 7), (hx - 1, hy - 6), (hx + 3, hy + 5), (32, by + 8), (26, by + 4)], fill=li)
    for q in range(5):
        d.line([25 + q * 3, by - 7 - q * 0.8, 23 + q * 3, by - 10 - q], fill=dk, width=2)
    d.line([12, by - 6, 28, by - 7], fill=dk, width=2)
    d.ellipse([hx - 6, hy - 5, hx + 4, hy + 5], fill=fur)
    d.polygon([(hx + 1, hy - 2), (hx + 11, hy + 1), (hx + 11, hy + 3), (hx + 1, hy + 4)], fill=li)
    d.polygon([(hx, hy + 4), (hx + 9, hy + 4 + open_), (hx + 7, hy + 5 + open_), (hx - 1, hy + 6)], fill=belly)
    d.point((int(hx) + 11, int(hy) + 1), fill=C("20151d"))
    if open_:
        for q in (3, 6, 9):
            d.line([hx + q, hy + 4, hx + q, hy + 5], fill=C("ffffff"))
    for o, c in ((-5, dk), (-1, fur)):
        d.polygon([(hx + o - 2, hy - 3), (hx + o - 1, hy - 10), (hx + o + 3, hy - 4)], fill=c)
    d.line([hx + 1, hy - 1, hx + 3, hy], fill=C("ffd23e"), width=1)
    im = outline(im)
    return tint(im, (255, 90, 90), 0.4) if anim == "hurt" else im


# ---------------------------------------------------------------- buildings and camp
def house(burnt, seed=1):
    R = random.Random(seed)
    im = Image.new("RGBA", (150, 130), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    wall, beam, roof = (C("cdb48a"), C("6b452e"), C("a8503c")) if not burnt else (C("6a5a52"), C("2c2024"), C("3a2a30"))
    d.rectangle([18, 62, 132, 129], fill=wall)
    for y in range(66, 128, 9):
        for x in range(20, 130, 13):
            if R.random() < 0.3:
                d.line([x, y, x + 5, y], fill=mul(wall, 0.85))
    d.rectangle([18, 118, 132, 129], fill=C("7a7474") if not burnt else C("4a4448"))
    for x in range(20, 130, 11):
        d.line([x, 119, x, 129], fill=C("4b4448"))
    for x in (18, 52, 98, 128):
        d.rectangle([x, 62, x + 4, 129], fill=beam)
    d.rectangle([18, 62, 132, 66], fill=beam)
    d.rectangle([62, 86, 86, 129], fill=C("4a2f22") if not burnt else C("140f14"))
    d.arc([62, 80, 86, 96], 180, 360, fill=beam, width=3)
    if not burnt:
        for x in (66, 72, 78, 83):
            d.line([x, 90, x, 128], fill=C("6b452e"))
        d.point((82, 108), fill=C("f2cf6b"))
    for x in (30, 106):
        d.rectangle([x, 80, x + 16, 98], fill=beam)
        d.rectangle([x + 2, 82, x + 14, 96], fill=C("ffd883") if not burnt else C("1c1318"))
        d.line([x + 8, 82, x + 8, 96], fill=beam); d.line([x + 2, 89, x + 14, 89], fill=beam)
    # roof
    for row in range(9):
        y = 62 - row * 6
        x0, x1 = 6 + row * 6, 144 - row * 6
        c = mul(roof, 1.0 + 0.05 * (row % 2))
        d.rectangle([x0, y - 6, x1, y], fill=c)
        for x in range(int(x0) + (row % 2) * 4, int(x1), 9):
            d.line([x, y - 5, x, y], fill=mul(roof, 0.72))
        d.line([x0, y, x1, y], fill=mul(roof, 0.6))
    if burnt:
        px = im.load()
        cx = 95
        for y in range(0, 100):
            wob = int(6 * math.sin(y * 0.5) + R.randint(-3, 3))
            half = int(44 - y * 0.42)
            for x in range(cx - half + wob, cx + half + wob):
                if 0 <= x < 150 and half > 0 and px[x, y][3]:
                    px[x, y] = (0, 0, 0, 0)
        for k in range(6):
            x = 62 + k * 13
            d.line([x, 66, x + R.randint(-12, 12), 24 + R.randint(-6, 14)], fill=beam, width=3)
        for k in range(26):
            x, y = R.randint(18, 130), R.randint(66, 126)
            d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=C("2a2026"))
        for k in range(16):
            x, y = R.randint(20, 130), R.randint(100, 128)
            d.point((x, y), fill=C("ff8a3a"))
    return outline(im)


def cage(open_):
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w, dk = C("8a6240"), C("5f4029")
    d.rectangle([4, 57, 59, 62], fill=w); d.rectangle([4, 4, 59, 9], fill=w)
    d.line([4, 62, 59, 62], fill=dk); d.line([4, 9, 59, 9], fill=dk)
    xs = [5, 14, 23] if open_ else [5, 14, 23, 32, 41, 50, 57]
    for x in xs + ([57] if open_ else []):
        d.rectangle([x, 8, x + 2, 58], fill=w); d.line([x + 2, 9, x + 2, 57], fill=dk)
    if not open_:
        d.rectangle([33, 30, 43, 39], fill=C("8d93a3")); d.arc([35, 24, 41, 34], 180, 360, fill=C("c3c8d4"), width=2); d.rectangle([37, 33, 38, 36], fill=C("2a2430"))
    for x in (4, 58):
        for y in (6, 59):
            d.point((x, y), fill=C("e6dcc0"))
    return outline(im)


def tent():
    im = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    a, b = C("8f4338"), C("b86a4a")
    d.polygon([(48, 4), (92, 62), (4, 62)], fill=a)
    for k in range(4):
        d.polygon([(48, 4), (12 + k * 22, 62), (22 + k * 22, 62)], fill=b)
    d.polygon([(48, 18), (62, 62), (36, 62)], fill=C("1f161e")); d.polygon([(48, 18), (62, 62), (56, 62)], fill=mul(a, 0.7))
    d.line([48, 0, 48, 8], fill=C("6b452e"), width=2)
    d.polygon([(20, 40), (32, 38), (30, 50), (18, 51)], fill=C("d0a468")); d.line([20, 42, 30, 41], fill=C("5f4029"))
    return outline(im)


def palisade():
    im = Image.new("RGBA", (96, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(9):
        x, t = 3 + k * 10, 8 + (k * 7) % 6
        c = mul(C("7d5637"), 0.9 + 0.12 * (k % 3))
        d.polygon([(x, t + 8), (x + 4, t), (x + 8, t + 8), (x + 8, 71), (x, 71)], fill=c)
        d.line([x + 7, t + 9, x + 7, 71], fill=mul(c, 0.7)); d.line([x + 2, t + 14, x + 2, 60], fill=mul(c, 1.15))
    for y in (30, 54):
        d.line([2, y, 93, y + 1], fill=C("c9b07a"), width=2)
    return outline(im)


def banner():
    im = Image.new("RGBA", (32, 88), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 2, 6, 87], fill=C("6b452e")); d.rectangle([4, 6, 28, 8], fill=C("6b452e"))
    d.polygon([(8, 9), (28, 9), (28, 48), (18, 40), (8, 48)], fill=C("8e2f35")); d.line([9, 10, 9, 45], fill=C("b8494a"))
    d.ellipse([13, 16, 23, 25], fill=C("e8dcc0")); d.rectangle([15, 24, 21, 28], fill=C("e8dcc0"))
    d.rectangle([15, 19, 16, 21], fill=C("8e2f35")); d.rectangle([20, 19, 21, 21], fill=C("8e2f35"))
    d.line([12, 34, 24, 28], fill=C("e8dcc0"), width=2); d.line([12, 28, 24, 34], fill=C("e8dcc0"), width=2)
    return outline(im)


def cart():
    im = Image.new("RGBA", (72, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w = C("7a5236")
    d.polygon([(6, 12), (62, 24), (58, 36), (4, 26)], fill=w)
    for k in range(4):
        d.line([8 + k * 14, 13 + k * 3, 6 + k * 14, 27 + k * 3], fill=mul(w, 0.7))
    d.line([62, 28, 71, 41], fill=mul(w, 0.8), width=3)
    d.ellipse([8, 20, 30, 42], outline=C("4b3222"), width=3)
    for q in range(4):
        a = q * math.pi / 4
        d.line([19 - 9 * math.cos(a), 31 - 9 * math.sin(a), 19 + 9 * math.cos(a), 31 + 9 * math.sin(a)], fill=C("4b3222"))
    d.rounded_rectangle([28, 6, 46, 20], 3, fill=C("c9a878")); d.line([30, 10, 44, 11], fill=C("8a6a44"))
    return outline(im)


def main():
    save(sheet([dragon(i, 8) for i in range(8)]), "objects/dragon.png")
    save(sheet([dragon(i, 8, True) for i in range(8)]), "objects/dragon_fire.png")
    for a, n in {"idle": 4, "run": 8, "windup": 2, "attack": 4, "hurt": 2}.items():
        save(sheet([wolf(a, i, n) for i in range(n)]), "enemies/wolf/%s.png" % a)
    save(house(False), "objects/village_house.png")
    save(house(True, 3), "objects/village_house_burnt.png")
    save(cage(False), "objects/cage.png"); save(cage(True), "objects/cage_open.png")
    save(tent(), "objects/tent.png"); save(palisade(), "objects/palisade.png")
    save(banner(), "objects/bandit_banner.png"); save(cart(), "objects/broken_cart.png")
    print("prologue art done")


if __name__ == "__main__":
    main()
