#!/usr/bin/env python3
"""
Overlay sheets for the hero's animal body parts (claws, wings...).
One sheet per hero animation; frames are 72x48 with the 24x32 hero frame at (24, 16),
so a part can stick out past the body. "back" sheets are drawn behind the hero, "front" ones over him.
  assets/sprites/body_parts/<part>/<front|back>/<anim>.png
Usage: python3 tools/art/body_parts.py [out_root]
"""
import math
import os
import sys
from PIL import Image, ImageDraw
from characters_v2 import SPECS, HUMAN_HANDS, C, outline

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
W, H, OX, OY = 72, 48, 24, 16


def pose(anim, i, n):
    """Same numbers as human() in characters_v2.py. Returns shoulders and hands in overlay space."""
    bob = arm = lean = reach = crouch = 0
    t = i / float(n)
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        arm = int(round(-s * 2)); bob = 1 if i % 3 == 0 else 0; lean = 1
    elif anim == "jump":
        arm, bob = -2, -1
    elif anim == "fall":
        arm = -3
    elif anim == "land":
        crouch = [3, 2, 1, 0][i]
    elif anim in ("attack", "punch"):
        reach = [1, 5, 6, 2][i]; lean = 1 if i in (1, 2) else 0
    elif anim == "throw":
        reach = [-3, -2, 6, 3][i]; lean = [-1, 0, 1, 1][i]
    elif anim == "pickup":
        crouch = [1, 4, 4, 1][i]; reach = [0, 2, 2, 0][i]
    elif anim == "hurt":
        lean = arm = -2
    elif anim == "transform_intro":
        bob = -1 if i % 2 else 0; arm = -3
    hands = None
    if anim in HUMAN_HANDS:
        f, b, lean, crouch, _ = HUMAN_HANDS[anim][i]
        hands = (f, b)
    top = 4 + bob + crouch
    tx = 7 + lean
    fs, bs = (tx + 7, top + 12), (tx + 1, top + 12)
    if hands:
        fh = (fs[0] + hands[0][0], fs[1] + hands[0][1])
        bh = (bs[0] + hands[1][0], bs[1] + hands[1][1])
    else:
        fh = (fs[0] + 3 + reach, fs[1] + 1) if reach > 0 else (fs[0] + 1 + arm + reach, fs[1] + 7)
        bh = (tx + 1 - arm, top + 18)
    o = lambda p: (p[0] + OX, p[1] + OY)
    return o(fs), o(bs), o(fh), o(bh)


def blank():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


# ------------------------------------------------------------ Tiger claws
def tiger_arm(d, shoulder, hand, far, attacking):
    fur, fur_dk = (C(206, 116, 40), C(160, 84, 30)) if far else (C(244, 148, 54), C(206, 110, 36))
    stripe, claw = C(58, 34, 26), (C(214, 214, 208) if far else C(255, 255, 246))
    dx, dy = hand[0] - shoulder[0], hand[1] - shoulder[1]
    L = max(1.0, math.hypot(dx, dy))
    ux, uy = dx / L, dy / L
    elbow = (shoulder[0] + dx * 0.4, shoulder[1] + dy * 0.4)
    d.line([elbow, hand], fill=fur, width=4)
    m = (round(shoulder[0] + dx * 0.62), round(shoulder[1] + dy * 0.62))
    d.line([m[0] - round(uy * 1.5), m[1] + round(ux * 1.5), m[0] + round(uy * 1.5), m[1] - round(ux * 1.5)], fill=stripe)
    x, y = round(hand[0]), round(hand[1])
    d.rectangle([x - 2, y - 2, x + 2, y + 1], fill=fur)
    d.line([x - 2, y + 1, x + 2, y + 1], fill=fur_dk)
    # three claws point along the arm
    n = 5 if attacking else 3
    for k in (-1, 0, 1):
        sx, sy = x + ux * 2 - uy * k * 2, y + uy * 2 + ux * k * 2
        d.line([sx, sy, sx + ux * n, sy + uy * n], fill=claw)


def tiger_claws(layer, anim, i, n):
    im, d = blank()
    fs, bs, fh, bh = pose(anim, i, n)
    att = anim.startswith("claw") or anim in ("attack", "punch")
    if layer == "front":
        tiger_arm(d, fs, fh, False, att)
        if anim in ("claw_l", "claw_heavy", "block") and i > 0 or anim == "block":
            tiger_arm(d, bs, bh, True, att)   # the far arm comes across the body
    elif anim not in ("block",) and not (anim in ("claw_l", "claw_heavy") and i > 0):
        tiger_arm(d, bs, bh, True, att)
    return outline(im)


# ------------------------------------------------------------ Eagle wings
def wing(d, root, ang, length, far, droop):
    """A bone from the shoulder with feathers hanging off it. ang: 0 = straight back, 90 = up."""
    dk, mid, tip = (C(78, 50, 34), C(104, 68, 44), C(190, 160, 110)) if far else (C(98, 62, 40), C(136, 90, 56), C(240, 214, 150))
    a = math.radians(ang)
    n = max(4, int(length / 3))
    for k in range(n, -1, -1):
        u = k / float(n)
        bx = root[0] - math.cos(a) * length * u
        by = root[1] - math.sin(a) * length * u - math.sin(u * math.pi) * length * 0.12
        fl = length * (0.42 + 0.22 * u)
        fa = a - math.radians(droop * (1.0 - 0.55 * u))
        ex, ey = bx - math.cos(fa) * fl * 0.62, by - math.sin(fa) * fl * 0.62
        d.line([bx, by, ex, ey], fill=mid if k % 2 else dk, width=3)
        d.line([ex, ey, ex - math.cos(fa) * 2, ey - math.sin(fa) * 2], fill=tip, width=2)
    d.line([root[0], root[1], root[0] - math.cos(a) * length, root[1] - math.sin(a) * length], fill=dk, width=2)


def eagle_wings(layer, anim, i, n):
    im, d = blank()
    fs, bs, _fh, _bh = pose(anim, i, n)
    root = (bs[0], bs[1] + 1)
    if anim == "glide":
        flap = [0, 6, 0, -5][i]
        # both wings open: one behind the hero, one in front of him (mirrored)
        far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        wing(ImageDraw.Draw(far), (W - (fs[0] - 1), fs[1]), 24 + flap, 20, True, 74)
        im.alpha_composite(far.transpose(Image.FLIP_LEFT_RIGHT))
        wing(d, root, 24 + flap, 22, False, 74)
    elif anim in ("jump", "fall"):
        wing(d, root, 8 + (i % 2) * 6, 11, False, 66)
    elif anim == "run":
        wing(d, root, -38 + (i % 3) * 4, 9, False, 42)
    elif anim == "transform_intro":
        wing(d, root, 30, 16, False, 70)
    else:
        wing(d, root, -58, 9, False, 24)
    return outline(im)


PARTS = {
    "tiger_claws": (tiger_claws, ("front", "back")),
    "eagle_wings": (eagle_wings, ("back",)),
}


def main():
    count = 0
    for pid, (fn, layers) in PARTS.items():
        for layer in layers:
            for anim, n in SPECS["human"][1].items():
                sheet = Image.new("RGBA", (W * n, H), (0, 0, 0, 0))
                for i in range(n):
                    sheet.alpha_composite(fn(layer, anim, i, n), (i * W, 0))
                p = os.path.join(ROOT, "assets", "sprites", "body_parts", pid, layer, anim + ".png")
                os.makedirs(os.path.dirname(p), exist_ok=True)
                sheet.save(p)
                count += 1
    print("body parts: %d sheets -> %s" % (count, ROOT))


if __name__ == "__main__":
    main()
