#!/usr/bin/env python3
"""The lair behind the door: a warm rock wall, heaps of gold, glass with blue light, the door in the tree, and the stone hand of the last scene."""
import math, random, os
from PIL import Image, ImageDraw
from people import C, mul, outline, ROOT
from prologue_art import save
from outpost_art import new

R = random.Random(77)


def wall():
    im = Image.open(os.path.join(ROOT, "assets/sprites/objects/mine_wall.png")).convert("RGB"); o = Image.new("RGBA", im.size)
    ramp = [C("160a10"), C("2a1218"), C("4a1f22"), C("6e3128"), C("9a4a30")]
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y)); v = min(1.0, (sum(p) / 765) * 2.6) * (len(ramp) - 1); i = min(len(ramp) - 2, int(v)); f = round((v - i) * 4) / 4; o.putpixel((x, y), tuple(round(a + (b - a) * f) for a, b in zip(ramp[i], ramp[i + 1])))
    return o


def gold(k):
    W, H = ((96, 34), (170, 62))[k]; im, d = new(W, H); q = random.Random(k)
    d.polygon([(0, H - 1)] + [(x, H - 1 - (H - 6) * math.sin(math.pi * x / W) ** .8 - q.uniform(0, 3)) for x in range(4, W - 3, 5)] + [(W - 1, H - 1)], fill=C("b87a24"))
    for _ in range(W * H // 26):
        x = q.randrange(4, W - 5); top = H - 1 - (H - 8) * math.sin(math.pi * x / W) ** .8; y = q.uniform(top, H - 2); d.ellipse([x - 2, y - 1, x + 2, y + 1], fill=C(q.choice(("ffd84a", "f0b030", "ffe99a", "d89428")))); d.line([x - 2, y + 1, x + 2, y + 1], fill=C("8a5518"))
    for x, c in ((W * .3, "e0483c"), (W * .55, "4ab0e8"), (W * .72, "5fd07a")): y = H - 4 - (H - 12) * math.sin(math.pi * x / W); d.polygon([(x, y - 4), (x + 3, y), (x, y + 4), (x - 3, y)], fill=C(c)); d.point((round(x), round(y) - 2), fill=C("ffffff"))
    if k: x, y = 60, 20; d.polygon([(x, y), (x + 14, y), (x + 11, y + 11), (x + 9, y + 11), (x + 9, y + 17), (x + 5, y + 17), (x + 5, y + 11), (x + 3, y + 11)], fill=C("ffd84a")); d.line([x, y, x + 14, y], fill=C("fff2b0"))
    return outline(im)


def vial(lit):
    im, d = new(34, 74); d.rectangle([4, 0, 29, 7], fill=C("4a3a3a")); d.line([4, 0, 29, 0], fill=C("8a6a5a")); d.rectangle([4, 64, 29, 73], fill=C("4a3a3a")); d.line([4, 64, 29, 64], fill=C("8a6a5a"))
    d.rectangle([7, 8, 26, 63], fill=C("1a2a3c")); y = 22 if lit else 58
    d.rectangle([8, y, 25, 63], fill=C("2f7fc0" if lit else "24405c")); d.rectangle([8, y, 25, y + 1], fill=C("9fe0ff"))
    if lit:
        for bx, by in ((12, 34), (19, 44), (14, 54), (21, 30)): d.ellipse([bx, by, bx + 2, by + 2], fill=C("9fe0ff"))
    d.line([10, 10, 10, 61], fill=C("6a8aa8")); d.rectangle([9, 67, 24, 70], fill=C("c0a060")); return outline(im)


def door():
    im, d = new(64, 96)
    for k, c in enumerate(("1c4a3c", "2f8a62", "6cd096", "c8ffd8", "ffffff")): d.ellipse([8 + k * 5, 6 + k * 8, 55 - k * 5, 95 - k * 6], fill=C(c, 255 if k else 255))
    for s in (-1, 1): d.line([(32 + s * 24, 95), (32 + s * 28, 60), (32 + s * 22, 24), (32 + s * 4, 4)], fill=C("7a5234"), width=6); d.line([(32 + s * 23, 95), (32 + s * 27, 60), (32 + s * 21, 26)], fill=C("a87a4c"), width=2)
    for _ in range(26): a = R.uniform(math.pi, math.tau); x, y = 32 + math.cos(a) * 28, 34 + math.sin(a) * 28; d.ellipse([x - 4, y - 3, x + 4, y + 3], fill=C(R.choice(("3f9a6c", "4fae7a", "6cd096"))))
    return outline(im)


def hand(k):
    """a hand of stone lying on the ground; k = 1: the fingers have closed a little"""
    im, d = new(180, 84); s, hi, dk = C("5a5668"), C("8a8698"), C("34313f"); G = 83
    d.polygon([(0, G), (6, 58), (40, 44), (84, 42), (96, 60), (92, G)], fill=s); d.polygon([(6, 58), (40, 44), (84, 42), (70, 52), (30, 56)], fill=hi); d.polygon([(0, G), (92, G), (94, 72), (4, 74)], fill=dk)
    for q in range(4):          # from the far finger to the near one, each with its own dark edge
        x, y = 78 + q * 3, 46 + q * 9; b = (-.62 + q * .17) if not k else (-1.15 + q * .13); p = [(x, y)]; a = b
        for l, da in ((34 - q * 2, .62), (26, .62), (20, .5)): p.append((p[-1][0] + math.cos(a) * l, min(G - 7, p[-1][1] + math.sin(a) * l))); a += da * (1.45 if k else 1)
        t = .74 + q * .1
        for w, c in ((17, C("16141f")), (13, mul(s, t))):
            for m, (u, v) in enumerate(zip(p, p[1:])): d.line([u, v], fill=c, width=w - m * 2)
            for m, u in enumerate(p[1:]): r = (w - m * 2) / 2 + (1 if m < 2 else 0); d.ellipse([u[0] - r, u[1] - r, u[0] + r, u[1] + r], fill=c)
        for m, (u, v) in enumerate(zip(p, p[1:])): d.line([(u[0], u[1] - 4 + m), (v[0], v[1] - 4 + m)], fill=mul(hi, t + .06), width=2)
        for u in p[1:3]: d.ellipse([u[0] - 3, u[1] - 4, u[0] + 2, u[1]], fill=mul(hi, t + .12))
    for a in (((20, 60), (34, 70), (30, 80)), ((56, 50), (62, 64)), ((74, 56), (70, 74))): d.line(a, fill=C("c86aff" if k else "221f2c"), width=2)
    return outline(im)


if __name__ == "__main__":
    save(wall(), "objects/lair_wall.png"); save(door(), "objects/tree_door.png")
    for k in (0, 1): save(gold(k), "objects/gold_%d.png" % k); save(vial(k), "objects/vial_%d.png" % k); save(hand(k), "objects/stone_hand_%d.png" % k)
