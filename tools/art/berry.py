"""Berry bush (healing pickup) 18x14, 2 frames (bob) + picked frame."""
from PIL import Image
import os
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "objects", "berry_bush.png")
W, H = 18, 14
OUTL = (20, 26, 24, 255); LEAF = (46, 110, 70, 255); LEAF_D = (30, 78, 54, 255); LEAF_L = (78, 150, 90, 255)
BER = (220, 52, 78, 255); BER_L = (255, 140, 150, 255); BER_D = (150, 30, 60, 255)
img = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
bush = [
    "......######......",
    "....##llllll##....",
    "...#llLLLLLLll#...",
    "..#lLLLLLLLLLLl#..",
    ".#lLLLLLLLLLLLLl#.",
    ".#LLLLLLLLLLLLLL#.",
    "#lLLLLLLLLLLLLLLl#",
    "#LLLLLLLLLLLLLLLL#",
    "#dLLLLLLLLLLLLLLd#",
    "#ddLLLLLLLLLLLLdd#",
    ".#ddddLLLLLLdddd#.",
    "..##dddddddddd##..",
    "....##########....",
    "..................",
]
berries = [(4, 5), (9, 3), (13, 6), (7, 8), (11, 9)]
for f in range(3):
    px = img.load(); ox = f * W
    dy = 1 if f == 1 else 0
    for y, row in enumerate(bush):
        for x, ch in enumerate(row):
            c = {"#": OUTL, "l": LEAF_L, "L": LEAF, "d": LEAF_D}.get(ch)
            if c and 0 <= y + dy < H:
                px[ox + x, y + dy] = c
    if f < 2:
        for bx, by in berries:
            by += dy
            for (x, y, c) in [(bx, by, BER), (bx + 1, by, BER), (bx, by + 1, BER_D), (bx + 1, by + 1, BER), (bx, by, BER_L)]:
                if 0 <= y < H: px[ox + x, y] = c
img.save(OUT); print("wrote", OUT)
