#!/usr/bin/env python3
"""A big trunk that stands in the level itself (bandits hide behind it): objects/big_tree_<time>.png, foot at the bottom."""
import math, os, random
from PIL import Image
from backdrop_forest import DAY, EVE, NIGHT, mix
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "objects")
W, H = 92, 420
for name, P in (("day", DAY), ("evening", EVE), ("night", NIGHT)):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); px = im.load(); D, M, L, RIM = [mix(c, P["p3"][0], .12) for c in P["T"]]; r = random.Random(4)
    for y in range(H):
        fl = max(0, y - H + 40) ** 1.7 / 36; wob = 1.5 * math.sin(y * .045 + 2); a, b = int(W / 2 - 17 - fl + wob), int(W / 2 + 17 + fl + wob)
        for x in range(max(0, a), min(W, b + 1)):
            f = (x - a) / max(1, b - a); g = math.sin(x * 1.15 + math.sin(y * .07 + x) * 1.3); c = D if g < -.25 else M
            if f > .5 and g > .05: c = L
            if x >= b - 1 and (x == b or (y // 3) % 4): c = RIM
            if x == a or (y * 3 + x * 5) % 53 == 0: c = D
            px[x, y] = (*c, 255)
        if y > H - 70 and r.random() < .6:
            x = W // 2 - 16 + r.randrange(14); px[x, y] = (*P["LV"][1], 255)
    for cy in (150, 262):                          # hollows
        for y in range(-7, 8):
            for x in range(-4, 5):
                if (x / 4.2) ** 2 + (y / 7.5) ** 2 < 1: px[W // 2 - 3 + x, cy + y] = (*mix(D, (8, 6, 14), .6), 255)
    im.save(os.path.join(OUT, "big_tree_%s.png" % name))
