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
GROW = {"claw_r": [0.55, 1, 1.1, 1, 0.5], "claw_l": [0.55, 1, 1.1, 1, 0.5], "claw_heavy": [0.6, 1.1, 1.25, 1.25, 1, 0.5], "scramble": [1.0] * 8}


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
    if anim == "scramble":
        if layer == "front": tiger_paw(d, j["be"], j["bh"], .9, True); tiger_paw(d, j["fe"], j["fh"], 1.0, False)
        return outline(im)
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


CROC, CROC_D, CROC_L, CROC_B = C("5d8a3e"), C("3c5f2e"), C("86b04f"), C("d9d6a0")
# frame -> (size of the head, how far the jaws are open in degrees)
BITE = {"bite": [(0.55, 14), (0.95, 40), (1.12, 46), (1.1, 3), (0.6, 4)], "bite_hold": [(1.1, 3), (1.1, 13)]}


def croc_jaws(layer, anim, i, n):
    """The hero's head turns into the head of a crocodile"""
    im, d = blank(); j = joints(anim, i, n); g, op = BITE[anim][i]
    hx, hy = j["head"][0] + 1, j["head"][1] + 1; L = 23 * g
    def jaw(a, up):
        ca, sa = math.cos(a), math.sin(a); at = lambda x, y: (hx + x * ca - y * sa, hy + x * sa + y * ca); s = -1 if up else 1
        teeth = [(L * t, 0.6) for t in (0.34, 0.5, 0.66, 0.82, 0.95)]
        for x, y in teeth: d.polygon([at(x - 1.6, y), at(x + 1.6, y), at(x + 0.3, -s * 4.2 * g)], fill=C("fffdf0"))
        if up: pts = [(-7 * g, -5 * g), (0, -8 * g), (8 * g, -6 * g), (L * .6, -3.6 * g), (L * .84, -4.6 * g), (L, -3 * g), (L, 0.6), (0, 1.5)]
        else: pts = [(-5 * g, 5 * g), (2 * g, 6.4 * g), (L * .6, 4 * g), (L * .95, 2.6 * g), (L * .95, -0.4), (0, -1)]
        d.polygon([at(*q) for q in pts], fill=CROC if up else mul(CROC, .84))
        if up:
            for t in (.3, .48, .64): x, y = at(L * t, -4.8 * g); d.point((round(x), round(y)), fill=CROC_D); d.point((round(x) + 1, round(y)), fill=CROC_D)
            d.line([at(L * .3, -5 * g), at(L * .62, -3.4 * g)], fill=CROC_L); x, y = at(L * .93, -4 * g); d.point((round(x), round(y)), fill=CROC_D)
            x, y = at(5 * g, -8 * g); d.ellipse([x - 3, y - 2.4, x + 2.6, y + 2.6], fill=CROC); d.rectangle([round(x) - 1, round(y) - 1, round(x) + 1, round(y)], fill=C("ffd84a")); d.point((round(x) + 1, round(y)), fill=C("201018"))
            for q in range(3): x, y = at(-2 * g - q * 3, -7.6 * g + q * 1.6); d.polygon([(x - 2, y + 2), (x - 1, y - 3), (x + 2, y + 1)], fill=CROC_D)
        else: d.line([at(2 * g, 5 * g), at(L * .9, 2.2 * g)], fill=CROC_B, width=2)
    r = 6.6 * g; d.ellipse([hx - r, hy - r, hx + r, hy + r * .95], fill=CROC); o = math.radians(op)
    if op > 8: d.polygon([(hx, hy), (hx + L * .5 * math.cos(o * .55), hy - L * .5 * math.sin(o * .55)), (hx + L * .5 * math.cos(o * .45), hy + L * .5 * math.sin(o * .45))], fill=C("8a2f38"))
    jaw(o * .45, False); jaw(-o * .55, True); return outline(im)


SHELL, SHELL_D, SHELL_L, RIM = C("5f7d3c"), C("40592c"), C("8aa656"), C("c9a55e")


def turtle_shell(layer, anim, i, n):
    """On the ground a big shell on his back, turned to the enemy; in the slam he rides on it"""
    im, d = blank(); j = joints(anim, i, n)
    if anim == "shell":
        cx, cy, a, b = W - (j["sh"][0] + j["hip"][0]) / 2 + 4, (j["sh"][1] + j["hip"][1]) / 2 + 1, 10, 17
        d.ellipse([cx - a, cy - b, cx + a, cy + b], fill=RIM); d.ellipse([cx - a + 3, cy - b + 2, cx + a, cy + b - 2], fill=SHELL)
        d.chord([cx - a + 3, cy - b + 2, cx + a, cy + b - 2], 300, 20, fill=SHELL_L); d.rectangle([cx - a, cy - b, cx - 4, cy + b], fill=(0, 0, 0, 0)); d.line([cx - 3, cy - b + 2, cx - 3, cy + b - 2], fill=RIM, width=2)
        for y in (-9, 0, 9): d.line([cx - 1, cy + y, cx + a - abs(y) * .35, cy + y + 1], fill=SHELL_D)
        d.line([cx + 3, cy - b + 4, cx + 4, cy - 9], fill=SHELL_D); d.line([cx + 5, cy - 8, cx + 5, cy], fill=SHELL_D); d.line([cx + 4, cy + 1, cx + 5, cy + 9], fill=SHELL_D); d.line([cx + 3, cy + 10, cx + 2, cy + b - 4], fill=SHELL_D)
    else:
        # under him, along the whole back
        cx, cy, a, b = OX + 17, OY + 32, 16, 11
        d.chord([cx - a, cy - b, cx + a, cy + b], 0, 180, fill=SHELL); d.chord([cx - a + 3, cy - b + 2, cx + a - 6, cy + b - 3], 20, 160, fill=SHELL_L)
        for x in (-10, -3, 4, 11): d.line([cx + x, cy, cx + x * .7, cy + b - 2 - abs(x) * .3], fill=SHELL_D)
        d.line([cx - 13, cy + 5, cx + 13, cy + 5], fill=SHELL_D); d.rounded_rectangle([cx - a - 1, cy - 2, cx + a + 1, cy + 1], 1, fill=RIM)
    return outline(im)


def hare_legs(layer, anim, i, n):
    """Hind legs of a hare instead of her own: a round thigh, a thin shank, a very long foot"""
    im, d = blank(); j = joints(anim, i, n)
    for q in "bf":
        m = .72 if q == "b" else 1.0; fur, li, tip = mul(C("b49a7c"), m), mul(C("f3e8d4"), m), mul(C("7a624c"), m); t, k, f = j[q + "t"], j[q + "k"], j[q + "f"]
        kn = (k[0] + 1.0, k[1]); hock = (kn[0] + (f[0] - kn[0]) * .7 - 2.6, kn[1] + (f[1] - kn[1]) * .7); fy = min(f[1] + 1.0, OY + 43)
        bone(d, (t[0], t[1] + 1), kn, 5, fur); bone(d, kn, hock, 3, fur); bone(d, hock, (f[0], fy - 1.5), 3, fur); d.rounded_rectangle([f[0] - 3, fy - 3, f[0] + 6, fy], 1, fill=li); d.line([f[0] - 2, fy - 3, f[0] + 3, fy - 3], fill=fur); d.point((round(f[0] + 6), round(fy) - 1), fill=tip)
    x, y = j["ft"][0] - 6, j["ft"][1]; d.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=C("f3e8d4"))
    return outline(im)


PARTS = {
    "tiger_claws": (tiger_claws, ("front", "back"), ("claw_r", "claw_l", "claw_heavy", "scramble")),
    "eagle_wings": (eagle_wings, ("back",), ("glide",)),
    "croc_jaws": (croc_jaws, ("front",), ("bite", "bite_hold")),
    "hare_legs": (hare_legs, ("front",), ("run", "jump", "fall", "land")),
    "turtle_shell": (turtle_shell, ("front",), ("shell", "shell_slam")),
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
