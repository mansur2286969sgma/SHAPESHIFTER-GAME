"""Backgrounds + terrain for Level 5 "Sky Ruins" (same flat night style as the other levels)."""
from PIL import Image, ImageDraw
import os, random, math
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
BG = os.path.join(ROOT, "assets", "backgrounds", "sky"); os.makedirs(BG, exist_ok=True)
random.seed(7)

# layer1: sky gradient, stars, aurora, moon
W, H = 480, 270
im = Image.new("RGBA", (W, H)); px = im.load()
top, bot = (22, 16, 44), (74, 58, 112)
for y in range(H):
    t = y / (H - 1)
    c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
    for x in range(W): px[x, y] = c + (255,)
for band, (col, amp, yb) in enumerate([((90, 220, 190), 10, 70), ((160, 120, 230), 8, 96)]):
    for x in range(W):
        yc = yb + amp * math.sin(x / 37.0 + band * 2) + 4 * math.sin(x / 11.0)
        for dy in range(-6, 7):
            y = int(yc + dy)
            if 0 <= y < H:
                a = (1 - abs(dy) / 7) * 0.22
                r, g, b, _ = px[x, y]
                px[x, y] = (int(r + (col[0] - r) * a), int(g + (col[1] - g) * a), int(b + (col[2] - b) * a), 255)
for _ in range(140):
    x, y = random.randrange(W), random.randrange(int(H * 0.75))
    v = random.choice([150, 190, 230, 255]); px[x, y] = (v, v, min(255, v + 20), 255)
d = ImageDraw.Draw(im)
d.ellipse((380, 22, 404, 46), fill=(240, 232, 210, 255))
moon = Image.new("L", (W, H), 0); md = ImageDraw.Draw(moon)
md.ellipse((380, 22, 404, 46), fill=255); md.ellipse((386, 20, 410, 44), fill=0)
sky = Image.new("RGBA", (W, H)); spx = sky.load()
for y in range(H):
    t = y / (H - 1)
    c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
    for x in range(370, 420): spx[x, y] = c + (255,)
cut = Image.new("L", (W, H), 0); ImageDraw.Draw(cut).ellipse((386, 20, 410, 44), fill=255)
cut2 = Image.new("L", (W, H), 0); ImageDraw.Draw(cut2).ellipse((380, 22, 404, 46), fill=255)
from PIL import ImageChops
im.paste(sky, (0, 0), ImageChops.multiply(cut, cut2))  # crescent cut-out uses the real sky colour
im.save(os.path.join(BG, "layer1.png"))

# layer2: distant floating islands with ruined pillars (transparent above, solid cloud sea at bottom)
W2, H2 = 320, 240
im = Image.new("RGBA", (W2, H2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
FAR = (40, 32, 70, 255); FAR_L = (50, 42, 84, 255)
for cx, cy, w in [(50, 140, 40), (170, 120, 54), (275, 150, 34)]:
    d.rectangle((cx - w // 2, cy, cx + w // 2, cy + 8), fill=FAR_L)
    d.polygon([(cx - w // 2, cy + 8), (cx + w // 2, cy + 8), (cx + 4, cy + 26), (cx - 3, cy + 22)], fill=FAR)
    for k in range(-w // 2 + 6, w // 2 - 4, 10):
        h = random.choice([8, 12, 18, 6])
        d.rectangle((cx + k, cy - h, cx + k + 4, cy), fill=FAR_L)
        d.rectangle((cx + k - 1, cy - h - 2, cx + k + 5, cy - h), fill=FAR_L)
d.rectangle((0, 196, W2, H2), fill=(58, 50, 92, 255))
for x in range(0, W2, 20):
    d.ellipse((x - 6, 186, x + 26, 206), fill=(58, 50, 92, 255))
im.save(os.path.join(BG, "layer2.png"))

# layer3: nearer clouds
im = Image.new("RGBA", (W2, H2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
CL = (96, 86, 140, 255); CL_L = (128, 118, 170, 255)
d.rectangle((0, 196, W2, H2), fill=CL)
for x in range(-10, W2 + 10, 26):
    r = random.choice([14, 18, 22])
    d.ellipse((x - r, 196 - r, x + r, 196 + r), fill=CL)
    d.ellipse((x - r + 4, 196 - r, x + r - 8, 196 - r + 6), fill=CL_L)
im.save(os.path.join(BG, "layer3.png"))

# terrain tile 32x32: pale stone bricks with a mossy top
T = Image.new("RGBA", (32, 32)); p = T.load()
ST, ST_D, ST_L, MO, MO_L = (120, 112, 150, 255), (86, 78, 116, 255), (150, 142, 180, 255), (88, 160, 110, 255), (130, 200, 140, 255)
for y in range(32):
    for x in range(32):
        p[x, y] = ST
        row = y // 8
        off = 8 if row % 2 else 0
        if y % 8 == 7 or (x + off) % 16 == 15: p[x, y] = ST_D
        elif y % 8 == 0: p[x, y] = ST_L
for x in range(32):
    p[x, 0] = MO_L; p[x, 1] = MO; p[x, 2] = MO
    if x % 5 in (0, 2): p[x, 3] = MO
    if x % 7 == 3: p[x, 4] = MO
T.save(os.path.join(ROOT, "assets", "sprites", "objects", "terrain_sky.png"))
print("sky ruins art written")
