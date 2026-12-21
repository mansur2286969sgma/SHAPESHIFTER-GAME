#!/usr/bin/env python3
"""
Platforming trials (Hollow Knight / Silksong / Celeste style) for every level and the village.

Each trial is a closed room far above its level (so it never touches the level's own design),
reached through a portal near the level start (press interact). The room has a no-fly zone
(the Bird can't skip it), spikes on the floor, the trial's elements, a reward chest and an exit
portal. Room walls go under the level's "Terrain" node so they get the level's own tiles.

Re-running is safe: every node whose name starts with "Trial_" is removed first.
Usage: python3 tools/levels/build_trials.py
"""
import os
import re

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OY = -3200          # room top (world y)
H = 320             # room height (inside)
F = 280             # floor surface (local y)

EXT = {
    "tr_room": ("Script", "res://scripts/objects/trial_room.gd"),
    "tr_portal": ("Script", "res://scripts/objects/trial_portal.gd"),
    "tr_spikes": ("Script", "res://scripts/objects/spikes.gd"),
    "tr_chest": ("Script", "res://scripts/objects/trial_chest.gd"),
    "tr_ring": ("Script", "res://scripts/objects/grapple_ring.gd"),
    "tr_lantern": ("Script", "res://scripts/objects/pogo_lantern.gd"),
    "tr_spring": ("Script", "res://scripts/objects/spring_pad.gd"),
    "tr_crumble": ("Script", "res://scripts/objects/crumble_platform.gd"),
    "tr_crystal": ("Script", "res://scripts/objects/dash_crystal.gd"),
    "tr_spark": ("Script", "res://scripts/objects/spark.gd"),
    "tr_nofly": ("PackedScene", "res://scenes/objects/no_fly_zone.tscn"),
    "tr_sign": ("PackedScene", "res://scenes/objects/hint_sign.tscn"),
}

# ------------------------------------------------------------------ trial designs (local coords)
# block: (x0, y0, x1, y1) solid; objects: (kind, x, y, extra props)

def ring_run():
    return dict(id="hub_rings", W=920, pit=(140, 760), title="Trial: Ring Run",
                hint="RING RUN (Human)\nHook the rings with [K] and fly from ring to ring.\nDon't touch the spikes!",
                blocks=[], objs=[("ring", 200, 170), ("ring", 340, 165), ("ring", 480, 165), ("ring", 620, 165)])

def lantern_hop():
    return dict(id="forest_lanterns", W=900, pit=(130, 770), title="Trial: Lantern Hop",
                hint="LANTERN HOP\nIn the air hold DOWN and press [J] to strike down:\nbounce from lantern to lantern over the spikes!",
                blocks=[], objs=[("lantern", x, 220) for x in (200, 320, 440, 560, 680)])

def tiger_leaps():
    return dict(id="coast_tiger", W=960, pit=(130, 820), title="Trial: Tiger Leaps",
                hint="TIGER LEAPS (Tiger)\nThe Tiger can jump again in mid-air.\nJump, then jump again at the top!",
                blocks=[(272, F - 50, 328, F), (472, F - 90, 528, F), (662, F - 50, 718, F), (820, F - 110, 960, F)],
                objs=[("crumble", 400, F - 70, {"platform_size": "Vector2(44, 10)"})])

def crystal_dash():
    return dict(id="peak_crystals", W=980, pit=(130, 850), title="Trial: Crystal Dash",
                hint="CRYSTAL DASH (Fox)\nJump and dash [K]. Each green crystal gives the\nair dash back: dash, crystal, dash again!",
                blocks=[], objs=[("crystal", 360, 196), ("crystal", 600, 200)])

def crumble_climb():
    return dict(id="caves_crumble", W=940, pit=(130, 800), title="Trial: Crumbling Way",
                hint="CRUMBLING WAY\nThe stone ledges break after a moment: keep moving!\nThe spring throws you across.",
                blocks=[(470, F - 40, 510, F)],
                objs=[("crumble", 230, 240, {"platform_size": "Vector2(48, 10)"}), ("crumble", 360, 215, {"platform_size": "Vector2(48, 10)"}),
                      ("spring", 490, F - 40, {"angle_deg": "28.0", "launch_velocity": "620.0"}), ("lantern", 650, 170)])

def grand_trial():
    return dict(id="sky_grand", W=1300, pit=(140, 1120), title="Trial: Sky Gauntlet",
                hint="SKY GAUNTLET\nHuman: hook the rings to the island.\nThen Tiger: double jump, grab the crystal, jump again!",
                blocks=[(560, F - 20, 680, F), (772, F - 60, 828, F), (972, F - 90, 1028, F), (1120, F - 110, 1300, F)],
                objs=[("ring", 200, 170), ("ring", 340, 165), ("ring", 480, 165), ("crystal", 900, 150)],
                safe=[(560, 680)])

LEVELS = {
    "hub_village": (300, ring_run),
    "forest_level": (-80, lantern_hop),
    "coast_level": (-240, tiger_leaps),
    "level_3": (20, crystal_dash),
    "level_4": (20, crumble_climb),
    "level_5": (-110, grand_trial),
}

# ------------------------------------------------------------------ tscn editing

def strip_trials(s):
    parts = re.split(r'(?=^\[node )', s, flags=re.M)
    keep = []
    for p in parts:
        m = re.match(r'\[node name="([^"]+)"(?:[^\]]*?parent="([^"]+)")?', p)
        if m and (m.group(1).startswith("Trial_") or (m.group(2) and ("Trial_" in m.group(2)))):
            continue
        keep.append(p)
    s = "".join(keep)
    s = re.sub(r'\[ext_resource [^\]]*id="tr_[^"]+"\]\n', "", s)
    s = re.sub(r'\[sub_resource type="RectangleShape2D" id="RectangleShape2D_tr_[^"]+"\]\nsize = [^\n]+\n\n', "", s)
    return s

def V(x, y):
    return "Vector2(%s, %s)" % (round(x, 2), round(y, 2))

def build(level, entry_x, design):
    path = os.path.join(ROOT, "scenes", "levels", level + ".tscn")
    s = strip_trials(open(path).read())
    d = design()
    W = d["W"]
    ox = 0
    oy = OY
    tid = d["id"]
    subs = []
    nodes = []

    def block(name, x0, y0, x1, y1):
        sid = "RectangleShape2D_tr_%s_%s" % (tid, name)
        subs.append('[sub_resource type="RectangleShape2D" id="%s"]\nsize = %s\n' % (sid, V(x1 - x0, y1 - y0)))
        w, h = x1 - x0, y1 - y0
        nodes.append('[node name="Trial_%s" type="StaticBody2D" parent="Terrain"]\nposition = %s\ncollision_layer = 2\ncollision_mask = 5\n' % (name, V(ox + (x0 + x1) / 2, oy + (y0 + y1) / 2)))
        nodes.append('[node name="CollisionShape2D" type="CollisionShape2D" parent="Terrain/Trial_%s"]\nshape = SubResource("%s")\n' % (name, sid))
        nodes.append('[node name="ColorRect" type="ColorRect" parent="Terrain/Trial_%s"]\noffset_left = %s\noffset_top = %s\noffset_right = %s\noffset_bottom = %s\ncolor = Color(0.24, 0.22, 0.3, 1)\n' % (name, -w / 2, -h / 2, w / 2, h / 2))

    def obj(name, typ, script, x, y, props=None, instance=None):
        head = '[node name="Trial_%s" ' % name
        if instance:
            head += 'parent="TrialRoom_%s" instance=ExtResource("%s")]' % (tid, instance)
        else:
            head += 'type="%s" parent="TrialRoom_%s"]' % (typ, tid)
        body = "\nposition = %s\n" % V(ox + x, oy + y)
        if script:
            body += 'script = ExtResource("%s")\n' % script
        for k, v in (props or {}).items():
            body += "%s = %s\n" % (k, v)
        nodes.append(head + body)

    # room shell
    block("%s_floor" % tid, -20, F, W + 20, F + 60)
    block("%s_ceil" % tid, -20, -40, W + 20, 0)
    block("%s_wallL" % tid, -40, -40, 0, F + 60)
    block("%s_wallR" % tid, W, -40, W + 40, F + 60)
    for i, (x0, y0, x1, y1) in enumerate(d["blocks"]):
        block("%s_b%d" % (tid, i), x0, y0, x1, y1)

    # room node + contents
    nodes.append('[node name="TrialRoom_%s" type="Node2D" parent="."]\nscript = ExtResource("tr_room")\nbounds = Rect2(%s, %s, %s, %s)\n' % (tid, ox - 20, oy - 20, W + 40, H + 40))
    obj("NoFly_%s" % tid, None, None, W / 2, H / 2, {"zone_size": V(W, H)}, instance="tr_nofly")
    # spikes over the pit (skip solid blocks and safe islands)
    a, b = d["pit"]
    covered = [(x0, x1) for (x0, y0, x1, y1) in d["blocks"]] + d.get("safe", [])
    x = a
    n = 0
    while x < b:
        w = min(80, b - x)
        cx = x + w / 2
        if not any(c0 - 2 <= cx <= c1 + 2 for c0, c1 in covered):
            obj("Spikes_%s_%d" % (tid, n), "Area2D", "tr_spikes", cx, F, {"width": "%s.0" % int(w)})
            n += 1
        x += w
    kinds = {"ring": ("Node2D", "tr_ring"), "lantern": ("Area2D", "tr_lantern"), "spring": ("Area2D", "tr_spring"),
             "crumble": ("StaticBody2D", "tr_crumble"), "crystal": ("Area2D", "tr_crystal")}
    for i, o in enumerate(d["objs"]):
        kind, x, y = o[0], o[1], o[2]
        props = o[3] if len(o) > 3 else None
        typ, scr = kinds[kind]
        obj("%s_%s_%d" % (kind.capitalize(), tid, i), typ, scr, x, y, props)
    obj("Sign_%s" % tid, None, None, 70, F, {"hint_text": '"%s"' % d["hint"].replace("\n", "\\n"), "always_visible": "true"}, instance="tr_sign")
    obj("Chest_%s" % tid, "Area2D", "tr_chest", W - 90, F, {"trial_id": '"%s"' % tid, "tokens": "2", "title": '"Trial cleared!"'})
    # portals: entrance in the level, exit + arrival in the room
    nodes.append('[node name="Trial_Portal_%s" type="Area2D" parent="."]\nposition = %s\nscript = ExtResource("tr_portal")\ntarget_path = NodePath("../TrialRoom_%s/Trial_Arrive_%s")\nlabel_text = "%s"\ntrial_id = "%s"\n'
                 % (tid, V(entry_x, 340), tid, tid, d["title"], tid))
    obj("Arrive_%s" % tid, "Area2D", "tr_portal", 30, F, {"target_path": 'NodePath("../../Trial_Portal_%s")' % tid, "label_text": '"Leave the trial"', "is_exit": "true"})
    obj("Exit_%s" % tid, "Area2D", "tr_portal", W - 35, F, {"target_path": 'NodePath("../../Trial_Portal_%s")' % tid, "label_text": '"Leave the trial"', "is_exit": "true"})

    # Teasers on the main path, right after the start: a pogo lantern, a grapple ring and a dash
    # crystal in the air with sparks above them. Optional: they never block or gate anything.
    if level != "hub_village":
        def teaser(name, script, typ, x, y):
            nodes.append('[node name="Trial_Teaser_%s" type="%s" parent="."]\nposition = %s\nscript = ExtResource("%s")\n' % (name, typ, V(entry_x + x, y), script))
        teaser("Lantern", "tr_lantern", "Area2D", 150, 250)
        teaser("Ring", "tr_ring", "Node2D", 270, 205)
        teaser("Crystal", "tr_crystal", "Area2D", 390, 230)
        for k in range(5):
            teaser("Spark%d" % k, "tr_spark", "Area2D", 230 + k * 22, 150 - (k % 2) * 6)

    # write: ext resources after the last ext_resource, sub resources before first node
    ext = "".join('[ext_resource type="%s" path="%s" id="%s"]\n' % (t, p, i) for i, (t, p) in EXT.items())
    last_ext = list(re.finditer(r'^\[ext_resource [^\n]*\n', s, flags=re.M))[-1]
    s = s[:last_ext.end()] + ext + s[last_ext.end():]
    first_node = s.index("[node ")
    s = s[:first_node] + "\n".join(subs) + "\n" + s[first_node:]
    s = s.rstrip("\n") + "\n\n" + "\n".join(nodes)
    open(path, "w").write(s)
    print("%-14s trial %-16s W=%d  entry x=%d" % (level, tid, W, entry_x))


if __name__ == "__main__":
    for lv, (ex, design) in LEVELS.items():
        build(lv, ex, design)
