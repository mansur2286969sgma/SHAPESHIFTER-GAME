#!/usr/bin/env python3
"""
Procedural Pixel-Art Generator for Shapeshifter (Godot 4).
Generates all form spritesheets, enemies, NPCs, objects, tilesets, and parallax backgrounds
using the shared palette in assets/palette.json.
"""

import json
import math
import os
import sys
from PIL import Image, ImageDraw

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PALETTE_FILE = os.path.join(ROOT_DIR, "assets", "palette.json")

with open(PALETTE_FILE, "r", encoding="utf-8") as f:
    RAW_PAL = json.load(f)


def hex_rgba(hex_str, alpha=255):
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


P = {k: hex_rgba(v) for k, v in RAW_PAL.items()}
OUTLINE = P["outline"]


def ensure_dir(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)


def save_img(img, rel_path):
    full = os.path.join(ROOT_DIR, rel_path)
    ensure_dir(full)
    img.save(full, "PNG")


def draw_outlined_rect(draw, x0, y0, x1, y1, fill_col, outline_col=OUTLINE):
    draw.rectangle([x0, y0, x1, y1], fill=fill_col, outline=outline_col)


def draw_outlined_ellipse(draw, x0, y0, x1, y1, fill_col, outline_col=OUTLINE):
    draw.ellipse([x0, y0, x1, y1], fill=fill_col, outline=outline_col)


def draw_human_frame(draw, ox, oy, w, h, anim, i, total, female=False):
    bob = int(round(math.sin(i * math.tau / max(1, total)) * 1)) if anim in ("idle", "run") else 0
    if anim == "jump":
        bob = -2
    elif anim == "land":
        bob = 2

    shirt = P["shirt_pink"] if female else P["shirt_blue"]
    hair = P["hair_blonde"] if female else P["hair_brown"]
    skin = P["skin_light"] if anim != "hurt" else P["red"]

    # Legs
    leg_spread = int(round(math.sin(i * math.tau / max(1, total)) * 3)) if anim == "run" else 0
    draw_outlined_rect(draw, ox + 7 - leg_spread, oy + 22 + bob, ox + 11 - leg_spread, oy + 30, P["pants_navy"])
    draw_outlined_rect(draw, ox + 13 + leg_spread, oy + 22 + bob, ox + 17 + leg_spread, oy + 30, P["pants_navy"])

    # Torso
    draw_outlined_rect(draw, ox + 6, oy + 14 + bob, ox + 18, oy + 23 + bob, shirt)

    # Big Head (cartoon proportions)
    draw_outlined_rect(draw, ox + 5, oy + 3 + bob, ox + 19, oy + 15 + bob, skin)
    # Hair
    draw_outlined_rect(draw, ox + 5, oy + 2 + bob, ox + 19, oy + 6 + bob, hair)
    if female:
        draw_outlined_rect(draw, ox + 2, oy + 5 + bob, ox + 5, oy + 11 + bob, hair)

    # Eyes (facing right)
    draw.point((ox + 15, oy + 9 + bob), fill=OUTLINE)
    draw.point((ox + 15, oy + 10 + bob), fill=OUTLINE)

    # Arms / Action
    if anim in ("attack", "punch", "throw"):
        ext = 4 if i in (1, 2) else 1
        draw_outlined_rect(draw, ox + 16, oy + 15 + bob, ox + 20 + ext, oy + 19 + bob, skin)
        if ext > 1:
            draw.line([ox + 21, oy + 14 + bob, ox + 23, oy + 20 + bob], fill=P["gold"])
    else:
        draw_outlined_rect(draw, ox + 9, oy + 15 + bob, ox + 14, oy + 21 + bob, skin)

    if anim == "transform_intro":
        r = 4 + i * 2
        draw.ellipse([ox + 12 - r, oy + 16 - r, ox + 12 + r, oy + 16 + r], outline=P["gold"])


def draw_bear_frame(draw, ox, oy, w, h, anim, i, total):
    bob = int(round(math.sin(i * math.tau / max(1, total)) * 1)) if anim in ("idle", "run", "push") else 0
    body_col = P["red"] if anim == "hurt" else P["bear_brown"]

    # Hind & Front legs
    step = int(round(math.sin(i * math.tau / max(1, total)) * 3)) if anim in ("run", "push") else 0
    draw_outlined_rect(draw, ox + 7 - step, oy + 26, ox + 14 - step, oy + 34, P["bear_dark"])
    draw_outlined_rect(draw, ox + 24 + step, oy + 26, ox + 31 + step, oy + 34, P["bear_dark"])

    # Round bulky body
    draw_outlined_ellipse(draw, ox + 4, oy + 8 + bob, ox + 32, oy + 30 + bob, body_col)
    draw.ellipse([ox + 10, oy + 14 + bob, ox + 26, oy + 27 + bob], fill=P["bear_tan"])

    # Big head & round ears
    draw_outlined_ellipse(draw, ox + 18, oy + 3 + bob, ox + 24, oy + 9 + bob, P["bear_dark"])
    draw_outlined_ellipse(draw, ox + 20, oy + 5 + bob, ox + 36, oy + 21 + bob, body_col)
    draw_outlined_rect(draw, ox + 31, oy + 11 + bob, ox + 38, oy + 17 + bob, P["bear_tan"])
    draw.point((ox + 37, oy + 12 + bob), fill=OUTLINE)
    draw.point((ox + 30, oy + 10 + bob), fill=OUTLINE)

    if anim in ("attack", "smash") and i in (1, 2, 3):
        draw.arc([ox + 26, oy + 2, ox + 39, oy + 33], -60, 70, fill=P["gold"], width=2)
    if anim == "transform_intro":
        r = 5 + i * 2
        draw.ellipse([ox + 20 - r, oy + 18 - r, ox + 20 + r, oy + 18 + r], outline=P["gold"])


def draw_fox_frame(draw, ox, oy, w, h, anim, i, total):
    bob = int(round(math.sin(i * math.tau / max(1, total)) * 1)) if anim in ("idle", "run") else 0
    col = P["red"] if anim == "hurt" else P["fox_orange"]
    stretch = 3 if anim == "dash" else 0

    # Fluffy tail with white tip
    draw_outlined_ellipse(draw, ox + 1, oy + 7 + bob, ox + 12, oy + 16 + bob, col)
    draw.ellipse([ox + 1, oy + 8 + bob, ox + 5, oy + 14 + bob], fill=P["white"])

    # Legs
    step = int(round(math.sin(i * math.tau / max(1, total)) * 3)) if anim == "run" else 0
    draw_outlined_rect(draw, ox + 10 - step, oy + 17, ox + 14 - step, oy + 22, P["fox_dark"])
    draw_outlined_rect(draw, ox + 20 + step, oy + 17, ox + 24 + step, oy + 22, P["fox_dark"])

    # Body & Head
    draw_outlined_rect(draw, ox + 8, oy + 10 + bob, ox + 24 + stretch, oy + 18 + bob, col)
    draw_outlined_rect(draw, ox + 19 + stretch, oy + 4 + bob, ox + 29 + stretch, oy + 14 + bob, col)
    # Pointed ears & white chest
    draw.polygon([(ox + 20 + stretch, oy + 4 + bob), (ox + 23 + stretch, oy + 1 + bob), (ox + 25 + stretch, oy + 4 + bob)], fill=col, outline=OUTLINE)
    draw.rectangle([ox + 21 + stretch, oy + 11 + bob, ox + 28 + stretch, oy + 14 + bob], fill=P["white"])
    draw.point((ox + 26 + stretch, oy + 8 + bob), fill=OUTLINE)

    if anim == "transform_intro":
        r = 4 + i * 2
        draw.ellipse([ox + 16 - r, oy + 12 - r, ox + 16 + r, oy + 12 + r], outline=P["gold"])


def draw_bird_frame(draw, ox, oy, w, h, anim, i, total):
    bob = int(round(math.sin(i * math.tau / max(1, total)) * 1))
    col = P["red"] if anim == "hurt" else P["bird_blue"]

    if anim == "dive":
        draw.polygon([(ox + 6, oy + 4), (ox + 18, oy + 4), (ox + 12, oy + 21)], fill=P["bird_yellow"], outline=OUTLINE)
        return

    # Round body & yellow belly
    draw_outlined_ellipse(draw, ox + 5, oy + 6 + bob, ox + 19, oy + 19 + bob, col)
    draw.ellipse([ox + 9, oy + 11 + bob, ox + 18, oy + 18 + bob], fill=P["bird_yellow"])

    # Beak & eye
    draw.polygon([(ox + 18, oy + 9 + bob), (ox + 22, oy + 11 + bob), (ox + 18, oy + 13 + bob)], fill=P["bird_yellow"], outline=OUTLINE)
    draw.point((ox + 16, oy + 9 + bob), fill=OUTLINE)

    # Flapping wing
    wing_y = oy + (3 if i % 2 == 0 else 12) + bob
    draw_outlined_ellipse(draw, ox + 7, wing_y, ox + 15, wing_y + 6, P["white"])

    if anim == "transform_intro":
        r = 3 + i * 2
        draw.ellipse([ox + 12 - r, oy + 12 - r, ox + 12 + r, oy + 12 + r], outline=P["gold"])


def draw_fish_frame(draw, ox, oy, w, h, anim, i, total):
    wag = int(round(math.sin(i * math.tau / max(1, total)) * 2))
    col = P["red"] if anim == "hurt" else P["fish_teal"]

    # Tail fin
    draw.polygon([(ox + 2, oy + 4 + wag), (ox + 9, oy + 8), (ox + 2, oy + 12 + wag)], fill=P["fish_dark"], outline=OUTLINE)
    # Streamlined body
    draw_outlined_ellipse(draw, ox + 7, oy + 3, ox + 25, oy + 13, col)
    # Eye
    draw.point((ox + 21, oy + 7), fill=OUTLINE)
    draw.point((ox + 22, oy + 7), fill=P["white"])

    if anim == "transform_intro":
        r = 3 + i * 2
        draw.ellipse([ox + 14 - r, oy + 8 - r, ox + 14 + r, oy + 8 + r], outline=P["gold"])


def draw_tiger_frame(draw, ox, oy, w, h, anim, i, total):
    bob = int(round(math.sin(i * math.tau / max(1, total)) * 1)) if anim in ("idle", "run", "climb") else 0
    col = P["red"] if anim == "hurt" else P["tiger_amber"]

    # Tail
    draw_outlined_rect(draw, ox + 2, oy + 10 + bob, ox + 9, oy + 14 + bob, col)

    # Legs
    step = int(round(math.sin(i * math.tau / max(1, total)) * 3)) if anim in ("run", "climb") else 0
    draw_outlined_rect(draw, ox + 10 - step, oy + 20, ox + 15 - step, oy + 26, col)
    draw_outlined_rect(draw, ox + 23 + step, oy + 20, ox + 28 + step, oy + 26, col)

    # Body with black stripes
    draw_outlined_rect(draw, ox + 8, oy + 10 + bob, ox + 28, oy + 21 + bob, col)
    for sx in (12, 16, 20):
        draw.line([ox + sx, oy + 11 + bob, ox + sx, oy + 18 + bob], fill=OUTLINE)

    # Big Head
    draw_outlined_rect(draw, ox + 22, oy + 4 + bob, ox + 33, oy + 15 + bob, col)
    draw.rectangle([ox + 27, oy + 10 + bob, ox + 32, oy + 14 + bob], fill=P["tiger_cream"])
    draw.point((ox + 30, oy + 7 + bob), fill=OUTLINE)

    if anim in ("attack", "cut") and i in (1, 2):
        draw.arc([ox + 24, oy + 2, ox + 35, oy + 24], -60, 60, fill=P["white"], width=2)
    if anim == "transform_intro":
        r = 4 + i * 2
        draw.ellipse([ox + 18 - r, oy + 14 - r, ox + 18 + r, oy + 14 + r], outline=P["gold"])


FORM_SPECS = {
    "human": ((24, 32), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "punch", "pickup", "throw", "transform_intro"], lambda d, ox, oy, w, h, a, i, t: draw_human_frame(d, ox, oy, w, h, a, i, t, False)),
    "human_female": ((24, 32), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "punch", "pickup", "throw", "transform_intro"], lambda d, ox, oy, w, h, a, i, t: draw_human_frame(d, ox, oy, w, h, a, i, t, True)),
    "bear": ((40, 36), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "smash", "push", "transform_intro"], draw_bear_frame),
    "fox": ((32, 24), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "dash", "transform_intro"], draw_fox_frame),
    "bird": ((24, 24), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "fly", "dive", "transform_intro"], draw_bird_frame),
    "fish": ((28, 16), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "swim", "flop", "transform_intro"], draw_fish_frame),
    "tiger": ((36, 28), ["idle", "run", "jump", "fall", "land", "attack", "hurt", "climb", "cut", "transform_intro"], draw_tiger_frame),
}

FRAME_COUNTS = {
    "idle": 4, "run": 6, "jump": 4, "fall": 4, "land": 4, "attack": 4, "hurt": 4,
    "punch": 4, "pickup": 4, "throw": 4, "smash": 5, "push": 4, "dash": 4,
    "fly": 6, "dive": 4, "swim": 6, "flop": 4, "climb": 4, "cut": 4, "transform_intro": 6,
}


def generate_forms():
    count = 0
    for fid, (fsize, anims, fn) in FORM_SPECS.items():
        fw, fh = fsize
        for anim in anims:
            n_frames = 4 if (fid in ("bird", "fish") and anim == "run") else FRAME_COUNTS.get(anim, 4)
            img = Image.new("RGBA", (fw * n_frames, fh), (0, 0, 0, 0))
            draw = ImageDraw.Draw(img)
            for i in range(n_frames):
                fn(draw, i * fw, 0, fw, fh, anim, i, n_frames)
            save_img(img, f"assets/sprites/{fid}/{anim}.png")
            count += 1
    return count


def generate_enemies_and_npcs():
    # Patrol Enemy (28x28)
    for anim, nf in [("idle", 4), ("run", 4), ("hurt", 3)]:
        img = Image.new("RGBA", (28 * nf, 28), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for i in range(nf):
            ox = i * 28
            bob = (i % 2) if anim == "run" else 0
            col = P["white"] if anim == "hurt" and i == 0 else P["red"]
            draw_outlined_rect(d, ox + 4, 6 + bob, ox + 24, 25, col)
            d.rectangle([ox + 15, 11 + bob, ox + 21, 15 + bob], fill=P["gold"])
            d.point((ox + 19, 13 + bob), fill=OUTLINE)
        save_img(img, f"assets/sprites/enemies/patrol_enemy/{anim}.png")

    # Dummy Target (28x48)
    for anim, nf in [("idle", 4), ("hurt", 3)]:
        img = Image.new("RGBA", (28 * nf, 48), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for i in range(nf):
            ox = i * 28
            col = P["white"] if anim == "hurt" and i == 0 else P["bear_tan"]
            draw_outlined_rect(d, ox + 11, 28, ox + 17, 46, P["bear_dark"])
            draw_outlined_rect(d, ox + 5, 8, ox + 23, 30, col)
            d.ellipse([ox + 9, 13, ox + 19, 23], outline=P["red"])
        save_img(img, f"assets/sprites/enemies/dummy_target/{anim}.png")

    # NPCs (24x32)
    for npc_id, shirt_col in [("villager", P["leaf_green"]), ("upgrade_keeper", P["gold"])]:
        img = Image.new("RGBA", (24 * 4, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for i in range(4):
            ox = i * 24
            bob = 1 if i == 2 else 0
            draw_outlined_rect(d, ox + 6, 15 + bob, ox + 18, 29, shirt_col)
            draw_outlined_rect(d, ox + 5, 4 + bob, ox + 19, 15 + bob, P["skin_light"])
            d.point((ox + 10, 9 + bob), fill=OUTLINE)
            d.point((ox + 15, 9 + bob), fill=OUTLINE)
        save_img(img, f"assets/sprites/npcs/{npc_id}/idle.png")


def generate_objects_and_tilesets():
    # Collectible gem (18x18)
    img = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(9, 1), (16, 9), (9, 16), (2, 9)], fill=P["fish_teal"], outline=OUTLINE)
    d.polygon([(9, 4), (13, 9), (9, 13), (5, 9)], fill=P["white"])
    save_img(img, "assets/sprites/objects/collectible.png")

    # Pickups
    img = Image.new("RGBA", (22, 6), (0, 0, 0, 0))
    draw_outlined_rect(ImageDraw.Draw(img), 1, 1, 20, 4, P["bear_brown"])
    save_img(img, "assets/sprites/objects/pickup_stick.png")

    img = Image.new("RGBA", (14, 12), (0, 0, 0, 0))
    draw_outlined_ellipse(ImageDraw.Draw(img), 1, 1, 12, 10, P["gray"])
    save_img(img, "assets/sprites/objects/pickup_stone.png")

    # Breakable wall (24x32)
    img = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 0, 0, 23, 31, P["fox_dark"])
    d.line([11, 2, 13, 15, 9, 29], fill=OUTLINE, width=2)
    save_img(img, "assets/sprites/objects/breakable_wall.png")

    # Heavy box (44x44)
    img = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 0, 0, 43, 43, P["bear_brown"])
    draw_outlined_rect(d, 5, 5, 38, 38, P["bear_dark"])
    d.line([5, 5, 38, 38], fill=P["bear_tan"], width=2)
    save_img(img, "assets/sprites/objects/heavy_box.png")

    # Climbable wall (28x32)
    img = Image.new("RGBA", (28, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 0, 0, 27, 31, P["forest_dark"])
    for y in range(4, 30, 8):
        draw_outlined_rect(d, 3, y, 24, y + 3, P["leaf_green"])
    save_img(img, "assets/sprites/objects/climbable_wall.png")

    # Cuttables
    img = Image.new("RGBA", (28, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_ellipse(d, 1, 2, 26, 34, P["forest_dark"])
    draw_outlined_ellipse(d, 5, 6, 22, 28, P["leaf_green"])
    save_img(img, "assets/sprites/objects/cuttable_bush.png")

    img = Image.new("RGBA", (12, 16), (0, 0, 0, 0))
    draw_outlined_rect(ImageDraw.Draw(img), 3, 0, 8, 15, P["bear_tan"])
    save_img(img, "assets/sprites/objects/cuttable_rope.png")

    img = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    draw_outlined_rect(ImageDraw.Draw(img), 1, 1, 26, 26, P["light_gray"])
    save_img(img, "assets/sprites/objects/cuttable_net.png")

    # Checkpoint (24x48) & Goal Flag (32x64)
    img = Image.new("RGBA", (24, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 9, 14, 14, 47, P["gray"])
    draw_outlined_ellipse(d, 5, 3, 18, 16, P["fish_teal"])
    save_img(img, "assets/sprites/objects/checkpoint.png")

    img = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 4, 4, 8, 63, P["light_gray"])
    d.polygon([(9, 5), (30, 14), (9, 24)], fill=P["gold"], outline=OUTLINE)
    save_img(img, "assets/sprites/objects/goal_flag.png")

    # Doors, Gates, Board, Sign, Reset Button, Water, Terrain, Hub House
    for name, col in [("door_unlocked", P["leaf_green"]), ("door_locked", P["dark_gray"])]:
        img = Image.new("RGBA", (56, 84), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        draw_outlined_rect(d, 2, 2, 53, 83, P["gray"])
        draw_outlined_rect(d, 8, 8, 47, 83, col)
        save_img(img, f"assets/sprites/objects/{name}.png")

    img = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    draw_outlined_ellipse(ImageDraw.Draw(img), 2, 2, 25, 25, P["fox_orange"])
    save_img(img, "assets/sprites/objects/underwater_gate.png")

    img = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
    draw_outlined_rect(ImageDraw.Draw(img), 1, 0, 22, 31, P["bird_blue"])
    save_img(img, "assets/sprites/objects/gate_door.png")

    img = Image.new("RGBA", (56, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 24, 24, 31, 47, P["bear_dark"])
    draw_outlined_rect(d, 2, 2, 53, 28, P["bear_brown"])
    save_img(img, "assets/sprites/objects/hub_board.png")

    img = Image.new("RGBA", (32, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 13, 16, 18, 35, P["bear_dark"])
    draw_outlined_rect(d, 2, 3, 29, 18, P["bear_tan"])
    save_img(img, "assets/sprites/objects/hint_sign.png")

    img = Image.new("RGBA", (24, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 2, 16, 21, 25, P["dark_gray"])
    draw_outlined_rect(d, 5, 6, 18, 16, P["bird_blue"])
    save_img(img, "assets/sprites/objects/reset_button.png")

    for wname, col in [("water_deep", P["shirt_blue"]), ("water_shallow", P["bird_blue"])]:
        img = Image.new("RGBA", (32, 32), col)
        d = ImageDraw.Draw(img)
        d.line([0, 2, 31, 2], fill=P["white"])
        save_img(img, f"assets/sprites/objects/{wname}.png")

    # Terrain tiles & Tilesets
    for tname, top_c, body_c in [("terrain_forest", P["leaf_green"], P["bear_dark"]), ("terrain_coast", P["gold"], P["dark_gray"])]:
        img = Image.new("RGBA", (32, 32), body_c)
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, 31, 6], fill=top_c, outline=OUTLINE)
        save_img(img, f"assets/sprites/objects/{tname}.png")

    for ts_name, top_c, body_c in [("forest_tileset", P["leaf_green"], P["bear_dark"]), ("coast_tileset", P["gold"], P["dark_gray"])]:
        img = Image.new("RGBA", (64, 64), body_c)
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, 63, 15], fill=top_c)
        save_img(img, f"assets/sprites/tilesets/{ts_name}.png")

    # Hub house (140x180)
    img = Image.new("RGBA", (140, 180), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_outlined_rect(d, 12, 48, 128, 178, P["bear_tan"])
    d.polygon([(2, 50), (70, 6), (138, 50)], fill=P["fox_dark"], outline=OUTLINE)
    draw_outlined_rect(d, 54, 118, 86, 178, P["bear_dark"])
    draw_outlined_rect(d, 26, 76, 50, 100, P["bird_yellow"])
    save_img(img, "assets/sprites/objects/hub_house.png")


def generate_backgrounds():
    # Forest: soft atmospheric dark-green sky, distant rolling hills/pines, soft mid-layer foliage
    img1 = Image.new("RGBA", (320, 240), (14, 24, 20, 255))
    d1 = ImageDraw.Draw(img1)
    for y in range(240):
        r = int(14 + (y / 240.0) * 8)
        g = int(22 + (y / 240.0) * 14)
        b = int(18 + (y / 240.0) * 10)
        d1.line([0, y, 319, y], fill=(r, g, b, 255))
    save_img(img1, "assets/backgrounds/forest/layer1.png")

    img2 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(img2)
    # Soft rolling hills & distant canopy silhouettes (low contrast)
    d2.polygon([(0, 240), (0, 145), (50, 130), (110, 142), (175, 125), (240, 140), (290, 128), (320, 145), (320, 240)], fill=(19, 34, 27, 255))
    for tx in [25, 85, 145, 210, 275]:
        d2.polygon([(tx, 145), (tx + 16, 102), (tx + 32, 145)], fill=(21, 38, 30, 255))
    save_img(img2, "assets/backgrounds/forest/layer2.png")

    img3 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(img3)
    d3.polygon([(0, 240), (0, 175), (70, 165), (150, 178), (230, 162), (320, 175), (320, 240)], fill=(24, 44, 34, 255))
    for tx in [45, 125, 195, 265]:
        d3.ellipse([tx, 140, tx + 38, 182], fill=(27, 49, 37, 255))
    save_img(img3, "assets/backgrounds/forest/layer3.png")

    # Coast: soft slate-blue maritime sky & distant horizon, muted sea cliffs, soft coastal rocks
    c1 = Image.new("RGBA", (320, 240), (24, 42, 58, 255))
    cd1 = ImageDraw.Draw(c1)
    for y in range(165):
        r = int(22 + (y / 165.0) * 14)
        g = int(38 + (y / 165.0) * 20)
        b = int(54 + (y / 165.0) * 24)
        cd1.line([0, y, 319, y], fill=(r, g, b, 255))
    cd1.rectangle([0, 165, 319, 239], fill=(18, 38, 56, 255))
    save_img(c1, "assets/backgrounds/coast/layer1.png")

    c2 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    cd2 = ImageDraw.Draw(c2)
    cd2.polygon([(15, 175), (45, 122), (95, 128), (125, 175)], fill=(28, 48, 66, 255))
    cd2.polygon([(185, 175), (215, 114), (275, 120), (305, 175)], fill=(26, 45, 62, 255))
    save_img(c2, "assets/backgrounds/coast/layer2.png")

    c3 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    cd3 = ImageDraw.Draw(c3)
    cd3.polygon([(0, 240), (0, 185), (80, 172), (140, 188), (220, 174), (320, 185), (320, 240)], fill=(24, 44, 60, 255))
    save_img(c3, "assets/backgrounds/coast/layer3.png")


def generate_peak_assets():
    """Level 3 "Peak": cold mountain sky, snowy rock terrain, and the Bat enemy."""
    # Sky: deep violet-blue to pale icy blue near the horizon
    p1 = Image.new("RGBA", (320, 240), (30, 32, 58, 255))
    pd1 = ImageDraw.Draw(p1)
    for y in range(240):
        t = y / 240.0
        pd1.line([0, y, 319, y], fill=(int(28 + t * 30), int(30 + t * 40), int(56 + t * 46), 255))
    # A few faint stars
    for (sx, sy) in [(18, 20), (64, 44), (110, 14), (157, 36), (203, 22), (251, 48), (296, 17), (85, 70), (232, 74)]:
        pd1.point((sx, sy), fill=(200, 210, 235, 255))
    save_img(p1, "assets/backgrounds/peak/layer1.png")

    # Far mountains with snowy tips
    p2 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    pd2 = ImageDraw.Draw(p2)
    peaks = [(0, 150), (40, 96), (85, 140), (135, 80), (190, 136), (240, 92), (290, 140), (320, 118)]
    pd2.polygon([(0, 240)] + peaks + [(320, 240)], fill=(44, 50, 82, 255))
    for (px, py) in [(40, 96), (135, 80), (240, 92)]:
        pd2.polygon([(px - 12, py + 16), (px, py), (px + 12, py + 16), (px + 4, py + 12), (px - 4, py + 14)], fill=(170, 182, 214, 255))
    save_img(p2, "assets/backgrounds/peak/layer2.png")

    # Near ridge
    p3 = Image.new("RGBA", (320, 240), (0, 0, 0, 0))
    pd3 = ImageDraw.Draw(p3)
    pd3.polygon([(0, 240), (0, 182), (60, 160), (120, 178), (180, 154), (250, 176), (320, 162), (320, 240)], fill=(52, 58, 88, 255))
    save_img(p3, "assets/backgrounds/peak/layer3.png")

    # Terrain tile: snow cap over grey rock (cap = top 7 rows, like the other terrains)
    img = Image.new("RGBA", (32, 32), P["dark_gray"])
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 31, 6], fill=P["white"], outline=OUTLINE)
    for (rx, ry) in [(5, 14), (19, 11), (26, 22), (10, 25)]:
        d.rectangle([rx, ry, rx + 2, ry + 1], fill=P["gray"])
    save_img(img, "assets/sprites/objects/terrain_peak.png")
    img = Image.new("RGBA", (64, 64), P["dark_gray"])
    ImageDraw.Draw(img).rectangle([0, 0, 63, 15], fill=P["white"])
    save_img(img, "assets/sprites/tilesets/peak_tileset.png")

    # Bat enemy (28x20): flapping wings
    for anim, nf in [("fly", 4), ("hurt", 3)]:
        img = Image.new("RGBA", (28 * nf, 20), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for i in range(nf):
            ox = i * 28
            body = P["white"] if anim == "hurt" and i == 0 else P["purple"]
            wing_up = (i % 2 == 0) if anim == "fly" else True
            wy = 3 if wing_up else 13
            d.polygon([(ox + 10, 9), (ox + 1, wy), (ox + 4, 12)], fill=P["dark_gray"], outline=OUTLINE)
            d.polygon([(ox + 18, 9), (ox + 27, wy), (ox + 24, 12)], fill=P["dark_gray"], outline=OUTLINE)
            draw_outlined_ellipse(d, ox + 8, 5, ox + 20, 16, body)
            d.point((ox + 11, 9), fill=P["gold"])
            d.point((ox + 16, 9), fill=P["gold"])
            d.point((ox + 10, 4), fill=OUTLINE)
            d.point((ox + 17, 4), fill=OUTLINE)
        save_img(img, f"assets/sprites/enemies/bat/{anim}.png")


if __name__ == "__main__":
    fc = generate_forms()
    generate_enemies_and_npcs()
    generate_objects_and_tilesets()
    generate_backgrounds()
    generate_peak_assets()
    # v2 art (current look) overrides the gray-box art above
    import subprocess
    here = os.path.dirname(os.path.abspath(__file__))
    for script, args in [("characters_v2.py", []), ("objects_v2.py", []), ("backgrounds_v2.py", ["clean"])]:
        subprocess.run([sys.executable, os.path.join(here, script)] + args, check=True)
    print(f"Generated {fc} form spritesheets + enemies, NPCs, objects, tilesets, and parallax backgrounds!")
