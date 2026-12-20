"""Thorn spitter plant (enemy): 22x24, frames: idle0, idle1, charge, spit, hurt + seed 6x6."""
from PIL import Image
import os
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "enemies", "spitter")
os.makedirs(OUT, exist_ok=True)
W, H = 22, 24
OUTL = (22, 20, 30, 255); ST = (52, 120, 70, 255); ST_D = (34, 86, 52, 255)
HEAD = (150, 60, 120, 255); HEAD_L = (200, 96, 160, 255); HEAD_D = (104, 36, 84, 255)
MOUTH = (40, 10, 30, 255); THORN = (230, 220, 180, 255); LEAF = (70, 150, 84, 255)

def frame(open_amt=0, squash=0, flash=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); p = im.load()
    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H: p[x, y] = c
    # leaves at the base
    for x in range(3, 9): put(x, 22 - (x - 3) // 2, LEAF)
    for x in range(13, 19): put(x, 20 + (x - 13) // 2, LEAF)
    for x in range(2, 20): put(x, 23, OUTL)
    # stem
    for y in range(12 + squash, 23):
        put(10, y, ST); put(11, y, ST_D); put(9, y, OUTL); put(12, y, OUTL)
    # head (pod) facing right
    top = 2 + squash
    for y in range(top, top + 11):
        for x in range(4, 18):
            dx, dy = (x - 10.5) / 7.0, (y - (top + 5)) / 5.5
            if dx * dx + dy * dy <= 1.0:
                c = HEAD_L if dy < -0.4 else (HEAD_D if dy > 0.5 else HEAD)
                put(x, y, c)
    # outline of head
    for y in range(top - 1, top + 12):
        for x in range(3, 19):
            if p[x, y][3] == 0:
                for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + ddx < W and 0 <= y + ddy < H and p[x + ddx, y + ddy] in (HEAD, HEAD_L, HEAD_D):
                        put(x, y, OUTL); break
    # mouth on the right
    for k in range(open_amt + 1):
        for x in range(13, 19):
            put(x, top + 5 - k // 2 + (k % 2) * k, MOUTH)
    # thorns
    for (x, y) in [(6, top), (10, top - 1), (14, top), (4, top + 3)]:
        put(x, y - 1, THORN)
    # eye
    put(12, top + 3, (255, 240, 120, 255))
    if flash:
        for y in range(H):
            for x in range(W):
                if p[x, y][3] > 0: p[x, y] = (255, 255, 255, 255)
    return im

frames = [frame(0), frame(0, 1), frame(1, 1), frame(3, 0), frame(0, 0, True)]
sheet = Image.new("RGBA", (W * len(frames), H))
for i, f in enumerate(frames): sheet.paste(f, (i * W, 0))
sheet.save(os.path.join(OUT, "spitter.png"))
seed = Image.new("RGBA", (6, 6), (0, 0, 0, 0)); s = seed.load()
for (x, y) in [(1, 1), (2, 1), (3, 1), (4, 1), (1, 2), (4, 2), (1, 3), (4, 3), (1, 4), (2, 4), (3, 4), (4, 4)]: s[x, y] = OUTL
for (x, y) in [(2, 2), (3, 2), (2, 3), (3, 3)]: s[x, y] = (230, 200, 90, 255)
for (x, y) in [(0, 2), (5, 3), (2, 0), (3, 5)]: s[x, y] = THORN
seed.save(os.path.join(OUT, "seed.png"))
print("spitter art written")
