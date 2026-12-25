#!/usr/bin/env python3
"""Backdrop "heaven": the sky of the islands (same strips as backdrop_forest.py: 640x360 sky, 960 wide strips)"""
import math, os, random
from PIL import Image, ImageDraw
from people import C, mul
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/backgrounds/heaven/day/"); os.makedirs(D, exist_ok=True)
B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
R = random.Random(9)


def sky():
    im = Image.new("RGBA", (640, 360)); st = [C("3f7fc0"), C("6fb0dc"), C("a8d8ec"), C("e4f1ea"), C("ffe9c4")]
    for y in range(360):
        for x in range(640):
            k = y / 360 * 4; i = min(3, int(k)); f = k - i; f = math.floor(f * 8 + B[(y & 3) * 4 + (x & 3)] / 16) / 8; a, b = st[i], st[i + 1]; im.putpixel((x, y), tuple(int(a[q] + (b[q] - a[q]) * min(1, f)) for q in range(3)) + (255,))
    d = ImageDraw.Draw(im); d.ellipse([440, 40, 504, 104], fill=C("fff3cc")); d.ellipse([446, 46, 498, 98], fill=C("fffdf0")); im.save(D + "sky.png")


def puff(d, x, y, w, c, seed):
    r = random.Random(seed)
    for _ in range(int(w / 6)): q = r.randrange(8, 20); px = x + r.randrange(-w // 2, w // 2); k = 1 - abs(px - x) / (w / 2); q = int(q * (.5 + k)); d.ellipse([px - q, y - q, px + q, y + q * .6], fill=c)


def strip(h, fn, name):
    im = Image.new("RGBA", (960 * 3, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for o in (0, 960, 1920): fn(d, o)
    im.crop((960, 0, 1920, h)).save(D + name)


def clouds(d, o):
    for i, (x, y, w) in enumerate(((90, 70, 150), (330, 40, 110), (560, 100, 190), (800, 56, 130))): puff(d, o + x, y + 6, w, C("cfe2f0"), i); puff(d, o + x, y, w, C("ffffff"), i)


def island(d, x, y, w, c, seed, tower):
    r = random.Random(seed); pts = [(x - w / 2, y)]; n = 9
    for i in range(1, n): t = i / n; pts.append((x - w / 2 + w * t, y + math.sin(t * math.pi) * w * .5 + r.randrange(-5, 6)))
    pts.append((x + w / 2, y)); d.polygon(pts, fill=c); d.polygon([(q[0], y + (q[1] - y) * .55) for q in pts], fill=mul(c, 1.09)); d.rectangle([x - w / 2, y - 4, x + w / 2, y + 2], fill=mul(c, 1.2))
    for k in range(tower):
        tx = x - w * .3 + k * w * .24; h = r.randrange(24, 62); d.rectangle([tx, y - h, tx + 9, y - 3], fill=mul(c, 1.14)); d.rectangle([tx - 2, y - h - 3, tx + 11, y - h], fill=mul(c, 1.24)); d.polygon([(tx - 1, y - h - 3), (tx + 4, y - h - 14), (tx + 10, y - h - 3)], fill=mul(C("d8b87a"), .5 + c[0] / 420))


def far(d, o):
    for i, (x, y, w, t) in enumerate(((120, 70, 90, 2), (420, 40, 130, 3), (700, 84, 80, 1), (880, 50, 100, 2))): island(d, o + x, y, w, C("a9cde2"), i, t)


def mid(d, o):
    for i, (x, y, w, t) in enumerate(((250, 60, 170, 4), (640, 100, 130, 2), (900, 40, 110, 3))): island(d, o + x, y, w, C("86b2d2"), i + 9, t)


def near(d, o):
    for q, (y, c) in enumerate(((214, "a9cbe2"), (240, "bcd8ea"), (270, "cfe4f0"))):
        for i in range(9): puff(d, o + i * 107 + q * 37, y, 170, C(c), i + q * 20)
    d.rectangle([o, 284, o + 960, 420], fill=C("cfe4f0"))


sky(); strip(180, clouds, "clouds.png"); strip(170, far, "far.png"); strip(180, mid, "mid.png"); strip(400, near, "near.png")
