#!/usr/bin/env python3
"""
Weapons: an icon for the interface / the ground and overlay sheets for the hero's hand.
Overlay frames are 120x100 with the 40x44 hero frame at (40, 40).
  assets/sprites/weapons/<id>/icon.png, <anim>.png
"""
import math
import os
from PIL import Image, ImageDraw
from people import HERO, HERO_SIZE, HERO_ANIMS, ROOT, C, mul, outline, pose, solve

W, H, OX, OY = 120, 100, 40, 40
R = math.radians
# angle of the weapon in every frame, degrees: 0 = forward, -90 = up, 90 = down, 180 = back
SWING = {
    "sw_1": [-150, -55, 25, 75], "sw_2": [115, 35, -40, -105], "sw_3": [-8, 0, 0, -20],
    "gs_1": [-140, -165, -60, 20, 70, 40], "gs_2": [80, 125, 25, -45, -110, -60],
    "gs_heavy": [-120, -110, -80, 35, 42, 30], "spin": [0, 40, 180, 140, 0, 40, 180],
}
CARRY_LIGHT = {"idle": -52, "run": 160, "jump": -70, "fall": -35, "land": 10, "block": -80, "hurt": -120, "glide": 170}
CARRY_LONG = {"idle": -128, "run": -150, "jump": -120, "fall": -100, "land": -130, "block": -75, "hurt": -140, "glide": 172}
STEEL, STEEL_DK, STEEL_HI = C("aeb9cc"), C("76819a"), C("eef4ff")


def blade(d, x, y, a, start, length, width, col=STEEL):
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux
    s, e = (x + ux * start, y + uy * start), (x + ux * (start + length), y + uy * (start + length))
    tip = (e[0] + ux * width * 1.2, e[1] + uy * width * 1.2)
    w = width / 2.0
    d.polygon([(s[0] + px * w, s[1] + py * w), (e[0] + px * w, e[1] + py * w), tip, (e[0] - px * w, e[1] - py * w), (s[0] - px * w, s[1] - py * w)], fill=col)
    d.line([s[0] + px * w * 0.8, s[1] + py * w * 0.8, e[0] + px * w * 0.8, e[1] + py * w * 0.8], fill=STEEL_DK)
    d.line([s[0] - px * w * 0.6, s[1] - py * w * 0.6, tip[0], tip[1]], fill=STEEL_HI)


def grip(d, x, y, a, back, fwd, col, w=2):
    ux, uy = math.cos(a), math.sin(a)
    d.line([x - ux * back, y - uy * back, x + ux * fwd, y + uy * fwd], fill=col, width=w)


def guard(d, x, y, a, at, half, col):
    ux, uy = math.cos(a), math.sin(a)
    cx, cy = x + ux * at, y + uy * at
    d.line([cx + uy * half, cy - ux * half, cx - uy * half, cy + ux * half], fill=col, width=2)


def short_sword(d, x, y, a):
    grip(d, x, y, a, 3, 2, C("6b432c")); blade(d, x, y, a, 3, 13, 3); guard(d, x, y, a, 3, 3, C("e0b24f"))
    d.point((round(x - math.cos(a) * 4), round(y - math.sin(a) * 4)), fill=C("e0b24f"))


def greatsword(d, x, y, a):
    grip(d, x, y, a, 8, 3, C("4a2f3a")); blade(d, x, y, a, 4, 27, 5); guard(d, x, y, a, 4, 5, C("8f6bd1"))
    ux, uy = math.cos(a), math.sin(a)
    d.line([x + ux * 7, y + uy * 7, x + ux * 24, y + uy * 24], fill=STEEL_DK)
    d.rectangle([x - ux * 9 - 1, y - uy * 9 - 1, x - ux * 9 + 1, y - uy * 9 + 1], fill=C("8f6bd1"))


def mace(d, x, y, a):
    ux, uy = math.cos(a), math.sin(a)
    grip(d, x, y, a, 5, 13, C("7a5234"), 3)
    cx, cy = x + ux * 16, y + uy * 16
    for q in range(8):
        b = a + q * math.pi / 4
        d.line([cx, cy, cx + math.cos(b) * 7, cy + math.sin(b) * 7], fill=STEEL_HI, width=2)
    d.ellipse([cx - 4.5, cy - 4.5, cx + 4.5, cy + 4.5], fill=STEEL_DK)
    d.ellipse([cx - 3, cy - 3.5, cx + 1, cy + 0.5], fill=STEEL)


def axe(d, x, y, a):
    ux, uy = math.cos(a), math.sin(a)
    # the edge looks the way the swing goes (down for a forward weapon)
    s = 1 if math.cos(a) >= -0.2 else -1
    px, py = -uy * s, ux * s
    grip(d, x, y, a, 7, 21, C("8a5a34"), 3)
    c = (x + ux * 17, y + uy * 17)
    P2 = lambda f, sd: (c[0] + ux * f + px * sd, c[1] + uy * f + py * sd)
    d.polygon([P2(-3, 0), P2(-7, 10), P2(0, 12), P2(7, 10), P2(3, 0)], fill=STEEL)
    d.line([P2(-7, 10), P2(0, 12), P2(7, 10)], fill=STEEL_HI, width=2)
    d.polygon([P2(-2, 0), P2(-3, -5), P2(3, -5), P2(2, 0)], fill=STEEL_DK)


def excalibur(d, x, y, a):
    """Long and narrow, a golden guard with turned-up ends, a red stone. The gold has scales on it."""
    gold, hi, ux, uy = C("e0ac3c"), C("ffe9a0"), math.cos(a), math.sin(a)
    grip(d, x, y, a, 6, 3, C("7a2f38")); blade(d, x, y, a, 4, 21, 4, C("cfe2f4"))
    d.line([x + ux * 6, y + uy * 6, x + ux * 24, y + uy * 24], fill=C("7fb4d8"))
    guard(d, x, y, a, 4, 5, gold)
    for s in (-1, 1): d.point((round(x + ux * 6 + uy * 5 * s), round(y + uy * 6 - ux * 5 * s)), fill=hi)
    d.rectangle([x - ux * 7 - 1, y - uy * 7 - 1, x - ux * 7 + 1, y - uy * 7 + 1], fill=gold); d.point((round(x - ux * 7), round(y - uy * 7)), fill=C("e8483c"))


WEAPONS = {"excalibur": (excalibur, False), "short_sword": (short_sword, False), "greatsword": (greatsword, True), "mace": (mace, False), "axe": (axe, True)}


def save(img, rel):
    p = os.path.join(ROOT, "assets", "sprites", "weapons", rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def main():
    count = 0
    for wid, (fn, long_) in WEAPONS.items():
        im = Image.new("RGBA", (40, 40), (0, 0, 0, 0))
        off = {"excalibur": (10, 29), "short_sword": (14, 26), "greatsword": (9, 31), "mace": (11, 29), "axe": (11, 30)}[wid]
        fn(ImageDraw.Draw(im), off[0], off[1], R(-45))
        save(outline(im), wid + "/icon.png")
        for anim, n in HERO_ANIMS.items():
            if anim.startswith("claw") or anim in ("kneel", "transform_intro", "throw", "swim", "tread", "hang", "pull_up", "bite", "bite_hold", "shell", "shell_slam"):
                continue
            s = Image.new("RGBA", (W * n, H), (0, 0, 0, 0))
            for i in range(n):
                j = solve(HERO, pose(anim, i, n), *HERO_SIZE)
                x, y = j["fh"][0] + OX, j["fh"][1] + OY
                table = SWING.get(anim)
                ang = table[i] if table else (CARRY_LONG if long_ else CARRY_LIGHT).get(anim, -60)
                f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                d = ImageDraw.Draw(f)
                fn(d, x, y, R(ang))
                f = outline(f)
                ImageDraw.Draw(f).rectangle([round(x) - 1, round(y) - 1, round(x) + 1, round(y) + 1], fill=HERO["skin"])
                s.alpha_composite(f, (i * W, 0))
            save(s, "%s/%s.png" % (wid, anim))
            count += 1
    print("weapons: %d sheets" % count)


def chest(open_):
    im = Image.new("RGBA", (36, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w, dk, m = C("8a5a34"), C("5b3a22"), C("d9a441")
    d.rectangle([3, 16, 32, 30], fill=w)
    d.line([3, 23, 32, 23], fill=dk); d.line([3, 30, 32, 30], fill=dk)
    for x in (3, 29):
        d.rectangle([x, 16, x + 3, 30], fill=m)
    if open_:
        d.rectangle([3, 13, 32, 17], fill=C("20131a")); d.polygon([(3, 12), (32, 12), (30, 3), (5, 3)], fill=dk); d.line([5, 3, 30, 3], fill=m, width=2)
    else:
        d.pieslice([3, 5, 32, 27], 180, 360, fill=mul(w, 1.12)); d.line([3, 16, 32, 16], fill=dk)
        d.arc([3, 5, 32, 27], 180, 360, fill=m, width=2); d.rectangle([15, 14, 20, 20], fill=m); d.rectangle([17, 16, 18, 18], fill=dk)
    return outline(im)


if __name__ == "__main__":
    main()
    for q in (False, True):
        chest(q).save(os.path.join(ROOT, "assets", "sprites", "objects", "chest_open.png" if q else "chest.png"))
