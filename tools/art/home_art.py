#!/usr/bin/env python3
"""Art for the rebuilt village and the inner world: tents, straw men, ring fence, pot, washing; the dream backdrop."""
import os
from PIL import Image, ImageDraw, ImageOps
from people import C, ROOT, mul, outline
from prologue_art import save
from outpost_art import new, post, beam, W, K, L, H


def tent(a, b, patch):
    im, d = new(96, 64); d.polygon([(48, 4), (92, 62), (4, 62)], fill=a)
    for k in range(4): d.polygon([(48, 4), (12 + k * 22, 62), (22 + k * 22, 62)], fill=b)
    d.polygon([(48, 18), (62, 62), (36, 62)], fill=C("4a3040")); d.polygon([(48, 18), (62, 62), (56, 62)], fill=mul(a, .72)); d.polygon([(48, 18), (36, 62), (41, 62)], fill=mul(b, .8))
    d.line([48, 0, 48, 8], fill=W, width=2); d.polygon([(48, 0), (60, 3), (48, 6)], fill=C("d8453e"))
    d.polygon([(70, 40), (79, 39), (81, 49), (71, 51)], fill=patch); d.line([71, 42, 78, 41], fill=mul(patch, .7))
    return outline(im)


def straw(k):
    """training dummy 32x48, k = how battered"""
    im, d = new(32, 48); s, l, dk = C("c79a4a"), C("e8c270"), C("8f6830")
    post(d, 14, 6, 47, 4); d.rounded_rectangle([8, 17, 23, 36], 4, fill=s)
    if k < 1: d.line([4, 21, 27, 21], fill=W, width=3); d.line([1, 21, 4, 21], fill=l, width=4); d.line([27, 21, 30, 21], fill=l, width=4)
    else: d.line([4, 21, 16, 21], fill=W, width=3); d.line([1, 21, 4, 21], fill=l, width=4); d.line([20, 24, 27, 31], fill=l, width=2)
    if k < 2:
        d.ellipse([9, 4, 22, 17], fill=l); d.line([12, 9, 14, 11], fill=K); d.line([14, 9, 12, 11], fill=K); d.line([17, 9, 19, 11], fill=K); d.line([19, 9, 17, 11], fill=K); d.line([13, 14, 18, 14], fill=K)
    for x in (10, 13, 17, 20): d.line([x, 18, x, 35], fill=l if x % 2 else dk)
    d.line([8, 26, 23, 26], fill=C("7a4a32"), width=2)
    for x in range(8, 24, 3): d.line([x, 36, x - 1 + x % 3, 39], fill=l)
    return outline(im)


def fence():
    im, d = new(96, 30)
    for x in (2, 46, 89): post(d, x, 2, 29, 5)
    for y in (9, 19): d.line([4, y, 48, y + 2], fill=C("d0b27a"), width=2); d.line([48, y + 2, 92, y], fill=C("d0b27a"), width=2); d.line([4, y + 2, 92, y + 3], fill=C("8a7048"))
    return outline(im)


def pot():
    im, d = new(44, 40); d.line([6, 39, 14, 4], fill=W, width=3); d.line([37, 39, 29, 4], fill=W, width=3); beam(d, 10, 33, 3, 4); d.line([22, 7, 22, 16], fill=C("7d8094"))
    d.ellipse([12, 14, 31, 32], fill=C("3c3a4c")); d.rectangle([11, 14, 32, 18], fill=C("5a5870")); d.line([12, 14, 31, 14], fill=C("8a8aa0")); d.line([15, 21, 16, 27], fill=C("6a6880"), width=2)
    return outline(im)


def washing():
    im, d = new(92, 52); post(d, 3, 2, 51, 4); post(d, 84, 2, 51, 4); d.line([6, 6, 46, 10], fill=C("e8e0cf")); d.line([46, 10, 86, 6], fill=C("e8e0cf"))
    for x, w, h, c in ((14, 15, 20, "efe3cc"), (34, 18, 14, "b5653f"), (57, 14, 22, "4f9a8f")):
        c = C(c); d.rectangle([x, 9, x + w, 9 + h], fill=c); d.line([x + w // 2, 11, x + w // 2 - 1, 8 + h], fill=mul(c, .84)); d.line([x, 9 + h, x + w, 9 + h], fill=mul(c, .75)); d.point((x + 2, 9), fill=K); d.point((x + w - 2, 9), fill=K)
    return outline(im)


def dream():
    """The inner world: the evening forest in plum, rose and pale gold"""
    src, dst = (os.path.join(ROOT, "assets/backgrounds/forest", t) for t in ("evening", "dream")); os.makedirs(dst, exist_ok=True)
    stops = [(0, C("1d1233")), (.25, C("40235c")), (.5, C("7d3f7a")), (.72, C("c9708a")), (.88, C("f0b294")), (1, C("ffeec4"))]
    def ramp(i):
        v = i / 255
        for (a, p), (b, q) in zip(stops, stops[1:]):
            if v <= b: t = (v - a) / (b - a); return [int(p[c] + (q[c] - p[c]) * t) for c in range(3)]
        return list(stops[-1][1][:3])
    lut = [ramp(i) for i in range(256)]
    jobs = [(os.path.join(src, f), os.path.join(dst, f)) for f in os.listdir(src) if f.endswith(".png")]
    o = os.path.join(ROOT, "assets/sprites/objects"); jobs += [(o + "/plants_evening.png", o + "/plants_dream.png")]
    for a, b in jobs:
        im = Image.open(a).convert("RGBA"); g = im.convert("L"); al = im.getchannel("A")
        Image.merge("RGBA", [g.point([lut[i][c] for i in range(256)]) for c in range(3)] + [al]).save(b)


def beast_face():
    im, d = new(26, 26); b, h = C("1a0d24"), C("38204a"); d.rectangle([0, 0, 25, 25], fill=C("7d3f7a"))
    d.ellipse([2, 5, 23, 27], fill=b); d.ellipse([2, 2, 9, 9], fill=b); d.ellipse([16, 2, 23, 9], fill=b); d.line([6, 7, 19, 7], fill=h); d.ellipse([9, 15, 16, 22], fill=h); d.rectangle([11, 15, 14, 17], fill=b)
    for x, s in ((6, 1), (17, -1)): d.line([x, 11, x + 3, 11 + s], fill=C("ff5a3a"), width=2); d.point((x + 1, 11), fill=C("ffe08a"))
    return im


if __name__ == "__main__":
    save(beast_face(), "portraits/beast.png")
    save(tent(C("5b7f86"), C("86aeb0"), C("d9b25a")), "objects/tent_home_0.png"); save(tent(C("9a7f58"), C("cdb283"), C("8a4a3a")), "objects/tent_home_1.png")
    for k in range(3): save(straw(k), "objects/straw_man_%d.png" % k)
    save(fence(), "objects/ring_fence.png"); save(pot(), "objects/camp_pot.png"); save(washing(), "objects/washing.png"); dream()
