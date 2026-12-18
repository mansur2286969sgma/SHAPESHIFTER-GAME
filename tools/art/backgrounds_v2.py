#!/usr/bin/env python3
"""
Parallax backgrounds + terrain tiles v2 for Shapeshifter.

Two styles:
  clean  - same moody palette as the original, but with more depth (fog bands, moon, highlights)
  bright - colorful and cheerful daytime look

Each level gets 3 layers (320x240, tiled horizontally by SpriteLoader):
  layer1 = sky (static), layer2 = far silhouettes, layer3 = mid scenery
Usage:  python backgrounds_v2.py [clean|bright] [out_root]
"""
import math
import os
import random
import sys
from PIL import Image, ImageDraw

W, H = 320, 240
SKY_W, SKY_H = 480, 270  # sky layer is static and fills the whole 480x270 viewport


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def gradient(top, bottom, stops=None):
    img = Image.new("RGBA", (SKY_W, SKY_H))
    d = ImageDraw.Draw(img)
    # Banded gradient (pixel-art friendly: 15px bands instead of a smooth ramp)
    band = 15
    for y in range(0, SKY_H, band):
        t = y / (SKY_H - band)
        c = lerp(top, bottom, t)
        d.rectangle([0, y, SKY_W - 1, y + band - 1], fill=c + (255,))
    return img


def cloud(d, x, y, s, col, shade):
    for dx, dy, r in [(0, 0, 1.0), (-1.1, 0.35, 0.75), (1.1, 0.3, 0.8), (0.5, -0.45, 0.7), (-0.5, -0.3, 0.65)]:
        rr = int(r * s)
        cx, cy = int(x + dx * s), int(y + dy * s)
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)
    d.rectangle([int(x - 1.8 * s), int(y + 0.35 * s), int(x + 1.8 * s), int(y + 0.75 * s)], fill=shade)


def ridge(seed, base, amp, step, jag=0.5):
    """Polyline across the width that wraps seamlessly (first == last)."""
    rnd = random.Random(seed)
    pts = []
    n = W // step
    vals = [rnd.uniform(-1, 1) for _ in range(n)]
    for i in range(n + 1):
        v = vals[i % n]
        x = i * step
        y = base + v * amp
        pts.append((x, y))
        if jag and i < n:
            pts.append((x + step / 2, base + (vals[i] + vals[(i + 1) % n]) / 2 * amp - amp * jag * rnd.random()))
    return pts


def poly_fill(d, pts, col, bottom=H):
    d.polygon([(0, bottom)] + pts + [(W, bottom)], fill=col)


def pine(d, x, base, h, col, trunk=None):
    w = h * 0.45
    for k in range(3):
        top = base - h + k * h * 0.28
        bw = w * (0.55 + k * 0.25)
        d.polygon([(x, top), (x - bw / 2, top + h * 0.42), (x + bw / 2, top + h * 0.42)], fill=col)
    if trunk:
        d.rectangle([x - 1, base - h * 0.12, x + 1, base], fill=trunk)


def round_tree(d, x, base, h, col, hi, trunk):
    d.rectangle([x - 2, base - h * 0.45, x + 2, base], fill=trunk)
    r = h * 0.32
    d.ellipse([x - r, base - h, x + r, base - h + 2 * r], fill=col)
    d.ellipse([x - r * 0.6, base - h + r * 0.15, x + r * 0.1, base - h + r * 0.9], fill=hi)


def tile_wrap(img, fn):
    """Draw fn(d, offset) at 0 and at +/-W so shapes crossing the edge wrap."""
    d = ImageDraw.Draw(img)
    for off in (-W, 0, W):
        fn(d, off)


# ---------------------------------------------------------------- FOREST
def forest(style):
    if style == "bright":
        sky = gradient((110, 190, 255), (215, 242, 255))
        d = ImageDraw.Draw(sky)
        d.ellipse([380, 26, 410, 56], fill=(255, 240, 150, 255))
        d.ellipse([385, 31, 405, 51], fill=(255, 250, 200, 255))
        for (x, y, s) in [(40, 40, 9), (120, 70, 7), (210, 30, 8), (300, 60, 6), (450, 80, 7)]:
            cloud(d, x, y, s, (255, 255, 255, 255), (225, 238, 252, 255))
        far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def far_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(3, 150, 14, 40, 0.2)], (128, 196, 150, 255))
            for i in range(10):
                pine(d, o + 16 + i * 32, 160, 34 + (i * 7) % 14, (98, 170, 120, 255))
        tile_wrap(far, far_fn)
        mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def mid_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(7, 190, 8, 32, 0.0)], (74, 160, 84, 255))
            for i, x in enumerate([20, 70, 130, 175, 230, 285]):
                if i % 2:
                    round_tree(d, o + x, 194, 52, (60, 150, 70, 255), (110, 195, 100, 255), (110, 70, 40, 255))
                else:
                    pine(d, o + x, 194, 58, (45, 128, 64, 255), (90, 55, 30, 255))
            for x in [45, 155, 260]:
                d.ellipse([o + x - 7, 186, o + x + 7, 196], fill=(240, 120, 150, 255))  # flower bushes
        tile_wrap(mid, mid_fn)
    else:
        sky = gradient((12, 22, 26), (34, 58, 52))
        d = ImageDraw.Draw(sky)
        d.ellipse([376, 22, 398, 44], fill=(222, 232, 205, 255))
        d.ellipse([382, 20, 402, 40], fill=(26, 44, 44, 255))  # crescent
        rnd = random.Random(5)
        for _ in range(26):
            d.point((rnd.randrange(SKY_W), rnd.randrange(110)), fill=(170, 200, 185, 255))
        far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def far_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(3, 150, 14, 40, 0.2)], (26, 46, 40, 255))
            for i in range(10):
                pine(d, o + 16 + i * 32, 158, 36 + (i * 7) % 14, (30, 54, 46, 255))
        tile_wrap(far, far_fn)
        mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def mid_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(7, 190, 8, 32, 0.0)], (24, 44, 34, 255))
            for i, x in enumerate([20, 70, 130, 175, 230, 285]):
                pine(d, o + x, 194, 54 + (i * 9) % 16, (30, 60, 42, 255), (40, 30, 24, 255))
                d.line([o + x, 194 - 50, o + x + 4, 194 - 36], fill=(60, 100, 72, 255))  # rim light
        tile_wrap(mid, mid_fn)
    return sky, far, mid


# ---------------------------------------------------------------- COAST
def coast(style):
    if style == "bright":
        sky = gradient((90, 175, 245), (205, 236, 255))
        d = ImageDraw.Draw(sky)
        d.ellipse([60, 24, 88, 52], fill=(255, 238, 140, 255))
        for (x, y, s) in [(150, 40, 8), (270, 60, 9), (20, 80, 6), (420, 36, 7)]:
            cloud(d, x, y, s, (255, 255, 255, 255), (220, 236, 250, 255))
        d.rectangle([0, 190, SKY_W, SKY_H], fill=(40, 150, 210, 255))
        for y in (198, 214, 236):
            for x in range(0, SKY_W, 24):
                d.line([x + (y % 12), y, x + 8 + (y % 12), y], fill=(150, 220, 250, 255))
        # little sailboat
        d.polygon([(380, 186), (392, 186), (389, 190), (383, 190)], fill=(200, 90, 60, 255))
        d.polygon([(386, 170), (386, 185), (394, 185)], fill=(255, 255, 255, 255))
        far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def far_fn(d, o):
            for cx, top, wdt in [(50, 120, 70), (230, 110, 90)]:
                d.polygon([(o + cx - wdt, 172), (o + cx - wdt * 0.6, top), (o + cx + wdt * 0.5, top + 6), (o + cx + wdt, 172)], fill=(214, 186, 130, 255))
                d.polygon([(o + cx - wdt * 0.6, top), (o + cx + wdt * 0.5, top + 6), (o + cx + wdt * 0.45, top + 12), (o + cx - wdt * 0.55, top + 8)], fill=(110, 185, 95, 255))
        tile_wrap(far, far_fn)
        mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def mid_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(11, 196, 6, 40, 0.0)], (238, 210, 150, 255))
            for x in [40, 150, 250]:
                d.ellipse([o + x - 14, 184, o + x + 14, 204], fill=(150, 140, 130, 255))
                d.ellipse([o + x - 10, 186, o + x + 2, 194], fill=(185, 175, 165, 255))
            for x in [95, 205]:  # palm trees
                d.line([o + x, 196, o + x + 6, 160], fill=(130, 85, 50, 255), width=3)
                for ang in (-150, -110, -60, -20):
                    a = math.radians(ang)
                    d.line([o + x + 6, 160, o + x + 6 + math.cos(a) * 18, 160 + math.sin(a) * 10 + 8], fill=(60, 160, 70, 255), width=3)
        tile_wrap(mid, mid_fn)
    else:
        sky = gradient((22, 36, 54), (52, 78, 100))
        d = ImageDraw.Draw(sky)
        d.ellipse([60, 30, 78, 48], fill=(220, 226, 230, 255))
        d.rectangle([0, 190, SKY_W, SKY_H], fill=(20, 40, 60, 255))
        for y in (198, 216, 238):
            for x in range(0, SKY_W, 28):
                d.line([x + (y % 14), y, x + 7 + (y % 14), y], fill=(60, 90, 116, 255))
        d.line([62, 194, 76, 194], fill=(120, 140, 160, 255))  # moon reflection
        d.line([64, 202, 74, 202], fill=(100, 120, 140, 255))
        far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def far_fn(d, o):
            for cx, top, wdt in [(50, 120, 70), (230, 110, 90)]:
                d.polygon([(o + cx - wdt, 172), (o + cx - wdt * 0.6, top), (o + cx + wdt * 0.5, top + 6), (o + cx + wdt, 172)], fill=(34, 52, 70, 255))
                d.line([(o + cx - wdt * 0.6, top), (o + cx + wdt * 0.5, top + 6)], fill=(70, 96, 118, 255))
        tile_wrap(far, far_fn)
        mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        def mid_fn(d, o):
            poly_fill(d, [(x + o, y) for x, y in ridge(11, 196, 6, 40, 0.0)], (30, 46, 60, 255))
            for x in [40, 150, 250]:
                d.ellipse([o + x - 14, 184, o + x + 14, 204], fill=(40, 56, 70, 255))
                d.line([o + x - 8, 186, o + x + 2, 185], fill=(80, 104, 122, 255))
        tile_wrap(mid, mid_fn)
    return sky, far, mid


# ---------------------------------------------------------------- PEAK
def peak(style):
    if style == "bright":
        sky = gradient((80, 150, 240), (200, 228, 255))
        d = ImageDraw.Draw(sky)
        d.ellipse([390, 20, 416, 46], fill=(255, 245, 190, 255))
        for (x, y, s) in [(60, 50, 8), (170, 35, 7), (300, 80, 6), (450, 60, 7)]:
            cloud(d, x, y, s, (255, 255, 255, 255), (220, 232, 250, 255))
        far_col, snow, mid_col, mid_hi = (120, 140, 200, 255), (250, 252, 255, 255), (150, 165, 215, 255), (235, 242, 255, 255)
    else:
        sky = gradient((24, 26, 52), (66, 76, 112))
        d = ImageDraw.Draw(sky)
        rnd = random.Random(9)
        for _ in range(34):
            d.point((rnd.randrange(SKY_W), rnd.randrange(130)), fill=(200, 210, 240, 255))
        d.ellipse([390, 22, 410, 42], fill=(230, 232, 245, 255))
        far_col, snow, mid_col, mid_hi = (46, 52, 86, 255), (170, 182, 214, 255), (56, 62, 96, 255), (120, 132, 170, 255)
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    def far_fn(d, o):
        for cx, top, wdt in [(40, 92, 60), (140, 76, 70), (250, 88, 64)]:
            d.polygon([(o + cx - wdt, 170), (o + cx, top), (o + cx + wdt, 170)], fill=far_col)
            d.polygon([(o + cx - 14, top + 20), (o + cx, top), (o + cx + 14, top + 20), (o + cx + 5, top + 15), (o + cx - 3, top + 18)], fill=snow)
        d.rectangle([o, 166, o + W, H], fill=far_col)
    tile_wrap(far, far_fn)
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    def mid_fn(d, o):
        poly_fill(d, [(x + o, y) for x, y in ridge(13, 182, 12, 40, 0.6)], mid_col)
        for x, y in ridge(13, 182, 12, 40, 0.6)[::2]:
            d.line([o + x - 6, y + 3, o + x + 6, y + 3], fill=mid_hi)
        for i, x in enumerate([30, 110, 200, 270]):
            pine(d, o + x, 196, 30 + (i * 5) % 10, (60, 110, 90, 255) if style == "bright" else (36, 50, 64, 255), None)
            d.polygon([(o + x - 5, 196 - 30 * 0.72), (o + x, 196 - 30), (o + x + 5, 196 - 30 * 0.72)], fill=mid_hi)
    tile_wrap(mid, mid_fn)
    return sky, far, mid


# ---------------------------------------------------------------- CAVES
def caves(style):
    sky = gradient((14, 10, 20), (30, 22, 40))
    d = ImageDraw.Draw(sky)
    rnd = random.Random(17)
    for _ in range(30):  # glowing specks in the dark
        x, y = rnd.randrange(SKY_W), rnd.randrange(SKY_H)
        d.point((x, y), fill=(90, 200, 220, 255) if rnd.random() < 0.5 else (170, 120, 220, 255))
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    def far_fn(d, o):
        # stalactites from the top + rock columns
        for i in range(8):
            x = o + 10 + i * 40
            h = 30 + (i * 17) % 40
            d.polygon([(x - 10, 0), (x + 10, 0), (x, h)], fill=(36, 28, 46, 255))
        for cx in (60, 200):
            d.rectangle([o + cx - 14, 0, o + cx + 14, H], fill=(32, 26, 42, 255))
        d.rectangle([o, 190, o + W, H], fill=(30, 24, 40, 255))
    tile_wrap(far, far_fn)
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    def mid_fn(d, o):
        poly_fill(d, [(x + o, y) for x, y in ridge(19, 200, 10, 40, 0.5)], (44, 36, 56, 255))
        for i, x in enumerate([30, 120, 210, 280]):
            # glowing crystal clusters
            col = (80, 210, 230, 255) if i % 2 == 0 else (180, 120, 240, 255)
            base = 202
            for k, (dx, h) in enumerate([(-5, 14), (0, 22), (6, 12)]):
                d.polygon([(o + x + dx - 3, base), (o + x + dx, base - h), (o + x + dx + 3, base)], fill=col)
                d.line([o + x + dx, base - h + 2, o + x + dx, base - 2], fill=(240, 255, 255, 255))
        for i in range(6):
            x = o + 25 + i * 55
            d.polygon([(x - 7, 0), (x + 7, 0), (x, 22 + (i * 11) % 18)], fill=(48, 40, 62, 255))
    tile_wrap(mid, mid_fn)
    return sky, far, mid


# ---------------------------------------------------------------- TERRAIN (32x32, top 7 rows = cap)
def terrain(style):
    rnd = random.Random(21)
    out = {}
    if style == "bright":
        specs = {
            "terrain_forest": ((96, 200, 80), (150, 230, 110), (150, 96, 58), (120, 74, 44), (176, 120, 78)),
            "terrain_coast": ((246, 214, 140), (255, 236, 180), (226, 186, 120), (200, 160, 100), (240, 206, 150)),
            "terrain_peak": ((244, 248, 255), (255, 255, 255), (120, 128, 150), (96, 102, 124), (150, 158, 180)),
            "terrain_caves": ((90, 170, 120), (130, 210, 150), (80, 70, 92), (60, 52, 70), (104, 94, 118)),
        }
    else:
        specs = {
            "terrain_forest": ((40, 150, 80), (70, 190, 100), (78, 46, 30), (58, 34, 22), (100, 62, 40)),
            "terrain_coast": ((214, 170, 60), (240, 200, 90), (58, 64, 78), (44, 48, 60), (80, 88, 104)),
            "terrain_peak": ((214, 222, 240), (245, 248, 255), (62, 66, 84), (48, 52, 68), (86, 92, 112)),
            "terrain_caves": ((54, 120, 86), (84, 170, 116), (52, 44, 60), (38, 32, 46), (72, 62, 84)),
        }
    for name, (top, top_hi, body, body_dk, body_hi) in specs.items():
        img = Image.new("RGBA", (32, 32), body + (255,))
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, 31, 6], fill=top + (255,))
        d.line([0, 0, 31, 0], fill=(20, 16, 19, 255))
        d.line([0, 1, 31, 1], fill=top_hi + (255,))
        # Row 6: shadow line under the cap, with little grass blades / snow drips hanging into it
        d.line([0, 6, 31, 6], fill=body_dk + (255,))
        for x in range(0, 32, 4):
            d.point((x + 1, 6), fill=top + (255,))
        for _ in range(9):
            x, y = rnd.randrange(1, 30), rnd.randrange(10, 30)
            d.rectangle([x, y, x + 1, y], fill=body_hi + (255,))
            d.point((x, y + 1), fill=body_dk + (255,))
        out[name] = img
    return out


def main():
    style = sys.argv[1] if len(sys.argv) > 1 else "clean"
    root = sys.argv[2] if len(sys.argv) > 2 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    for name, fn in [("forest", forest), ("coast", coast), ("peak", peak), ("caves", caves)]:
        layers = fn(style)
        out = os.path.join(root, "assets", "backgrounds", name)
        os.makedirs(out, exist_ok=True)
        for i, img in enumerate(layers):
            img.save(os.path.join(out, "layer%d.png" % (i + 1)))
    obj = os.path.join(root, "assets", "sprites", "objects")
    os.makedirs(obj, exist_ok=True)
    for name, img in terrain(style).items():
        img.save(os.path.join(obj, name + ".png"))
    print("backgrounds (%s) -> %s" % (style, root))


if __name__ == "__main__":
    main()
