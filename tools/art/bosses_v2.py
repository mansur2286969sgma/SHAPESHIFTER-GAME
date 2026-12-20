#!/usr/bin/env python3
"""
Pixel-art sprite sheets for the v11-v13 bosses (same outlined, moody style as the Yeti in objects_v2.py):
  Thornback the boar   assets/sprites/enemies/boar/{idle,scrape,run,dazed,hop}.png      (56x40 frames, faces right)
  Shelljaw the crab    assets/sprites/enemies/crab/{idle,walk,wind,snap,flipped}.png    (90x40 frames, faces right)
  Great Burrower worm  assets/sprites/enemies/worm/{head,head_stuck,segment}.png        (head 40x40 facing UP, segment 24x24)
Usage: python3 tools/art/bosses_v2.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from objects_v2 import C, OUT, new, outline, save  # noqa: E402


def sheet(frames):
    w, h = frames[0].size
    img = __import__("PIL.Image", fromlist=["Image"]).new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f, (i * w, 0))
    return img


# ------------------------------------------------------------------ Thornback (boar)
def boar_frame(i, anim):
    img, d = new(56, 40)
    hide, hide_dk, hide_hi = C(112, 78, 58), C(78, 52, 40), C(146, 106, 78)
    belly, snout, tusk = C(168, 128, 96), C(196, 146, 130), C(244, 236, 210)
    thorn, thorn_hi = C(84, 138, 64), C(140, 196, 96)
    hoof = C(48, 34, 30)
    bob, lean, legs, head_dn = 0, 0, [0, 0, 0, 0], 0
    if anim == "idle":
        bob = i % 2
    elif anim == "scrape":
        legs = [0, 0, 0, [-3, 2][i % 2]]
        head_dn = 2
        lean = -1
    elif anim == "run":
        ph = [(-3, 3, 3, -3), (0, 0, 0, 0), (3, -3, -3, 3), (0, 0, 0, 0)][i % 4]
        legs = list(ph)
        bob = [0, -1, 0, -1][i % 4]
        lean = 2
        head_dn = 2
    elif anim == "dazed":
        bob = 1
        head_dn = 3 + (i % 2)
    elif anim == "hop":
        legs = [2, 2, -2, -2] if i == 0 else [3, 3, -3, -3]
        bob = -2 if i == 1 else 0
    oy = bob
    # legs: back pair darker
    lx = [12, 20, 34, 42]
    for k, x in enumerate(lx):
        col = hide_dk if k in (0, 2) else hide
        x2 = x + legs[k]
        d.rectangle([x2, 28 + oy, x2 + 4, 36], fill=col)
        d.rectangle([x2 - 1, 36, x2 + 5, 38], fill=hoof)
    # body
    d.ellipse([6 + lean, 10 + oy, 46 + lean, 34 + oy], fill=hide)
    d.ellipse([10 + lean, 22 + oy, 42 + lean, 34 + oy], fill=belly)
    d.ellipse([8 + lean, 11 + oy, 40 + lean, 22 + oy], fill=hide_hi)
    d.ellipse([10 + lean, 14 + oy, 42 + lean, 28 + oy], fill=hide)
    # bristly tail
    d.line([6 + lean, 16 + oy, 2 + lean, 12 + oy], fill=hide_dk, width=2)
    # thorns along the back
    for k in range(7):
        x = 10 + lean + k * 5
        h = 7 + (k % 2) * 3 - abs(k - 3)
        d.polygon([(x, 14 + oy), (x + 5, 14 + oy), (x + 2, 14 + oy - h)], fill=thorn)
        d.line([x + 2, 13 + oy, x + 2, 15 + oy - h], fill=thorn_hi)
    # head
    hx, hy = 38 + lean, 12 + oy + head_dn
    d.ellipse([hx, hy, hx + 14, hy + 15], fill=hide)
    d.rectangle([hx + 10, hy + 6, hx + 17, hy + 13], fill=snout)
    d.rectangle([hx + 15, hy + 8, hx + 16, hy + 9], fill=hoof)
    d.rectangle([hx + 15, hy + 11, hx + 16, hy + 12], fill=hoof)
    d.polygon([(hx + 2, hy + 2), (hx + 6, hy - 4), (hx + 8, hy + 2)], fill=hide_dk)  # ear
    # tusk
    d.line([hx + 12, hy + 14, hx + 17, hy + 6], fill=tusk, width=2)
    # eye
    if anim == "dazed":
        d.line([hx + 6, hy + 4, hx + 9, hy + 7], fill=OUT)
        d.line([hx + 6, hy + 7, hx + 9, hy + 4], fill=OUT)
    else:
        eye = C(255, 90, 60) if anim in ("scrape", "run") else OUT
        d.rectangle([hx + 7, hy + 5, hx + 8, hy + 6], fill=eye)
    # dust kicked up while scraping
    if anim == "scrape":
        for k in range(3):
            d.point((4 + k * 3 + i * 2, 36 - k), fill=C(150, 128, 100))
    return outline(img)


# ------------------------------------------------------------------ Shelljaw (crab)
def crab_frame(i, anim):
    img, d = new(90, 40)
    shell, shell_dk, shell_hi = C(206, 76, 56), C(140, 42, 34), C(240, 128, 96)
    spot, leg, belly = C(160, 50, 40), C(170, 58, 44), C(244, 214, 170)
    claw, claw_hi = C(214, 84, 60), C(246, 150, 116)
    eye_w, eye_b = C(250, 246, 230), OUT
    cx = 40
    leg_ph = 0
    front_lift, front_open, front_push = 0, 3, 0
    if anim == "idle":
        front_open = 2 + (i % 2) * 2
    elif anim == "walk":
        leg_ph = i % 4
    elif anim == "wind":
        front_lift, front_open = -9, 7
    elif anim == "snap":
        front_push, front_open = 8, 0 if i == 0 else 1
    elif anim == "flipped":
        leg_ph = i % 4
    # legs (3 per side), animated alternately
    for side in (-1, 1):
        for k in range(3):
            bx = cx + side * (8 + k * 6)
            off = [0, 2, 0, -2][(leg_ph + k + (side > 0) * 2) % 4]
            kx, ky = bx + side * 7, 30 + off
            d.line([bx, 25, kx, ky], fill=leg, width=2)
            d.line([kx, ky, kx + side * 3, 38], fill=leg, width=2)
    # shell
    d.ellipse([cx - 20, 10, cx + 20, 32], fill=shell_dk)
    d.ellipse([cx - 20, 9, cx + 20, 29], fill=shell)
    d.ellipse([cx - 14, 10, cx + 10, 18], fill=shell_hi)
    for sx, sy in ((cx - 10, 20), (cx - 2, 22), (cx + 7, 19), (cx + 12, 24), (cx - 15, 24)):
        d.rectangle([sx, sy, sx + 2, sy + 1], fill=spot)
    d.line([cx - 16, 28, cx + 16, 28], fill=belly if anim == "flipped" else shell_dk)
    # eye stalks
    for side in (-1, 1):
        ex = cx + side * 6
        d.line([ex, 11, ex + side, 4], fill=shell_dk, width=2)
        d.ellipse([ex + side - 2, 1, ex + side + 2, 5], fill=eye_w)
        if anim == "flipped":
            d.point((ex + side, 3), fill=OUT)
            d.point((ex + side - 1, 2), fill=OUT)
        else:
            d.rectangle([ex + side + 1, 2, ex + side + 1, 3], fill=eye_b)
    # claws: back (left) small, front (right) big
    def draw_claw(base_x, base_y, side, size, lift, open_, push):
        tip_x = base_x + side * (6 + push)
        tip_y = base_y + lift
        d.line([base_x - side * 4, base_y + 2, tip_x, tip_y], fill=claw, width=3)
        d.ellipse([tip_x - size, tip_y - size, tip_x + size, tip_y + size], fill=claw)
        d.ellipse([tip_x - size + 1, tip_y - size + 1, tip_x, tip_y], fill=claw_hi)
        # pincer: top jaw opens upward
        d.polygon([(tip_x, tip_y - 2), (tip_x + side * (size + 7), tip_y - 3 - open_), (tip_x + side * size, tip_y)], fill=claw)
        d.polygon([(tip_x, tip_y + 1), (tip_x + side * (size + 6), tip_y + 3), (tip_x + side * size, tip_y + 2)], fill=shell_dk)
    draw_claw(cx - 20, 18, -1, 4, 0, 2, 0)
    draw_claw(cx + 20, 18, 1, 6, front_lift, front_open, front_push)
    return outline(img)


# ------------------------------------------------------------------ Great Burrower (worm)
def worm_head(stuck=False, mouth=0):
    """Head facing UP (the game rotates it along its path)."""
    img, d = new(40, 40)
    flesh, flesh_dk, flesh_hi = C(150, 92, 120), C(104, 58, 84), C(186, 128, 150)
    plate, plate_hi = C(120, 116, 150), C(168, 164, 196)
    mand = C(236, 222, 186)
    cx, cy = 20, 22
    d.ellipse([cx - 15, cy - 14, cx + 15, cy + 16], fill=flesh_dk)
    d.ellipse([cx - 15, cy - 15, cx + 15, cy + 14], fill=flesh)
    d.ellipse([cx - 10, cy - 12, cx + 4, cy - 2], fill=flesh_hi)
    # armored brow plates
    for k, (px, py) in enumerate(((cx - 10, cy - 8), (cx - 3, cy - 12), (cx + 5, cy - 8))):
        d.ellipse([px - 4, py - 3, px + 5, py + 4], fill=plate)
        d.line([px - 2, py - 2, px + 3, py - 2], fill=plate_hi)
    # mandibles (top = front)
    o = 2 + mouth * 3
    d.polygon([(cx - 6, cy - 13), (cx - 8 - o, cy - 22), (cx - 2, cy - 15)], fill=mand)
    d.polygon([(cx + 6, cy - 13), (cx + 8 + o, cy - 22), (cx + 2, cy - 15)], fill=mand)
    d.ellipse([cx - 4, cy - 15, cx + 4, cy - 10], fill=C(50, 20, 34))
    # eyes
    eye = C(200, 200, 214) if stuck else C(255, 214, 80)
    for side in (-1, 1):
        ex = cx + side * 8
        d.ellipse([ex - 2, cy - 4, ex + 2, cy], fill=eye)
        if stuck:
            d.line([ex - 2, cy - 4, ex + 2, cy], fill=OUT)
        else:
            d.point((ex, cy - 2), fill=OUT)
    # ring lines
    d.arc([cx - 13, cy - 4, cx + 13, cy + 14], 20, 160, fill=flesh_dk)
    return outline(img)


def worm_segment():
    img, d = new(24, 24)
    flesh, flesh_dk, flesh_hi, ring = C(150, 92, 120), C(104, 58, 84), C(186, 128, 150), C(84, 44, 66)
    d.ellipse([1, 1, 22, 22], fill=flesh_dk)
    d.ellipse([1, 0, 22, 20], fill=flesh)
    d.ellipse([4, 2, 13, 9], fill=flesh_hi)
    d.arc([2, 2, 21, 21], 200, 340, fill=ring)
    d.arc([2, 6, 21, 25], 200, 340, fill=ring)
    d.ellipse([8, 13, 15, 19], fill=C(204, 156, 140))
    return outline(img)


def main():
    for anim, nf in [("idle", 2), ("scrape", 2), ("run", 4), ("dazed", 2), ("hop", 2)]:
        save(sheet([boar_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/boar/%s.png" % anim)
    for anim, nf in [("idle", 2), ("walk", 4), ("wind", 1), ("snap", 2), ("flipped", 4)]:
        save(sheet([crab_frame(i, anim) for i in range(nf)]), "assets/sprites/enemies/crab/%s.png" % anim)
    save(sheet([worm_head(False, 0), worm_head(False, 1)]), "assets/sprites/enemies/worm/head.png")
    save(sheet([worm_head(True, 0), worm_head(True, 1)]), "assets/sprites/enemies/worm/head_stuck.png")
    save(worm_segment(), "assets/sprites/enemies/worm/segment.png")
    print("boss sprites written")


if __name__ == "__main__":
    main()
