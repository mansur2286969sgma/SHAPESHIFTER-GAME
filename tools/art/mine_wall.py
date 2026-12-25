"""Back wall of a mine: a 128x128 rock tile and a wooden support."""
import random
from pathlib import Path
from PIL import Image
OUT = Path(__file__).resolve().parents[2] / "assets/sprites/objects"
random.seed(11)
BASE, DARK, DEEP, LIGHT = (45, 43, 72), (36, 34, 60), (27, 26, 48), (58, 56, 90)
N = 128
im = Image.new("RGBA", (N, N), BASE + (255,))
px = im.load()
# cells of rock: the border between two cells is a crack, the upper left of a cell catches light
pts = [(random.randrange(N), random.randrange(N), random.choice([BASE, BASE, DARK])) for _ in range(34)]
def near(x, y):
    d = sorted((min(abs(x-a), N-abs(x-a))**2 + (1.7*min(abs(y-b), N-abs(y-b)))**2, i) for i, (a, b, _) in enumerate(pts))
    return d[0][1], d[1][0]**.5 - d[0][0]**.5
own = [[near(x, y) for x in range(N)] for y in range(N)]
for y in range(N):
    for x in range(N):
        i, gap = own[y][x]
        c = pts[i][2]
        if gap < 1.3: c = DEEP
        elif own[(y-2) % N][x][0] != i or own[(y-2) % N][x][1] < 1.3: c = LIGHT if (x+y) % 2 or c == BASE else BASE
        elif random.random() < .03: c = DARK if c == BASE else BASE
        px[x, y] = c + (255,)
im.save(OUT / "mine_wall.png")
# support: two posts and a beam, 96x96
W = [(38, 26, 30), (62, 42, 40), (84, 58, 48), (104, 74, 56)]
s = Image.new("RGBA", (96, 96), (0, 0, 0, 0)); q = s.load()
def plank(x0, y0, x1, y1, along):
    for y in range(y0, y1):
        for x in range(x0, x1):
            k = (y - y0) if along else (x - x0); m = (y1 - y0 if along else x1 - x0) - 1
            c = W[0] if k in (0, m) or x in (x0, x1-1) or y in (y0, y1-1) else W[3] if k == 1 else W[1] if (k * 5 + ((x if along else y) // 9)) % 4 == 0 else W[2]
            q[x, y] = c + (255,)
plank(8, 8, 18, 96, False); plank(78, 8, 88, 96, False); plank(0, 0, 96, 11, True)
for i in range(14):
    for t in range(4):
        for x, c in ((18 + i, i), (77 - i, i)):
            q[x, 25 - c + t - 1] = W[0 if t in (0, 3) else 2] + (255,)
for x in (12, 82): q[x, 5] = q[x+1, 5] = (150, 150, 165, 255)
s.save(OUT / "mine_support.png")
