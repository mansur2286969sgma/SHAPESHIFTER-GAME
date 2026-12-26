#!/usr/bin/env python3
"""The stone golem of the chase: boulders held together by violet light. Frame 176x150, feet at the lower edge, faces right."""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline
from prologue_art import save, sheet
from outpost_art import new

W, H, G = 176, 150, 148
S, HI, DK, DD, GLOW, CORE = C("6a6678"), C("9c98ab"), C("4a4658"), C("2b2836"), C("b45cff"), C("f2d6ff")


def rock(d, x, y, rx, ry, seed, k=1.0, turn=0.0, crack=False):
    q = random.Random(seed); n = 9; p = []
    for i in range(n): a = i / n * math.tau + turn + q.uniform(-.16, .16); r = q.uniform(.86, 1.06); p.append((x + math.cos(a) * rx * r, y + math.sin(a) * ry * r))
    d.polygon(p, fill=DD); g = [(x + (a - x) * .93, y + (b - y) * .93) for a, b in p]; d.polygon(g, fill=mul(S, k))
    top = [(x + (a - x) * .93, y + (b - y) * .93) for a, b in p if b < y + ry * .15]; top.sort(key=lambda v: math.atan2(v[1] - y - ry, v[0] - x))
    low = [v for v in g if v[1] > y - ry * .1]; low.sort(key=lambda v: math.atan2(v[1] - y + ry, v[0] - x))
    if len(low) > 2: d.polygon(low + [(x - rx * .5, y + ry * .25), (x + rx * .35, y + ry * .3)], fill=mul(DK, k))
    if len(top) > 2: d.polygon(top + [(x + rx * .3, y - ry * .32), (x - rx * .45, y - ry * .25)], fill=mul(HI, k))
    for _ in range(int(rx * ry / 60)): u, v = x + q.uniform(-.6, .6) * rx, y + q.uniform(-.4, .6) * ry; d.point((round(u), round(v)), fill=mul(DK, k * .9))
    if crack: a = q.uniform(0, 6); u = (x - rx * .3, y - ry * .1); v = (x + rx * .05, y + ry * .15); w = (x + rx * .35 * math.cos(a), y + ry * .55); d.line([u, v, w], fill=GLOW, width=2); d.point((round(v[0]), round(v[1])), fill=CORE)


def golem(by=0.0, lean=0.0, legs=(0, 0), lift=(0, 0), fh=(120, 112), bh=(62, 114), head=(0, 0), core=0.0, eye=1, hold=False):
    im, d = new(W, H); X = 84 + lean; Y = 78 + by
    glue = lambda a, b, w=5: (d.line([a, b], fill=mul(GLOW, .55), width=w), d.line([a, b], fill=GLOW, width=max(1, w - 3)))
    sh_b, sh_f = (X - 24, Y - 18), (X + 26, Y - 12)
    def arm(s, h, k, sd):
        m = ((s[0] + h[0]) / 2 + (-7 if h[0] < s[0] + 6 else 5), (s[1] + h[1]) / 2 + 4); glue(s, m); glue(m, h); rock(d, *m, 11, 13, sd, k * .92, crack=True); rock(d, *h, 18, 16, sd + 1, k, crack=True)
        for q in range(3): rock(d, h[0] + 8 - q * 9, h[1] + 12, 6, 6, sd + 5 + q, k * .9)
    def foot(x, l, up, k, sd): glue((X + x, Y + 34), (X + x + l, G - 24 - up)); rock(d, X + x + l * .5, Y + 42 - up * .5, 12, 13, sd, k * .92); rock(d, X + x + l + 3, G - 11 - up, 18, 11, sd + 1, k)
    arm(sh_b, bh, .7, 40); foot(-18, legs[1], lift[1], .72, 20); foot(16, legs[0], lift[0], 1.0, 24)
    rock(d, X - 1, Y + 24, 28, 18, 3, .88); rock(d, X, Y, 40, 33, 8, 1.0, .2)
    for a in (((-26, -8), (-14, 2), (-18, 16)), ((22, -18), (30, -2), (24, 12)), ((-6, 20), (6, 26), (4, 34))): d.line([(X + u, Y + v) for u, v in a], fill=GLOW, width=2)
    # moss on the shoulders: it has slept for a long time
    for q in range(11): x = X - 30 + q * 5; d.ellipse([x, Y - 32 + abs(q - 5) * 1.6, x + 7, Y - 26 + abs(q - 5) * 1.6], fill=C("5f7a4a" if q % 2 else "4a6440"))
    if core > 0:
        r = 13 * core; d.polygon([(X + 6 - r * 1.2, Y + 2), (X + 4, Y - r * 1.2), (X + 7 + r * 1.2, Y - 2), (X + 8, Y + r * 1.4)], fill=DD); d.polygon([(X + 6 - r * .8, Y + 2), (X + 5, Y - r * .9), (X + 7 + r * .8, Y), (X + 7, Y + r)], fill=GLOW); d.polygon([(X + 6 - r * .4, Y + 1), (X + 6, Y - r * .5), (X + 6 + r * .4, Y), (X + 6, Y + r * .5)], fill=CORE)
    hx, hy = X + 18 + head[0], Y - 38 + head[1]; rock(d, X - 26, Y - 22, 17, 14, 61, .8); rock(d, hx, hy, 16, 13, 70, 1.05); rock(d, hx + 5, hy + 9, 12, 6, 72, .85); d.polygon([(hx - 2, hy - 5), (hx + 14, hy - 4), (hx + 13, hy - 1), (hx - 1, hy - 1)], fill=DD)
    if eye: d.rectangle([hx + 2, hy - 2, hx + 5, hy], fill=GLOW); d.rectangle([hx + 9, hy - 2, hx + 11, hy], fill=GLOW); d.point((round(hx + 3), round(hy - 1)), fill=CORE)
    rock(d, *sh_f, 17, 15, 63, 1.0)
    arm(sh_f, fh, 1.0, 44)
    if hold: rock(d, fh[0] + 4, fh[1] - 26, 17, 15, 90, 1.1)
    return outline(im)


def frame(a, i, n):
    s = math.sin(i / n * math.tau)
    if a == "idle": return golem(by=s * 1.5, fh=(121, 112 + s * 2), bh=(58, 113 - s * 2), head=(0, s))
    if a == "walk": return golem(by=-abs(s) * 3, lean=s * 2, legs=(s * 10, -s * 10), lift=(max(0, math.cos(i / n * math.tau)) * 9, max(0, -math.cos(i / n * math.tau)) * 9), fh=(120 - s * 12, 110), bh=(60 + s * 12, 112))
    if a == "raise": k = [.4, .8, 1][i]; return golem(by=2 - 4 * k, lean=-8 * k, fh=(120 - 8 * k, 112 - 84 * k), bh=(58 + 18 * k, 113 - 82 * k), head=(-3 * k, -3 * k))
    if a == "slam": return golem(by=14, lean=12, fh=(148, 126), bh=(126, 128), head=(6, 8))
    if a == "stuck": return golem(by=15 + i % 2, lean=12 - i % 2, fh=(148, 128), bh=(126, 130), head=(8, 12 + i % 2), core=1 + .12 * s, eye=0)
    if a == "lift": k = [.3, .75, 1][i]; return golem(lean=-6 * k, fh=(118 - 2 * k, 118 - 68 * k), bh=(58, 112), hold=True)
    if a == "throw": return golem(lean=9, by=4, fh=(146, 82), bh=(50, 104), head=(3, 2))
    if a == "sweep": k = [0, .5, 1, .8][i]; return golem(lean=-10 + 20 * k, by=8, fh=(40 + 116 * k, 124), bh=(50, 108), head=(4 * k, 2))
    if a == "rise": k = i / (n - 1); return golem(by=54 * (1 - k), legs=(12 * (1 - k), -12 * (1 - k)), fh=(134 - 13 * k, 132 - 20 * k), bh=(48 + 10 * k, 132 - 19 * k), head=(4 - 4 * k, 18 * (1 - k)), eye=1 if k > .4 else 0)


ANIMS = {"idle": 4, "walk": 8, "raise": 3, "slam": 1, "stuck": 4, "lift": 3, "throw": 1, "sweep": 4, "rise": 8}


def ball():
    """curled up: this is how it rolls (turned by the game)"""
    im, d = new(96, 96)
    for i in range(7): a = i / 7 * math.tau; rock(d, 48 + math.cos(a) * 27, 48 + math.sin(a) * 27, 18, 16, 30 + i, .8 + .06 * (i % 3), a, True)
    rock(d, 48, 48, 24, 23, 8, 1.0, .2, True); d.line([(34, 40), (48, 50), (44, 62)], fill=GLOW, width=3); d.line([(48, 50), (62, 44)], fill=GLOW, width=3); d.rectangle([46, 48, 50, 52], fill=CORE); return outline(im)


def boulder():
    im, d = new(40, 36); rock(d, 20, 18, 17, 15, 90, 1.1, crack=True); return outline(im)


if __name__ == "__main__":
    for a, n in ANIMS.items(): save(sheet([frame(a, i, n) for i in range(n)]), "enemies/golem/%s.png" % a)
    save(ball(), "objects/golem_ball.png")
    save(boulder(), "objects/golem_rock.png")
