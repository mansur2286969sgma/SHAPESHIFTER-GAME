#!/usr/bin/env python3
"""
Player form spritesheets v2 ("clean" style): 2-3 tone shading, outlines, real animation cycles.
Same file names, frame sizes and frame counts as before, so no code changes are needed.
Usage: python characters_v2.py [out_root]
"""
import math
import os
import sys
from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = (20, 16, 19, 255)


def C(*rgb, a=255):
    return tuple(rgb) + (a,)


def outline(img, col=OUT):
    w, h = img.size
    src = img.load()
    out = img.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 40 and src[nx, ny][:3] != OUT[:3]:
                    o[x, y] = col
                    break
    return out


def tint(img, col, amount):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) != OUT[:3]:
                px[x, y] = (int(r + (col[0] - r) * amount), int(g + (col[1] - g) * amount), int(b + (col[2] - b) * amount), a)
    return img


def sparkles(img, i, n):
    d = ImageDraw.Draw(img)
    w, h = img.size
    for k in range(5):
        ang = (k / 5.0) * math.tau + i * 0.7
        r = (0.25 + 0.2 * (i / max(1, n - 1))) * min(w, h)
        x, y = int(w / 2 + math.cos(ang) * r), int(h / 2 + math.sin(ang) * r * 0.8)
        c = C(255, 250, 200) if (k + i) % 2 else C(200, 240, 255)
        d.point((x, y), fill=c)
        if (k + i) % 3 == 0:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                d.point((x + dx, y + dy), fill=c)
    return img


def phase(i, n):
    return i / float(n)


# ---------------------------------------------------------------- HUMAN (24x32)
# Hand positions (dx, dy from the shoulder) for the poses used with animal body parts.
# Shared by the hero and by the overlays in body_parts.py, so claws always sit on the hands.
HUMAN_HANDS = {
    #            front hand, back hand, lean, crouch, (front leg, back leg)
    "claw_r": [((-3, -7), (0, 6), -1, 0, (1, -1)), ((7, -5), (-1, 5), 1, 0, (2, -2)), ((9, 3), (-3, 4), 2, 1, (2, -2)), ((5, 7), (-2, 5), 1, 0, (1, -1))],
    "claw_l": [((-1, 5), (-3, -6), 0, 0, (1, -1)), ((-2, 4), (11, -5), 1, 0, (2, -2)), ((-3, 4), (14, 2), 2, 1, (2, -2)), ((-1, 5), (9, 7), 1, 0, (1, -1))],
    "claw_heavy": [((-3, -8), (-4, -7), -2, 2, (0, 0)), ((3, -9), (5, -9), 0, 0, (2, -2)), ((9, -1), (13, 2), 3, 1, (3, -3)), ((8, 6), (11, 7), 2, 2, (3, -3)), ((3, 7), (4, 7), 1, 1, (1, -1))],
    "glide": [((6, -1), (-6, -1), 1, 0, (-3, -4)), ((6, -2), (-6, -2), 1, 0, (-3, -5)), ((6, -1), (-6, -1), 1, 0, (-4, -4)), ((6, 0), (-6, 0), 1, 0, (-4, -5))],
    "block": [((4, -5), (9, -2), -1, 1, (1, -1)), ((4, -4), (9, -1), -1, 1, (1, -1))],
}


def human(anim, i, n, female=False):
    img = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    skin, skin_dk = C(255, 212, 164), C(226, 168, 120)
    shirt, shirt_dk, shirt_hi = (C(232, 84, 150), C(180, 50, 110), C(250, 140, 190)) if female else (C(66, 132, 230), C(40, 90, 180), C(120, 170, 250))
    pants, pants_dk = C(40, 56, 96), C(28, 38, 70)
    hair, hair_dk = (C(246, 204, 90), C(206, 160, 56)) if female else (C(120, 72, 40), C(86, 50, 28))
    boots = C(70, 48, 36)

    bob = 0
    leg_a = leg_b = 0  # forward swing of each leg (px)
    arm = 0            # arm swing
    lean = 0
    reach = 0          # punch/throw extension
    crouch = 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        leg_a, leg_b = int(round(s * 3)), int(round(-s * 3))
        arm = int(round(-s * 2))
        bob = 1 if i % 3 == 0 else 0
        lean = 1
    elif anim == "jump":
        leg_a, leg_b, arm, bob = 2, -1, -2, -1
    elif anim == "fall":
        leg_a, leg_b, arm = -1, 1, -3
    elif anim == "land":
        crouch = [3, 2, 1, 0][i]
    elif anim in ("attack", "punch"):
        reach = [1, 5, 6, 2][i]
        lean = 1 if i in (1, 2) else 0
    elif anim == "throw":
        reach = [-3, -2, 6, 3][i]
        lean = [-1, 0, 1, 1][i]
    elif anim == "pickup":
        crouch = [1, 4, 4, 1][i]
        reach = [0, 2, 2, 0][i]
    elif anim == "hurt":
        lean = -2
        arm = -2
    elif anim == "transform_intro":
        bob = -1 if i % 2 else 0
        arm = -3
    hands = None
    if anim in HUMAN_HANDS:
        front, back, lean, crouch, (leg_a, leg_b) = HUMAN_HANDS[anim][i]
        hands = (front, back)

    top = 4 + bob + crouch
    # legs
    hip_y = 21 + crouch
    for lx, sw, col in ((9, leg_b, pants_dk), (13, leg_a, pants)):
        x = lx + sw
        d.line([lx + 1, hip_y, x + 1, 28], fill=col, width=3)
        d.rectangle([x, 29, x + 3, 31], fill=boots)
    # torso
    tx = 7 + lean
    d.rectangle([tx, top + 10, tx + 9, hip_y], fill=shirt)
    d.line([tx, top + 10, tx, hip_y], fill=shirt_dk)
    d.line([tx + 2, top + 11, tx + 7, top + 11], fill=shirt_hi)
    d.rectangle([tx, hip_y - 1, tx + 9, hip_y], fill=C(70, 50, 36))  # belt
    # back arm
    if hands is None:
        d.line([tx + 1, top + 12, tx + 1 - arm, top + 18], fill=shirt_dk, width=2)
    else:
        d.line([tx + 1, top + 12, tx + 1 + hands[1][0], top + 12 + hands[1][1]], fill=shirt_dk, width=2)
    # head
    hx = 7 + lean
    d.rectangle([hx, top, hx + 9, top + 9], fill=skin)
    d.line([hx, top + 9, hx + 9, top + 9], fill=skin_dk)
    d.rectangle([hx - 1, top - 1, hx + 10, top + 2], fill=hair)
    d.rectangle([hx - 1, top + 2, hx + 1, top + 5], fill=hair)
    if female:
        d.rectangle([hx - 1, top + 2, hx + 1, top + 11], fill=hair)
        d.point((hx - 1, top + 11), fill=hair_dk)
    d.line([hx + 2, top - 1, hx + 8, top - 1], fill=hair_dk)
    d.point((hx + 7, top + 5), fill=OUT)
    d.point((hx + 7, top + 4), fill=C(255, 255, 255) if anim != "hurt" else OUT)
    if anim == "hurt":
        d.line([hx + 6, top + 4, hx + 8, top + 6], fill=OUT)
    d.point((hx + 8, top + 7), fill=skin_dk)
    # front arm (+ punch)
    sx, sy = tx + 7, top + 12
    if hands is not None:
        ex, ey = sx + hands[0][0], sy + hands[0][1]
        d.line([sx, sy, ex, ey], fill=shirt, width=3)
        d.rectangle([ex - 1, ey - 1, ex + 1, ey + 1], fill=skin)
    elif reach > 0:
        ex, ey = sx + 2 + reach, sy + 1
        d.line([sx, sy, ex, ey], fill=shirt, width=3)
        d.rectangle([ex, ey - 1, ex + 2, ey + 1], fill=skin)
    else:
        ex, ey = sx + 1 + arm + reach, sy + 6
        d.line([sx, sy, ex, ey], fill=shirt, width=3)
        d.rectangle([ex - 1, ey, ex + 1, ey + 2], fill=skin)
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- BEAR (40x36)
def bear(anim, i, n):
    img = Image.new("RGBA", (40, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    fur, fur_dk, fur_hi, belly, snout = C(140, 86, 52), C(98, 58, 34), C(176, 116, 72), C(210, 160, 110), C(222, 184, 140)
    bob, lf, lb, head_dy, lean, paw = 0, 0, 0, 0, 0, 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        lf, lb = int(round(s * 3)), int(round(-s * 3))
        bob = 1 if i % 3 == 1 else 0
    elif anim == "jump":
        lf, lb, bob = 2, -2, -1
    elif anim == "fall":
        lf, lb = -1, 2
    elif anim == "land":
        bob = [3, 2, 1, 0][i]
    elif anim in ("attack", "smash"):
        seq = [0, -3, -4, 3, 1] if anim == "smash" else [-2, -3, 3, 1]
        head_dy = seq[i % len(seq)]
        paw = 1
        lean = 2 if head_dy > 0 else -1
    elif anim == "push":
        lean = 2
        s = math.sin(t * math.tau)
        lf, lb = int(round(s * 2)), int(round(-s * 2))
    elif anim == "hurt":
        lean = -2

    by = 12 + bob
    # back legs
    for x, sw, col in ((8, lb, fur_dk), (26, lf, fur_dk)):
        d.rectangle([x + sw, by + 14, x + sw + 5, 33], fill=col)
    # body
    d.ellipse([3 + lean, by, 31 + lean, by + 21], fill=fur)
    d.ellipse([6 + lean, by + 2, 24 + lean, by + 8], fill=fur_hi)
    d.ellipse([12 + lean, by + 10, 28 + lean, by + 20], fill=belly)
    # front legs
    for x, sw in ((12, lf), (30, lb)):
        d.rectangle([x + sw + lean, by + 15, x + sw + lean + 5, 33], fill=fur)
        d.rectangle([x + sw + lean, 32, x + sw + lean + 6, 34], fill=fur_dk)
    # raised paw for smash
    if paw and head_dy < 0:
        d.ellipse([28 + lean, by - 6 + head_dy, 35 + lean, by + 1 + head_dy], fill=fur)
        for k in range(3):
            d.point((30 + k * 2 + lean, by - 6 + head_dy), fill=C(240, 230, 210))
    # head
    hx, hy = 24 + lean, by - 6 + max(head_dy, -2)
    d.ellipse([hx, hy, hx + 13, hy + 12], fill=fur)
    d.ellipse([hx + 1, hy - 3, hx + 5, hy + 1], fill=fur)       # ear
    d.ellipse([hx + 2, hy - 2, hx + 4, hy], fill=fur_dk)
    d.ellipse([hx + 8, hy + 5, hx + 15, hy + 11], fill=snout)   # snout
    d.point((hx + 14, hy + 6), fill=OUT)                         # nose
    d.point((hx + 15, hy + 6), fill=OUT)
    d.point((hx + 8, hy + 4), fill=OUT if anim != "hurt" else fur_dk)
    if anim == "hurt":
        d.line([hx + 7, hy + 3, hx + 9, hy + 5], fill=OUT)
    if anim in ("attack", "smash") and head_dy > 0:
        d.line([hx + 10, hy + 10, hx + 14, hy + 10], fill=OUT)  # roar
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- FOX (32x24)
def fox(anim, i, n):
    img = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    fur, fur_dk, fur_hi, cream = C(240, 112, 40), C(186, 70, 24), C(255, 150, 80), C(250, 236, 216)
    bob, s, tail_up, stretch, lean = 0, 0.0, 0, 0, 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
        tail_up = 1 if i % 2 else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        bob = 1 if i % 3 == 0 else 0
        tail_up = int(round(s))
    elif anim == "dash":
        stretch, tail_up = 3, -2
    elif anim == "jump":
        bob, tail_up = -1, 2
    elif anim == "fall":
        tail_up = -1
    elif anim == "land":
        bob = [2, 1, 1, 0][i]
    elif anim == "attack":
        lean = [0, 3, 2, 0][i]
    elif anim == "hurt":
        lean = -2
    by = 10 + bob
    # tail
    tx = 1 - stretch
    d.ellipse([tx, by - 3 - tail_up, tx + 11, by + 5 - tail_up], fill=fur)
    d.ellipse([tx, by - 2 - tail_up, tx + 4, by + 3 - tail_up], fill=cream)
    # legs
    if anim == "dash":
        d.line([9, by + 8, 4, by + 10], fill=fur_dk, width=2)
        d.line([23, by + 8, 28, by + 10], fill=fur, width=2)
    elif anim in ("jump", "fall"):
        d.line([10, by + 7, 8, by + 11], fill=fur_dk, width=2)
        d.line([21, by + 7, 24, by + 10], fill=fur, width=2)
    else:
        for x, ph, col in ((9, 0.0, fur_dk), (12, 0.5, fur), (19, 0.5, fur_dk), (22, 0.0, fur)):
            sw = int(round(math.sin((t + ph) * math.tau) * 2)) if anim == "run" else 0
            d.line([x, by + 7, x + sw, 22], fill=col, width=2)
            d.point((x + sw, 23), fill=OUT)
    # body
    d.ellipse([7 - stretch + lean, by, 25 + stretch + lean, by + 9], fill=fur)
    d.line([10 + lean, by + 1, 22 + lean, by + 1], fill=fur_hi)
    d.ellipse([13 + lean, by + 5, 23 + lean, by + 9], fill=cream)
    # head
    hx, hy = 21 + stretch + lean, by - 5
    d.ellipse([hx, hy, hx + 9, hy + 8], fill=fur)
    d.polygon([(hx + 1, hy + 1), (hx + 2, hy - 4), (hx + 5, hy)], fill=fur)     # ear
    d.point((hx + 2, hy - 2), fill=OUT)
    d.polygon([(hx + 6, hy + 3), (hx + 11, hy + 5), (hx + 6, hy + 8)], fill=cream)  # snout
    d.point((hx + 11, hy + 5), fill=OUT)
    d.point((hx + 6, hy + 3), fill=OUT if anim != "hurt" else fur_dk)
    if anim == "attack" and i in (1, 2):
        d.line([hx + 7, hy + 7, hx + 11, hy + 7], fill=C(255, 255, 255))
    img = outline(img)
    if anim == "dash":
        dd = ImageDraw.Draw(img)
        for k, y in enumerate((by + 1, by + 4, by + 7)):
            dd.line([0, y, 3 + k, y], fill=C(255, 220, 160, a=180))
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- BIRD (24x24)
def bird(anim, i, n):
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    body, body_dk, belly, wing, wing_dk, beak = C(66, 180, 240), C(36, 128, 196), C(252, 220, 90), C(40, 140, 210), C(24, 96, 160), C(250, 160, 40)
    bob = 0
    wing_pos = 0  # -1 up, 0 mid, 1 down
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        bob = 1 if i % 2 else 0
    elif anim in ("fly", "jump"):
        wing_pos = [-1, -1, 0, 1, 1, 0][i % 6] if anim == "fly" else [-1, 0, 1, 0][i % 4]
        bob = [0, -1, -1, 0, 1, 1][i % 6] if anim == "fly" else 0
    elif anim == "fall":
        wing_pos = -1
    elif anim == "land":
        bob = [2, 1, 0, 0][i]
    elif anim == "attack":
        bob = 0
    elif anim == "dive":
        pass
    if anim == "dive":
        # streamlined, pointing down-right
        d.polygon([(4, 3), (16, 11), (20, 20), (11, 16)], fill=body)
        d.polygon([(4, 3), (11, 16), (7, 12)], fill=wing_dk)
        d.polygon([(16, 11), (20, 20), (14, 15)], fill=belly)
        d.polygon([(19, 19), (23, 23), (20, 22)], fill=beak)
        d.point((16, 14), fill=OUT)
        img = outline(img)
        dd = ImageDraw.Draw(img)
        for k in range(3):
            dd.line([1 + k * 3, 0, 3 + k * 3, 4], fill=C(255, 255, 255, a=140))
        return img
    by = 8 + bob
    # tail
    d.polygon([(2, by + 6), (7, by + 4), (7, by + 9)], fill=body_dk)
    # legs
    if anim in ("idle", "run", "land", "attack", "hurt"):
        lx = [0, 1, 0, -1][i % 4] if anim == "run" else 0
        d.line([10 + lx, by + 11, 10 + lx, 22], fill=beak)
        d.line([14 - lx, by + 11, 14 - lx, 22], fill=beak)
    # body
    d.ellipse([5, by, 19, by + 12], fill=body)
    d.ellipse([9, by + 5, 18, by + 12], fill=belly)
    # head tuft
    d.line([12, by - 1, 14, by - 2], fill=body_dk)
    # wing
    if wing_pos == -1:
        d.polygon([(8, by + 4), (4, by - 4), (13, by + 3)], fill=wing)
        d.line([5, by - 3, 9, by + 3], fill=wing_dk)
    elif wing_pos == 1:
        d.polygon([(8, by + 5), (6, by + 13), (13, by + 6)], fill=wing)
    else:
        d.ellipse([6, by + 3, 13, by + 8], fill=wing)
        d.line([7, by + 7, 12, by + 7], fill=wing_dk)
    # beak + eye
    peck = 2 if (anim == "attack" and i in (1, 2)) else 0
    d.polygon([(18 + peck, by + 4), (23, by + 6), (18 + peck, by + 7)], fill=beak)
    d.point((15, by + 3), fill=OUT if anim != "hurt" else body_dk)
    d.point((15, by + 2), fill=C(255, 255, 255))
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- FISH (28x16)
def fish(anim, i, n):
    img = Image.new("RGBA", (28, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    body, body_dk, belly, fin = C(56, 210, 190), C(24, 140, 130), C(200, 250, 230), C(240, 150, 60)
    wag = 0
    bend = 0
    by = 3
    if anim in ("swim", "idle", "run"):
        wag = int(round(math.sin(t * math.tau) * (2 if anim == "swim" else 1)))
    if anim == "flop":
        bend = [-2, 0, 2, 0][i % 4]
        by = 3 + (1 if i % 2 else 0)
    if anim in ("jump", "fall"):
        bend = -1 if anim == "jump" else 1
    # tail
    d.polygon([(1, by + 1 + wag + bend), (7, by + 5), (1, by + 9 + wag + bend)], fill=fin)
    # body
    d.ellipse([5, by + bend // 2, 24, by + 10], fill=body)
    d.ellipse([9, by + 5, 22, by + 10], fill=belly)
    d.line([9, by + 1 + bend // 2, 20, by + 1], fill=C(140, 240, 225))
    # stripes / scales
    for x in (11, 15):
        d.line([x, by + 2, x, by + 6], fill=body_dk)
    # fins
    d.polygon([(12, by), (16, by - 3 + (1 if wag > 0 else 0)), (18, by + 1)], fill=fin)
    d.polygon([(13, by + 9), (16, by + 12), (17, by + 9)], fill=fin)
    # eye + mouth
    d.point((20, by + 4), fill=OUT)
    d.point((20, by + 3), fill=C(255, 255, 255))
    d.point((24, by + 6), fill=body_dk)
    if anim == "attack" and i in (1, 2):
        d.ellipse([23, by + 5, 26, by + 8], fill=C(20, 60, 60))
    img = outline(img)
    if anim == "swim":
        dd = ImageDraw.Draw(img)
        dd.point((26, 2 + (i % 3)), fill=C(220, 245, 255, a=200))
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- TIGER (36x28)
def tiger(anim, i, n):
    img = Image.new("RGBA", (36, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    fur, fur_dk, fur_hi, cream, stripe = C(246, 158, 40), C(200, 112, 20), C(255, 196, 96), C(254, 240, 210), C(50, 30, 26)
    if anim == "climb":
        # vertical pose, claws on the wall to the right
        reach = [0, 2, 0, -2][i % 4]
        d.polygon([(10, 26), (13, 18), (16, 27)], fill=fur)                    # tail
        d.ellipse([12, 6, 24, 26], fill=fur)
        for y in (11, 15, 19, 23):
            d.line([13, y, 17, y - 1], fill=stripe)
        d.ellipse([14, 12, 21, 24], fill=cream)
        d.line([22, 9 - reach, 30, 7 - reach], fill=fur, width=3)              # arms
        d.line([22, 20 + reach, 30, 19 + reach], fill=fur, width=3)
        for yy in (6 - reach, 18 + reach):
            d.point((31, yy), fill=C(255, 255, 255))
            d.point((31, yy + 2), fill=C(255, 255, 255))
        d.ellipse([15, 0, 26, 10], fill=fur)                                    # head (looking up)
        d.polygon([(16, 2), (16, -2), (20, 1)], fill=fur)
        d.point((23, 4), fill=OUT)
        d.line([18, 1, 21, 3], fill=stripe)
        img = outline(img)
        return img
    bob, s, lean, swipe = 0, 0.0, 0, 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        bob = 1 if i % 3 == 0 else 0
    elif anim == "jump":
        bob = -1
    elif anim == "land":
        bob = [2, 1, 1, 0][i]
    elif anim in ("attack", "cut"):
        swipe = [0, 1, 2, 0][i]
        lean = [0, 2, 2, 0][i]
    elif anim == "hurt":
        lean = -2
    by = 10 + bob
    # tail
    tw = int(round(math.sin(t * math.tau) * 2))
    d.line([1, by - 3 + tw, 7, by + 3], fill=fur, width=3)
    d.point((1, by - 3 + tw), fill=stripe)
    # legs
    for x, ph, col in ((8, 0.0, fur_dk), (11, 0.5, fur), (22, 0.5, fur_dk), (25, 0.0, fur)):
        if anim in ("jump", "fall"):
            sw = 2 if x > 15 else -2
        else:
            sw = int(round(math.sin((t + ph) * math.tau) * 3)) if anim == "run" else 0
        d.line([x + lean, by + 9, x + sw + lean, 26], fill=col, width=3)
        d.point((x + sw + lean, 27), fill=C(255, 255, 255))
    # body
    d.ellipse([5 + lean, by, 30 + lean, by + 12], fill=fur)
    d.line([9 + lean, by + 1, 25 + lean, by + 1], fill=fur_hi)
    d.ellipse([12 + lean, by + 7, 27 + lean, by + 12], fill=cream)
    for x in (10, 14, 18, 22):
        d.line([x + lean, by + 1, x + 2 + lean, by + 5], fill=stripe)
    # head
    hx, hy = 24 + lean, by - 6
    d.ellipse([hx, hy, hx + 11, hy + 10], fill=fur)
    d.polygon([(hx + 1, hy + 2), (hx + 2, hy - 3), (hx + 5, hy + 1)], fill=fur)
    d.point((hx + 2, hy - 1), fill=stripe)
    d.ellipse([hx + 6, hy + 4, hx + 12, hy + 9], fill=cream)
    d.point((hx + 12, hy + 5), fill=OUT)
    d.point((hx + 7, hy + 3), fill=OUT if anim != "hurt" else fur_dk)
    d.line([hx + 3, hy + 1, hx + 5, hy + 2], fill=stripe)
    if swipe:
        cx = hx + 10
        for k in range(3):
            d.line([cx + k * 2, hy + 1 + swipe, cx + 3 + k * 2, hy + 8 + swipe], fill=C(255, 255, 255))
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- MOLE (28x18)
def mole(anim, i, n):
    img = Image.new("RGBA", (28, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    fur, fur_dk, fur_hi, pink, claw = C(92, 72, 70), C(64, 48, 48), C(124, 100, 96), C(244, 160, 170), C(240, 232, 214)
    bob, s, dig = 0, 0.0, 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
    elif anim == "run":
        s = math.sin(t * math.tau)
        bob = 1 if i % 3 == 0 else 0
    elif anim == "jump":
        bob = -1
    elif anim == "land":
        bob = [2, 1, 1, 0][i]
    elif anim in ("attack", "dig"):
        dig = [0, 2, 3, 1][i % 4]
    by = 5 + bob
    # feet
    for x, ph in ((7, 0.0), (17, 0.5)):
        sw = int(round(math.sin((t + ph) * math.tau) * 2)) if anim == "run" else 0
        d.ellipse([x + sw, 14, x + sw + 4, 17], fill=pink)
    # body (round, velvety)
    d.ellipse([2, by, 22, by + 12], fill=fur)
    d.ellipse([5, by + 1, 17, by + 5], fill=fur_hi)
    d.line([4, by + 10, 18, by + 10], fill=fur_dk)
    # big digging hands
    hx = 19 + dig
    d.ellipse([hx, by + 5 - (dig > 1), hx + 6, by + 11], fill=pink)
    for k in range(3):
        d.point((hx + 6, by + 6 + k * 2 - (dig > 1)), fill=claw)
    # snout + nose
    d.polygon([(20, by + 2), (26, by + 4), (20, by + 7)], fill=fur)
    d.ellipse([24, by + 2, 27, by + 5], fill=pink)
    # tiny eye (squint) + glasses-free mole look
    d.line([17, by + 3, 18, by + 3], fill=OUT)
    img = outline(img)
    if anim == "dig":
        dd = ImageDraw.Draw(img)
        for k in range(3):
            x = 25 + ((i + k) % 3)
            y = 8 + ((i * 2 + k * 3) % 8)
            dd.point((x, y), fill=C(150, 110, 70))
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


# ---------------------------------------------------------------- FLYING SQUIRREL (24x20)
def squirrel(anim, i, n):
    img = Image.new("RGBA", (24, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    t = phase(i, n)
    fur, fur_dk, fur_hi, belly, skin = C(150, 118, 92), C(108, 82, 64), C(188, 156, 124), C(236, 222, 200), C(200, 160, 150)
    bob, tail_up, lean = 0, 0, 0
    if anim == "idle":
        bob = 1 if i in (1, 2) else 0
        tail_up = 1 if i % 2 else 0
    elif anim == "run":
        bob = 1 if i % 3 == 0 else 0
        tail_up = int(round(math.sin(t * math.tau)))
    elif anim == "jump":
        bob, tail_up = -1, 2
    elif anim == "fall":
        tail_up = -1
    elif anim == "land":
        bob = [2, 1, 1, 0][i]
    elif anim == "attack":
        lean = [0, 2, 2, 0][i]
    elif anim == "hurt":
        lean = -1
    if anim == "glide":
        # spread flat: membrane between paws, tail streaming behind
        wob = [0, 1, 0, -1][i % 4]
        by = 9 + wob
        d.polygon([(3, by + 1), (20, by), (21, by + 4), (3, by + 5)], fill=fur)
        d.polygon([(5, by + 4), (19, by + 3), (17, by + 6), (7, by + 7)], fill=fur_dk)
        d.line([5, by + 2, 18, by + 1], fill=fur_hi)
        d.ellipse([7, by + 2, 15, by + 5], fill=belly)
        for x, y in ((3, by + 5), (20, by + 4), (5, by + 7), (18, by + 6)):
            d.point((x, y), fill=skin)
        d.ellipse([0, by - 1 - wob, 6, by + 3 - wob], fill=fur)   # tail
        hx, hy = 17, by - 3
        d.ellipse([hx, hy, hx + 6, hy + 5], fill=fur)
        d.point((hx + 4, hy + 2), fill=OUT)
        d.polygon([(hx + 1, hy + 1), (hx + 2, hy - 2), (hx + 3, hy + 1)], fill=fur)
        img = outline(img)
        dd = ImageDraw.Draw(img)
        for k, y in enumerate((by - 2, by + 8)):
            dd.line([0, y, 2 + k, y], fill=C(220, 230, 255, a=150))
        return img
    by = 9 + bob
    # big fluffy tail curling up behind
    d.ellipse([0, by - 6 - tail_up, 8, by + 4 - tail_up], fill=fur)
    d.ellipse([1, by - 5 - tail_up, 5, by - 1 - tail_up], fill=fur_hi)
    # legs
    if anim in ("jump", "fall"):
        d.line([8, by + 6, 6, by + 9], fill=fur_dk, width=2)
        d.line([15, by + 6, 17, by + 9], fill=fur_dk, width=2)
    else:
        for x, ph in ((8, 0.0), (15, 0.5)):
            sw = int(round(math.sin((t + ph) * math.tau) * 2)) if anim == "run" else 0
            d.line([x, by + 6, x + sw, 18], fill=fur_dk, width=2)
    # body
    d.ellipse([5 + lean, by, 18 + lean, by + 8], fill=fur)
    d.ellipse([10 + lean, by + 3, 17 + lean, by + 8], fill=belly)
    d.line([7 + lean, by + 1, 15 + lean, by + 1], fill=fur_hi)
    # head
    hx, hy = 14 + lean, by - 5
    d.ellipse([hx, hy, hx + 8, hy + 7], fill=fur)
    d.polygon([(hx + 1, hy + 1), (hx + 2, hy - 3), (hx + 4, hy + 1)], fill=fur)
    d.point((hx + 2, hy - 1), fill=skin)
    d.ellipse([hx + 4, hy + 2, hx + 6, hy + 4], fill=OUT if anim != "hurt" else fur_dk)
    d.point((hx + 5, hy + 2), fill=C(255, 255, 255))
    d.point((hx + 8, hy + 4), fill=OUT)
    if anim == "attack" and i in (1, 2):
        d.line([hx + 7, hy + 6, hx + 10, hy + 6], fill=C(255, 255, 255))
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    if anim == "transform_intro":
        img = sparkles(img, i, n)
    return img


SPECS = {
    "human": (human, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "punch": 4, "pickup": 4, "throw": 4, "transform_intro": 6, "claw_r": 4, "claw_l": 4, "claw_heavy": 5, "glide": 4, "block": 2}),
    "bear": (bear, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "smash": 5, "push": 4, "transform_intro": 6}),
    "fox": (fox, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "dash": 4, "transform_intro": 6}),
    "bird": (bird, {"idle": 4, "run": 4, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "fly": 6, "dive": 4, "transform_intro": 6}),
    "fish": (fish, {"idle": 4, "run": 4, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "swim": 6, "flop": 4, "transform_intro": 6}),
    "mole": (mole, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "dig": 4, "transform_intro": 6}),
    "tiger": (tiger, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "climb": 4, "cut": 4, "transform_intro": 6}),
    "squirrel": (squirrel, {"idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "glide": 4, "transform_intro": 6}),
}


def main():
    count = 0
    only = os.environ.get("ONLY", "")  # e.g. ONLY=squirrel to rebuild one form
    for fid, (fn, anims) in SPECS.items():
        if only and fid not in only.split(","):
            continue
        variants = [(fid, False)] + ([("human_female", True)] if fid == "human" else [])
        for folder, female in variants:
            for anim, n in anims.items():
                frames = [fn(anim, i, n, female) if fid == "human" else fn(anim, i, n) for i in range(n)]
                w, h = frames[0].size
                sheet = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
                for i, f in enumerate(frames):
                    sheet.alpha_composite(f, (i * w, 0))
                p = os.path.join(ROOT, "assets", "sprites", folder, anim + ".png")
                os.makedirs(os.path.dirname(p), exist_ok=True)
                sheet.save(p)
                count += 1
    print("characters v2: %d sheets -> %s" % (count, ROOT))


if __name__ == "__main__":
    main()
