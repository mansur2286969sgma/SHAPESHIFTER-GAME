#!/usr/bin/env python3
"""
People v3: one jointed rig (hips, knees, elbows, head) with costumes, for the hero and every human.
Hero frames are 40x44, everyone else 48x48; feet stand on the last row.
  python3 tools/art/people.py [out_root]
"""
import math
import os
import sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = (22, 16, 24, 255)


def C(h, a=255):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mul(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (c[3],)


def outline(img, col=OUT):
    w, h = img.size
    src, out = img.load(), img.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 60:
                    o[x, y] = col
                    break
    return out


def tint(img, col, k):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) != OUT[:3]:
                px[x, y] = (int(r + (col[0] - r) * k), int(g + (col[1] - g) * k), int(b + (col[2] - b) * k), a)
    return img


def joint(a, b, l1, l2, bend):
    """Middle joint of a two-bone limb from a to b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = max(0.01, math.hypot(dx, dy))
    k = min(1.0, (l1 + l2) / d)
    b = (a[0] + dx * k, a[1] + dy * k)
    d = min(d, l1 + l2)
    m = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(0.0, l1 * l1 - m * m))
    ux, uy = dx / max(0.01, math.hypot(dx, dy)), dy / max(0.01, math.hypot(dx, dy))
    return (a[0] + ux * m - uy * h * bend, a[1] + uy * m + ux * h * bend), b


# ---------------------------------------------------------------- poses
REST = dict(hip=(0, 0), lean=0, chest=0, head=(0, 0), fh=(2, 9), bh=(-2, 9), ff=(3, 0), bf=(-3, 0), wind=0.0, look=0)


def P(**k):
    p = dict(REST)
    p.update(k)
    return p


def run_pose(i, n, stride=7.0, lift=5.0, lean=3, arm=6.0):
    a = i / n * math.tau
    f = lambda q: (stride * math.cos(q), lift * max(0.0, -math.sin(q)))
    c = math.cos(a)
    return P(hip=(0, 1 - 2 * abs(math.sin(a))), lean=lean, ff=f(a), bf=f(a + math.pi),
             fh=(1 - arm * c, 6 - 2 * abs(c)), bh=(arm * c, 6 - 2 * abs(c)), wind=1.0 + 0.25 * math.sin(a * 2), head=(1, 0))


CLAW_R = [P(hip=(-1, 1), lean=-1, fh=(-5, -7), bh=(3, 6), ff=(4, 0), bf=(-4, 0), wind=0.2),
          P(hip=(1, 1), lean=2, fh=(7, -7), bh=(-2, 7), ff=(6, 0), bf=(-5, 0), wind=0.6),
          P(hip=(2, 2), lean=4, fh=(10, 1), bh=(-5, 5), ff=(8, 0), bf=(-6, 0), wind=1.0),
          P(hip=(2, 2), lean=4, fh=(6, 9), bh=(-6, 4), ff=(8, 0), bf=(-6, 0), wind=1.0),
          P(hip=(1, 1), lean=2, fh=(1, 9), bh=(-4, 7), ff=(5, 0), bf=(-4, 0), wind=0.6)]
CLAW_L = [P(hip=(0, 1), lean=0, fh=(-1, 8), bh=(-6, -6), ff=(4, 0), bf=(-4, 0), wind=0.4),
          P(hip=(2, 1), lean=3, fh=(-4, 7), bh=(10, -7), ff=(3, 0), bf=(-6, 0), wind=0.7),
          P(hip=(3, 2), lean=5, fh=(-6, 5), bh=(15, 1), ff=(8, 0), bf=(-6, 0), wind=1.0),
          P(hip=(3, 2), lean=5, fh=(-6, 5), bh=(11, 9), ff=(8, 0), bf=(-6, 0), wind=1.0),
          P(hip=(1, 1), lean=2, fh=(-2, 8), bh=(3, 9), ff=(5, 0), bf=(-4, 0), wind=0.6)]
CLAW_H = [P(hip=(-2, 2), lean=-3, fh=(-6, -8), bh=(-5, -8), ff=(4, 0), bf=(-5, 0)),
          P(hip=(0, -1), lean=0, fh=(3, -11), bh=(6, -11), ff=(5, 1), bf=(-5, 0), wind=0.5),
          P(hip=(3, 1), lean=5, fh=(10, -4), bh=(14, -2), ff=(9, 0), bf=(-6, 0), wind=1.0),
          P(hip=(4, 3), lean=6, fh=(9, 6), bh=(13, 7), ff=(10, 0), bf=(-6, 0), wind=1.2),
          P(hip=(4, 3), lean=5, fh=(4, 10), bh=(8, 11), ff=(10, 0), bf=(-6, 0), wind=1.0),
          P(hip=(2, 2), lean=2, fh=(3, 9), bh=(0, 9), ff=(6, 0), bf=(-5, 0), wind=0.5)]


# weapon swings: SW one hand, GS both hands on a long grip
SW_1 = [P(hip=(-1, 1), lean=-2, fh=(-6, -8), bh=(4, 5), ff=(4, 0), bf=(-4, 0), wind=0.1),
        P(hip=(1, 1), lean=2, fh=(7, -7), bh=(-2, 6), ff=(6, 0), bf=(-5, 0), wind=0.7),
        P(hip=(2, 2), lean=4, fh=(10, 2), bh=(-5, 4), ff=(8, 0), bf=(-6, 0), wind=1.0),
        P(hip=(2, 2), lean=3, fh=(4, 9), bh=(-5, 5), ff=(7, 0), bf=(-5, 0), wind=0.7)]
SW_2 = [P(hip=(1, 2), lean=2, fh=(0, 10), bh=(-4, 5), ff=(6, 0), bf=(-5, 0), wind=0.4),
        P(hip=(2, 1), lean=3, fh=(10, 4), bh=(-5, 5), ff=(7, 0), bf=(-6, 0), wind=0.9),
        P(hip=(2, 0), lean=2, fh=(9, -6), bh=(-5, 6), ff=(7, 0), bf=(-6, 0), wind=1.0),
        P(hip=(1, 0), lean=0, fh=(1, -10), bh=(-4, 7), ff=(5, 0), bf=(-4, 0), wind=0.6)]
SW_3 = [P(hip=(-2, 2), lean=-3, fh=(-7, 1), bh=(6, 1), ff=(4, 0), bf=(-6, 0), wind=0.0),
        P(hip=(3, 2), lean=5, fh=(10, 0), bh=(-6, 2), ff=(10, 0), bf=(-7, 0), wind=1.2),
        P(hip=(4, 2), lean=6, fh=(10.5, 0), bh=(-7, 2), ff=(11, 0), bf=(-7, 0), wind=1.3),
        P(hip=(2, 1), lean=3, fh=(5, 3), bh=(-3, 5), ff=(7, 0), bf=(-5, 0), wind=0.6)]
GS_1 = [P(hip=(-2, 2), lean=-3, fh=(-3, -6), bh=(2, -4), ff=(5, 0), bf=(-5, 0)),
        P(hip=(-3, 2), lean=-4, fh=(-5, -8), bh=(1, -7), ff=(5, 0), bf=(-6, 0)),
        P(hip=(1, 1), lean=2, fh=(6, -7), bh=(9, -5), ff=(7, 0), bf=(-6, 0), wind=0.9),
        P(hip=(3, 3), lean=6, fh=(10, 3), bh=(13, 4), ff=(10, 0), bf=(-7, 0), wind=1.3),
        P(hip=(3, 3), lean=5, fh=(5, 9), bh=(9, 9), ff=(10, 0), bf=(-6, 0), wind=0.9),
        P(hip=(1, 1), lean=2, fh=(3, 7), bh=(5, 7), ff=(6, 0), bf=(-5, 0), wind=0.4)]
GS_2 = [P(hip=(2, 3), lean=4, fh=(2, 9), bh=(6, 9), ff=(8, 0), bf=(-6, 0), wind=0.3),
        P(hip=(0, 3), lean=1, fh=(-4, 7), bh=(1, 8), ff=(7, 0), bf=(-6, 0)),
        P(hip=(3, 2), lean=5, fh=(9, 4), bh=(13, 5), ff=(9, 0), bf=(-7, 0), wind=1.2),
        P(hip=(3, 0), lean=3, fh=(8, -6), bh=(11, -4), ff=(9, 0), bf=(-6, 0), wind=1.2),
        P(hip=(1, 0), lean=0, fh=(0, -9), bh=(4, -8), ff=(6, 0), bf=(-5, 0), wind=0.6),
        P(hip=(0, 1), lean=0, fh=(2, 2), bh=(4, 3), ff=(5, 0), bf=(-5, 0), wind=0.3)]
GS_H = [P(hip=(-2, 4), lean=-2, fh=(-3, -5), bh=(2, -4), ff=(5, 0), bf=(-6, 0)),
        P(hip=(-1, -1), lean=-2, fh=(-2, -10), bh=(3, -10), ff=(4, 2), bf=(-5, 0), wind=-0.4),
        P(hip=(1, -3), lean=0, fh=(2, -11), bh=(6, -11), ff=(6, 5), bf=(-4, 3), wind=-0.8),
        P(hip=(4, 4), lean=7, fh=(9, 6), bh=(12, 7), ff=(11, 0), bf=(-7, 0), wind=1.5),
        P(hip=(4, 5), lean=7, fh=(8, 8), bh=(11, 9), ff=(11, 0), bf=(-7, 0), wind=1.0),
        P(hip=(2, 3), lean=3, fh=(5, 8), bh=(8, 8), ff=(8, 0), bf=(-6, 0), wind=0.4)]
SPIN = [P(hip=(0, 3), lean=1, fh=(8, 3), bh=(11, 3), ff=(7, 0), bf=(-6, 0), wind=1.0),
        P(hip=(0, 3), lean=0, fh=(1, 5), bh=(4, 6), ff=(6, 0), bf=(-6, 0), wind=-1.0),
        P(hip=(0, 3), lean=-1, fh=(-7, 3), bh=(-4, 3), ff=(6, 0), bf=(-7, 0), wind=-1.2),
        P(hip=(0, 3), lean=0, fh=(0, 5), bh=(3, 6), ff=(6, 0), bf=(-6, 0), wind=0.6)]
SWINGS = {"sw_1": SW_1, "sw_2": SW_2, "sw_3": SW_3, "gs_1": GS_1, "gs_2": GS_2, "gs_heavy": GS_H, "spin": SPIN + SPIN[:3]}


def pose(anim, i, n):
    if anim in SWINGS:
        return SWINGS[anim][i]
    t = i / n
    s = math.sin(t * math.tau)
    if anim in ("idle", "talk"):
        b = [0, 0, 1, 1][i % 4]
        p = P(hip=(0, 0), chest=b, head=(0, b), fh=(2, 9 - b), bh=(-2, 9 - b), wind=0.12 + 0.12 * s)
        if anim == "talk":
            p["fh"] = [(5, 3), (7, 1), (6, 2), (4, 5)][i % 4]
        return p
    if anim in ("run", "walk"):
        return run_pose(i, n) if anim == "run" else run_pose(i, n, 5.0, 3.0, 1, 4.0)
    if anim == "jump":
        k = min(i, 3)
        return P(hip=(0, -1), lean=2, fh=(5, -4 + k), bh=(-5, 1 - k), ff=(4, 6 - k), bf=(-4, 2 + k), wind=0.7, head=(0, -1))
    if anim == "fall":
        return P(hip=(0, -1), lean=1, fh=(6, -3 + (i % 2)), bh=(-6, -4 + (i % 2)), ff=(4, 2), bf=(-3, 4), wind=-0.9 + 0.1 * s)
    if anim == "land":
        c = [6, 4, 2, 0][i]
        return P(hip=(0, c), lean=c * 0.5, fh=(5, 8 - c * 0.3), bh=(-4, 7 - c * 0.3), ff=(5, 0), bf=(-5, 0), wind=-0.4)
    if anim in ("punch", "attack", "slash"):
        return [P(hip=(-1, 1), lean=-1, fh=(-3, 3), bh=(4, 3), ff=(4, 0), bf=(-4, 0)),
                P(hip=(2, 1), lean=4, fh=(10, -1), bh=(-3, 4), ff=(7, 0), bf=(-5, 0), wind=0.9),
                P(hip=(2, 1), lean=4, fh=(10, 0), bh=(-4, 4), ff=(7, 0), bf=(-5, 0), wind=1.0),
                P(hip=(1, 1), lean=2, fh=(5, 5), bh=(-3, 6), ff=(5, 0), bf=(-4, 0), wind=0.5)][i % 4]
    if anim == "work":      # a blow on the anvil
        return [P(hip=(-1, 0), lean=-1, fh=(1, -9), bh=(6, 5), ff=(4, 0), bf=(-4, 0)), P(hip=(-1, 0), lean=-2, fh=(-1, -11), bh=(6, 5), ff=(4, 0), bf=(-4, 0)),
                P(hip=(1, 1), lean=3, fh=(6, 6), bh=(5, 5), ff=(4, 0), bf=(-4, 0)), P(hip=(1, 1), lean=3, fh=(6, 4), bh=(5, 5), ff=(4, 0), bf=(-4, 0))][i % 4]
    if anim == "windup":
        k = [0.5, 1.0, 1.0][i % 3]
        return P(hip=(-2 * k, 2 * k), lean=-3 * k, fh=(-6 * k, -8 * k), bh=(3, 5), ff=(4, 0), bf=(-5, 0), head=(-1, (i % 2) * 0.5))
    if anim == "throw":
        return [P(lean=-2, fh=(-7, -3), bh=(4, 2)), P(lean=-1, fh=(-4, -8), bh=(4, 3)),
                P(lean=4, hip=(2, 1), fh=(10, -3), bh=(-4, 5), ff=(7, 0), bf=(-5, 0), wind=0.8), P(lean=2, fh=(6, 6), bh=(-3, 7), ff=(5, 0))][i]
    if anim == "pickup":
        c = [2, 7, 7, 2][i]
        return P(hip=(-1, c), lean=c * 0.7, fh=(5, 9), bh=(-1, 8), ff=(5, 0), bf=(-5, 0), head=(0, c * 0.2))
    if anim == "hurt":
        return P(hip=(-2, 1), lean=-4, fh=(5, -1 + i % 2), bh=(-6, 1), ff=(4, 1), bf=(-4, 0), head=(-1, 1), wind=-0.6, look=1)
    if anim == "transform_intro":
        return P(hip=(0, -2 if i % 2 else 0), fh=(7, -5), bh=(-7, -5), ff=(4, 0), bf=(-4, 0), head=(0, -1), wind=-0.8 + 0.3 * s)
    if anim == "claw_r":
        return CLAW_R[i]
    if anim == "claw_l":
        return CLAW_L[i]
    if anim == "claw_heavy":
        return CLAW_H[i]
    if anim == "glide":
        b = [0, -1, 0, 1][i]
        return P(hip=(-2, b), lean=5, fh=(9, -3 + b), bh=(-7, -2 + b), ff=(-6, 5), bf=(-9, 7), wind=1.3 + 0.2 * s, head=(1, 0))
    if anim == "block":
        return P(hip=(-1, 2), lean=-1, fh=(6, -4), bh=(9, -1), ff=(5, 0), bf=(-5, 0), chest=i % 2, wind=0.2)
    if anim == "bite":      # crouch, throw the head forward, hold, straighten up
        return [P(hip=(-2, 2), lean=-2, fh=(-3, 3), bh=(-5, 3), ff=(5, 0), bf=(-5, 0), head=(-1, 0)),
                P(hip=(0, 2), lean=3, fh=(-4, 1), bh=(-7, 2), ff=(7, 0), bf=(-6, 0), head=(1, 0), wind=-0.6),
                P(hip=(3, 3), lean=7, fh=(-5, 0), bh=(-8, 1), ff=(9, 0), bf=(-8, 0), head=(2, 1), wind=-1.0),
                P(hip=(3, 3), lean=7, fh=(-4, 2), bh=(-7, 3), ff=(9, 0), bf=(-8, 0), head=(2, 2), wind=-0.4),
                P(hip=(1, 2), lean=3, fh=(0, 4), bh=(-4, 4), ff=(6, 0), bf=(-5, 0))][min(i, 4)]
    if anim == "bite_hold":
        return P(hip=(3 - i, 3), lean=7 - i, fh=(-4, 2), bh=(-7, 3), ff=(9, 0), bf=(-8, 0), head=(2, 2 - i), wind=-0.4)
    if anim == "shell":     # curled up behind the shell (the picture is turned round when it is saved)
        return P(hip=(0, 5), lean=4, chest=i % 2, fh=(3, 5), bh=(5, 6), ff=(4, 0), bf=(-4, 0), head=(1, 3), look=1)
    if anim == "shell_slam":
        return P(hip=(-2, 0), lean=1, fh=(9, 1 - i), bh=(8, 4 + i), ff=(9, 3 + i), bf=(5, 1 + i), head=(1, 1), wind=-0.3)
    if anim == "swim":      # breast stroke; the picture is laid on its front when it is saved
        q = [(1, -8, 1, 3), (5, -6, 3, 6), (8, 0, 5, 7), (5, 5, 6, 5), (2, 3, 4, 2), (1, -4, 0, 1)][i]
        return P(hip=(0, 1), lean=1, fh=(q[0], q[1]), bh=(q[0] - 2, q[1] + 1), ff=(q[2] * 0.8, q[3]), bf=(-3 - q[2] * 0.4, q[3] * 0.7), wind=0.9 + 0.2 * s, head=(1, 0))
    if anim == "tread":     # upright in the water
        q = [0, 1, 2, 1][i]
        return P(hip=(0, q - 1), lean=1, fh=(8 - q, 2 + q), bh=(-8 + q, 3 + q), ff=(4 - q, 2 + q * 2), bf=(-3 + q, 5 - q * 2), wind=-0.5 + 0.2 * s)
    if anim == "hang":
        q = [0, 1, 1, 0][i]
        return P(hip=(0, -2), lean=1, fh=(6, -9), bh=(5, -9), ff=(2 + q, 1), bf=(-2 + q, 2 + q), wind=-0.3 + 0.1 * s, head=(1, -1))
    if anim == "scramble":  # on all fours, up a slope (the game turns the picture along it)
        r = lambda o, x, y, w: (x + w * math.cos(t * math.tau + o), y - max(0.0, -math.sin(t * math.tau + o)) * 4.5)
        fh, bh, ff, bf = r(0, 11, 11, 4.5), r(math.pi, 9, 11, 4.5), r(math.pi * .9, 0, 0, 5.0), r(math.pi * 1.9, -3, 0, 5.0)
        return P(hip=(-7, 5 + abs(s)), lean=13, head=(2, 2), fh=fh, bh=bh, ff=ff, bf=bf, wind=1.4 + .2 * s, look=0)
    if anim == "pull_up":
        return [P(hip=(0, -3), lean=2, fh=(6, -6), bh=(5, -6), ff=(4, 4), bf=(-2, 2), wind=0.4),
                P(hip=(1, -2), lean=4, fh=(6, 1), bh=(4, 2), ff=(6, 9), bf=(-3, 3), wind=0.7),
                P(hip=(1, 2), lean=4, fh=(5, 7), bh=(2, 7), ff=(6, 2), bf=(-5, 1), wind=0.5)][i]
    if anim == "kneel":
        b = [0, 0, 1, 1][i % 4]
        return P(hip=(-1, 6), lean=3, chest=b, fh=(4, 9), bh=(3, 9), ff=(5, 0), bf=(-6, 0), head=(1, 1 + b), look=1)
    if anim == "sit":
        b = [0, 0, 1, 1][i % 4]
        return P(hip=(-2, 9), lean=1, chest=b, fh=(5, 6), bh=(3, 7), ff=(8, 0), bf=(5, 0), head=(0, b), look=1)
    if anim == "cast":
        b = i % 2
        return P(hip=(0, 0), lean=1, fh=(8, -9 - b), bh=(5, -4 + b), ff=(4, 0), bf=(-4, 0), wind=-0.5)
    return P()


# ---------------------------------------------------------------- drawing
def solve(c, p, W, H):
    """Joint positions in pixels."""
    k = c.get("tall", 1.0)
    leg, body, arm = 6.4 * k, 9.5 * k, 5.4 * k
    gx, gy = c.get("cx", W // 2 - 1), H - 2
    hip = (gx + p["hip"][0], gy - 12.3 * k + p["hip"][1])
    sh = (hip[0] + p["lean"], hip[1] - body + p["chest"])
    w = c.get("wide", 0)
    fs, bs = (sh[0] + 2.4 + w * 0.5, sh[1] + 1.6), (sh[0] - 3.0 - w * 0.5, sh[1] + 1.8)
    j = dict(hip=hip, sh=sh, fs=fs, bs=bs)
    j["head"] = (sh[0] + 0.8 + p["head"][0], sh[1] - 5.6 + p["head"][1])
    for a, s, h, bend in (("f", fs, p["fh"], 1), ("b", bs, p["bh"], 1)):
        j[a + "e"], j[a + "h"] = joint(s, (s[0] + h[0] * k, s[1] + h[1] * k), arm, arm, bend)
    for a, ox, f in (("f", 1.4 + w * 0.3, p["ff"]), ("b", -1.6 - w * 0.3, p["bf"])):
        top = (hip[0] + ox, hip[1])
        foot = (gx + f[0], gy - f[1])
        j[a + "k"], j[a + "f"] = joint(top, foot, leg, leg, -1)
        j[a + "t"] = top
    return j


def bone(d, a, b, w, col):
    d.line([a, b], fill=col, width=w)
    r = (w - 1) / 2.0
    for q in (a, b):
        d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=col)


def leg(d, c, j, s, far):
    k = 0.72 if far else 1.0
    pants, boot = mul(c["pants"], k), mul(c["boots"], k)
    w = 4 + c.get("wide", 0) // 3
    bone(d, j[s + "t"], j[s + "k"], w, pants)
    bone(d, j[s + "k"], j[s + "f"], w - 1, pants)
    kx, ky = j[s + "k"]
    fx, fy = j[s + "f"]
    mx, my = kx + (fx - kx) * 0.45, ky + (fy - ky) * 0.45
    bone(d, (mx, my), (fx, fy - 0.5), w - 1, boot)
    d.rectangle([round(fx) - 1, round(fy) - 1, round(fx) + 3, round(fy) + 0], fill=boot)
    d.line([round(mx) - 1, round(my), round(mx) + 1, round(my)], fill=mul(boot, 1.45))


def arm(d, c, j, s, far):
    k = 0.72 if far else 1.0
    sl, sk = mul(c["sleeve"], k), mul(c["skin"], 0.86 if far else 1.0)
    w = 3 + c.get("wide", 0) // 3
    bone(d, j[s + "s"], j[s + "e"], w + (0 if far else 0), sl)
    ex, ey = j[s + "e"]
    hx, hy = j[s + "h"]
    wrap = mul(c.get("wrap", c["sleeve"]), k)
    bone(d, (ex, ey), (ex + (hx - ex) * 0.75, ey + (hy - ey) * 0.75), w, wrap)
    if not far:
        d.point((round(j[s + "s"][0]), round(j[s + "s"][1] - 1)), fill=mul(sl, 1.3))
    x, y = round(hx), round(hy)
    d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=sk)


def torso(d, c, j, p):
    w = c.get("wide", 0)
    sx, sy = j["sh"]
    hx, hy = j["hip"]
    top, dk, hi = c["top"], mul(c["top"], 0.72), mul(c["top"], 1.25)
    L, R = 4.6 + w * 0.5, 4.0 + w * 0.5
    if c.get("robe"):
        gy = j["bf"][1] if j["bf"][1] > j["ff"][1] else j["ff"][1]
        sway = -p["wind"] * 2
        d.polygon([(sx - L, sy), (sx + R, sy), (hx + 5 + w * 0.5, hy), (hx + 7 + sway, gy + 1), (hx - 7 + sway, gy + 1), (hx - 5 - w * 0.5, hy)], fill=top)
        d.polygon([(sx - L, sy), (sx - L + 3, sy), (hx - 2, hy), (hx - 4 + sway, gy + 1), (hx - 7 + sway, gy + 1), (hx - 5 - w * 0.5, hy)], fill=dk)
        d.line([hx + 2, hy + 2, hx + 3 + sway, gy], fill=dk)
        d.line([hx - 7 + sway, gy + 1, hx + 7 + sway, gy + 1], fill=c.get("trim", hi))
    else:
        d.polygon([(sx - L, sy), (sx + R, sy), (hx + 4 + w * 0.4, hy + 1), (hx - 4 - w * 0.4, hy + 1)], fill=top)
        d.polygon([(sx - L, sy), (sx - L + 3, sy), (hx - 1.5, hy + 1), (hx - 4 - w * 0.4, hy + 1)], fill=dk)
        # tunic skirt
        sw = -p["wind"] * 1.5
        d.polygon([(hx - 4 - w * 0.4, hy), (hx + 4 + w * 0.4, hy), (hx + 5 + w * 0.4 + sw, hy + 4), (hx - 5 - w * 0.4 + sw, hy + 4)], fill=top)
        d.line([hx - 5 - w * 0.4 + sw, hy + 4, hx + 5 + w * 0.4 + sw, hy + 4], fill=c.get("trim", dk))
        d.line([hx - 4 - w * 0.4, hy + 1, hx - 5 - w * 0.4 + sw, hy + 4], fill=dk)
    d.line([sx - 1, sy + 1, sx + R - 1, sy + 1], fill=hi)
    belt = c.get("belt")
    if belt:
        d.line([hx - 4 - w * 0.4, hy, hx + 4 + w * 0.4, hy], fill=belt, width=2)
        d.point((round(hx + 1), round(hy)), fill=C("f2cf6b"))
    if c.get("strap"):
        d.line([sx - 3, sy + 1, hx + 3, hy - 1], fill=c["strap"])
    if c.get("apron"):
        d.polygon([(sx, sy + 3), (sx + R, sy + 3), (hx + 5, hy + 7), (hx - 1, hy + 7)], fill=c["apron"])


def scarf(d, c, j, p, i):
    col = c.get("scarf")
    if not col:
        return
    sx, sy = j["sh"]
    x, y = sx - 3, sy
    w = p["wind"]
    pts = [(x, y)]
    for k in range(1, 7):
        x -= 1.0 + 1.0 * max(0.0, abs(w))
        y += (1.5 * (1 - min(1.0, abs(w)))) - (1.2 if w < 0 else 0.0) + math.sin(i * 1.7 + k * 1.2) * 0.8 * min(1.0, 0.3 + abs(w))
        pts.append((x, y))
    d.line(pts, fill=mul(col, 0.75), width=3)
    d.line(pts[:5], fill=col, width=2)


def head(d, c, j, p, anim, i):
    hx, hy = round(j["head"][0]), round(j["head"][1])
    skin, sdk = c["skin"], mul(c["skin"], 0.82)
    hair = c.get("hair")
    # neck
    d.rectangle([hx - 2, hy + 3, hx + 1, hy + 6], fill=sdk)
    if c.get("mark"):
        d.point((hx - 1, hy + 5), fill=c["mark"])
        d.point((hx - 2, hy + 4), fill=c["mark"])
    if hair and c.get("long"):
        s = -p["wind"] * 2
        d.polygon([(hx - 5, hy - 2), (hx - 1, hy - 2), (hx - 3 + s, hy + 9), (hx - 7 + s, hy + 8)], fill=mul(hair, 0.8))
    d.rounded_rectangle([hx - 4, hy - 5, hx + 5, hy + 4], 3, fill=skin)
    d.line([hx - 2, hy + 4, hx + 3, hy + 4], fill=sdk)
    d.point((hx - 1, hy + 1), fill=sdk)     # ear
    # face
    ey = hy + (1 if p["look"] else 0)
    closed = anim == "hurt" or (anim in ("idle", "talk") and i == 3 and c.get("blink", True))
    eye = c.get("eye", C("2a1c24"))
    for x in (hx + 1, hx + 4):
        if closed:
            d.point((x, ey), fill=mul(skin, 0.5))
        else:
            d.line([x, ey - 1, x, ey], fill=eye)
    if c.get("brow"):
        d.line([hx, ey - 3, hx + 1, ey - 2], fill=c["brow"])
        d.line([hx + 4, ey - 2, hx + 5, ey - 3], fill=c["brow"])
    if c.get("mask"):
        d.rectangle([hx - 3, hy + 1, hx + 5, hy + 4], fill=c["mask"])
        d.line([hx - 3, hy + 1, hx + 5, hy + 1], fill=mul(c["mask"], 1.3))
    elif anim == "talk" and i % 2:
        d.line([hx + 2, hy + 3, hx + 3, hy + 3], fill=C("7a2f3a"))
    beard = c.get("beard")
    if beard:
        n = c.get("beard_len", 3)
        d.polygon([(hx - 3, hy + 1), (hx + 5, hy + 1), (hx + 5, hy + 4), (hx + 2, hy + 4 + n), (hx - 2, hy + 3)], fill=beard)
        d.line([hx + 1, hy + 2, hx + 4, hy + 2], fill=mul(beard, 1.18))
        d.line([hx + 2, hy + 3, hx + 3, hy + 3], fill=mul(beard, 0.6))
    if hair and not c.get("bald") and not c.get("hood"):
        hd, hh = mul(hair, 0.72), mul(hair, 1.3)
        d.rounded_rectangle([hx - 5, hy - 7, hx + 5, hy - 3], 2, fill=hair)
        d.rectangle([hx - 5, hy - 4, hx - 3, hy + 1], fill=hair)
        d.line([hx - 5, hy - 2, hx - 5, hy + 1], fill=hd)
        w = p["wind"]
        # tufts
        covered = c.get("hat") or c.get("headscarf")
        for q in () if covered else ([(hx - 5, hy - 5), (hx - 8 - w, hy - 5 + (w < 0) * -2), (hx - 5, hy - 2)], [(hx - 4, hy - 7), (hx - 5 - w, hy - 9), (hx - 1, hy - 7)],
                  [(hx, hy - 7), (hx + 1 - w, hy - 9), (hx + 4, hy - 7)], [(hx + 1, hy - 4), (hx + 3, hy - 2), (hx + 4, hy - 4)], [(hx + 4, hy - 5), (hx + 6, hy - 3), (hx + 5, hy - 6)]):
            d.polygon(q, fill=hair)
        d.line([hx - 2, hy - 6, hx + 2, hy - 6], fill=hh)
    hood = c.get("hood")
    if hood:
        d.polygon([(hx - 6, hy + 5), (hx - 6, hy - 4), (hx - 3, hy - 8), (hx + 3, hy - 8), (hx + 6, hy - 4), (hx + 3, hy - 4), (hx, hy - 4), (hx - 2, hy), (hx - 2, hy + 5)], fill=hood)
        d.line([hx - 2, hy - 7, hx + 3, hy - 7], fill=mul(hood, 1.3))
        d.line([hx - 2, hy + 4, hx - 2, hy, ], fill=mul(hood, 0.6))
        d.polygon([(hx - 6, hy - 3), (hx - 9, hy - 1), (hx - 6, hy + 1)], fill=mul(hood, 0.8))
    hat = c.get("hat")
    if hat:
        d.ellipse([hx - 9, hy - 6, hx + 10, hy - 3], fill=hat)
        d.rounded_rectangle([hx - 4, hy - 10, hx + 5, hy - 5], 2, fill=mul(hat, 1.12))
        d.line([hx - 4, hy - 6, hx + 5, hy - 6], fill=c.get("band", mul(hat, 0.6)))
        d.line([hx - 7, hy - 3, hx + 8, hy - 3], fill=mul(hat, 0.65))
    if c.get("horns"):
        d.pieslice([hx - 6, hy - 9, hx + 6, hy + 3], 180, 360, fill=C("6a6476")); d.line([hx - 5, hy - 3, hx + 6, hy - 3], fill=C("c08a3a")); d.line([hx + 1, hy - 8, hx + 1, hy - 4], fill=C("9a94a8"))
        for s in (-1, 1): d.line([(hx + s * 5, hy - 5), (hx + s * 9, hy - 7), (hx + s * 9.5, hy - 11)], fill=C("e6dcc4"), width=2)
    if c.get("headscarf"):
        q = c["headscarf"]
        d.polygon([(hx - 5, hy + 2), (hx - 6, hy - 4), (hx - 2, hy - 8), (hx + 4, hy - 7), (hx + 5, hy - 4), (hx - 1, hy - 4), (hx - 3, hy + 2)], fill=q)
        d.line([hx - 2, hy - 6, hx + 3, hy - 6], fill=mul(q, 1.25))


def held(d, c, j, anim, i):
    """Weapon or tool in the front hand."""
    w = c.get("weapon")
    if not w:
        return
    x, y = j["fh"]
    ex, ey = j["fe"]
    a = math.atan2(y - ey, x - ex)
    if w == "dagger":
        a2 = a - 0.5 if anim != "idle" else a - 1.1
        d.line([x, y, x + math.cos(a2) * 8, y + math.sin(a2) * 8], fill=C("dfe6ef"), width=2)
        d.line([x, y, x + math.cos(a2) * 2, y + math.sin(a2) * 2], fill=C("6b4a30"), width=3)
    elif w == "sword":
        a2 = -1.25 if anim in ("idle", "run", "hurt", "kneel", "talk") else (-2.5 if anim == "windup" else (-1.7 if anim == "block" else a - 0.15))
        if anim == "kneel":
            return
        cx, cy = math.cos(a2), math.sin(a2)
        d.line([x, y, x + cx * 17, y + cy * 17], fill=C("8d99ac"), width=3); d.line([x, y, x + cx * 17, y + cy * 17], fill=C("e6edf6"), width=1)
        d.line([x + cx * 3 - cy * 3, y + cy * 3 + cx * 3, x + cx * 3 + cy * 3, y + cy * 3 - cx * 3], fill=C("d8b05a"), width=2)
    elif w in ("excalibur", "fire"):
        a2 = -1.25 if anim in ("idle", "run", "hurt", "talk") else (-2.5 if anim == "windup" else (-1.7 if anim == "block" else a - 0.15))
        if anim == "kneel": return
        cx, cy, L = math.cos(a2), math.sin(a2), 20
        if w == "fire":
            for q in range(4, L + 3, 2):
                r = 3.2 - abs(q - 11) * .12 + (i + q) % 3 * .5; fx, fy = x + cx * q, y + cy * q - ((i * 2 + q) % 4) * .6; d.ellipse([fx - r, fy - r, fx + r, fy + r], fill=C("e8542c") if q % 4 else C("ff9a3c"))
            d.line([x, y, x + cx * L, y + cy * L], fill=C("ffe08a"), width=2)
        else: d.line([x, y, x + cx * L, y + cy * L], fill=C("9fc8e8"), width=3); d.line([x, y, x + cx * L, y + cy * L], fill=C("ffffff"), width=1)
        d.line([x + cx * 3 - cy * 4, y + cy * 3 + cx * 4, x + cx * 3 + cy * 4, y + cy * 3 - cx * 4], fill=C("ffcf4a"), width=2)
    elif w == "hammer":
        a2 = 1.75 if anim in ("idle", "walk", "talk") else 0.5 if anim == "sit" else a - 0.2
        tx, ty = x + math.cos(a2) * 9, y + math.sin(a2) * 9; ux, uy = math.cos(a2), math.sin(a2)
        d.line([x, y, tx, ty], fill=C("8a5a34"), width=2)
        d.polygon([(tx - uy * 5 - ux * 2, ty + ux * 5 - uy * 2), (tx + uy * 5 - ux * 2, ty - ux * 5 - uy * 2), (tx + uy * 5 + ux * 2, ty - ux * 5 + uy * 2), (tx - uy * 5 + ux * 2, ty + ux * 5 + uy * 2)], fill=C("8d99ac"))
    elif w == "club":
        a2 = -1.05 if anim in ("idle", "run", "hurt") else (-2.3 if anim == "windup" else a - 0.35)
        tx, ty = x + math.cos(a2) * 13, y + math.sin(a2) * 13
        d.line([x, y, tx, ty], fill=C("7a5234"), width=3)
        d.ellipse([tx - 4, ty - 4, tx + 4, ty + 4], fill=C("8f6340"))
        for q in (0.4, 2.2, 4.1, 5.4):
            d.point((round(tx + math.cos(q) * 3), round(ty + math.sin(q) * 3)), fill=C("e6e2d8"))
    elif w == "staff":
        gy = max(j["ff"][1], j["bf"][1])
        up = 5 if anim == "cast" else 17
        d.line([x + 1, y - up, x, gy], fill=C("8a5f3a"), width=2)
        d.ellipse([x - 1, y - up - 3, x + 3, y - up + 1], fill=c.get("orb", C("a87a4c")))
    elif w == "bow":
        d.arc([x - 4, y - 9, x + 4, y + 9], -80, 80, fill=C("a8743f"), width=2)
        back = 5 if anim == "windup" else 0
        d.line([x + 1, y - 9, x - back, y, x + 1, y + 9], fill=C("e8e2d0"))
        if anim == "windup":
            d.line([x - back, y, x + 9, y], fill=C("d8c9a0"))


def person(c, anim, i, n, size):
    W, H = size
    p = pose(anim, i, n)
    if c.get("weapon") == "staff" and anim in ("idle", "talk", "walk"):
        p["fh"] = (9, 5 - p["chest"])
        if anim == "talk":
            p["bh"] = [(4, 4), (7, 2), (6, 1), (4, 4)][i % 4]
    elif c.get("weapon") == "club" and anim in ("idle", "run"):
        p["fh"] = (6, 4)
    j = solve(c, p, W, H)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cloak = c.get("cloak")
    if cloak:
        sx, sy = j["sh"]
        hx, hy = j["hip"]
        s = -p["wind"] * 5
        w = c.get("wide", 0) * 0.5
        d.polygon([(sx - 5 - w, sy), (sx + 3, sy), (hx - 1, hy + 6), (hx - 8 - w + s, hy + 8), (hx - 7 - w + s * 0.6, hy)], fill=mul(cloak, 0.8))
    if c.get("pack"):
        sx, sy = j["sh"]
        d.rounded_rectangle([sx - 11, sy, sx - 3, sy + 10], 2, fill=c["pack"])
        d.line([sx - 10, sy + 3, sx - 4, sy + 3], fill=mul(c["pack"], 0.65))
        d.rounded_rectangle([sx - 11, sy - 3, sx - 3, sy + 0], 1, fill=C("b9a37a"))
    if c.get("only") == "head":      # the upright head of a swimmer
        scarf(d, c, j, dict(p, wind=1.6), i); head(d, c, j, p, anim, i); sx, sy = j["sh"]
        d.rounded_rectangle([sx - 4, sy - 2, sx + 3, sy + 1], 1, fill=c["scarf"]); d.line([sx - 3, sy - 1, sx + 2, sy - 1], fill=mul(c["scarf"], 1.25))
        return outline(img)
    if c.get("only") != "body": scarf(d, c, j, p, i)
    arm(d, c, j, "b", True)
    leg(d, c, j, "b", True)
    leg(d, c, j, "f", False)
    torso(d, c, j, p)
    sx, sy = j["sh"]
    if c.get("only") != "body": head(d, c, j, p, anim, i)
    if c.get("scarf") and c.get("only") != "body":
        d.rounded_rectangle([sx - 4, sy - 2, sx + 4, sy + 1], 1, fill=c["scarf"])
        d.line([sx - 3, sy - 1, sx + 3, sy - 1], fill=mul(c["scarf"], 1.25))
    if c.get("fur"):
        w = c.get("wide", 0) * 0.5
        d.ellipse([sx - 7 - w, sy - 3, sx + 7 + w, sy + 4], fill=c["fur"])
        for q in range(-6 - int(w), 7 + int(w), 3):
            d.line([sx + q, sy + 2, sx + q - 1, sy + 5], fill=mul(c["fur"], 0.75))
            d.point((round(sx + q), round(sy - 1)), fill=mul(c["fur"], 1.3))
    if c.get("pendant"):
        d.line([sx - 1, sy + 1, sx + 1, sy + 4], fill=C("c9b26a"))
        d.rectangle([sx, sy + 4, sx + 2, sy + 6], fill=c["pendant"])
        d.point((round(sx + 1), round(sy + 4)), fill=C("ffffff"))
    held(d, c, j, anim, i)
    arm(d, c, j, "f", False)
    if c.get("arm_mark"):
        ex, ey = j["fe"]
        d.point((round(ex), round(ey)), fill=c["arm_mark"])
        d.point((round(ex) + 1, round(ey) - 1), fill=c["arm_mark"])
    if c.get("ropes"):
        for q in (3, 6):
            d.line([sx - 6 - c.get("wide", 0) * 0.5, sy + q, sx + 6 + c.get("wide", 0) * 0.5, sy + q + 1], fill=C("d8bd84"))
    img = outline(img)
    if anim == "hurt":
        img = tint(img, (255, 90, 90), 0.45 if i < 2 else 0.2)
    return img


# ---------------------------------------------------------------- costumes
SKIN = C("f6c79c")
MARK = C("7df0ff")
HERO = dict(skin=SKIN, hair=C("5a3626"), top=C("3a72c8"), trim=C("e9c46a"), sleeve=C("e8e0cf"), wrap=C("8a5a3a"), pants=C("4a4258"),
            boots=C("6b432c"), belt=C("5b3a28"), strap=C("5b3a28"), scarf=C("d8453e"), mark=MARK)
HERO_F = dict(HERO, hair=C("c98a3a"), long=True, top=C("b8437e"), scarf=C("3fb6a8"))
# the girl of the chase: silver hair, a dark jacket, a long orange scarf that flies behind her
RUNNER = dict(HERO, skin=C("e9b48c"), hair=C("cfd2e2"), long=True, top=C("2f4a58"), trim=C("7fb0a8"), sleeve=C("26343f"), wrap=C("e08a3c"), pants=C("33303f"), boots=C("8a5a3a"), belt=C("e08a3c"), strap=C("1f2a33"), scarf=C("f07a2c"))
PEOPLE = {
    "guide": dict(skin=C("e8b48a"), hair=C("d9d6cf"), beard=C("e4e1da"), beard_len=4, top=C("5d7f4a"), sleeve=C("cdbf9c"), wrap=C("cdbf9c"), pants=C("6a5540"),
                  boots=C("4f3726"), belt=C("4f3726"), cloak=C("7a5c3a"), hat=C("c9a35c"), band=C("a03c34"), pack=C("8a5f3c"), weapon="staff"),
    "wizard": dict(skin=C("d9c3bd"), hair=C("b9bccb"), beard=C("c9ccd9"), beard_len=8, top=C("4b3a86"), trim=C("e9c46a"), sleeve=C("5a479c"), wrap=C("5a479c"), pants=C("2e2550"),
                   boots=C("2a2140"), belt=C("e9c46a"), robe=True, hood=C("3b2d6e"), cloak=C("2e2360"), tall=1.12, weapon="staff", orb=C("ff5a6e"), pendant=C("ff3b52"), eye=C("ff5a6e"), blink=False),
    "bear_man": dict(skin=C("d99f74"), hair=C("4a2f22"), beard=C("5a3a2a"), beard_len=3, top=C("7a4a32"), sleeve=C("d99f74"), wrap=C("6b4a34"), pants=C("4b3a30"),
                     boots=C("3a2a22"), belt=C("2f221c"), fur=C("8a6242"), wide=6, tall=1.14, arm_mark=MARK),
    "rogue": dict(skin=C("d8a27c"), hood=C("4a4456"), mask=C("9a3036"), top=C("5a5468"), sleeve=C("44405a"), wrap=C("6b5140"), pants=C("35304a"),
                  boots=C("2c2430"), belt=C("8a5a34"), cloak=C("3c3648"), weapon="dagger", blink=False, brow=C("2a1c24")),
    "archer": dict(skin=C("e0ad86"), hood=C("4f6b3c"), mask=C("7a5a34"), top=C("6a5a3c"), sleeve=C("8a7a54"), wrap=C("5b4630"), pants=C("4a4434"),
                   boots=C("3a2c22"), belt=C("3a2c22"), pack=C("7a4a2c"), weapon="bow", blink=False),
    "brute": dict(skin=C("d09468"), bald=True, beard=C("7a3f26"), beard_len=3, top=C("7d3a34"), sleeve=C("d09468"), wrap=C("4f3a30"), pants=C("4a3d38"),
                  boots=C("2f2622"), belt=C("2a1f1c"), strap=C("2a1f1c"), wide=7, tall=1.12, weapon="club", brow=C("5a2f20"), blink=False),
    "captain": dict(skin=C("d39a72"), hair=C("2f2430"), beard=C("2f2430"), beard_len=2, top=C("4c5266"), trim=C("d8b05a"), sleeve=C("6a7288"), wrap=C("8a92a4"), pants=C("33303f"),
                    boots=C("231d28"), belt=C("d8b05a"), strap=C("2a2430"), cloak=C("9a2f38"), wide=6, tall=1.14, brow=C("2a1c24"), blink=False, weapon="sword"),
    "trainer": dict(skin=C("c98f66"), hair=C("9c9a98"), beard=C("aeaca8"), beard_len=2, top=C("6e3b34"), trim=C("b98a4c"), sleeve=C("c98f66"), wrap=C("4f3a30"), pants=C("3f3a44"),
                    boots=C("2f2622"), belt=C("b98a4c"), strap=C("3a2a22"), wide=5, tall=1.1, brow=C("6f6c6a"), scarf=C("4a4a58")),
    "elder": dict(skin=C("e4b38c"), bald=True, beard=C("f0eee8"), beard_len=9, top=C("8a6fa8"), trim=C("e9c46a"), sleeve=C("9a80b8"), wrap=C("9a80b8"), pants=C("4a3c5c"),
                  boots=C("4f3726"), belt=C("d8bd84"), robe=True, weapon="staff"),
    "villager": dict(skin=SKIN, hair=C("7a4a2c"), top=C("4f9a8f"), sleeve=C("e8e0cf"), wrap=C("e8e0cf"), pants=C("5c4a3a"), boots=C("4f3726"), belt=C("5b3a28")),
    "woman": dict(skin=SKIN, hair=C("8a4a2a"), long=True, top=C("b5653f"), trim=C("f0d9a8"), sleeve=C("efe3cc"), wrap=C("efe3cc"), pants=C("5c4a3a"), boots=C("4f3726"), belt=C("efe3cc"), robe=True, headscarf=C("d9b25a")),
    "upgrade_keeper": dict(skin=C("c98d62"), hair=C("3a2a26"), beard=C("3a2a26"), beard_len=2, top=C("a8893c"), sleeve=C("c98d62"), wrap=C("6b4a34"), pants=C("4a4258"),
                           boots=C("3a2a22"), belt=C("3a2a22"), apron=C("7a5438"), wide=3),
}
# the carpenter: a big man in a leather apron
PEOPLE["carpenter"] = dict(skin=C("d99a72"), hair=C("8a4a26"), beard=C("a45c30"), beard_len=2, wide=2, top=C("c9a15a"), trim=C("7a5230"), sleeve=C("d99a72"), wrap=C("6b4a36"), pants=C("4a5a6a"),
                           boots=C("4f3726"), belt=C("3a2a22"), strap=C("7a5230"))
# the blacksmith: bald, black beard, shoulders of a bull, an apron burnt through in places
PEOPLE["smith"] = dict(skin=C("b87850"), hair=C("b87850"), bald=True, beard=C("5c3428"), beard_len=2, wide=3, top=C("5a4a52"), trim=C("3a2f38"), sleeve=C("b87850"), wrap=C("3a2a26"), pants=C("4a3a34"),
                      boots=C("2c2220"), belt=C("c08a3a"), apron=C("6b4430"), weapon="hammer")
# the wolf's child: a big head, wild grey hair, somebody else's shirt, the mark on his arm
PEOPLE["wolfchild"] = dict(skin=C("e6b48c"), hair=C("8c93a6"), long=True, top=C("d8cdb4"), trim=C("a89a7c"), sleeve=C("e6b48c"), wrap=C("e6b48c"), pants=C("6a5a4a"), boots=C("e6b48c"), tall=0.66, arm_mark=MARK)
PEOPLE["pedlar"] = dict(skin=C("dda27a"), hair=C("6b3a24"), long=True, top=C("3f7f7a"), trim=C("e0b45a"), sleeve=C("e8dcc0"), wrap=C("8a5a3a"), pants=C("5a4038"), boots=C("4a3026"), belt=C("e0b45a"), pack=C("9a6a3c"), scarf=C("e0a43c"))
PEOPLE["pilgrim"] = dict(skin=C("d9a47c"), hair=C("d8d6d2"), beard=C("d8d6d2"), beard_len=5, top=C("8a7a5a"), sleeve=C("8a7a5a"), wrap=C("6a5a42"), pants=C("5a4a3a"), boots=C("4a3a2a"), robe=True, trim=C("6a5a42"), weapon="staff", orb=C("8a5f3a"))
# people one meets on the road
PEOPLE["carter"] = dict(skin=C("cf8f68"), hair=C("c9a35c"), beard=C("b98a48"), beard_len=2, wide=2, top=C("a8483c"), trim=C("e0c890"), sleeve=C("e8dcc0"), wrap=C("6b4a36"), pants=C("4a4a5c"), boots=C("3a2a24"), belt=C("3a2a24"), hat=C("d8b060"), band=C("5a3a2a"))
PEOPLE["granny"] = dict(skin=C("e0b08c"), hair=C("dcdad4"), long=True, top=C("6a6a9a"), trim=C("e8dcc0"), sleeve=C("8484b0"), wrap=C("8484b0"), pants=C("4a4058"), boots=C("3a2a30"), belt=C("e8dcc0"), robe=True, headscarf=C("c0504a"), tall=0.9)
# the necromancer's people: grey hoods, white masks
_CULT = dict(skin=C("e8e4ee"), hair=C("4a4458"), hood=C("4a4458"), top=C("3a3448"), trim=C("b45cff"), sleeve=C("4a4458"), wrap=C("2a2638"), pants=C("2a2638"), boots=C("1c1a26"), belt=C("8a6ac0"), robe=True, eye=C("b45cff"), blink=False)
PEOPLE["cultist"] = dict(_CULT, weapon="sword", cloak=C("2a2638"))
PEOPLE["acolyte"] = dict(_CULT, weapon="staff", orb=C("b45cff"), top=C("5a4a7c"), hood=C("6a5a90"))
PEOPLE["zealot"] = dict(_CULT, weapon="club", wide=7, tall=1.14, robe=False, sleeve=C("c9b8c0"), strap=C("8a6ac0"))
# the old warrior's daughter: a grown woman, a fighter like her father
PEOPLE["daughter"] = dict(skin=C("d79c72"), hair=C("2f2028"), long=True, top=C("6e3b34"), trim=C("b98a4c"), sleeve=C("efe3cc"), wrap=C("4f3a30"), pants=C("3f3a44"),
                          boots=C("2f2622"), belt=C("b98a4c"), strap=C("3a2a22"), scarf=C("4a4a58"))
PEOPLE["wizard_free"] = dict(PEOPLE["wizard"], pendant=None, eye=C("2a1c24"), orb=C("a87a4c"), weapon=None, blink=True)
PEOPLE["bear_man_tied"] = dict(PEOPLE["bear_man"], ropes=True)
HERO_ANIMS = {"idle": 4, "run": 8, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "punch": 4, "pickup": 4, "throw": 4, "transform_intro": 6,
              "claw_r": 5, "claw_l": 5, "claw_heavy": 6, "glide": 4, "block": 2, "kneel": 4, "bite": 5, "bite_hold": 2, "shell": 2, "shell_slam": 2, "swim": 6, "tread": 4, "hang": 4, "pull_up": 3, "scramble": 8,
              "sw_1": 4, "sw_2": 4, "sw_3": 4, "gs_1": 6, "gs_2": 6, "gs_heavy": 6, "spin": 7}
NPC_ANIMS = {"idle": 4, "talk": 4}
FOE_ANIMS = {"idle": 4, "run": 8, "windup": 3, "attack": 4, "hurt": 3}
# fighters of the night of fire (64x48, the same moves as the bandits)
PEOPLE["daughter_sword"] = dict(PEOPLE["daughter"], weapon="sword")
PEOPLE["daughter_excalibur"] = dict(PEOPLE["daughter"], weapon="excalibur")
PEOPLE["trainer_sword"] = dict(PEOPLE["trainer"], weapon="sword")
# the chief of all bandits: a horned helmet, a fur cloak, a burning sword, the shard on his neck
PEOPLE["chief"] = dict(skin=C("c98a62"), hair=C("7a2f22"), beard=C("9a3a26"), beard_len=4, top=C("2c2630"), trim=C("c08a3a"), sleeve=C("4a4050"), wrap=C("8a6a3a"), pants=C("2a2430"), boots=C("1f1a22"), belt=C("e0ac3c"), strap=C("5a2a24"),
                       cloak=C("6a2a26"), fur=C("8a6242"), wide=8, tall=1.16, brow=C("4a1c18"), blink=False, weapon="fire", horns=True, pendant=C("ff5a4a"))
# the necromancer: a tired thin man, grey before his time, glass on his belt
PEOPLE["necromancer"] = dict(skin=C("dcc6b4"), hair=C("9a96a6"), long=True, beard=C("8a8698"), beard_len=1, top=C("23202e"), trim=C("8a2f3a"), sleeve=C("2e2a3c"), wrap=C("4a4458"), pants=C("1f1c28"), boots=C("16141c"), belt=C("6ac8ff"),
                             robe=True, cloak=C("191722"), tall=1.1, weapon="staff", orb=C("6ac8ff"), eye=C("3a5a8a"))
EXTRA = {"carter": {"walk": 8}, "granny": {"walk": 8}, "necromancer": {"cast": 4, "hurt": 3, "walk": 8, "kneel": 4}, "chief": {"block": 2, "kneel": 4}, "wolfchild": {"sit": 4, "walk": 8}, "pedlar": {"sit": 4, "walk": 8}, "pilgrim": {"sit": 4}, "smith": {"sit": 4, "walk": 8, "work": 4}, "carpenter": {"sit": 4, "walk": 8}, "trainer": {"walk": 8}, "daughter": {"sit": 4, "walk": 8}, "captain": {"block": 2, "kneel": 4}, "guide": {"walk": 8, "sit": 4}, "wizard": {"cast": 4, "hurt": 3}, "wizard_free": {"kneel": 4, "sit": 4}, "bear_man": {"kneel": 4, "sit": 4, "walk": 8}, "bear_man_tied": {"sit": 4}, "woman": {"kneel": 4}}
HERO_SIZE, SIZE, FOE_SIZE = (40, 44), (48, 48), (64, 48)


def sheet(fn, n, size):
    s = Image.new("RGBA", (size[0] * n, size[1]), (0, 0, 0, 0))
    for i in range(n):
        s.alpha_composite(fn(i), (i * size[0], 0))
    return s


def save(img, rel):
    p = os.path.join(ROOT, "assets", "sprites", rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def main():
    from characters_v2 import sparkles
    count = 0
    for folder, c in (("human", HERO), ("human_female", HERO_F), ("runner", RUNNER)):
        for a, n in HERO_ANIMS.items():
            f = lambda i: sparkles(person(c, a, i, n, HERO_SIZE), i, n) if a == "transform_intro" else person(c, a, i, n, HERO_SIZE)
            if a == "shell":     # he turns his back to the enemy
                f = lambda i: person(c, a, i, n, HERO_SIZE).transpose(Image.FLIP_LEFT_RIGHT)
            if a == "swim":
                def f(i):
                    im = Image.new("RGBA", HERO_SIZE, (0, 0, 0, 0)); q = person(dict(c, only="body"), a, i, n, HERO_SIZE).transpose(Image.ROTATE_270)
                    im.alpha_composite(q.crop((0, 0, 40, 40)), (0, 7)); h = person(dict(c, only="head"), "idle", i % 4, 4, HERO_SIZE)
                    hb = h.crop((8, 0, 34, 26)); up = Image.new("RGBA", HERO_SIZE, (0, 0, 0, 0)); up.alpha_composite(hb.crop((0, 0, 22, 26)), (18, 7)); im.alpha_composite(up); return im
            if a == "shell_slam":     # falls flat on his back: the standing figure turned on its side
                def f(i):
                    im = Image.new("RGBA", HERO_SIZE, (0, 0, 0, 0)); q = person(c, a, i, n, HERO_SIZE).transpose(Image.ROTATE_90); b = q.getbbox()
                    im.alpha_composite(q.crop(b), (max(0, 20 - (b[2] - b[0]) // 2), 35 - (b[3] - b[1]))); return im
            save(sheet(f, n, HERO_SIZE), "%s/%s.png" % (folder, a))
            count += 1
    for name, c in PEOPLE.items():
        foe = name in ("cultist", "acolyte", "zealot", "rogue", "archer", "brute", "captain", "chief", "daughter_sword", "daughter_excalibur", "trainer_sword")
        anims = dict(FOE_ANIMS if foe else NPC_ANIMS)
        anims.update(EXTRA.get(name, {}))
        for a, n in anims.items():
            size = FOE_SIZE if foe else SIZE
            save(sheet(lambda i: person(c, a, i, n, size), n, size), "%s/%s/%s.png" % ("enemies" if foe else "npcs", name, a))
            count += 1
        # portrait for the dialogue box
        f = person(c, "idle", 0, 4, SIZE)
        j = solve(c, pose("idle", 0, 4), *SIZE)
        x, y = round(j["head"][0]), round(j["head"][1])
        save(f.crop((x - 12, y - 13, x + 14, y + 13)), "portraits/%s.png" % name)
    f = person(HERO, "idle", 0, 4, HERO_SIZE)
    j = solve(HERO, pose("idle", 0, 4), *HERO_SIZE)
    x, y = round(j["head"][0]), round(j["head"][1])
    save(f.crop((x - 12, y - 13, x + 14, y + 13)), "portraits/hero.png")
    print("people: %d sheets" % count)


if __name__ == "__main__":
    main()
