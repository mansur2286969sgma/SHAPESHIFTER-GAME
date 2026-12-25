#!/usr/bin/env python3
"""Wooden interface pieces (assets/ui): nine-patch boards, parchment, buttons, slot rings, hearts."""
import math, os, random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui")
def hx(s): return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
WD = [hx(c) for c in ("150d0c", "3a251b", "5d3d27", "835a36", "ad8250")]
BN = [hx(c) for c in ("6d604f", "b7a884", "eadfbd")]
B4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
def new(w, h): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def save(im, n): im.save(os.path.join(OUT, n + ".png"))

def grain(im, x0, y0, x1, y1, seed, dark=False):
    px = im.load()
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g = math.sin(y * 1.7 + math.sin(x * .055 + seed) * 2.2); c = WD[2] if g > -.3 else WD[1]; c = WD[3] if g > .86 else c
            if dark: c = hx("33211a") if g > .5 else hx("2a1a15") if g > -.5 else hx("241613")
            px[x, y] = c

def plank(im, x0, y0, x1, y1, seed, rough=True):
    r = random.Random(seed); px = im.load(); grain(im, x0, y0, x1, y1, seed)
    for x in range(x0, x1 + 1): px[x, y0] = WD[4]; px[x, y1] = WD[0]
    if rough:
        for y in range(y0, y1 + 1):
            for k in range(r.randrange(0, 3)): px[x0 + k, y] = (0, 0, 0, 0)
            for k in range(r.randrange(0, 3)): px[x1 - k, y] = (0, 0, 0, 0)

def peg(im, x, y):
    d = ImageDraw.Draw(im); d.rectangle((x, y, x + 2, y + 2), fill=WD[0]); d.rectangle((x, y, x + 1, y + 1), fill=BN[1]); d.point((x, y), fill=BN[2])

def board(name, w=172, h=108, dark=True):
    """framed board: dark planks inside, a wooden rim, a peg in every corner"""
    im = new(w, h); d = ImageDraw.Draw(im); grain(im, 0, 0, w - 1, h - 1, 3, dark)
    d.rectangle((0, 0, w - 1, h - 1), outline=WD[0]); d.rectangle((1, 1, w - 2, h - 2), outline=WD[3]); d.rectangle((2, 2, w - 3, h - 3), outline=WD[2]); d.rectangle((3, 3, w - 4, h - 4), outline=WD[2]); d.rectangle((4, 4, w - 5, h - 5), outline=WD[0])
    d.line((1, 1, w - 2, 1), fill=WD[4]); d.line((1, 1, 1, h - 2), fill=WD[4])
    for x in (2, w - 5):
        for y in (2, h - 5): peg(im, x, y)
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)): im.putpixel((x, y), (0, 0, 0, 0))
    save(im, name)

def button(name, fill, top, rim, low):
    im = new(24, 16); d = ImageDraw.Draw(im); d.rectangle((0, 0, 23, 15), fill=WD[0]); d.rectangle((1, 1, 22, 14), fill=fill); d.line((1, 1, 22, 1), fill=top); d.line((1, 14, 22, 14), fill=low)
    if rim: d.rectangle((0, 0, 23, 15), outline=rim)
    for x, y in ((0, 0), (23, 0), (0, 15), (23, 15)): im.putpixel((x, y), (0, 0, 0, 0))
    save(im, name)

def ring(name, r, on, fill=None):
    n = 2 * r + 3; im = new(n, n); c = n // 2
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            q = math.hypot(x, y)
            if q <= r + .3:
                im.putpixel((c + x, c + y), WD[0] if q > r - .7 else ((BN[2] if x + y < 0 else BN[1]) if on else (WD[4] if x + y < 0 else WD[2])) if q > r - 2 else WD[1] if q > r - 3 else (fill or hx("241a18")))
    save(im, name)

def heart(name, f):
    M = [".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."]; C = [hx(c) for c in ("7c1f2b", "c23b3f", "f08a72")]; im = new(9, 9)
    on = lambda i, j: 0 <= j < 7 and 0 <= i < 7 and M[j][i] == "#"
    for j in range(-1, 8):
        for i in range(-1, 8):
            if on(i, j): im.putpixel((i + 1, j + 1), (C[2] if (i, j) in ((1, 1), (1, 2), (2, 1)) else C[0] if j > 4 or i == 6 else C[1]) if i < f * 7 else hx("33201d"))
            elif any(on(i + a, j + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): im.putpixel((i + 1, j + 1), WD[0])
    save(im, name)

def parchment():
    w, h = 348, 70; im = new(w, h); px = im.load(); P = [hx(c) for c in ("8f7a55", "bfa676", "d8c494")]; r = random.Random(2)
    for y in range(6, h - 6):
        a, b = 7 + r.randrange(2), 7 + r.randrange(2)
        for x in range(a, w - b):
            e = min(x - 7, w - 8 - x, (y - 5) * 2, (h - 6 - y) * 2); v = max(0, min(1.99, e / 16 + .25 + .25 * math.sin(x * .09) * math.sin(y * .21))); k = int(v); px[x, y] = P[min(2, k + (v - k > B4[y % 4][x % 4] / 16))]
    for y0 in (0, h - 6): plank(im, 2, y0, w - 3, y0 + 5, y0 + 2, False)
    for x in (3, w - 4):
        for y in (3, h - 4):
            for j in range(-3, 4):
                for i in range(-3, 4):
                    q = math.hypot(i, j)
                    if q <= 3.3 and 0 <= x + i < w and 0 <= y + j < h: px[x + i, y + j] = WD[0] if q > 2.6 else BN[2] if i + j < 0 else BN[1]
    save(im, "parchment")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    board("board")
    im = new(240, 44); plank(im, 0, 0, 239, 43, 5, False); [peg(im, x, 2) for x in (2, 235)]; save(im, "sign")
    im = new(160, 24); plank(im, 0, 0, 159, 23, 3); save(im, "plank")
    button("button", hx("4a2f21"), hx("6b4730"), None, hx("33201a")); button("button_hover", hx("6b4730"), hx("9a6e44"), None, hx("4a2f21")); button("button_on", hx("7a5230"), hx("b98a4c"), BN[2], hx("5d3d27")); button("button_off", hx("2f211c"), hx("3a2a22"), None, hx("241815"))
    button("focus", (0, 0, 0, 0), (0, 0, 0, 0), BN[2], (0, 0, 0, 0))
    ring("slot", 12, False); ring("slot_on", 12, True); ring("ring", 4, True)
    for n, on in (("check", True), ("uncheck", False)):
        im = new(11, 11); d = ImageDraw.Draw(im); d.rectangle((0, 0, 10, 10), fill=WD[0]); d.rectangle((1, 1, 9, 9), fill=WD[3]); d.rectangle((2, 2, 8, 8), fill=hx("241a18"))
        if on:
            for x, y in ((3, 5), (4, 6), (5, 7), (6, 5), (6, 6), (7, 4), (8, 3), (9, 2)): d.rectangle((x - 1, y, x, y), fill=hx("d9e08a"))
        save(im, n)
    heart("heart", 1); heart("heart_half", .5); heart("heart_empty", 0); parchment()
    im = new(34, 38); d = ImageDraw.Draw(im); d.rectangle((0, 0, 33, 37), fill=WD[0]); d.rectangle((1, 1, 32, 36), fill=WD[3]); d.line((1, 1, 32, 1), fill=WD[4]); d.rectangle((3, 3, 30, 34), fill=hx("2b3a3a")); d.rectangle((1, 35, 32, 36), fill=WD[2]); save(im, "portrait")
