#!/usr/bin/env python3
"""The winged people and the eagle.
  enemies/birdman_white|black/<anim>.png   152x104, feet on the last row, wings open in the air, folded on the ground
  npcs/birdman_white|black/<anim>.png      48x48 for talking, wings folded; portraits
  eagle/<anim>.png                         92x72, the hero as an eagle
  objects: feather_white, feather_black, herbs, mortar, clouds, sky pillar, nest bed"""
import math, random
from PIL import Image, ImageDraw
from people import C, mul, outline, person, pose, solve, P, sheet, save, tint, SIZE, bone

W, H = 152, 104
BODY = (64, 56)
WHITE = dict(feather=C("f4f1e6"), tip=C("c8d0dc"), bone=C("d8c9a4"))
BLACK = dict(feather=C("34303f"), tip=C("6a5f86"), bone=C("4a4256"))
MEN = {
    "birdman_white": (dict(skin=C("e8bd94"), hair=C("efe9d6"), top=C("d9e4ea"), trim=C("e9c46a"), sleeve=C("e8bd94"), wrap=C("c9a35c"), pants=C("7f97b0"), boots=C("c9a35c"), belt=C("e9c46a"), strap=C("c9a35c"), eye=C("3a6a9a")), WHITE),
    "birdman_black": (dict(skin=C("c08e6c"), hair=C("201c28"), top=C("3c3548"), trim=C("a8323c"), sleeve=C("c08e6c"), wrap=C("2a2430"), pants=C("2c2836"), boots=C("1e1a26"), belt=C("a8323c"), strap=C("1e1a26"), eye=C("d8453e"), brow=C("201c28"), wide=2, tall=1.06, blink=False), BLACK),
}


def wing(d, root, spread, lift, c, far):
    """an open wing going back and up; spread = length, lift = degrees over the horizon"""
    k = .74 if far else 1.0
    a = math.radians(180 + lift); el = (root[0] + math.cos(a) * spread * .42, root[1] + math.sin(a) * spread * .42)
    b = math.radians(180 + lift - 24); tip = (el[0] + math.cos(b) * spread * .6, el[1] + math.sin(b) * spread * .6)
    # long feathers from the tip to the body
    n = 9
    for q in range(n):
        t = q / (n - 1); x = tip[0] + (root[0] - tip[0]) * t; y = tip[1] + (root[1] - tip[1]) * t - math.sin(t * math.pi) * 4
        ln = spread * (.56 - .3 * t); ang = math.radians(180 + lift - 24 - 58 - t * 34) if lift > -10 else math.radians(180 + lift - 70 - t * 24)
        e = (x + math.cos(ang) * ln, y - math.sin(ang) * ln if False else y + abs(math.sin(ang)) * ln)
        d.line([(x, y), e], fill=mul(c["tip"], k), width=5); d.line([(x, y), (x + (e[0] - x) * .72, y + (e[1] - y) * .72)], fill=mul(c["feather"], k * (.94 if q % 2 else 1.0)), width=5)
    d.line([root, el, tip], fill=mul(c["feather"], k * 1.02), width=7); d.line([root, el, tip], fill=mul(c["bone"], k), width=2)


def folded(d, root, c, far, size=1.0):
    k = .74 if far else 1.0; x, y = root
    for q in range(5):
        d.line([(x - 2 - q * 1.6 * size, y + 1 + q * 1.5), (x - 5 - q * 1.9 * size, y + (26 - q * 2.2) * size)], fill=mul(c["tip"] if q % 2 else c["feather"], k), width=3)
    d.polygon([(x + 1, y - 3), (x - 6 * size, y - 1), (x - 11 * size, y + 8 * size), (x - 5 * size, y + 13 * size), (x, y + 8)], fill=mul(c["feather"], k)); d.line([(x, y - 3), (x - 6 * size, y - 1), (x - 11 * size, y + 8 * size)], fill=mul(c["bone"], k), width=2)


FLAP = [38, 58, 30, -8, -30, 4]
ANIMS = {"idle": 4, "run": 8, "fly": 6, "windup": 3, "attack": 4, "dive": 2, "hurt": 3, "kneel": 4, "cast": 4, "grab": 2}


def man(name, anim, i, n):
    c, w = MEN[name]; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ox, oy = (W - BODY[0]) // 2, H - BODY[1]
    air = anim in ("fly", "dive", "grab"); pa = {"fly": "glide", "dive": "claw_heavy", "grab": "cast"}.get(anim, anim); pi = {"fly": i % 4, "dive": 2, "grab": i}.get(anim, i); pn = {"fly": 4, "dive": 6, "grab": 4}.get(anim, n)
    j = solve(c, pose(pa, pi, pn), *BODY); up = 14 if air else 0
    fr, br = (j["fs"][0] + ox - 3, j["fs"][1] + oy - up), (j["bs"][0] + ox - 1, j["bs"][1] + oy - up)
    far, near = Image.new("RGBA", (W, H), (0, 0, 0, 0)), Image.new("RGBA", (W, H), (0, 0, 0, 0)); df, dn = ImageDraw.Draw(far), ImageDraw.Draw(near)
    if anim in ("fly", "grab"): l = FLAP[(i * (1 if anim == "fly" else 3)) % 6]; wing(df, fr, 44, l + 10, w, True); wing(dn, br, 50, l, w, False)
    elif anim == "dive": wing(df, fr, 42, 26, w, True); wing(dn, br, 48, 14 + i * 4, w, False)
    elif anim in ("windup", "cast"): l = [30, 48, 56, 50][i % 4]; wing(df, fr, 38, l + 14, w, True); wing(dn, br, 44, l, w, False)
    elif anim == "attack": l = [40, 6, -14, 10][i]; wing(df, fr, 36, l + 12, w, True); wing(dn, br, 42, l, w, False)
    elif anim == "hurt": wing(df, fr, 34, 20, w, True); wing(dn, br, 38, 4, w, False)
    else: folded(df, fr, w, True); folded(dn, br, w, False)
    b = person(c, pa, pi, pn, BODY)
    im.alpha_composite(outline(far)); im.alpha_composite(outline(near)); im.alpha_composite(b, (ox, oy - up))
    return tint(im, (255, 90, 90), .4) if anim == "hurt" and i < 2 else im


def small(name, anim, i, n):
    c, w = MEN[name]; j = solve(c, pose(anim, i, n), *SIZE); im = Image.new("RGBA", SIZE, (0, 0, 0, 0)); near = Image.new("RGBA", SIZE, (0, 0, 0, 0)); far = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    folded(ImageDraw.Draw(far), (j["fs"][0] - 3, j["fs"][1]), w, True, .9); folded(ImageDraw.Draw(near), (j["bs"][0] - 1, j["bs"][1]), w, False, .95)
    im.alpha_composite(outline(far)); im.alpha_composite(outline(near)); im.alpha_composite(person(c, anim, i, n, SIZE)); return im


# ---------------------------------------------------------------- the eagle
EW, EH = 92, 72
E = dict(body=C("8a5a34"), dark=C("5e3a24"), light=C("b07a48"), head=C("f2e6cc"), beak=C("f2b03c"), leg=C("e0982c"), tip=C("3e2820"), mark=C("7df0ff"))


def ewing(d, root, l, far, ln=34):
    k = .74 if far else 1.0; a = math.radians(l); ux, uy = -math.cos(a) * .55, -math.sin(a)
    el = (root[0] + ux * ln * .45 - 2, root[1] + uy * ln * .45); tip = (el[0] + ux * ln * .6 - 5, el[1] + uy * ln * .55)
    for q in range(8):
        t = q / 7; x, y = tip[0] + (root[0] - tip[0]) * t, tip[1] + (root[1] - tip[1]) * t; L = 19 - 9 * t; s = 1 if l > 0 else -1
        ex, ey = x - L * (.95 - .2 * t), y + L * (.42 if l > 0 else .1) * (1 if l > 0 else 1)
        d.line([(x, y), (ex, ey)], fill=mul(E["tip"], k), width=4); d.line([(x, y), (x + (ex - x) * .62, y + (ey - y) * .62)], fill=mul(E["body"] if q % 2 else E["light"], k), width=4)
    d.line([root, el, tip], fill=mul(E["light"], k), width=5); d.line([root, el, tip], fill=mul(E["dark"], k), width=1)


def eagle(anim, i, n):
    im = Image.new("RGBA", (EW, EH), (0, 0, 0, 0)); ground = anim in ("idle", "run", "land"); by = 54 if ground else 42
    if anim == "idle": by += i in (1, 2)
    if anim == "run": by += -(i % 2) * 2
    if anim == "land": by += [4, 3, 1, 0][i]
    x = 52; layers = [Image.new("RGBA", (EW, EH), (0, 0, 0, 0)) for _ in range(3)]; f, b, w = (ImageDraw.Draw(q) for q in layers)
    flap = {"fly": [62, 40, 4, -38, -58, 10], "jump": [60, 20, -30, 10], "fall": [44, 50, 44, 38], "attack": [50, 60, 20, 10], "hurt": [40, 60, 30, 20], "transform_intro": [20, 40, 62, 50, 62, 40]}.get(anim)
    if anim == "dive":
        f.polygon([(18, 18), (44, 34), (40, 42), (24, 34)], fill=E["dark"]); b.polygon([(24, 24), (50, 34), (66, 50), (60, 54), (42, 46)], fill=E["body"]); b.polygon([(50, 40), (66, 50), (60, 54), (48, 47)], fill=E["light"])
        w.polygon([(14, 12), (30, 16), (52, 36), (48, 42), (28, 28)], fill=E["light"]); w.polygon([(14, 12), (22, 22), (34, 32), (28, 20)], fill=E["tip"]); b.ellipse([58, 44, 71, 57], fill=E["head"]); b.polygon([(67, 50), (76, 60), (67, 57)], fill=E["beak"]); b.point((65, 50), fill=C("201018")); b.point((66, 50), fill=C("201018"))
        for q in range(3): b.line([(50 + q * 4, 48 + q), (56 + q * 4, 57 + q)], fill=E["leg"], width=2)
        for q in layers: im.alpha_composite(outline(q))
        dd = ImageDraw.Draw(im)
        for q in range(4): dd.line([(12 + q * 9, 11 + (i + q) % 3 * 3), (18 + q * 9, 19 + (i + q) % 3 * 3)], fill=(255, 255, 255, 120))
        return im
    # tail, legs
    b.polygon([(x - 12, by - 2), (x - 28, by + (6 if ground else 1)), (x - 26, by + (11 if ground else 7)), (x - 10, by + 6)], fill=E["dark"]); b.line([(x - 26, by + (7 if ground else 3)), (x - 12, by + 2)], fill=E["head"], width=2)
    if anim == "attack":
        for q in (0, 6): b.line([(x + q, by + 6), (x + q + 9, by + 12)], fill=E["leg"], width=3); b.line([(x + q + 9, by + 12), (x + q + 13, by + 9)], fill=E["leg"], width=2); b.line([(x + q + 9, by + 12), (x + q + 13, by + 14)], fill=E["leg"], width=2)
    elif ground:
        s = [0, 3, 0, -3][i % 4] if anim == "run" else 0; fy = 70
        for q in (-2, 5): lx = x + q + (s if q < 0 else -s); b.line([(x + q, by + 6), (lx, fy - 1)], fill=E["leg"], width=3); b.line([(lx - 1, fy), (lx + 5, fy)], fill=E["leg"], width=2)
    else:
        for q in (-3, 2): b.line([(x + q, by + 6), (x + q - 6, by + 11)], fill=E["leg"], width=2)
    b.ellipse([x - 15, by - 8, x + 13, by + 9], fill=E["body"]); b.ellipse([x - 4, by - 3, x + 13, by + 9], fill=E["light"])
    for q in range(4): b.line([(x - 1 + q * 3, by + 1 + q % 2 * 3), (x + 1 + q * 3, by + 2 + q % 2 * 3)], fill=E["body"])
    pk = {"attack": [0, 5, 6, 2]}.get(anim, [0] * 8)[i]; hx, hy = x + 13 + pk, by - 11 + (pk // 2)
    b.polygon([(x + 3, by - 7), (hx - 5, hy - 2), (hx + 4, hy + 5), (x + 13, by + 2)], fill=E["head"]); b.ellipse([hx - 7, hy - 7, hx + 6, hy + 6], fill=E["head"]); b.polygon([(hx - 6, hy - 5), (hx - 11, hy - 6), (hx - 6, hy - 1)], fill=mul(E["head"], .85))
    b.polygon([(hx + 4, hy - 3), (hx + 11, hy - 1), (hx + 12, hy + 5), (hx + 8, hy + 3), (hx + 4, hy + 3)], fill=E["beak"]); b.line([(hx + 4, hy + 1), (hx + 8, hy + 1)], fill=mul(E["beak"], .7)); b.line([(hx, hy - 3), (hx + 4, hy - 2)], fill=E["dark"]); b.rectangle([hx + 1, hy - 1, hx + 2, hy], fill=C("201018") if anim != "hurt" else E["dark"])
    for q in ((x + 2, by + 1), (x + 5, by - 2), (x + 4, by + 4)): b.point(q, fill=E["mark"]); b.point((q[0] + 1, q[1]), fill=E["mark"])
    if flap: ewing(f, (x + 3, by - 5), flap[i] + 12, True, 32); ewing(w, (x - 1, by - 4), flap[i], False, 36)
    else:
        w.polygon([(x + 4, by - 6), (x - 8, by - 8), (x - 22, by + 3), (x - 26, by + 8), (x - 10, by + 5), (x + 2, by + 2)], fill=E["dark"]); w.line([(x + 3, by - 5), (x - 8, by - 7), (x - 21, by + 3)], fill=E["light"], width=2); w.line([(x - 4, by - 2), (x - 18, by + 5)], fill=E["body"], width=2)
    for q in layers: im.alpha_composite(outline(q))
    if anim == "hurt": im = tint(im, (255, 90, 90), .45 if i < 2 else .2)
    return im


def feather(c):
    im = Image.new("RGBA", (30, 14), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.polygon([(4, 10), (10, 4), (22, 2), (27, 4), (20, 9), (10, 11)], fill=c["feather"]); d.polygon([(20, 3), (27, 4), (20, 8)], fill=c["tip"]); d.line([(1, 12), (24, 5)], fill=c["bone"]); return outline(im)


def herb(k):
    im = Image.new("RGBA", (28, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im); g, gl = C("3f8a4a"), C("7fc06a")
    if k == "plantain":      # broad leaves
        for a in (-50, -20, 12, 42): x, y = 14 + math.sin(math.radians(a)) * 11, 28 - math.cos(math.radians(a)) * 17; d.line([(14, 28), (x, y)], fill=g, width=5); d.line([(14, 28), (x, y)], fill=gl)
        d.line([14, 27, 15, 5], fill=C("8a6a3a"), width=2)
    if k == "mint":
        for x, h in ((8, 14), (14, 21), (20, 15)):
            d.line([x, 28, x, 28 - h], fill=g)
            for y in range(28 - h, 27, 4): d.ellipse([x - 4, y - 1, x - 1, y + 2], fill=gl); d.ellipse([x + 1, y - 1, x + 4, y + 2], fill=g)
        for x, h in ((8, 14), (14, 21), (20, 15)): d.ellipse([x - 2, 25 - h, x + 2, 29 - h], fill=C("b8a0e8"))
    if k == "redleaf":
        for x, h, s in ((9, 12, -1), (15, 18, 1), (20, 11, 1)): d.line([14, 28, x, 28 - h], fill=C("6b4630")); d.polygon([(x, 28 - h - 6), (x + 5, 28 - h), (x, 28 - h + 4), (x - 5, 28 - h)], fill=C("d8584a")); d.line([x, 28 - h - 5, x, 28 - h + 3], fill=C("ffb08a"))
    if k == "sunflower":     # grows on the top of the mountain
        d.line([14, 28, 14, 13], fill=g, width=2); d.ellipse([15, 19, 21, 23], fill=gl)
        for q in range(8): a = q * math.pi / 4; d.line([(14, 10), (14 + math.cos(a) * 8, 10 + math.sin(a) * 8)], fill=C("ffd24a"), width=4)
        d.ellipse([10, 6, 18, 14], fill=C("fff0b0")); d.ellipse([12, 8, 16, 12], fill=C("ff9a3c"))
    if k == "moonshroom":    # in the dark of the cave
        for x, y, r in ((9, 17, 5), (18, 12, 7), (22, 22, 4)): d.rectangle([x - 1, y, x + 1, 28], fill=C("d8e0f0")); d.pieslice([x - r, y - r, x + r, y + r], 180, 360, fill=C("6ac8e8")); d.point((x - 2, y - 2), fill=C("e8ffff")); d.point((x + 2, y - 3), fill=C("e8ffff"))
    if k == "searoot":       # at the bottom of the sea
        for s in (-1, 0, 1):
            pts = [(14 + s * 4 + math.sin(y * .5 + s) * 2.5, y) for y in range(28, 5 + abs(s) * 5, -1)]; d.line(pts, fill=(C("c85a8a"), C("e88ab0"), C("a8447a"))[s + 1], width=3)
        d.ellipse([9, 24, 20, 29], fill=C("8a5a4a"))
    return outline(im)


def pot():
    im = Image.new("RGBA", (120, 84), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.ellipse([10, 20, 109, 82], fill=C("3a3a48")); d.rectangle([10, 24, 109, 50], fill=C("3a3a48")); d.pieslice([10, 18, 109, 82], 0, 180, fill=C("3a3a48")); d.arc([16, 26, 60, 76], 110, 190, fill=C("6a6c82"), width=3)
    d.ellipse([6, 10, 113, 34], fill=C("565870")); d.ellipse([12, 13, 107, 31], fill=C("16141e")); return outline(im)


def cloud(w, h, seed):
    r = random.Random(seed); im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); top = 12
    for x in range(8, w - 8, 9): q = r.randrange(8, 14); d.ellipse([x - q, top + 6 - q // 2, x + q, top + 10 + q], fill=C("c6d8ea"))
    for x in range(8, w - 8, 9): q = r.randrange(7, 12); d.ellipse([x - q, top - q // 2 + 2, x + q, top + q + 2], fill=C("eef5fb"))
    d.rectangle([4, top, w - 5, top + 5], fill=C("ffffff")); d.line([6, top - 1, w - 7, top - 1], fill=C("ffffff")); return im


def pillar(broken):
    im = Image.new("RGBA", (40, 120), (0, 0, 0, 0)); d = ImageDraw.Draw(im); a = C("e4dfd0"); t = 44 if broken else 6
    d.rectangle([8, t, 31, 112], fill=a); d.rectangle([24, t, 31, 112], fill=mul(a, .76))
    for x in (13, 19, 25): d.line([x, t, x, 112], fill=mul(a, .66))
    d.rectangle([3, 111, 36, 119], fill=mul(a, .92)); d.line([3, 111, 36, 111], fill=C("ffffff"))
    if broken: d.polygon([(8, t), (14, t - 7), (19, t + 2), (25, t - 5), (31, t + 1)], fill=a)
    else: d.rectangle([3, 0, 36, 7], fill=a); d.line([3, 0, 36, 0], fill=C("ffffff")); d.rectangle([5, 8, 34, 11], fill=C("d8b05a"))
    return outline(im)


if __name__ == "__main__":
    for name in MEN:
        for a, n in ANIMS.items(): save(sheet(lambda i: man(name, a, i, n), n, (W, H)), "enemies/%s/%s.png" % (name, a))
        for a, n in {"idle": 4, "talk": 4, "sit": 4, "kneel": 4, "walk": 8}.items(): save(sheet(lambda i: small(name, a, i, n), n, SIZE), "npcs/%s/%s.png" % (name, a))
        f = small(name, "idle", 0, 4); j = solve(MEN[name][0], pose("idle", 0, 4), *SIZE); x, y = round(j["head"][0]), round(j["head"][1]); save(f.crop((x - 12, y - 13, x + 14, y + 13)), "portraits/%s.png" % name)
    for a, n in {"idle": 4, "run": 4, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4, "fly": 6, "dive": 4, "transform_intro": 6}.items(): save(sheet(lambda i: eagle(a, i, n), n, (EW, EH)), "eagle/%s.png" % a)
    save(feather(WHITE), "objects/feather_white.png"); save(feather(BLACK), "objects/feather_black.png")
    for k in ("plantain", "mint", "redleaf", "sunflower", "moonshroom", "searoot"): save(herb(k), "objects/herb_%s.png" % k)
    save(pot(), "objects/brew_pot.png")
    for k, w in enumerate((72, 110, 160)): save(cloud(w, 40, k + 3), "objects/cloud_%d.png" % k)
    save(pillar(0), "objects/sky_pillar_0.png"); save(pillar(1), "objects/sky_pillar_1.png")
