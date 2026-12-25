#!/usr/bin/env python3
"""Art for the outpost and the cellar: watchtower, planks, barrels, sleeping bandits, old tower, brick wall, cell."""
import random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save, sheet

W, K, L, H = C("6b4a36"), C("432c24"), C("8a6448"), C("a88058")
R = random.Random(4)
new = lambda w, h: (lambda im: (im, ImageDraw.Draw(im)))(Image.new("RGBA", (w, h), (0, 0, 0, 0)))


def post(d, x, y0, y1, w=6):
    d.rectangle([x, y0, x + w - 1, y1], fill=W); d.line([x, y0, x, y1], fill=L); d.line([x + w - 1, y0, x + w - 1, y1], fill=K)
    for y in range(y0 + 7, y1 - 3, 13): d.line([x + 2, y, x + 2, y + R.randrange(2, 6)], fill=K)


def beam(d, x0, x1, y, h=6):
    d.rectangle([x0, y, x1, y + h - 1], fill=W); d.line([x0, y, x1, y], fill=H); d.line([x0, y + h - 1, x1, y + h - 1], fill=K)
    for x in range(x0 + 5, x1 - 4, 17): d.line([x, y + 2, x + R.randrange(3, 9), y + 2], fill=K)


def tower():
    """120x216. The floor of the lookout is at y = 64 (152 above the ground), steps at 112 and 160"""
    im, d = new(120, 216)
    for a, b in (((22, 214), (96, 164)), ((96, 214), (22, 164)), ((24, 160), (94, 114)), ((94, 160), (24, 114))): d.line([a, b], fill=K, width=5); d.line([a, b], fill=W, width=3)
    for x in (18, 96): post(d, x, 66, 215, 7)
    for x in (22, 93): post(d, x, 18, 66, 5)
    beam(d, 14, 105, 42, 4)
    for x in (40, 58, 76): post(d, x, 44, 64, 3)
    # thatched roof
    for y in range(18):
        w = 14 + y * 2.6
        for x in range(int(60 - w), int(60 + w) + 1):
            c = (C("8f7440"), C("a98a4e"), C("6f5832"))[(x * 7 + y * 3 + R.randrange(2)) % 3]
            im.putpixel((max(0, min(119, x)), y + 2), c if y < 16 else C("5a4628"))
    return outline(im)


def plank(w=48):
    im, d = new(w, 12); d.rectangle([0, 0, w - 1, 9], fill=W)
    for x in range(0, w, 12):
        c = (L, W, mul(L, .93), mul(W, 1.08))[x // 12 % 4]; d.rectangle([x, 0, x + 11, 6], fill=c); d.line([x, 0, x + 11, 0], fill=H); d.line([x + 11, 0, x + 11, 6], fill=K); d.point((x + 5, 2), fill=C("c8c0b0"))
    d.rectangle([0, 7, w - 1, 9], fill=K); d.line([0, 10, w - 1, 10], fill=C("1c1420"))
    return im


def barrel():
    im, d = new(24, 28); d.rounded_rectangle([2, 1, 21, 26], 5, fill=W)
    for x in (6, 11, 16): d.line([x, 2, x, 25], fill=K)
    d.line([4, 4, 4, 23], fill=H); d.line([19, 4, 19, 23], fill=K)
    for y in (6, 20): d.rectangle([2, y, 21, y + 1], fill=C("8a8c9c")); d.line([3, y, 6, y], fill=C("c0c4d0"))
    return outline(im)


def rack():
    im, d = new(46, 40); post(d, 3, 8, 39, 4); post(d, 38, 8, 39, 4); beam(d, 1, 44, 14, 4); beam(d, 1, 44, 30, 4)
    st, dk = C("b8bccb"), C("7a7e90")
    for x in (12, 32): d.line([x, 4, x, 26], fill=st, width=2); d.line([x + 1, 5, x + 1, 26], fill=dk); d.line([x - 3, 27, x + 4, 27], fill=C("d8b05a"), width=2); d.line([x, 28, x, 33], fill=K, width=2)
    d.line([22, 1, 22, 37], fill=L, width=2); d.polygon([(23, 2), (30, 5), (30, 13), (23, 11)], fill=st); d.line([29, 5, 29, 13], fill=C("e8ecf4"))
    return outline(im)


def lantern():
    im, d = new(20, 56); post(d, 5, 4, 55, 4); d.line([7, 5, 16, 5], fill=W, width=3); d.line([15, 7, 15, 10], fill=K)
    d.rectangle([12, 11, 18, 19], fill=C("3a3040")); d.rectangle([13, 13, 17, 17], fill=C("ffd873")); d.rectangle([14, 14, 16, 16], fill=C("fff6cc"))
    return outline(im)


def sleeper(k):
    """A bandit asleep on a bedroll, 54x20, two breaths"""
    im, d = new(54, 20); u = k
    d.rounded_rectangle([1, 14, 52, 18], 2, fill=C("6f5a48")); d.line([3, 14, 50, 14], fill=C("927860"))
    d.rounded_rectangle([14, 7 - u, 49, 16], 4, fill=C("5a3f52")); d.line([17, 7 - u, 45, 7 - u], fill=C("7c5a70"))
    for x in (24, 34, 43): d.line([x, 9 - u, x - 2, 15], fill=C("432e40"))
    d.ellipse([4, 6, 15, 16], fill=C("4a4456")); d.ellipse([6, 7, 13, 14], fill=C("d8a27c")); d.rectangle([6, 11, 13, 13], fill=C("9a3036")); d.line([8, 9, 9, 9], fill=C("2a1c24")); d.line([11, 9, 12, 9], fill=C("2a1c24"))
    return outline(im)


def table():
    im, d = new(56, 32); beam(d, 2, 53, 14, 5); post(d, 7, 19, 31, 4); post(d, 44, 19, 31, 4)
    for x in (12, 34): d.rectangle([x, 8, x + 5, 13], fill=C("9a7850")); d.rectangle([x, 7, x + 5, 8], fill=C("efe3cc")); d.line([x + 7, 9, x + 7, 12], fill=C("9a7850"))
    d.ellipse([20, 9, 31, 14], fill=C("a04a34")); d.line([22, 10, 27, 10], fill=C("cf7a50"))
    return outline(im)


def logs():
    im, d = new(52, 30)
    for x, y in ((3, 17), (20, 17), (37, 17), (11, 5), (28, 5)): d.ellipse([x, y, x + 13, y + 12], fill=W); d.ellipse([x + 2, y + 2, x + 11, y + 10], fill=C("c09a6a")); d.ellipse([x + 5, y + 4, x + 8, y + 7], fill=L)
    return outline(im)


STONE = [C("4a4a66"), C("565674"), C("404059"), C("62637f")]
def masonry(d, x0, y0, x1, y1, seed, pal=STONE, h=10):
    r = random.Random(seed); d.rectangle([x0, y0, x1, y1], fill=mul(pal[2], .7)); row = 0; y = y0
    while y <= y1:
        x = x0 - (row % 2) * 9
        while x <= x1:
            w = r.randrange(14, 22); a, b = max(x0, x), min(x1, x + w - 2)
            if b > a:
                c = pal[r.choice((0, 0, 1, 2))]; e = min(y1, y + h - 2); d.rectangle([a, y, b, e], fill=c); d.line([a, y, b, y], fill=pal[3])
                if r.random() < .2: d.line([a + 3, y + 3, a + 6, min(e, y + 6)], fill=pal[2])
            x += w
        y += h; row += 1


def keep():
    """The old tower, 210x300, the door in the middle at the ground"""
    im, d = new(210, 300); masonry(d, 24, 40, 185, 299, 1); masonry(d, 14, 26, 195, 50, 2)
    for x in range(14, 190, 30): masonry(d, x, 8, x + 18, 28, x)
    masonry(d, 12, 270, 197, 299, 3)
    # the fallen corner
    for i in range(70):
        w = int(58 - i * .75 + R.randrange(-3, 4))
        if w > 0: d.rectangle([210 - w, i, 209, i], fill=(0, 0, 0, 0))
    dark = C("14121e")
    for x, y in ((60, 90), (134, 120), (62, 170)): d.rectangle([x, y, x + 13, y + 24], fill=dark); d.ellipse([x, y - 7, x + 13, y + 7], fill=dark); d.line([x + 6, y - 6, x + 6, y + 24], fill=C("5a5c70")); d.rectangle([x - 3, y + 25, x + 16, y + 28], fill=STONE[3])
    d.rectangle([82, 246, 127, 299], fill=STONE[3]); d.ellipse([82, 226, 127, 266], fill=STONE[3]); d.rectangle([87, 248, 122, 299], fill=dark); d.ellipse([87, 232, 122, 266], fill=dark)
    # moss
    for _ in range(210):
        x, y = R.randrange(24, 186), int(300 - abs(R.gauss(0, 60)))
        if 0 <= y < 300 and im.getpixel((x, y))[3] and im.getpixel((x, y)) != dark: d.line([x, y, x + R.randrange(1, 5), y], fill=R.choice((C("3c6a58"), C("2f5650"))))
    return outline(im)


def brick():
    """tile for the cellar, 120x120: rows and stones wrap around"""
    im, d = new(120, 120); pal = [C("3d3a52"), C("454259"), C("35324a"), C("504c66")]; r = random.Random(9); d.rectangle([0, 0, 119, 119], fill=C("25223a"))
    for row in range(10):
        o = (row % 2) * 10
        for k in range(6):
            x = k * 20 + o; c = pal[r.choice((0, 0, 1, 2))]
            for q in (0, -120): d.rectangle([x + q, row * 12, x + q + 18, row * 12 + 10], fill=c); d.line([x + q, row * 12, x + q + 18, row * 12], fill=pal[3])
            if r.random() < .15: d.line([x + 4, row * 12 + 3, x + 8, row * 12 + 7], fill=pal[2])
    return im


def bars():
    im, d = new(12, 90); st, lt, dk = C("7d8094"), C("b4b8c8"), C("484a5c")
    for x in (3, ): d.rectangle([x, 0, x + 5, 89], fill=st); d.line([x + 1, 0, x + 1, 89], fill=lt); d.line([x + 5, 0, x + 5, 89], fill=dk)
    for y in (8, 44, 80): d.rectangle([0, y, 11, y + 4], fill=dk); d.line([0, y, 11, y], fill=st)
    return outline(im)


def wine():
    im, d = new(66, 52); post(d, 1, 0, 51, 4); post(d, 60, 0, 51, 4); beam(d, 1, 63, 24, 4); beam(d, 1, 63, 47, 4)
    for x in (6, 33):
        for y in (3, 27): d.ellipse([x, y, x + 24, y + 20], fill=C("8a8c9c")); d.ellipse([x + 2, y + 2, x + 22, y + 18], fill=W); d.line([x + 8, y + 3, x + 8, y + 17], fill=K); d.line([x + 16, y + 3, x + 16, y + 17], fill=K); d.ellipse([x + 11, y + 9, x + 13, y + 11], fill=K)
    return outline(im)


def torch():
    im, d = new(12, 22); d.rectangle([4, 6, 7, 20], fill=W); d.line([4, 6, 4, 20], fill=H); d.rectangle([2, 4, 9, 8], fill=C("5a5c70")); d.line([2, 4, 9, 4], fill=C("9a9cb0")); d.rectangle([1, 14, 10, 16], fill=C("484a5c"))
    return outline(im)


if __name__ == "__main__":
    for n, im in dict(watchtower=tower(), plank=plank(), barrel=barrel(), weapon_rack=rack(), lantern_post=lantern(), camp_table=table(), log_pile=logs(), old_tower=keep(), cellar_wall=brick(), cell_bars=bars(), wine_rack=wine(), wall_torch=torch()).items(): save(im, "objects/%s.png" % n)
    save(sheet([sleeper(0), sleeper(1)]), "objects/sleeper.png")
