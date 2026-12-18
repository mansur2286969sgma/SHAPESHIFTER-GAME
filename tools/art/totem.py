"""Form totem for the village (loadout spot). 24x44 px, 4-frame glow loop."""
from PIL import Image
import os
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "objects", "form_totem.png")
W, H, N = 24, 44, 4
OUTL = (26, 18, 22, 255); WOOD = (122, 78, 48, 255); WOOD_D = (86, 52, 34, 255); WOOD_L = (160, 108, 66, 255)
STONE = (92, 98, 112, 255); STONE_L = (128, 136, 150, 255)
FACES = [((214, 140, 60), 7), ((120, 84, 60), 19), ((90, 150, 220), 31)]  # fox / bear / bird bands (y top)
img = Image.new("RGBA", (W * N, H), (0, 0, 0, 0))
for f in range(N):
    px = img.load(); ox = f * W
    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H: px[ox + x, y] = c
    # stone base
    for y in range(38, 44):
        for x in range(3, 21):
            put(x, y, STONE_L if y == 38 else STONE)
    for x in range(3, 21): put(x, 43, OUTL)
    # pole
    for y in range(4, 38):
        for x in range(7, 17):
            c = WOOD_L if x == 8 else (WOOD_D if x >= 15 else WOOD)
            put(x, y, c)
        put(6, y, OUTL); put(17, y, OUTL)
    # face bands
    glow = [0.55, 0.8, 1.0, 0.8][f]
    for col, top in FACES:
        for x in range(6, 18):
            put(x, top - 1, OUTL)
        for y in range(top, top + 10):
            for x in range(7, 17):
                if y in (top, top + 9): put(x, y, WOOD_D)
        # eyes (glow)
        ec = tuple(int(min(255, c * glow + 255 * (1 - glow) * 0.25)) for c in col) + (255,)
        for ex in (9, 14):
            put(ex, top + 3, ec); put(ex, top + 4, ec)
        # mouth
        for x in range(10, 14): put(x, top + 6, OUTL)
    # wings on top band
    for i, x in enumerate(range(1, 6)):
        put(x, 32 + i // 2, WOOD_D); put(W - 1 - x, 32 + i // 2, WOOD_D)
    # cap
    for x in range(5, 19): put(x, 3, OUTL)
    for x in range(8, 16): put(x, 1, OUTL); put(x, 2, (240, 210, 110, 255))
    # sparkle on top
    sx = [11, 12, 12, 11][f]
    put(sx, 0, (255, 240, 170, 255))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.save(OUT)
print("wrote", OUT)
