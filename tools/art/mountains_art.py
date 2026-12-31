#!/usr/bin/env python3
"""Mountains for the presentation: a far range for the backdrop sets "mountains/night" and "mountains/evening"
(the rest of each set is taken from the forest), rock walls that stand behind a gap, and ledges to hook on."""
import os, shutil, random, math
import numpy as np
from PIL import Image, ImageDraw
from people import ROOT, C, mul, outline
from prologue_art import save

BG = os.path.join(ROOT, "assets", "backgrounds"); TW = 960
#            far range (light, mid, dark, snow), near range, haze at the foot
PAL = {"night": (("4a6690", "3a5580", "2f4874", "b8d2ea"), ("34507c", "2a4270", "213660", "9cbcdc"), "3f6f96"),
       "day": (("a8cfd6", "8fbcc8", "7aa9ba", "f6fbf4"), ("86b2be", "6d9aac", "5a8599", "e6f3ec"), "b4dccb"),
       "evening": (("b87a98", "9a6490", "7c5084", "ffe0c4"), ("8f5a8c", "744a80", "5a3c70", "ffc8a8"), "e09a84")}
WALL = {"day": ("a3a9a4", "7f8a8c", "5f6b74", "3f4a58"), "night": ("56648c", "404c74", "2f3860", "20284a"), "evening": ("a07a94", "7c5c80", "5c446c", "3e3056")}


def ridge(seed, lo, hi, step, w):
    """a closed line of peaks that repeats every w pixels"""
    q = random.Random(seed); xs = list(range(0, w, step)); ys = [q.uniform(lo, hi) if i % 2 else q.uniform(lo, hi) * .45 for i in range(len(xs))]
    pts = [(x + q.uniform(-.25, .25) * step if x else 0, y) for x, y in zip(xs, ys)] + [(w, ys[0])]; h = np.zeros(w); j = np.zeros(w)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for x in range(int(x0), min(w, int(x1) + 1)): t = (x - x0) / max(1, x1 - x0); h[x] = y0 + (y1 - y0) * t; j[x] = 1 if y1 < y0 else 0
    for k, a in ((23, 5), (11, 3), (5, 1.6)):
        n = w // k; v = [q.uniform(-a, a) for _ in range(n)]
        for x in range(w): i = x * n / w; f = i % 1; h[x] += v[int(i) % n] * (1 - f) + v[(int(i) + 1) % n] * f
    return h, j


def peaks(name):
    far, near, haze = PAL[name]; H, foot = 310, 286; a = np.zeros((H, TW, 4), np.uint8)
    for cols, seed, lo, hi, step in ((far, 3, 150, 268, 120), (near, 8, 90, 190, 96)):
        L, M, D, S = [np.array(C(c)[:3]) for c in cols]; hz = np.array(C(haze)[:3]); h, shade = ridge(seed, lo, hi, step, TW); q = random.Random(seed)
        crack = [q.uniform(0, 6) for _ in range(TW)]
        for x in range(TW):
            top = int(foot - h[x]); snow = max(0, h[x] - hi * .52) * .62
            for y in range(max(0, top), H):
                d = y - top; wig = math.sin(x * .31 + y * .13) * 3 + math.sin(x * .11 - y * .21) * 4; side = shade[x] if math.sin((x + d * .55) * .09 + seed) * .4 + shade[x] > .5 or shade[x] else 0
                c = D if side else (L if math.sin((x - d * .6) * .14 + seed * 2) > -.2 else M)
                if side and math.sin((x + d * .8) * .17) > .55: c = M
                if d < snow + wig: c = S if not side else (S * .62 + D * .38)
                t = max(0, (y - (foot - hi * .42)) / (hi * .42 + H - foot)); t = round(min(1, t) * 8 + ((x + y) % 2) * .5) / 8.5; c = c * (1 - t) + hz * t
                a[y, x] = (*np.clip(c, 0, 255).astype(np.uint8), 255)
    Image.fromarray(a, "RGBA").save(os.path.join(BG, "mountains", name, "peaks.png"))


def hills():
    """a quiet range behind the trees of every forest: only its heads look out"""
    import re
    src = {"day": ("93c3c4", "7fb2b8", "d9ecdf", "b9dcc6"), "evening": ("a884ac", "8f6f9e", "f0c0b0", "e8a890"), "night": ("35608a", "2b5079", "8fb8d4", "3f7a9c")}
    for n, (lit, dk, snow, haze) in src.items():
        L, D, S, hz = [np.array(C(c)[:3], float) for c in (lit, dk, snow, haze)]; H, foot = 250, 226; a = np.zeros((H, TW, 4), np.uint8); h, shade = ridge(21, 120, 214, 120, TW)
        for x in range(TW):
            top = int(foot - h[x])
            for y in range(max(0, top), H):
                d = y - top; c = D if shade[x] else L
                if d < max(0, h[x] - 150) * .55 + math.sin(x * .3 + y * .15) * 3: c = S if not shade[x] else S * .55 + D * .45
                t = min(1, max(0, d / 150)); t = round(t * 8 + ((x + y) % 2) * .5) / 8.5; c = c * (1 - t) + hz * t; a[y, x] = (*np.clip(c, 0, 255).astype(np.uint8), 255)
        Image.fromarray(a, "RGBA").save(os.path.join(BG, "forest", n, "hills.png"))


def sets():
    for n in PAL:
        d = os.path.join(BG, "mountains", n); os.makedirs(d, exist_ok=True)
        for f in ("sky", "clouds", "far", "mid", "rays"): shutil.copyfile(os.path.join(BG, "forest", n, f + ".png"), os.path.join(d, f + ".png"))
        peaks(n)


def cliff(name, k, W, H, one=False):
    """a group of rock pillars behind a gap: a light side, a dark side, snow on the heads"""
    c = [C(x) for x in WALL[name]]; q = random.Random(40 + k); im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); sn, sd = (C("dfeefc"), C("8fa8d0")) if name == "night" else ((C("a9d47e"), C("5f9a58")) if name == "day" else (C("ffe9d2"), C("c898ac")))
    n = 3 + k; spires = [(W * (.2 + .6 * i / (n - 1)) + q.uniform(-14, 14), q.uniform(10, 120) if i % 2 else q.uniform(60, 190), q.uniform(.20, .27) * W) for i in range(n)]
    if one: spires = [(W / 2, 26, W * .30)]
    for z, (x, y0, w) in enumerate(sorted(spires, key=lambda v: v[1])):
        lay = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(lay); f = 1.0 - .1 * (n - 1 - z) / n
        L, R, M, y = [(x - 9, y0 + 5)], [(x + 8, y0 + 3)], [(x + 2, y0)], y0 + 6
        while y < H + 40:
            t = min(1, (y - y0) / 260) ** .7; L.append((max(2, x - 10 - w * t + q.uniform(-7, 7)), y)); R.append((min(W - 3, x + 10 + w * .9 * t + q.uniform(-7, 7)), y)); M.append((x + 4 + q.uniform(-12, 12) + 10 * t, y)); y += q.randint(22, 46)
        d.polygon(L + M[::-1], fill=mul(c[0], f)); d.polygon(M + R[::-1], fill=mul(c[2], f))
        for i in range(1, len(L) - 1):       # chips and cracks follow the pillar
            (lx, ly), (mx, my), (rx, ry) = L[i], M[i], R[i]
            if q.random() < .8: u = lx + (mx - lx) * q.uniform(.2, .6); d.polygon([(u, ly), (u + (mx - lx) * .32, ly + 4), (u + (mx - lx) * .22, ly + q.randint(24, 56)), (u - 3, ly + 20)], fill=mul(c[1], f))
            if q.random() < .75: u = mx + (rx - mx) * q.uniform(.15, .5); d.polygon([(u, my + 3), (u + (rx - mx) * .4, my), (u + (rx - mx) * .28, my + q.randint(20, 46))], fill=mul(c[3], f))
            d.line([(mx - 2, my), (mx + q.uniform(-12, 4), my + 14)], fill=mul(c[3], f), width=1)
        t = y0 + q.randint(20, 32); d.polygon([L[0], M[0], R[0], (x + 13, y0 + 15), (x + 7, y0 + 11), (x + 3, t), (x - 4, y0 + 14), (x - 10, t - 4), (x - 15, y0 + 15)], fill=sn); d.polygon([M[0], R[0], (x + 13, y0 + 15), (x + 7, y0 + 11), (x + 3, t)], fill=sd)
        im.alpha_composite(outline(lay, c[3]))
    px = im.load()                            # the foot is lost in the haze
    hz = C({"night": "5890a4", "evening": "d88c8c", "day": "a4d0c0"}[name])
    for y in range(H):
        t = max(0, (y - H * .42) / (H * .5)); 
        for x in range(W):
            if px[x, y][3]: u = min(.9, round(min(1, t) * 9 + ((x + y * 3) % 4) * .22) / 9.6); px[x, y] = tuple(round(px[x, y][i] * (1 - u) + hz[i] * u) for i in range(3)) + (255,)
    return im


def hook(snow=True, mossy=False, warm=False):
    """a knob of rock to throw the rope over"""
    from golem_art import rock
    im = Image.new("RGBA", (72, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(im); rock(d, 36, 22, 31, 17, 5, 1.25, .3); rock(d, 38, 42, 12, 13, 17, 1.1); rock(d, 16, 26, 12, 10, 23, 1.05)
    if warm: im = Image.fromarray(np.uint8(np.clip(np.array(im) * np.array([1.15, .8, .8, 1]), 0, 255))); d = ImageDraw.Draw(im)
    if snow or mossy:
        for x in range(12, 60, 5): y = 7 + abs(x - 36) ** 2 * .009; d.rectangle([x, y, x + 5, y + 3 + (x * 7) % 4], fill=C("eef5ff" if snow else "8fc46a"))
    for y in (35, 38): d.line([(29, y), (48, y + 1)], fill=C("e0b060"), width=2)
    return outline(im)


if __name__ == "__main__":
    sets(); hills(); save(hook(), "objects/rock_hook.png"); save(hook(False, True), "objects/rock_hook_moss.png"); save(hook(False), "objects/rock_hook_bare.png"); save(hook(False, False, True), "objects/rock_hook_lair.png")
    for n in WALL:
        save(cliff(n, 5, 150, 520, True), "objects/needle_%s.png" % n)
        for k, (w, h) in enumerate(((300, 640), (420, 720))): save(cliff(n, k, w, h), "objects/cliff_%s_%d.png" % (n, k))
