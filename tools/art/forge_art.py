#!/usr/bin/env python3
"""The blacksmith's things: the forge under a roof (village and camp), the sword in the stone, a shaft of light, a blue scale."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save
from outpost_art import new, post, beam, W, K, L, H

R = random.Random(8)
STONE = C("77747f")


def stones(d, x0, y0, x1, y1, c=STONE):
    d.rectangle([x0, y0, x1, y1], fill=mul(c, .55))
    for r, y in enumerate(range(y0, y1, 8)):
        x = x0 - (r % 2) * 6
        while x < x1:
            a, b = max(x0, x), min(x1, x + 11)
            if b - a > 2:
                q = mul(c, R.uniform(.82, 1.12)); d.rectangle([a, y, b, min(y1, y + 6)], fill=q); d.line([a, y, b, y], fill=mul(q, 1.2))
            x += 13


def anvil(d, x, y):
    s, dk, hi = C("6a7488"), C("454c60"), C("aab6ca")
    d.rectangle([x - 9, y - 10, x + 9, y], fill=C("7a5234")); d.line([x - 9, y - 10, x + 9, y - 10], fill=H); d.line([x - 3, y - 8, x - 3, y], fill=K); d.line([x + 5, y - 8, x + 5, y], fill=K)
    d.rectangle([x - 7, y - 13, x + 7, y - 11], fill=dk); d.rectangle([x - 4, y - 17, x + 4, y - 13], fill=s)
    d.polygon([(x - 10, y - 22), (x + 8, y - 22), (x + 17, y - 21), (x + 9, y - 17), (x - 10, y - 17)], fill=s); d.line([x - 10, y - 22, x + 15, y - 22], fill=hi)


def forge(camp):
    """132x116, the ground at the lower edge. The anvil stands at x = 96, the fire at x = 34, y = 78"""
    im, d = new(132, 116); G = 115
    for x in (8, 118): post(d, x, 34, G, 7)
    # back wall
    for y in range(44, 84, 8):
        q = C("5a3f34") if (y // 8) % 2 else C("513830"); d.rectangle([14, y, 118, y + 7], fill=q); d.line([14, y, 118, y], fill=mul(q, 1.25))
    # tools on the wall
    for k, x in enumerate((66, 76, 86, 98)):
        d.line([x, 52, x, 66], fill=C("8a5a34"), width=2)
        if k % 2: d.rectangle([x - 4, 64, x + 4, 68], fill=C("8d99ac"))
        else: d.arc([x - 4, 62, x + 4, 72], 20, 340, fill=C("8d99ac"), width=2)
    # the hearth and its chimney
    stones(d, 22, 2, 46, 60); stones(d, 14, 60, 56, G)
    d.pieslice([20, 64, 50, 96], 180, 360, fill=C("1c1014")); d.rectangle([20, 80, 50, 88], fill=C("1c1014"))
    for x in range(21, 50, 3): d.rectangle([x, 85 - R.randrange(3), x + 2, 89], fill=C(R.choice(("ff9a3c", "e8542c", "ffd873", "3a2024"))))
    d.rectangle([12, 89, 58, 92], fill=mul(STONE, 1.15)); d.rectangle([20, 100, 34, G], fill=C("24181c"))
    # bellows
    d.polygon([(56, 80), (72, 74), (72, 92), (56, 86)], fill=C("8a4a34")); d.line([56, 80, 72, 74], fill=C("c07a50")); d.line([72, 72, 72, 94], fill=W, width=2)
    # roof
    if camp:      # a patched canvas
        d.polygon([(0, 42), (10, 26), (122, 20), (131, 38)], fill=C("7a4a44")); d.polygon([(0, 42), (10, 26), (40, 24), (34, 41)], fill=C("8f5a4e"))
        for x in range(0, 128, 11): d.polygon([(x, 41 - x // 40), (x + 10, 41 - x // 40), (x + 5, 47 - x // 40)], fill=C("693c3a"))
        d.rectangle([70, 25, 82, 33], fill=C("a88058")); d.line([10, 26, 122, 20], fill=C("b87a66"))
    else:
        for r in range(4):
            y, x0, x1 = 20 + r * 6, 9 - r * 3, 122 + r * 3
            for x in range(x0 + (r % 2) * 5 - 5, x1, 10):
                a, b = max(x0, x), min(x1, x + 8)
                if b > a: q = mul(C("b4503c"), R.uniform(.8, 1.08)); d.rectangle([a, y, b, y + 6], fill=q); d.line([a, y + 6, b, y + 6], fill=mul(q, .6))
        d.line([9, 20, 122, 20], fill=C("e08a66"))
    stones(d, 24, 0, 44, 22)
    anvil(d, 96, G)
    if not camp:   # a horseshoe for luck, a barrel of water
        d.arc([110, 48, 118, 58], -60, 240, fill=C("aab6ca"), width=2)
    return outline(im)


def sword_stone(k):
    """72x84. 0: the whole sword, 1: the hilt broken off, 2: only the stone with a slit"""
    im, d = new(72, 84); G = 83; c = C("6c6a84")
    pts = [(6, G), (10, 62), (20, 52), (34, 47), (48, 50), (60, 60), (66, G)]
    if k < 2:
        top = 8 if k == 0 else 24
        d.polygon([(33, 50), (33, top + 6), (35, top + 2), (37, top + 6), (37, 50)], fill=C("cfe2f4")); d.line([35, top + 4, 35, 50], fill=C("7fb4d8")); d.line([33, top + 6, 33, 50], fill=C("ffffff"))
        if k == 0:
            d.rectangle([32, 0, 38, 4], fill=C("e0ac3c")); d.point((35, 2), fill=C("e8483c")); d.rectangle([34, 5, 36, 14], fill=C("7a2f38"))
            d.rectangle([26, 14, 44, 17], fill=C("e0ac3c")); d.line([26, 14, 44, 14], fill=C("ffe9a0")); d.rectangle([25, 12, 27, 15], fill=C("ffe9a0")); d.rectangle([43, 12, 45, 15], fill=C("ffe9a0"))
            for x in range(29, 43, 4): d.arc([x - 2, 13, x + 2, 17], 0, 180, fill=C("a87420"))
        else:
            d.polygon([(33, 30), (34, 25), (35, 28), (37, 24), (37, 31)], fill=C("eef4ff"))
    d.polygon(pts, fill=c); d.polygon([(6, G), (10, 62), (20, 52), (28, 49), (22, 66), (24, G)], fill=mul(c, 1.22)); d.polygon([(66, G), (60, 60), (48, 50), (50, 66), (46, G)], fill=mul(c, .72))
    d.line([20, 52, 34, 47, 48, 50], fill=mul(c, 1.45)); d.rectangle([32, 48, 38, 51], fill=C("20182a"))
    for a in (((35, 52), (31, 60), (34, 68)), ((44, 54), (48, 62))): d.line(a, fill=mul(c, .55))
    # old letters nobody can read any more
    for x in range(25, 47, 4): d.line([x, 72, x + R.randrange(-1, 2), 77], fill=C("9fe0ff" if k == 0 else "565470"))
    for _ in range(16): x = R.randrange(8, 62); d.line([x, G - R.randrange(1, 5), x, G], fill=C("4f8a5a"))
    return outline(im)


def beam_of_light():
    im = Image.new("RGBA", (90, 124), (0, 0, 0, 0))
    for y in range(124):
        w = 12 + y * 0.24
        for x in range(90):
            q = abs(x - 45) / w
            if q < 1: im.putpixel((x, y), (255, 238, 176, int(74 * (1 - q * q) * (1 - y / 190))))
    return im


def scale():
    im, d = new(18, 18); d.pieslice([2, -4, 15, 15], 0, 180, fill=C("3f8fd0")); d.rectangle([2, 4, 15, 6], fill=C("3f8fd0")); d.polygon([(2, 4), (8, 1), (15, 4)], fill=C("6cc0f0"))
    d.line([3, 4, 8, 2, 14, 4], fill=C("c8f0ff")); d.arc([4, 0, 13, 12], 20, 160, fill=C("6cc0f0")); d.line([9, 5, 9, 14], fill=C("2a5f9c"))
    return outline(im)


if __name__ == "__main__":
    save(forge(False), "objects/forge.png"); save(forge(True), "objects/forge_camp.png")
    for k in range(3): save(sword_stone(k), "objects/sword_stone_%d.png" % k)
    save(beam_of_light(), "objects/light_beam.png"); save(scale(), "objects/blue_scale.png")
