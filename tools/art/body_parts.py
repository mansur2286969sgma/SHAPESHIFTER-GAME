#!/usr/bin/env python3
"""
Overlay sheets for the hero's animal body parts. They only exist for the moves that use them:
the hero looks like a normal human until he strikes (claws) or glides (wings).
Frames are 80x56 with the 40x44 hero frame at (20, 12). "back" is drawn behind the hero, "front" over him.
  assets/sprites/body_parts/<part>/<front|back>/<anim>.png
"""
import math
import os
import sys
from PIL import Image, ImageDraw
from people import HERO, HERO_SIZE, HERO_ANIMS, ROOT, C, bone, mul, outline, pose, solve

W, H, OX, OY = 80, 56, 20, 12
# how far the paw has grown in every frame of a strike: it bursts out, then melts away
GROW = {"claw_r": [0.55, 1, 1.1, 1, 0.5], "claw_l": [0.55, 1, 1.1, 1, 0.5], "claw_heavy": [0.6, 1.1, 1.25, 1.25, 1, 0.5]}


def joints(anim, i, n):
    j = solve(HERO, pose(anim, i, n), *HERO_SIZE)
    return {k: (v[0] + OX, v[1] + OY) for k, v in j.items()}


def blank():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def tiger_paw(d, e, h, g, far):
    k = 0.78 if far else 1.0
    fur, belly, stripe = mul(C("f29a3a"), k), mul(C("fbe0b0"), k), C("3a2230")
    claw = mul(C("fffdf2"), 0.86 if far else 1.0)
    dx, dy = h[0] - e[0], h[1] - e[1]
    L = max(0.5, math.hypot(dx, dy))
    ux, uy = dx / L, dy / L
    px, py = -uy, ux
    h = (h[0] + ux * 1.5 * g, h[1] + uy * 1.5 * g)
    bone(d, e, h, 3 + round(1.6 * g), fur)
    for t in (0.3, 0.62):
        x, y = e[0] + (h[0] - e[0]) * t, e[1] + (h[1] - e[1]) * t
        d.line([x - px * 2.4 * g, y - py * 2.4 * g, x + px * 0.6, y + py * 0.6], fill=stripe)
    r = 3.0 * g + 0.6
    d.ellipse([h[0] - r, h[1] - r, h[0] + r, h[1] + r], fill=fur)
    d.ellipse([h[0] - r * 0.5 + px, h[1] - r * 0.5 + py, h[0] + r * 0.6 + px, h[1] + r * 0.6 + py], fill=belly)
    n = 5.5 * g
    for q in (-1, 0, 1):
        a = math.atan2(uy, ux) + q * 0.34
        sx, sy = h[0] + math.cos(a) * r, h[1] + math.sin(a) * r
        mx, my = sx + math.cos(a) * n * 0.6, sy + math.sin(a) * n * 0.6
        d.line([sx, sy, mx, my], fill=claw, width=2)
        d.line([mx, my, sx + math.cos(a + 0.25) * n, sy + math.sin(a + 0.25) * n], fill=claw)


def tiger_claws(layer, anim, i, n):
    im, d = blank()
    j = joints(anim, i, n)
    g = GROW[anim][i]
    if layer == "front" and anim != "claw_l":
        tiger_paw(d, j["fe"], j["fh"], g, False)
    # the far arm: behind the body while it winds up, across it when it strikes
    if anim != "claw_r" and (layer == "back") == (i == 0):
        tiger_paw(d, j["be"], j["bh"], g, anim == "claw_heavy")
    return outline(im)


def wing(d, root, spread, lift, far):
    """Arched bone with three rows of feathers. spread = reach backwards, lift = how high the tip is."""
    k = 0.72 if far else 1.0
    dark, mid, light, tip = (mul(C(c), k) for c in ("5a3826", "7f5234", "a8713f", "f3dfb4"))
    pts = []
    for q in range(0, 13):
        t = q / 12.0
        # shoulder goes up to the wrist (t = 0.4), then the hand of the wing runs out to a sharp tip
        up = lift * (math.sin(min(1.0, t / 0.4) * math.pi * 0.5) if t < 0.4 else 1.0 - 0.75 * ((t - 0.4) / 0.6) ** 1.4)
        pts.append((root[0] - spread * t, root[1] - up))
    for row, (ln, w, col) in enumerate(((1.0, 4, dark), (0.66, 3, mid), (0.36, 3, light))):
        for q in range(12, 0, -1):
            t = q / 12.0
            x, y = pts[q]
            f = (15 - 5 * t if t < 0.55 else 12.5 - 4 * (t - 0.55)) * ln
            a = math.radians(76 + 92 * t ** 1.6)   # near the body feathers hang down, at the tip they point back
            ex, ey = x + math.cos(a) * f, y + math.sin(a) * f
            c = col if (q + row) % 2 else mul(col, 1.12)
            d.line([x, y, ex, ey], fill=c, width=w)
            if row == 0:
                d.line([ex, ey, ex - math.cos(a) * 2.5, ey - math.sin(a) * 2.5], fill=tip, width=2)
    d.line(pts, fill=mul(light, 1.15), width=2)


def eagle_wings(layer, anim, i, n):
    im, d = blank()
    j = joints(anim, i, n)
    b = [0, 3, 0, -4][i]
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wing(ImageDraw.Draw(far), (W - (j["fs"][0] + 1), j["fs"][1] + 1), 26, 12 + b, True)
    im.alpha_composite(outline(far.transpose(Image.FLIP_LEFT_RIGHT)))
    near = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wing(ImageDraw.Draw(near), (j["bs"][0] + 1, j["bs"][1] + 1), 33, 13 + b, False)
    im.alpha_composite(outline(near))
    return im


PARTS = {
    "tiger_claws": (tiger_claws, ("front", "back"), ("claw_r", "claw_l", "claw_heavy")),
    "eagle_wings": (eagle_wings, ("back",), ("glide",)),
}


def main():
    count = 0
    for pid, (fn, layers, anims) in PARTS.items():
        for layer in layers:
            for anim in anims:
                n = HERO_ANIMS[anim]
                sheet = Image.new("RGBA", (W * n, H), (0, 0, 0, 0))
                for i in range(n):
                    sheet.alpha_composite(fn(layer, anim, i, n), (i * W, 0))
                p = os.path.join(ROOT, "assets", "sprites", "body_parts", pid, layer, anim + ".png")
                os.makedirs(os.path.dirname(p), exist_ok=True)
                sheet.save(p)
                count += 1
    print("body parts: %d sheets" % count)


if __name__ == "__main__":
    main()
