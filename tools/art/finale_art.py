#!/usr/bin/env python3
"""The last fight: the evening sky over the clouds (recoloured from heaven/day) and the fallen red dragon."""
import os
from PIL import Image, ImageDraw
import blue_dragon as B
from people import C, mul, outline, bone, ROOT
from prologue_art import save

SKY = [C("2a2450"), C("4c2f68"), C("8a3f6c"), C("cf5f5c"), C("f29a5a"), C("ffd58a")]
LAY = [C("3a2a58"), C("6a3d6c"), C("a8566c"), C("e08a6c"), C("ffc890"), C("fff0c8")]


def at(r, v):
    v = max(0.0, min(.9999, v)) * (len(r) - 1); i = int(v); f = v - i; return tuple(round(a + (b - a) * f) for a, b in zip(r[i][:3], r[i + 1][:3]))


def dusk():
    src, dst = (os.path.join(ROOT, "assets/backgrounds/heaven", k) for k in ("day", "evening")); os.makedirs(dst, exist_ok=True)
    for n in ("sky", "clouds", "far", "mid", "near"):
        im = Image.open(os.path.join(src, n + ".png")).convert("RGBA"); px = im.load(); memo = {}
        for y in range(im.height):
            row = at(SKY, round(y / im.height * 40) / 40)
            for x in range(im.width):
                p = px[x, y]
                if p[3] == 0: continue
                if n == "sky":
                    sun = p[0] > 235 and p[2] < 246 and y < im.height * .6; px[x, y] = (255, 226, 160, 255) if sun else row + (255,); continue
                if p not in memo:
                    l = (p[0] * .5 + p[1] * .35 + p[2] * .15) / 255; k = {"clouds": (.35, .55), "far": (.0, .62), "mid": (-.05, .55), "near": (-.05, .5)}[n]; memo[p] = at(LAY, k[0] + l * k[1]) + (p[3],)
                px[x, y] = memo[p]
        im.save(os.path.join(dst, n + ".png"))


def down():
    """he lies on the sand, head on the ground, one wing spread out"""
    B.BODY, B.DK, B.LI, B.BELLY, B.MEM, B.FIN = C("7c2433"), C("4e1626"), C("a83a3a"), C("e08a45"), C("a83a3a"), C("4e1626")
    S = Image.new("RGBA", (220, 94), (0, 0, 0, 0)); G = 92
    S.alpha_composite(B.wing(S.size, (118, 60), (92, 22), [(66, 24), (46, 38), (34, 58), (30, 78)], (84, 80), .62))
    im = Image.new("RGBA", S.size, (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    tail = B.curve([(92, 76), (66, 84), (40, 86), (14, 84)]); B.tube(d, tail, 18, 4, B.BODY); d.polygon([(16, 84), (6, 76), (0, 84), (6, 90)], fill=B.DK)
    d.ellipse([78, 52, 140, G], fill=B.BODY); d.chord([84, 64, 136, G], 20, 160, fill=B.BELLY)
    neck = B.curve([(128, 70), (146, 68), (162, 78), (180, 82)]); B.tube(d, neck, 22, 14, B.BODY)
    for q in range(4, len(neck) - 4, 7): x, y = neck[q]; d.polygon([(x - 4, y - 8), (x, y - 15), (x + 3, y - 8)], fill=B.DK)
    d.line([(182, 76), (172, 66), (162, 64)], fill=C("e8dcc0"), width=3); d.ellipse([176, 72, 200, G], fill=B.BODY); d.polygon([(192, 74), (216, 82), (217, 88), (212, G), (190, G)], fill=B.BODY); d.line([196, 87, 214, 87], fill=B.DK)
    d.line([(190, 74), (182, 62), (170, 58)], fill=C("e8dcc0"), width=3); d.rectangle([193, 79, 198, 81], fill=C("ffb03c")); d.line([192, 78, 199, 78], fill=B.DK)
    bone(d, (128, 82), (146, 89), 7, B.DK); d.line([146, 90, 153, 90], fill=C("e8dcc0")); bone(d, (96, 82), (84, 89), 8, B.DK)
    for x in (92, 104, 116): d.line([x, 55, x + 5, 60], fill=B.LI, width=2)
    S.alpha_composite(outline(im)); S.alpha_composite(B.wing(S.size, (112, 62), (104, 30), [(78, 34), (62, 50), (54, 70), (58, 88)], (92, 88), 1)); save(S, "objects/dragon_down.png")


if __name__ == "__main__": dusk(); down()
