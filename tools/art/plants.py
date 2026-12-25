#!/usr/bin/env python3
"""Ferns, flowers, mushrooms along the ground: assets/sprites/objects/plants_<time>.png (8 pictures of 24x20)."""
import os
from PIL import Image
from backdrop_forest import hx, H, mix
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "objects")
PAL = {"day": (H("2f6b3c", "55994a", "a4d463"), H("f7f3e0", "e9708a", "f5c84c"), H("c0574a", "de7d62", "efe2c8")),
       "evening": (H("445050", "74784c", "d8a858"), H("ffe6c0", "f08070", "ffc060"), H("a84c50", "d87058", "f0d0a8")),
       "night": (H("205450", "388060", "88c88c"), H("dcecf0", "b080c0", "e8d890"), H("9c5068", "c87880", "d8dcd8"))}
def fern(im, ox, s, p):
    px = im.load()
    for a in (-1.25, -.75, -.25, .25, .75, 1.25):
        for k in range(int(s * (1.1 - abs(a) * .18))):
            X = 12 + a * k * .8; Y = 19 - k * .95 + (k * k) * .035 * abs(a) * 24 / s
            for j in (-1, 0, 1):
                x, y = int(X + j), int(Y + abs(j) * (k % 2))
                if (k > 2 or j == 0) and 0 <= x < 24 and 0 <= y < 20: px[ox + x, y] = (*(p[0] if j < 0 else p[1] if j == 0 else p[2]), 255)
def flower(im, ox, c, g, spots):
    px = im.load()
    for x, h in spots:
        for k in range(h): px[ox + x, 19 - k] = (*g[1 if k % 3 else 0], 255)
        px[ox + x + 1, 18] = (*g[1], 255); y = 19 - h
        for dx, dy, q in ((-1, 0, mix(c, (0, 0, 0), .18)), (1, 0, c), (0, -1, mix(c, (255, 255, 255), .45)), (0, 1, mix(c, (0, 0, 0), .18)), (0, 0, hx("f5c84c") if c != hx("f5c84c") else hx("b87830"))): px[ox + x + dx, y + dy] = (*q, 255)
for t, (g, f, m) in PAL.items():
    im = Image.new("RGBA", (192, 20), (0, 0, 0, 0)); px = im.load()
    for i, s in enumerate((15, 11, 8)): fern(im, i * 24, s, g)
    flower(im, 72, f[0], g, ((8, 6), (13, 8))); flower(im, 96, f[1], g, ((12, 7),)); flower(im, 120, f[2], g, ((7, 5), (12, 7), (16, 5)))
    for x, h in ((8, 4), (13, 7), (17, 3)):
        for k in range(h): px[144 + x, 19 - k] = (*m[2], 255)
        w = 1 if h < 4 else 2
        for q in range(-w, w + 1): px[144 + x + q, 19 - h] = (*m[0], 255)
        for q in range(-w + 1, w): px[144 + x + q, 18 - h] = (*m[1], 255)
    for x in range(5, 19, 2):
        h = 3 + (x * 7) % 5
        for k in range(h): px[168 + x + (k > 3), 19 - k] = (*(g[2] if k == h - 1 else g[1] if k > 1 else g[0]), 255)
    im.save(os.path.join(OUT, "plants_%s.png" % t))
