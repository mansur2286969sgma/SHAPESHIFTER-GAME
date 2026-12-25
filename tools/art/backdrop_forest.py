#!/usr/bin/env python3
"""Layered forest background in three times of day (assets/backgrounds/forest/<time>/*.png).

Every strip tiles horizontally over 960 px. Layers from back to front:
sky (static), clouds (drift), far / mid / near pines, trunks, canopy. scripts/effects/backdrop.gd shows them.
"""
import math, os, random
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "backgrounds", "forest")
TW, VW, VH = 960, 640, 360
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

def hx(s): return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
def H(*a): return [hx(x) for x in a]
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def dith(v, x, y): i = int(v); return i + (v - i > B4[y % 4][x % 4])

DAY = dict(sky=H("6fb4c4", "8fcbc8", "b4dccb", "d9e9c8", "f6efc4"), sun=(470, 84), sr=26, sc=H("fffbe2", "ffeeb4"), cl=H("a9d2cd", "c8e4d6", "e8f3df", "fdfbe9"),
    p1=H("8fc3b4", "98cbb8", "a6d4bc"), p2=H("4f9288", "5da08d", "8cc59a"), p3=H("2b625c", "357466", "77b277"), m=H("d8ecc8", "b4d8b4", "86bf98"),
    T=H("4a3338", "62443f", "86604c", "e0b77c"), LV=H("24583f", "3a7d49", "66ab52", "b4d968"), ray=(255, 243, 192), ra=.34, stars=0)
EVE = dict(sky=H("5c5a9c", "9068a8", "cc7ca0", "f49c84", "ffcf8c"), sun=(470, 122), sr=29, sc=H("fff4cc", "ffdc94"), cl=H("a8689c", "d88498", "f8b494", "ffe2b0"),
    p1=H("c08098", "c88c98", "dca090"), p2=H("80608c", "90688c", "d0908c"), p3=H("40406c", "50486c", "b87470"), m=H("f8b494", "d88c8c", "9c6c84"),
    T=H("38284a", "503450", "744850", "ffb070"), LV=H("3c3c60", "685060", "b46c58", "f8b060"), ray=(255, 220, 152), ra=.3, stars=0)
NIGHT = dict(sky=H("24386c", "30508c", "4070a4", "5c94b4", "8cc0c0"), sun=(470, 82), sr=30, sc=H("fbfbe4", "e0e8d0"), cl=H("4c74a4", "6890b4", "90b4c8", "c4dcd8"),
    p1=H("5088a0", "5890a4", "68a0ac"), p2=H("305f84", "386a8a", "64a0a4"), p3=H("1c3c60", "244868", "4c8890"), m=H("78b0b8", "5890a4", "38688c"),
    T=H("202848", "2c3858", "405070", "a0d0d0"), LV=H("183850", "245464", "3c7c78", "88c4a4"), ray=(208, 236, 236), ra=.16, stars=130)

class Strip:
    """RGBA picture that wraps horizontally"""
    def __init__(s, h, w=TW): s.a = np.zeros((h, w, 4), np.uint8); s.h, s.w = h, w
    def p(s, x, y, c, al=255):
        if 0 <= y < s.h: s.a[y, x % s.w] = (*c, al)
    def save(s, path): Image.fromarray(s.a, "RGBA").save(path)

def sky(P):
    im = Strip(VH, VW); c = P["sky"]; n = len(c) - 1; sx, sy = P["sun"]; r = random.Random(4)
    for y in range(VH):
        for x in range(VW):
            v = min(1, y / 262) * (n - .01) + max(0, 1 - math.hypot(x - sx, y - sy) / 230) ** 1.5 * 1.7
            im.p(x, y, c[min(n, dith(min(n - .01, v), x, y))])
    for _ in range(P["stars"]):
        x, y = r.randrange(VW), r.randrange(150)
        if math.hypot(x - sx, y - sy) > 60: im.p(x, y, r.choice(H("a8c8dc", "ffffff", "7ca4c4")))
    sr = P["sr"]
    for y in range(-sr, sr + 1):
        for x in range(-sr, sr + 1):
            if x * x + y * y <= (sr - .4) ** 2:
                im.p(sx + x, sy + y, P["sc"][0] if math.hypot(x + sr * .2, y + sr * .2) < sr * (.86 + .16 * B4[y % 4][x % 4]) else P["sc"][1])
    if P["stars"]:
        for cx, cy, cr in ((-10, -8, 5), (8, 4, 8), (-5, 13, 4), (14, -12, 3)):
            for y in range(-cr, cr + 1):
                for x in range(-cr, cr + 1):
                    if x * x + y * y <= cr * cr: im.p(sx + cx + x, sy + cy + y, hx("ccd8cc") if x * x + y * y < (cr - 1) ** 2 or x + y < 0 else hx("dce4d4"))
    return im

def cloud(im, cx, cy, w, h, c, seed):
    r = random.Random(seed); best = {}
    for _ in range(int(w / 7) + 4):
        t = r.uniform(-1, 1); br = (1 - abs(t)) ** .6 * h * r.uniform(.45, .72) + 3; bx = cx + t * w * .5; by = cy - br * .55 - (1 - abs(t)) * h * r.uniform(0, .45)
        for y in range(int(by - br), int(by + br) + 1):
            if y > cy: break
            for x in range(int(bx - br), int(bx + br) + 1):
                if ((x - bx) ** 2 + (y - by) ** 2) / br ** 2 <= 1:
                    s = (-(x - bx) * .4 - (y - by) * .9) / br * .55 + .45 - max(0, (y - (cy - h * .5)) / h) * .55
                    if s > best.get((x, y), -9): best[(x, y)] = s
    for (x, y), s in best.items(): im.p(x, y, c[min(3, dith(max(0, min(2.99, s * 3.1)), x, y))])

def pine(im, x, base, h, cols, seed, detail=True):
    r = random.Random(seed); top = base - h; tw = max(1, h // 34)
    for y in range(top + h // 4, base + 6):
        for k in range(-tw, tw + 1): im.p(x + k, y, cols[0] if k < tw else cols[1])
    y, step = top, 0
    while y < base - h * .13:
        t = (y - top) / h; half = 2 + t * h * .30 * (.78 + .34 * r.random()); th = 3 + int(t * h * .055) + r.randrange(2)
        for sd in (-1, 1):
            hh = int(half * (.82 + .3 * r.random()))
            for k in range(hh + 1):
                f = k / max(1, hh); drop = int(f * f * th * 1.5 + f * 2); thick = max(1, int((1 - f) * th + 1.4))
                for j in range(thick):
                    c = cols[0]
                    if detail and j == 0 and sd > 0 and f > .15: c = cols[2] if (k + step) % 3 else cols[1]
                    elif detail and j <= 1 and f > .1: c = cols[1] if (k * 7 + j + step) % 4 else cols[0]
                    im.p(x + sd * k, y + drop + j, c)
                if detail and k % 3 == step % 3 and f > .25:
                    im.p(x + sd * k, y + drop + thick, cols[0])
                    if r.random() < .5: im.p(x + sd * k, y + drop + thick + 1, cols[0])
        y += max(2, int(th * .95)); step += 1
    for k in range(4): im.p(x, top - k + 1, cols[1])

def fog(im, y0, y1, col, a, fill):
    """lower part of a row of trees sinks into the mist; from y1 on the strip is filled"""
    for y in range(max(0, y0), im.h):
        for x in range(im.w):
            wave = 5 * math.sin(x * 2 * math.pi / 320) + 3 * math.sin(x * 2 * math.pi / 120 + 1)
            v = max(0, min(1, (y + wave - y0) / (y1 - y0))) ** 1.3 * a
            q = int(v * 6 + B4[y % 4][x % 4]) / 6
            if im.a[y, x, 3]: im.a[y, x, :3] = mix(im.a[y, x, :3].tolist(), col, min(1, q)) if q else im.a[y, x, :3]
            elif y + wave > y1: im.p(x, y, fill)
            elif y + wave > y0 + (y1 - y0) * .45 and (y + wave - y0) / (y1 - y0) * 1.6 - .75 > B4[y % 4][x % 4]: im.p(x, y, fill)

def pines(P, key, h, base, step, lo, hi, fogcol, a, seed, detail=True):
    im = Strip(h); r = random.Random(seed); x = 0; todo = []
    n = round(TW / step)
    for i in range(n): todo.append((int(i * TW / n) + r.randrange(-step // 4, step // 4 + 1), base + r.randrange(-3, 4), r.randrange(lo, hi)))
    for i, (x, b, hh) in enumerate(todo): pine(im, x, b, hh, P[key], i * 7 + seed, detail)
    fog(im, base - int(hi * .42), base + 4, fogcol, a, fogcol); return im

def trunks(P):
    im = Strip(1000); D, M, L, RIM = P["T"]; base = 640
    for x0, w, seed in ((120, 26, 2), (590, 36, 5), (830, 20, 9)):
        for y in range(0, im.h):
            fl = int(max(0, min(y, base + 6) - base + 44) ** 1.7 / 34); wob = int(1.5 * math.sin(y * .045 + seed)); a, b = x0 - w // 2 - fl + wob, x0 + w // 2 + fl + wob
            for X in range(a, b + 1):
                f = (X - a) / (b - a); g = math.sin(X * 1.15 + math.sin(y * .07 + X) * 1.3); c = D if g < -.25 else M
                if f > .55 and g > .1: c = L
                if X >= b - 1 and (X == b or (y // 3) % 4): c = RIM
                im.p(X, y, c)
        r = random.Random(seed)
        for y0, sd, ln in ((90, 1, 50), (210, -1, 60), (330, 1, 44), (430, -1, 30)):      # bare branches
            X, Y = x0 + sd * w // 2, y0
            for k in range(ln):
                for j in range(max(1, int(4 * (1 - k / ln)))): im.p(X, Y + j, (RIM if sd > 0 else L) if j == 0 else M)
                X += sd; Y -= r.random() < .42
    return im

def canopy(P):
    im = Strip(96); r = random.Random(3); c = P["LV"]
    for cx, rx, ry, n in ((120, 100, 26, 230), (590, 120, 32, 300), (830, 76, 22, 160), (350, 60, 12, 80)):
        for _ in range(n):
            t = r.random() * 6.28; q0 = math.sqrt(r.random()); x0, y0, q = cx + rx * q0 * math.cos(t), 12 + ry * q0 * math.sin(t), r.uniform(4, 9)
            s = ((x0 - cx) / rx * .35 - (y0 - 12) / ry * .65) * .5 + .5
            for y in range(int(-q), int(q) + 1):
                for x in range(int(-q), int(q) + 1):
                    if math.hypot(x, y * 1.25) < q * (.8 + .25 * math.sin((x * 5 + y * 3) * .6)):
                        k = max(0, min(2.99, s * 2.2 + (x * .4 - y * .7) / q * .8)); X, Y = int(x0 + x), int(y0 + y); im.p(X, Y, c[min(3, dith(k, X, Y))])
    return im

def rays(P):
    im = Strip(VH, VW); ox, oy = P["sun"][0] + 26, -80
    for y in range(VH):
        for x in range(VW):
            ang = math.degrees(math.atan2(x - ox, y - oy)); v = max(1 - abs(ang - c) / w for c, w in ((-34, 4), (-22, 2.5), (-12, 5), (3, 2)))
            if v > 0:
                q = int(min(1, v * 1.6) * P["ra"] * max(0, 1 - (y - oy) / 380) * 10 + B4[y % 4][x % 4]) / 10
                if q > 0: im.p(x, y, P["ray"], int(min(.6, q) * 255))
    return im

if __name__ == "__main__":
    for name, P in (("day", DAY), ("evening", EVE), ("night", NIGHT)):
        d = os.path.join(OUT, name); os.makedirs(d, exist_ok=True)
        sky(P).save(d + "/sky.png")
        c = Strip(150)
        for q in ((170, 112, 150, 34, 3), (360, 60, 100, 20, 5), (600, 130, 190, 40, 8), (820, 74, 110, 22, 12)): cloud(c, *q[:4], P["cl"], q[4])
        c.save(d + "/clouds.png"); m = P["m"]
        pines(P, "p1", 200, 150, 17, 60, 108, m[0], .85, 1, False).save(d + "/far.png")
        pines(P, "p2", 260, 206, 48, 116, 180, m[1], .8, 5).save(d + "/mid.png")
        pines(P, "p3", 320, 262, 94, 156, 214, m[2], .55, 9).save(d + "/near.png")
        trunks(P).save(d + "/trunks.png"); canopy(P).save(d + "/canopy.png"); rays(P).save(d + "/rays.png"); print(name)
