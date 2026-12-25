#!/usr/bin/env python3
"""The blue dragon: smaller, thinner and gentler than the red one. Fins instead of spikes, no bared teeth.
fly.png 8 frames 200x200, sit.png 6 frames 150x140 (both face right)."""
import math
from PIL import Image, ImageDraw
from people import C, mul, outline, bone
from prologue_art import save, sheet

BODY, DK, LI, BELLY = C("2f6fa8"), C("1f4a7c"), C("56a0cf"), C("d6ecea")
MEM, FIN, HORN, EYE = C("5fb3cf"), C("8fd8dc"), C("e9e2cf"), C("ffe08a")


def curve(p, n=14):
    """smooth line through the points (Catmull-Rom)"""
    p = [p[0]] + list(p) + [p[-1]]; out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for k in range(n):
            t = k / n; out.append(tuple(.5 * (2*b[q] + (c[q]-a[q])*t + (2*a[q]-5*b[q]+4*c[q]-d[q])*t*t + (3*b[q]-a[q]-3*c[q]+d[q])*t**3) for q in (0, 1)))
    return out + [p[-1]]


def tube(d, pts, w0, w1, col):
    for q, (x, y) in enumerate(pts):
        r = (w0 + (w1 - w0) * q / (len(pts) - 1)) / 2; d.ellipse([x - r, y - r, x + r, y + r], fill=col)


def ridge(d, pts, w0, w1, a, b, h, back=False):
    """a soft fin along the back, highest in the middle"""
    n = len(pts); i0, i1 = int(n * a), int(n * b); top, base = [], []
    for q in range(i0, i1):
        x, y = pts[q]; nx, ny = pts[min(n - 1, q + 1)]; dx, dy = nx - x, ny - y; l = math.hypot(dx, dy) or 1
        ox, oy = dy / l, -dx / l
        if (ox if back else oy) > 0: ox, oy = -ox, -oy
        r = (w0 + (w1 - w0) * q / (n - 1)) / 2; t = (q - i0) / max(1, i1 - i0 - 1); k = h * math.sin(math.pi * t) * (.8 + .2 * math.cos(q * 1.3))
        base.append((x + ox * (r - 1), y + oy * (r - 1))); top.append((x + ox * (r + k), y + oy * (r + k)))
    d.polygon(top + base[::-1], fill=FIN)
    for q in range(2, len(top) - 1, 4): d.line([base[q], top[q]], fill=mul(MEM, .85))


def head(d, hx, hy, blink=False, tilt=0):
    d.line(curve([(hx - 3, hy - 6), (hx - 12, hy - 11), (hx - 22, hy - 10 + tilt)], 6), fill=mul(HORN, .82), width=3)
    d.polygon([(hx - 5, hy + 1), (hx - 15, hy + 3), (hx - 12, hy + 7), (hx - 16, hy + 11), (hx - 4, hy + 7)], fill=FIN); d.line([hx - 5, hy + 4, hx - 13, hy + 5], fill=mul(MEM, .85))
    d.ellipse([hx - 9, hy - 8, hx + 10, hy + 8], fill=BODY); d.polygon([(hx + 3, hy - 6), (hx + 14, hy - 2), (hx + 20, hy + 1), (hx + 20, hy + 4), (hx + 15, hy + 7), (hx + 2, hy + 8)], fill=BODY)
    d.polygon([(hx + 2, hy + 5), (hx + 19, hy + 4), (hx + 15, hy + 7), (hx + 1, hy + 8)], fill=BELLY); d.line([hx + 6, hy + 4, hx + 18, hy + 4], fill=DK); d.point((round(hx) + 5, round(hy) + 3), fill=DK)
    d.line([hx - 2, hy - 7, hx + 6, hy - 6], fill=LI, width=2); d.point((round(hx) + 18, round(hy) + 1), fill=DK)
    d.line(curve([(hx, hy - 6), (hx - 8, hy - 14), (hx - 19, hy - 16 + tilt)], 6), fill=HORN, width=3)
    x, y = round(hx) + 3, round(hy) - 3
    if blink: d.line([x, y + 2, x + 4, y + 2], fill=DK)
    else: d.rectangle([x, y, x + 4, y + 3], fill=EYE); d.rectangle([x + 2, y, x + 3, y + 3], fill=C("16233a")); d.point((x + 2, y), fill=C("ffffff"))


def wing(size, sh, wr, tips, end, k):
    im = Image.new("RGBA", size, (0, 0, 0, 0)); d = ImageDraw.Draw(im); el = ((sh[0] + wr[0]) / 2 - 7, (sh[1] + wr[1]) / 2 + 3)
    poly, prev = [sh, el, wr], wr
    for t in tips:           # rounded edge: every tip is a soft lobe
        if prev is not wr: poly += [((prev[0] * 2 + t[0]) / 3 + 3, (prev[1] * 2 + t[1]) / 3 + 2), ((prev[0] + t[0] * 2) / 3 + 3, (prev[1] + t[1] * 2) / 3 + 2)]
        poly += [t]; prev = t
    d.polygon(poly + [end], fill=mul(MEM, k))
    for t in tips: d.line([wr, t], fill=mul(BODY, k), width=2); d.line([(wr[0] + t[0] * 3) / 4, (wr[1] + t[1] * 3) / 4, *t], fill=mul(FIN, k), width=2)
    bone(d, sh, el, 5, mul(BODY, k)); bone(d, el, wr, 4, mul(BODY, k)); d.ellipse([wr[0] - 2, wr[1] - 2, wr[0] + 2, wr[1] + 2], fill=mul(FIN, k))
    return outline(im)


def fly(i, n):
    S = Image.new("RGBA", (200, 200), (0, 0, 0, 0)); a = i / n * math.tau; f = math.sin(a); by = 102 - f * 4
    def w(far):
        sh = (106 if far else 97, by - 9); wr = (sh[0] + 1, sh[1] - 24 - 34 * f)
        tips = [(wr[0] - 20 - q * 14, wr[1] + 3 + q * (11 + 5 * (1 - f)) - 40 * f * (.22 - q * .06)) for q in range(4)]
        S.alpha_composite(wing(S.size, sh, wr, tips, (sh[0] - 24, sh[1] + 9), .68 if far else 1))
    w(True)
    im = Image.new("RGBA", S.size, (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    tail = curve([(86, by), (68, by + 4 + math.sin(a - .8) * 2), (48, by + 3 + math.sin(a - 1.7) * 5), (29, by - 1 + math.sin(a - 2.6) * 8)])
    ridge(d, tail, 13, 3, .05, .75, 6); tx, ty = tail[-1]
    d.polygon([(tx + 6, ty - 1), (tx - 5, ty - 11), (tx - 15, ty - 9), (tx - 9, ty), (tx - 14, ty + 9), (tx - 4, ty + 8)], fill=FIN); d.line([tx + 3, ty, tx - 11, ty - 7], fill=mul(MEM, .85)); d.line([tx + 3, ty, tx - 10, ty + 6], fill=mul(MEM, .85))
    tube(d, tail, 13, 3, BODY)
    bone(d, (88, by + 6), (78, by + 15), 6, DK); bone(d, (78, by + 15), (67, by + 14), 3, DK)
    d.ellipse([76, by - 10, 118, by + 11], fill=BODY); d.chord([82, by - 6, 115, by + 11], 10, 170, fill=BELLY)
    bone(d, (108, by + 6), (112, by + 14), 5, mul(BODY, .87)); bone(d, (112, by + 14), (105, by + 18), 3, mul(BODY, .87))
    neck = curve([(108, by - 1), (122, by - 6), (133, by - 18 - f), (145, by - 26 - f * 1.6)])
    ridge(d, neck, 14, 9, .1, .9, 6); tube(d, neck, 14, 9, BODY)
    d.line([(x + 2, y + 4) for x, y in neck[4:-3]], fill=BELLY, width=3)
    d.line([(q, by - 8) for q in (84, 104)], fill=LI, width=2)
    head(d, 148, by - 28 - f * 1.6, i == 5)
    S.alpha_composite(outline(im)); w(False); return S


def sit(i, n):
    """resting: wings folded, tail around the paws"""
    S = Image.new("RGBA", (150, 140), (0, 0, 0, 0)); b = [0, 0, 1, 1, 1, 0][i % 6]; gy = 135
    S.alpha_composite(wing(S.size, (74, 88 + b), (56, 52 + b), [(38, 62 + b), (28, 80 + b), (25, 98 + b), (32, 113 + b)], (60, 108 + b), .68))
    im = Image.new("RGBA", S.size, (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([42, 86 + b, 84, gy], fill=BODY); d.polygon([(54, 90 + b), (74, 74 + b), (90, 80 + b), (90, 112), (74, 128)], fill=BODY)
    bone(d, (89, 96 + b), (91, gy - 4), 7, DK); d.rounded_rectangle([87, gy - 6, 99, gy], 2, fill=DK)
    neck = curve([(80, 84 + b), (91, 70 + b), (89, 53 + b), (97, 39 + b)])
    ridge(d, neck, 18, 9, .05, .92, 7, True); tube(d, neck, 18, 9, BODY)
    d.line([(x + 5 - q * .07, y + 2) for q, (x, y) in enumerate(neck[3:-4])], fill=BELLY, width=4); d.polygon([(84, 82 + b), (91, 84 + b), (88, 106 + b), (80, 104 + b)], fill=BELLY)
    bone(d, (80, 98 + b), (82, gy - 4), 8, mul(BODY, 1.08)); d.rounded_rectangle([78, gy - 6, 91, gy], 2, fill=mul(BODY, 1.08))
    d.ellipse([44, 99 + b, 75, gy], fill=DK); d.ellipse([45, 100 + b, 74, gy], fill=mul(BODY, 1.14)); d.rounded_rectangle([58, gy - 7, 77, gy], 3, fill=mul(BODY, 1.14))
    tail = curve([(48, 121), (30, 130), (56, gy - 2), (92, gy - 2), (112, gy - 5 - b)]); tube(d, tail, 11, 4, mul(BODY, .93)); x, y = tail[-1]
    d.polygon([(x - 3, y), (x + 6, y - 9), (x + 16, y - 8), (x + 11, y - 1), (x + 15, y + 6), (x + 5, y + 5)], fill=FIN); d.line([x, y, x + 12, y - 6], fill=mul(MEM, .85))
    d.line([(x, 90 + b) for x in (54, 62)], fill=LI, width=2)
    head(d, 101, 36 + b, i == 4)
    S.alpha_composite(outline(im)); S.alpha_composite(wing(S.size, (70, 86 + b), (49, 56 + b), [(30, 70 + b), (20, 88 + b), (19, 105 + b), (28, 118 + b)], (58, 108 + b), 1)); return S


if __name__ == "__main__":
    save(sheet([fly(i, 8) for i in range(8)]), "npcs/blue_dragon/fly.png"); save(sheet([sit(i, 6) for i in range(6)]), "npcs/blue_dragon/sit.png")
    # the same dragon as a form of the hero: every frame 200x200 round the middle of the body, feet at y = 129
    import os, shutil
    from people import ROOT
    base = os.path.join(ROOT, "assets", "sprites", "dragon"); F = sheet([fly(i, 8) for i in range(8)]); rest = []
    for i in range(6):
        S = Image.new("RGBA", (200, 200), (0, 0, 0, 0)); q = sit(i, 6); S.alpha_composite(q.crop((0, 6, 150, 140)), (25, 0)); rest.append(S)
    save(sheet(rest), "dragon/idle.png")
    for n in ("fly", "run", "jump", "fall", "hurt", "attack", "dash"): save(F, "dragon/%s.png" % n)
