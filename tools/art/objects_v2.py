#!/usr/bin/env python3
"""
Objects, enemies and NPC sprites v2 ("clean" style: same moody palette, more detail).
Keeps every file name and size from generate_art.py, so the game picks them up without code changes.
Usage: python objects_v2.py [out_root]
"""
import math
import os
import random
import sys
from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = (20, 16, 19, 255)


def save(img, rel):
    p = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def C(*rgb, a=255):
    return tuple(rgb) + (a,)


def outline(img, col=OUT):
    """Add a 1px outline around opaque pixels (outside only)."""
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
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 40:
                    o[x, y] = col
                    break
    return out


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


# ------------------------------------------------------------------ tiled surfaces
def breakable_wall():
    # Cracked stone bricks, 24x32 tile (tiles vertically)
    img, d = new(24, 32)
    base, dk, hi, mortar = C(120, 92, 78), C(88, 66, 56), C(150, 120, 100), C(60, 44, 40)
    d.rectangle([0, 0, 23, 31], fill=mortar)
    rows = [(0, 7, 0), (8, 15, 12), (16, 23, 0), (24, 31, 12)]
    for y0, y1, off in rows:
        for x0 in range(-12 + off, 24, 12):
            d.rectangle([x0 + 1, y0 + 1, x0 + 11, y1 - 1], fill=base)
            d.line([x0 + 1, y0 + 1, x0 + 11, y0 + 1], fill=hi)
            d.line([x0 + 1, y1 - 1, x0 + 11, y1 - 1], fill=dk)
    # crack
    pts = [(13, 0), (11, 5), (14, 9), (10, 15), (12, 20), (9, 26), (12, 31)]
    d.line(pts, fill=OUT, width=1)
    d.line([(p[0] + 1, p[1]) for p in pts], fill=C(70, 50, 44))
    save(img, "assets/sprites/objects/breakable_wall.png")


def climbable_wall():
    # Mossy rock with hanging vines, 28x32 tile
    img, d = new(28, 32)
    d.rectangle([0, 0, 27, 31], fill=C(46, 58, 54))
    rnd = random.Random(4)
    for _ in range(10):
        x, y = rnd.randrange(0, 26), rnd.randrange(0, 30)
        d.rectangle([x, y, x + 2, y + 1], fill=C(60, 74, 68))
    for vx in (6, 15, 23):
        for y in range(32):
            xx = vx + int(round(math.sin((y + vx) * 0.45) * 1.5))
            d.point((xx, y), fill=C(64, 140, 70))
            if y % 6 == (vx % 6):
                d.rectangle([xx - 2, y, xx - 1, y + 1], fill=C(96, 176, 88))
                d.point((xx + 1, y + 2), fill=C(96, 176, 88))
    save(img, "assets/sprites/objects/climbable_wall.png")


def gate_door():
    # Iron portcullis bars, 24x32 tile
    img, d = new(24, 32)
    d.rectangle([0, 0, 23, 31], fill=C(26, 32, 44, a=200))
    for x in (2, 8, 14, 20):
        d.rectangle([x, 0, x + 2, 31], fill=C(92, 110, 132))
        d.line([x, 0, x, 31], fill=C(140, 160, 182))
    for y in (6, 22):
        d.rectangle([0, y, 23, y + 2], fill=C(70, 86, 106))
        d.line([0, y, 23, y], fill=C(120, 140, 162))
    save(img, "assets/sprites/objects/gate_door.png")


def cuttables():
    # Thorn bramble (28x36 tile)
    img, d = new(28, 36)
    rnd = random.Random(8)
    for _ in range(18):
        x, y, r = rnd.randrange(2, 26), rnd.randrange(2, 34), rnd.randrange(4, 7)
        d.ellipse([x - r, y - r, x + r, y + r], fill=C(38, 92, 52))
    for _ in range(14):
        x, y, r = rnd.randrange(3, 25), rnd.randrange(3, 33), rnd.randrange(2, 4)
        d.ellipse([x - r, y - r, x + r, y + r], fill=C(58, 126, 66))
    for _ in range(14):
        x, y = rnd.randrange(1, 27), rnd.randrange(1, 35)
        d.point((x, y), fill=C(200, 190, 150))
        d.point((x + 1, y - 1), fill=C(120, 100, 70))
    save(img, "assets/sprites/objects/cuttable_bush.png")
    # Twisted rope (12x16 tile)
    img, d = new(12, 16)
    for y in range(16):
        shade = C(196, 160, 104) if (y // 2) % 2 == 0 else C(160, 124, 76)
        d.line([3, y, 8, y], fill=shade)
        d.point((3 + (y % 4) + 1, y), fill=C(228, 196, 140))
    d.line([2, 0, 2, 15], fill=OUT)
    d.line([9, 0, 9, 15], fill=OUT)
    save(img, "assets/sprites/objects/cuttable_rope.png")
    # Net (28x28 tile)
    img, d = new(28, 28)
    for k in range(-28, 28, 7):
        d.line([k, 0, k + 28, 28], fill=C(170, 160, 120))
        d.line([k + 28, 0, k, 28], fill=C(170, 160, 120))
    save(img, "assets/sprites/objects/cuttable_net.png")


def water():
    for name, base, hi, a in [("water_deep", (34, 84, 150), (90, 150, 210), 210), ("water_shallow", (60, 140, 190), (150, 210, 240), 170)]:
        img, d = new(32, 32)
        d.rectangle([0, 0, 31, 31], fill=C(*base, a=a))
        d.line([0, 0, 31, 0], fill=C(*hi, a=255))
        for (x, y) in [(3, 8), (19, 14), (8, 22), (24, 27)]:
            d.line([x, y, x + 5, y], fill=C(*hi, a=120))
        save(img, "assets/sprites/objects/%s.png" % name)


# ------------------------------------------------------------------ props
def collectible():
    img, d = new(18, 18)
    d.polygon([(9, 1), (16, 8), (9, 16), (2, 8)], fill=C(40, 200, 180))
    d.polygon([(9, 1), (16, 8), (9, 8)], fill=C(120, 240, 220))
    d.polygon([(2, 8), (9, 8), (9, 16)], fill=C(20, 140, 130))
    d.polygon([(9, 4), (12, 8), (9, 12), (6, 8)], fill=C(200, 255, 245))
    d.point((7, 5), fill=C(255, 255, 255))
    save(outline(img), "assets/sprites/objects/collectible.png")


def checkpoint():
    # Lantern post (24x48)
    img, d = new(24, 48)
    d.rectangle([10, 14, 13, 47], fill=C(96, 66, 44))
    d.line([10, 14, 10, 47], fill=C(130, 92, 60))
    d.rectangle([7, 44, 16, 47], fill=C(70, 50, 36))
    d.rectangle([13, 9, 19, 10], fill=C(96, 66, 44))  # arm
    d.line([18, 10, 18, 13], fill=C(60, 60, 70))
    d.rectangle([15, 13, 21, 22], fill=C(60, 64, 76))       # lantern frame
    d.rectangle([16, 14, 20, 21], fill=C(255, 214, 120))    # glow
    d.rectangle([17, 15, 19, 18], fill=C(255, 246, 200))
    d.line([15, 12, 21, 12], fill=C(80, 84, 96))
    save(outline(img), "assets/sprites/objects/checkpoint.png")


def goal_flag():
    img, d = new(32, 64)
    d.rectangle([5, 4, 7, 63], fill=C(180, 186, 200))
    d.line([5, 4, 5, 63], fill=C(230, 234, 240))
    d.ellipse([3, 1, 9, 6], fill=C(250, 210, 90))
    pts = [(8, 7), (18, 5), (29, 9), (20, 15), (29, 22), (18, 22), (8, 24)]
    d.polygon(pts, fill=C(250, 190, 60))
    d.polygon([(8, 7), (18, 5), (18, 22), (8, 24)], fill=C(255, 214, 100))
    d.line([(9, 12), (17, 11)], fill=C(220, 150, 40))
    d.line([(9, 18), (17, 17)], fill=C(220, 150, 40))
    d.rectangle([2, 60, 10, 63], fill=C(90, 96, 110))
    save(outline(img), "assets/sprites/objects/goal_flag.png")


def heavy_box():
    img, d = new(44, 44)
    d.rectangle([1, 1, 42, 42], fill=C(130, 88, 52))
    for y in range(4, 41, 8):
        d.line([3, y, 40, y], fill=C(104, 68, 40))
    d.rectangle([1, 1, 42, 5], fill=C(158, 110, 66))
    d.rectangle([1, 38, 42, 42], fill=C(158, 110, 66))
    d.rectangle([1, 1, 5, 42], fill=C(150, 104, 62))
    d.rectangle([38, 1, 42, 42], fill=C(150, 104, 62))
    d.line([(6, 37), (37, 6)], fill=C(158, 110, 66), width=4)
    d.line([(6, 37), (37, 6)], fill=C(104, 68, 40), width=1)
    for (x, y) in [(1, 1), (37, 1), (1, 37), (37, 37)]:
        d.rectangle([x, y, x + 5, y + 5], fill=C(120, 126, 140))
        d.point((x + 2, y + 2), fill=C(200, 206, 220))
    save(outline(img), "assets/sprites/objects/heavy_box.png")


def hint_sign():
    img, d = new(32, 36)
    d.rectangle([14, 16, 17, 35], fill=C(110, 74, 46))
    d.rectangle([2, 3, 29, 19], fill=C(176, 130, 82))
    d.line([2, 3, 29, 3], fill=C(208, 160, 106))
    d.line([2, 11, 29, 11], fill=C(150, 108, 66))
    for y in (7, 15):
        d.line([6, y, 22, y], fill=C(90, 60, 40))
    d.point((4, 5), fill=C(80, 80, 90))
    d.point((27, 5), fill=C(80, 80, 90))
    save(outline(img), "assets/sprites/objects/hint_sign.png")


def hub_board():
    img, d = new(56, 48)
    for x in (8, 45):
        d.rectangle([x, 20, x + 3, 47], fill=C(110, 74, 46))
    d.rectangle([2, 2, 53, 30], fill=C(150, 104, 62))
    d.rectangle([5, 5, 50, 27], fill=C(196, 164, 112))
    for (x, y, c) in [(8, 8, (240, 236, 220)), (24, 10, (250, 230, 150)), (38, 7, (210, 236, 250)), (14, 18, (250, 210, 210))]:
        d.rectangle([x, y, x + 9, y + 7], fill=C(*c))
        d.point((x + 4, y), fill=C(200, 60, 60))
    save(outline(img), "assets/sprites/objects/hub_board.png")


def hub_house():
    img, d = new(140, 180)
    # walls: timber frame
    d.rectangle([14, 66, 126, 178], fill=C(214, 190, 150))
    for x in (14, 54, 86, 122):
        d.rectangle([x, 66, x + 4, 178], fill=C(110, 72, 44))
    d.rectangle([14, 66, 126, 70], fill=C(110, 72, 44))
    d.rectangle([14, 118, 126, 122], fill=C(110, 72, 44))
    d.line([(18, 118), (54, 70)], fill=C(110, 72, 44), width=3)
    d.line([(90, 70), (122, 118)], fill=C(110, 72, 44), width=3)
    # roof with tile rows
    d.polygon([(2, 70), (70, 8), (138, 70)], fill=C(150, 64, 48))
    for k in range(6):
        y = 18 + k * 9
        half = (y - 8) * 68 / 62
        d.line([70 - half, y, 70 + half, y], fill=C(120, 48, 38))
    d.line([(2, 70), (70, 8), (138, 70)], fill=C(180, 84, 62), width=2)
    # chimney
    d.rectangle([98, 18, 108, 44], fill=C(110, 100, 104))
    d.rectangle([96, 16, 110, 20], fill=C(90, 82, 86))
    # windows (warm light)
    for (x, y) in [(26, 80), (96, 80)]:
        d.rectangle([x, y, x + 18, y + 18], fill=C(90, 60, 40))
        d.rectangle([x + 2, y + 2, x + 16, y + 16], fill=C(255, 210, 120))
        d.line([x + 9, y + 2, x + 9, y + 16], fill=C(90, 60, 40))
        d.line([x + 2, y + 9, x + 16, y + 9], fill=C(90, 60, 40))
    # door
    d.rectangle([60, 128, 82, 178], fill=C(96, 60, 36))
    d.rectangle([62, 130, 80, 178], fill=C(124, 80, 48))
    d.point((77, 154), fill=C(240, 210, 120))
    d.rectangle([56, 174, 86, 178], fill=C(120, 120, 128))
    save(outline(img), "assets/sprites/objects/hub_house.png")


def doors():
    for name, inner, glow in [("door_locked", (40, 44, 56), None), ("door_unlocked", (60, 170, 120), (140, 250, 190))]:
        img, d = new(56, 84)
        d.rectangle([2, 14, 53, 83], fill=C(110, 114, 128))
        d.ellipse([2, 2, 53, 40], fill=C(110, 114, 128))
        for y in range(18, 84, 10):
            d.line([2, y, 8, y], fill=C(84, 88, 100))
            d.line([47, y, 53, y], fill=C(84, 88, 100))
        d.rectangle([9, 21, 46, 83], fill=C(*inner))
        d.ellipse([9, 9, 46, 40], fill=C(*inner))
        if glow:
            for r in range(3):
                d.ellipse([14 + r * 4, 16 + r * 4, 41 - r * 4, 44 - r * 2], outline=C(*glow))
            d.rectangle([13, 40, 42, 83], fill=C(70, 190, 140))
            for (x, y) in [(18, 50), (30, 62), (24, 74), (36, 46)]:
                d.point((x, y), fill=C(220, 255, 235))
        else:
            for x in range(12, 46, 6):
                d.line([x, 16, x, 83], fill=C(30, 32, 42))
            d.rectangle([24, 50, 31, 58], fill=C(200, 170, 80))  # padlock
            d.ellipse([25, 45, 30, 52], outline=C(200, 170, 80))
        d.ellipse([22, 2, 33, 10], fill=C(150, 154, 170))
        save(outline(img), "assets/sprites/objects/%s.png" % name)


def small_props():
    img, d = new(22, 6)
    d.rectangle([1, 2, 20, 4], fill=C(130, 86, 50))
    d.line([1, 2, 20, 2], fill=C(170, 120, 74))
    d.point((7, 1), fill=C(130, 86, 50))
    d.point((14, 5), fill=C(130, 86, 50))
    save(outline(img), "assets/sprites/objects/pickup_stick.png")
    img, d = new(14, 12)
    d.ellipse([1, 2, 12, 11], fill=C(130, 136, 150))
    d.ellipse([3, 3, 8, 7], fill=C(170, 176, 190))
    save(outline(img), "assets/sprites/objects/pickup_stone.png")
    img, d = new(24, 26)
    d.rectangle([2, 18, 21, 25], fill=C(90, 94, 108))
    d.line([2, 18, 21, 18], fill=C(130, 134, 150))
    d.ellipse([5, 7, 18, 20], fill=C(210, 70, 70))
    d.ellipse([7, 8, 13, 13], fill=C(250, 140, 140))
    save(outline(img), "assets/sprites/objects/reset_button.png")
    img, d = new(28, 28)
    d.ellipse([1, 1, 26, 26], fill=C(90, 100, 120))
    d.ellipse([5, 5, 22, 22], fill=C(40, 120, 140))
    d.line([13, 6, 13, 21], fill=C(220, 200, 120), width=2)
    d.line([6, 13, 21, 13], fill=C(220, 200, 120), width=2)
    d.ellipse([10, 10, 17, 17], fill=C(240, 220, 140))
    save(outline(img), "assets/sprites/objects/underwater_gate.png")


def dirt_block():
    # 4 variants of a 24x24 soft dirt block side by side (96x24)
    img = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rnd = random.Random(31)
    for v in range(4):
        ox = v * 24
        d.rectangle([ox, 0, ox + 23, 23], fill=C(112, 76, 50))
        d.rectangle([ox, 0, ox + 23, 1], fill=C(138, 98, 66))
        d.rectangle([ox, 22, ox + 23, 23], fill=C(84, 56, 36))
        d.line([ox, 0, ox, 23], fill=C(96, 64, 42))
        for _ in range(7):
            x, y = ox + rnd.randrange(2, 21), rnd.randrange(3, 21)
            d.rectangle([x, y, x + 1, y], fill=C(140, 102, 70))
            d.point((x + 1, y + 1), fill=C(78, 50, 32))
        if v == 1:
            d.ellipse([ox + 14, 12, ox + 19, 16], fill=C(140, 140, 150))   # pebble
        if v == 3:
            d.line([ox + 4, 6, ox + 9, 9], fill=C(200, 170, 140))         # root
            d.line([ox + 9, 9, ox + 12, 8], fill=C(200, 170, 140))
    save(img, "assets/sprites/objects/dirt_block.png")
    ts = Image.new("RGBA", (64, 64), C(52, 44, 60))
    ImageDraw.Draw(ts).rectangle([0, 0, 63, 13], fill=C(54, 120, 86))
    save(ts, "assets/sprites/tilesets/caves_tileset.png")


def mushroom_and_platform():
    # Bounce mushroom (28x20)
    img, d = new(28, 20)
    d.rectangle([11, 10, 16, 19], fill=C(230, 220, 196))
    d.line([11, 10, 11, 19], fill=C(200, 186, 160))
    d.ellipse([1, 1, 26, 15], fill=C(70, 190, 200))
    d.rectangle([1, 9, 26, 12], fill=C(70, 190, 200))
    d.ellipse([4, 2, 16, 8], fill=C(140, 236, 240))
    for (x, y) in [(7, 6), (15, 4), (21, 8), (11, 10)]:
        d.ellipse([x - 1, y - 1, x + 2, y + 1], fill=C(240, 255, 250))
    d.line([2, 12, 25, 12], fill=C(40, 130, 150))
    save(outline(img), "assets/sprites/objects/bounce_mushroom.png")
    # Moving platform plank tile (32x12)
    img, d = new(32, 12)
    d.rectangle([0, 0, 31, 11], fill=C(120, 84, 52))
    d.line([0, 0, 31, 0], fill=C(170, 124, 80))
    d.line([0, 11, 31, 11], fill=C(70, 48, 30))
    d.line([15, 1, 15, 10], fill=C(84, 58, 36))
    for x in (3, 28):
        d.point((x, 5), fill=C(200, 200, 210))
    save(img, "assets/sprites/objects/moving_platform.png")


# ------------------------------------------------------------------ creatures
def sheet(frames):
    w, h = frames[0].size
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.alpha_composite(f, (i * w, 0))
    return img


def beetle_frame(i, anim):
    # Thorn beetle (28x28): round shell, horn, little legs
    img, d = new(28, 28)
    bob = (i % 2) if anim == "run" else (1 if (anim == "idle" and i in (1, 2)) else 0)
    hurt = anim == "hurt" and i == 0
    shell, shell_dk, shell_hi = (C(250, 250, 250), C(220, 220, 220), C(255, 255, 255)) if hurt else (C(176, 52, 70), C(120, 30, 50), C(226, 100, 112))
    # legs
    for k, lx in enumerate((7, 13, 19)):
        step = (1 if (i + k) % 2 else -1) if anim == "run" else 0
        d.line([lx, 21 + bob, lx + step, 25], fill=C(40, 30, 36))
    # shell
    d.ellipse([4, 7 + bob, 24, 23 + bob], fill=shell)
    d.ellipse([7, 9 + bob, 21, 15 + bob], fill=shell_hi)
    d.line([14, 8 + bob, 14, 22 + bob], fill=shell_dk)
    for (x, y) in [(8, 14), (19, 13), (11, 19), (17, 19)]:
        d.point((x, y + bob), fill=shell_dk)
    # head + horn
    d.ellipse([19, 12 + bob, 26, 20 + bob], fill=C(60, 40, 52))
    d.polygon([(23, 13 + bob), (27, 8 + bob), (25, 14 + bob)], fill=C(230, 210, 170))
    d.point((23, 15 + bob), fill=C(255, 220, 90))
    return outline(img)


def bat_frame(i, anim):
    img, d = new(28, 20)
    hurt = anim == "hurt" and i == 0
    body = C(250, 250, 250) if hurt else C(120, 86, 170)
    wing = C(70, 52, 104)
    up = (i % 2 == 0) if anim == "fly" else True
    wy = 2 if up else 15
    d.polygon([(10, 9), (1, wy), (3, 10), (6, 12)], fill=wing)
    d.polygon([(18, 9), (27, wy), (25, 10), (22, 12)], fill=wing)
    d.ellipse([8, 5, 20, 16], fill=body)
    d.ellipse([10, 6, 15, 10], fill=C(160, 128, 210) if not hurt else body)
    d.polygon([(9, 6), (10, 2), (12, 6)], fill=body)
    d.polygon([(16, 6), (18, 2), (19, 6)], fill=body)
    d.point((12, 10), fill=C(255, 220, 90))
    d.point((16, 10), fill=C(255, 220, 90))
    d.point((14, 13), fill=C(250, 250, 250))
    return outline(img)


def dummy_frame(i, anim):
    img, d = new(28, 48)
    hurt = anim == "hurt" and i == 0
    d.rectangle([12, 28, 15, 46], fill=C(110, 74, 46))
    d.rectangle([6, 44, 21, 47], fill=C(90, 60, 40))
    body = C(250, 250, 250) if hurt else C(206, 170, 110)
    tilt = (i - 1) if anim == "hurt" else 0
    d.rectangle([6 + tilt, 9, 21 + tilt, 31], fill=body)
    for y in (14, 20, 26):
        d.line([6 + tilt, y, 21 + tilt, y], fill=C(170, 136, 84))
    d.ellipse([9 + tilt, 13, 18 + tilt, 22], outline=C(200, 60, 60))
    d.ellipse([12 + tilt, 16, 15 + tilt, 19], fill=C(200, 60, 60))
    d.ellipse([9 + tilt, 1, 18 + tilt, 10], fill=body)
    return outline(img)


def npc_frame(i, kind):
    img, d = new(24, 32)
    bob = 1 if i == 2 else 0
    if kind == "villager":
        tunic, tunic_dk, hair = C(70, 150, 90), C(46, 110, 64), C(110, 70, 40)
    else:
        tunic, tunic_dk, hair = C(120, 80, 160), C(86, 56, 120), C(220, 220, 230)
    d.rectangle([8, 27, 10, 31], fill=C(60, 46, 40))
    d.rectangle([13, 27, 15, 31], fill=C(60, 46, 40))
    d.rectangle([6, 15 + bob, 17, 28], fill=tunic)
    d.line([6, 22, 17, 22], fill=tunic_dk)
    d.rectangle([7, 5 + bob, 16, 15 + bob], fill=C(244, 200, 160))
    d.rectangle([7, 4 + bob, 16, 7 + bob], fill=hair)
    d.point((10, 10 + bob), fill=OUT)
    d.point((14, 10 + bob), fill=OUT)
    if kind == "upgrade_keeper":
        d.polygon([(5, 5 + bob), (12, -1 + bob if bob else 0), (19, 5 + bob)], fill=C(86, 56, 120))  # wizard hat
        d.rectangle([9, 13 + bob, 15, 19 + bob], fill=hair)  # beard
        d.point((12, 1), fill=C(250, 220, 90))
    return outline(img)


def frog_frame(i, anim):
    # Hopping frog (24x20)
    img, d = new(24, 20)
    hurt = anim == "hurt" and i == 0
    body, dk, belly = (C(250, 250, 250), C(220, 220, 220), C(255, 255, 255)) if hurt else (C(80, 170, 80), C(46, 116, 52), C(200, 230, 150))
    if anim == "jump":
        # stretched, legs trailing
        d.ellipse([7, 4, 21, 14], fill=body)
        d.ellipse([10, 9, 19, 14], fill=belly)
        d.line([8, 12, 2, 18], fill=dk, width=2)
        d.line([11, 13, 6, 19], fill=dk, width=2)
        d.line([19, 12, 22, 16], fill=dk, width=2)
        eye_y = 4
    else:
        squat = 1 if (anim == "idle" and i == 1) else 0
        d.ellipse([4, 9 + squat, 14, 19], fill=dk)          # back leg
        d.ellipse([5, 7 + squat, 20, 18], fill=body)
        d.ellipse([9, 12 + squat, 19, 18], fill=belly)
        d.line([17, 17, 21, 19], fill=dk, width=2)          # front leg
        eye_y = 5 + squat
    for ex in (13, 18):
        d.ellipse([ex - 2, eye_y - 2, ex + 2, eye_y + 2], fill=body)
        d.point((ex + 1, eye_y), fill=OUT)
    d.line([17, eye_y + 6, 21, eye_y + 6], fill=C(120, 40, 40))
    return outline(img)


def yeti_frame(i, anim):
    # Yeti boss (52x60), faces right
    img, d = new(52, 60)
    fur, fur_dk, fur_hi, face, horn = C(226, 234, 246), C(170, 186, 210), C(250, 252, 255), C(120, 150, 200), C(200, 190, 170)
    bob = 0
    arm = 0       # 0 down, 1 raised, 2 thrown forward
    lean = 0
    legs = 0
    squat = 0
    if anim == "idle":
        bob = 1 if i % 2 else 0
    elif anim == "run":
        legs = [-3, 0, 3, 0][i % 4]
        bob = 1 if i % 2 else 0
        lean = 3
    elif anim == "windup":
        squat = 2
        arm = 1
        lean = -2
    elif anim == "throw":
        arm = 1 if i == 0 else 2
        lean = 0 if i == 0 else 3
    elif anim == "jump":
        arm = 1
        legs = 2
    elif anim == "stunned":
        lean = -1
        bob = 2
    oy = bob + squat
    # legs
    d.rectangle([14 - legs, 44, 22 - legs, 59], fill=fur_dk)
    d.rectangle([28 + legs, 44, 36 + legs, 59], fill=fur)
    d.rectangle([12 - legs, 56, 23 - legs, 59], fill=face)
    d.rectangle([27 + legs, 56, 38 + legs, 59], fill=face)
    # back arm
    if arm == 1:
        d.line([14 + lean, 22 + oy, 6 + lean, 6 + oy], fill=fur_dk, width=7)
    else:
        d.line([14 + lean, 22 + oy, 8 + lean, 40 + oy], fill=fur_dk, width=7)
    # body (shaggy)
    d.ellipse([8 + lean, 14 + oy, 44 + lean, 50 + oy], fill=fur)
    for k in range(5):
        x = 12 + lean + k * 7
        d.polygon([(x, 46 + oy), (x + 3, 52 + oy), (x + 6, 46 + oy)], fill=fur)
    d.ellipse([12 + lean, 16 + oy, 30 + lean, 28 + oy], fill=fur_hi)
    # head
    hx, hy = 26 + lean, 2 + oy
    d.ellipse([hx, hy, hx + 22, hy + 20], fill=fur)
    d.polygon([(hx + 2, hy + 4), (hx - 2, hy - 2), (hx + 6, hy + 2)], fill=horn)      # horn
    d.ellipse([hx + 8, hy + 6, hx + 22, hy + 18], fill=face)                            # face
    eye = OUT if anim != "stunned" else C(255, 230, 90)
    d.rectangle([hx + 12, hy + 9, hx + 13, hy + 10], fill=eye)
    d.rectangle([hx + 17, hy + 9, hx + 18, hy + 10], fill=eye)
    if anim in ("windup", "run", "throw", "jump"):
        d.rectangle([hx + 13, hy + 14, hx + 20, hy + 16], fill=OUT)                      # roar
        d.point((hx + 14, hy + 14), fill=C(255, 255, 255))
        d.point((hx + 19, hy + 14), fill=C(255, 255, 255))
    else:
        d.line([hx + 14, hy + 15, hx + 19, hy + 15], fill=OUT)
    if anim == "stunned":
        for k in range(3):
            ang = (i * 0.9 + k * 2.1)
            sx, sy = int(hx + 11 + math.cos(ang) * 12), int(hy - 2 + math.sin(ang) * 4)
            d.point((sx, sy), fill=C(255, 230, 90))
            d.point((sx + 1, sy), fill=C(255, 230, 90))
    # front arm
    if arm == 1:
        d.line([34 + lean, 22 + oy, 40 + lean, 4 + oy], fill=fur, width=8)
        d.ellipse([36 + lean, 0 + oy, 46 + lean, 8 + oy], fill=fur_hi)
    elif arm == 2:
        d.line([34 + lean, 24 + oy, 50, 22 + oy], fill=fur, width=8)
    else:
        d.line([34 + lean, 24 + oy, 40 + lean, 42 + oy], fill=fur, width=8)
        d.ellipse([36 + lean, 38 + oy, 45 + lean, 46 + oy], fill=fur_hi)
    return outline(img)


def snowball():
    img, d = new(14, 14)
    d.ellipse([1, 1, 12, 12], fill=C(230, 240, 255))
    d.ellipse([3, 3, 8, 7], fill=C(255, 255, 255))
    d.point((9, 9), fill=C(180, 200, 230))
    d.point((5, 10), fill=C(180, 200, 230))
    save(outline(img), "assets/sprites/enemies/yeti/snowball.png")


def creatures():
    for anim, nf in [("idle", 4), ("run", 4), ("hurt", 3)]:
        save(sheet([beetle_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/patrol_enemy/%s.png" % anim)
    for anim, nf in [("fly", 4), ("hurt", 3)]:
        save(sheet([bat_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/bat/%s.png" % anim)
    for anim, nf in [("idle", 4), ("hurt", 3)]:
        save(sheet([dummy_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/dummy_target/%s.png" % anim)
    for anim, nf in [("idle", 2), ("jump", 2), ("hurt", 3)]:
        save(sheet([frog_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/frog/%s.png" % anim)
    for anim, nf in [("idle", 2), ("run", 4), ("windup", 2), ("throw", 2), ("jump", 2), ("stunned", 4)]:
        save(sheet([yeti_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/yeti/%s.png" % anim)
    snowball()
    for kind in ("villager", "upgrade_keeper"):
        save(sheet([npc_frame(i, kind) for i in range(4)]), "assets/sprites/npcs/%s/idle.png" % kind)


if __name__ == "__main__":
    breakable_wall(); climbable_wall(); gate_door(); cuttables(); water()
    collectible(); checkpoint(); goal_flag(); heavy_box(); hint_sign(); hub_board(); hub_house(); doors(); small_props()
    mushroom_and_platform()
    dirt_block()
    creatures()
    print("objects v2 ->", ROOT)
