#!/usr/bin/env python3
"""Art for chapter two: the great bear (boss and the hero in rage), standing stones, pendant."""
import math
from PIL import Image, ImageDraw
from people import C, mul, outline, bone, tint
from prologue_art import save, sheet

BW, BH = 84, 78


def bear(anim, i, n, fur=C("6a4630"), eye=C("ffd23e"), mark=None):
    """Faces right, feet on the last row."""
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    dk, li, muz, claw = mul(fur, 0.68), mul(fur, 1.28), mul(fur, 1.7), C("efe6d2")
    a = i / n * math.tau
    gy = BH - 3
    # body centre, tilt (front higher = negative), head offset, feet (back near, back far, front near, front far)
    bx, by, tilt = 36.0, gy - 25.0, 0.0
    hd = [23.0, -6.0]
    feet = [(-14, 0), (-9, 0), (13, 0), (18, 0)]
    mouth = 0
    if anim == "idle":
        b = [0, 0, 1, 1][i % 4]; by += b; hd[1] += b
    elif anim in ("run", "push"):
        f = lambda q: (10 * math.cos(q), 7 * max(0.0, -math.sin(q)))
        ph = [f(a), f(a + 0.8), f(a + math.pi), f(a + math.pi + 0.8)]
        feet = [(feet[q][0] + ph[q][0], ph[q][1]) for q in range(4)]
        by -= 2.5 * math.sin(a * 2); tilt = 0.10 * math.sin(a); hd[1] += 2 * math.sin(a * 2)
    elif anim == "jump":
        tilt = -0.35; feet = [(-20, 2), (-15, 0), (18, 14), (22, 12)]; by -= 3
    elif anim == "fall":
        tilt = 0.2; feet = [(-20, 10), (-15, 12), (16, 2), (21, 4)]; by -= 2
    elif anim == "land":
        k = [7, 5, 3, 0][i]; by += k; hd[1] += k * 0.6
    elif anim == "windup":
        k = [0.5, 1.0, 1.0][i % 3]; tilt = -0.75 * k; by -= 5 * k; hd = [20.0, -8.0 - 6 * k]; feet = [(-12, 0), (-6, 0), (20, 24 * k), (27, 30 * k)]; mouth = 3
    elif anim in ("smash", "attack"):
        t = i % 5
        tilt = [-0.7, -0.4, 0.12, 0.16, 0.05][t]; by += [-5, -3, 3, 4, 1][t]; hd = [[20, -13], [25, -9], [27, 0], [27, 2], [24, -4]][t]
        feet = [(-13, 0), (-7, 0)] + [[(20, 26), (28, 32)], [(30, 20), (36, 24)], [(30, 1), (35, 0)], [(28, 0), (33, 0)], [(16, 0), (21, 0)]][t]
        mouth = [4, 5, 5, 3, 0][t]
    elif anim == "roar":
        tilt = -0.3; hd = [22.0, -14.0 + (i % 2)]; mouth = 6 + i % 2
    elif anim == "hurt":
        tilt = 0.12; hd = [19.0, 1.0]; by += 2; bx -= 3
    elif anim == "lie":
        b = [0, 0, 1, 1][i % 4]; by += 12 + b * .5; hd = [25.0, 5.0 + b]; feet = [(-16, 0), (-9, 0), (25, 0), (31, 0)]
    elif anim == "transform_intro":
        tilt = -0.5; hd = [20.0, -14.0 + i % 2]; mouth = 6; feet = [(-12, 0), (-6, 0), (18, 18), (24, 22)]
    ct, st = math.cos(tilt), math.sin(tilt)
    rot = lambda x, y: (bx + x * ct - y * st, by + x * st + y * ct)
    hips = [rot(-14, 6), rot(-10, 6), rot(13, 6), rot(16, 5)]

    def leg(q, col):
        h, (fx, fl) = hips[q], feet[q]
        f = (bx + fx, gy - fl)
        k = ((h[0] + f[0]) / 2 + (-3 if q < 2 else 2.5), (h[1] + f[1]) / 2)
        bone(d, h, k, 13 if q < 2 else 12, col)
        bone(d, k, (f[0], f[1] - 2), 9, col)
        d.ellipse([f[0] - 5, f[1] - 5, f[0] + 7, f[1] + 1], fill=col)
        for c in (0, 3, 6):
            d.line([f[0] + c, f[1] - 1, f[0] + c + 3, f[1] + 1], fill=claw)
    leg(1, dk); leg(3, dk)
    d.ellipse([rot(-24, -4)[0] - 4, rot(-24, -4)[1] - 4, rot(-24, -4)[0] + 4, rot(-24, -4)[1] + 4], fill=dk)
    # body: rump, belly, shoulder hump
    for x, y, r, c in ((-12, 0, 15, fur), (0, 1, 15, fur), (11, -3, 17, fur)):
        p = rot(x, y); d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=c)
    p0, p1 = rot(-16, 12), rot(14, 12)
    d.line([p0, p1], fill=dk, width=3)
    for q in range(-18, 20, 5):
        p = rot(q, -13 - (4 if 4 < q < 18 else 0)); d.line([p[0], p[1], p[0] - 4, p[1] - 3], fill=li, width=2)
    for q in range(-14, 16, 6):
        p = rot(q, 2 + (q % 4)); d.line([p[0], p[1], p[0] - 2, p[1] + 4], fill=dk)
    if mark:
        p = rot(9, -4)
        for x, y in ((0, 0), (1, -3), (-2, 2), (3, 2), (0, 4), (-3, -2)):
            d.rectangle([p[0] + x, p[1] + y, p[0] + x + 1, p[1] + y + 1], fill=mark)
    leg(0, fur); leg(2, mul(fur, 1.08))
    # head
    hx, hy = rot(hd[0], hd[1])
    for o in (-5, 3):
        d.ellipse([hx + o - 4, hy - 14, hx + o + 4, hy - 6], fill=fur); d.ellipse([hx + o - 2, hy - 12, hx + o + 2, hy - 8], fill=dk)
    d.ellipse([hx - 10, hy - 10, hx + 10, hy + 9], fill=mul(fur, 1.05))
    d.rounded_rectangle([hx + 3, hy - 3, hx + 16, hy + 5], 3, fill=muz)
    d.rectangle([hx + 13, hy - 4, hx + 17, hy - 1], fill=C("20151d"))
    if mouth:
        d.polygon([(hx + 3, hy + 4), (hx + 15, hy + 4), (hx + 12, hy + 5 + mouth), (hx + 3, hy + 4 + mouth)], fill=C("7a1f2a"))
        d.line([hx + 4, hy + 5 + mouth, hx + 12, hy + 6 + mouth], fill=muz, width=2)
        for q in (5, 9, 13):
            d.line([hx + q, hy + 4, hx + q, hy + 6], fill=C("ffffff"))
    else:
        d.line([hx + 5, hy + 4, hx + 14, hy + 4], fill=dk)
    d.line([hx + 1, hy - 6, hx + 6, hy - 4], fill=dk, width=2)
    d.rectangle([hx + 3, hy - 3, hx + 5, hy - 2], fill=eye)
    im = outline(im)
    return tint(im, (255, 90, 90), 0.4) if anim == "hurt" else im


def stone(k):
    im = Image.new("RGBA", (34, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    t = [6, 22, 40][k]
    c = C("7b7f92")
    d.polygon([(6, 83), (4, t + 14), (10, t), (24, t + 4), (30, t + 18), (28, 83)], fill=c)
    d.polygon([(6, 83), (4, t + 14), (10, t), (12, 83)], fill=mul(c, 0.72))
    d.line([12, t + 1, 23, t + 4], fill=mul(c, 1.3), width=2)
    for q in range(3):
        y = t + 22 + q * 13
        if y < 74:
            d.line([15, y, 20, y - 3], fill=C("b58cff")); d.line([20, y - 3, 18, y + 4], fill=C("b58cff")); d.point((22, y + 2), fill=C("e6d6ff"))
    d.rectangle([4, 80, 30, 83], fill=C("4f7a45"))
    return outline(im)


def main():
    normal = {"idle": 4, "run": 8, "windup": 3, "smash": 5, "roar": 4, "hurt": 2}
    for a, n in normal.items():
        save(sheet([bear(a, i, n, mark=C("7df0ff")) for i in range(n)]), "enemies/great_bear/%s.png" % a)
    rage = {"idle": 4, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 5, "smash": 5, "push": 8, "hurt": 2, "roar": 4, "transform_intro": 6}
    for a, n in rage.items():
        save(sheet([bear(a, i, n, C("4b2f33"), C("ff3b3b"), C("ff5a4a")) for i in range(n)]), "rage_bear/%s.png" % a)
    # the hero's own bear: the same great bear, only calm
    for a, n in rage.items():
        save(sheet([bear(a, i, n, mark=C("7df0ff")) for i in range(n)]), "bear/%s.png" % a)
    for k in range(3):
        save(stone(k), "objects/standing_stone_%d.png" % k)
    print("chapter 2 art done")


if __name__ == "__main__":
    main()
