"""Generates scenes/levels/level_5.tscn ("Sky Ruins") from a compact layout.
Run: python3 tools/levels/build_sky.py
Route: Bird gap -> Bear wall -> Fox wind gap -> Tiger tower -> Fish sky-pool gate -> Mole dirt -> platforms -> Shadow arena.
"""
import os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "scenes", "levels", "level_5.tscn")

ext = [
    ("Script", "res://scripts/levels/sky_level.gd", "1_sky"),
    ("PackedScene", "res://scenes/player/player.tscn", "2_player"),
    ("PackedScene", "res://scenes/ui/hud.tscn", "3_hud"),
    ("PackedScene", "res://scenes/objects/checkpoint.tscn", "4_cp"),
    ("PackedScene", "res://scenes/objects/hint_sign.tscn", "5_sign"),
    ("PackedScene", "res://scenes/objects/water_zone.tscn", "6_water"),
    ("PackedScene", "res://scenes/objects/underwater_gate.tscn", "7_ugate"),
    ("PackedScene", "res://scenes/objects/gate_door.tscn", "8_gdoor"),
    ("PackedScene", "res://scenes/objects/climbable_wall.tscn", "9_climb"),
    ("PackedScene", "res://scenes/objects/breakable_wall.tscn", "12_bwall"),
    ("PackedScene", "res://scenes/objects/patrol_enemy.tscn", "13_enemy"),
    ("PackedScene", "res://scenes/objects/no_fly_zone.tscn", "14_nofly"),
    ("PackedScene", "res://scenes/objects/flying_enemy.tscn", "15_bat"),
    ("PackedScene", "res://scenes/objects/situation_trigger_zone.tscn", "16_trig"),
    ("PackedScene", "res://scenes/objects/collectible.tscn", "17_col"),
    ("PackedScene", "res://scenes/objects/goal_flag.tscn", "19_goal"),
    ("PackedScene", "res://scenes/objects/frog_enemy.tscn", "20_frog"),
    ("Script", "res://scripts/objects/dirt_field.gd", "21_dirt"),
    ("PackedScene", "res://scenes/objects/shadow_boss.tscn", "22_shadow"),
    ("Script", "res://scripts/objects/boss_arena.gd", "23_arena"),
    ("Script", "res://scripts/objects/bounce_mushroom.gd", "24_mush"),
    ("Script", "res://scripts/objects/moving_platform.gd", "25_mplat"),
    ("PackedScene", "res://scenes/objects/pickup_item.tscn", "26_item"),
    ("Script", "res://scripts/objects/updraft_zone.gd", "27_updraft"),
]

STONE = "Color(0.47, 0.44, 0.59, 1)"
# name, x0, y0(top), x1, y1(bottom)
terrain = [
    ("SkyCeiling", -360, -480, 5760, -440),
    ("LeftBound", -360, -480, -320, 700),
    ("RightBound", 5700, -480, 5760, 700),
    ("StartIsland", -320, 340, 420, 420),
    ("IslandB", 900, 300, 1500, 380),
    ("ArchB", 1170, -440, 1230, 204),
    ("IslandD", 1720, 300, 2300, 380),
    ("TowerE1", 2300, 60, 2900, 520),
    ("PillarE1", 2660, 12, 2700, 60),
    ("PoolFloor", 2900, 200, 3160, 520),
    ("TowerE2", 3160, 60, 3800, 520),
    ("DoorCeiling", 3188, -440, 3212, -36),
    ("DirtCeiling", 3452, -440, 3548, -36),
    ("IslandG", 3800, 200, 4250, 280),
    ("ArenaIsland", 4550, 200, 5700, 280),
]

lines, subs, body = [], [], []
V = lambda x, y: "Vector2(%g, %g)" % (x, y)

def node(name, typ=None, parent=".", instance=None, props=None):
    head = '[node name="%s"' % name
    if typ:
        head += ' type="%s"' % typ
    if parent is not None:
        head += ' parent="%s"' % parent
    if instance:
        head += ' instance=ExtResource("%s")' % instance
    body.append(head + "]")
    for k, v in (props or {}).items():
        body.append("%s = %s" % (k, v))
    body.append("")

body.append('[node name="SkyLevel" type="Node2D"]')
body.append('script = ExtResource("1_sky")')
for k, v in [("fall_death_y", "640.0"), ("camera_limit_left", "-360"), ("camera_limit_top", "-440"), ("camera_limit_right", "5760"), ("camera_limit_bottom", "600")]:
    body.append("%s = %s" % (k, v))
body.append("")

node("ParallaxBackground", "ParallaxBackground")
node("SkyLayer", "ParallaxLayer", "ParallaxBackground", props={"motion_scale": V(0, 0)})
node("Sky", "ColorRect", "ParallaxBackground/SkyLayer", props={"offset_left": "-800.0", "offset_top": "-900.0", "offset_right": "2800.0", "offset_bottom": "1200.0", "color": "Color(0.09, 0.06, 0.17, 1)"})
node("FarLayer", "ParallaxLayer", "ParallaxBackground", props={"motion_scale": V(0.2, 0.12)})
node("MidLayer", "ParallaxLayer", "ParallaxBackground", props={"motion_scale": V(0.4, 0.22)})

node("Terrain", "Node2D")
for name, x0, y0, x1, y1 in terrain:
    cx, cy, sw, sh = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    sid = "RectangleShape2D_" + name
    subs.append((sid, (sw, sh)))
    node(name, "StaticBody2D", "Terrain", props={"position": V(cx, cy), "collision_layer": "2", "collision_mask": "5"})
    node("CollisionShape2D", "CollisionShape2D", "Terrain/" + name, props={"shape": 'SubResource("%s")' % sid})
    node("ColorRect", "ColorRect", "Terrain/" + name, props={"offset_left": "%g" % (-sw / 2), "offset_top": "%g" % (-sh / 2), "offset_right": "%g" % (sw / 2), "offset_bottom": "%g" % (sh / 2), "color": STONE})

node("Dirt", "Node2D")
node("Dirt_Wall", "Node2D", "Dirt", props={"position": V(3500, 12), "script": 'ExtResource("21_dirt")', "field_size": V(96, 96)})

node("StartSpawn", "Marker2D", props={"position": V(-200, 316)})
node("Checkpoints", "Node2D")
for name, x, top, active in [("CP_Start", -200, 340, True), ("CP_B", 960, 300, False), ("CP_D", 1780, 300, False),
                             ("CP_Tower", 2360, 60, False), ("CP_Pool", 3260, 60, False), ("CP_G", 3860, 200, False),
                             ("CP_Arena", 4620, 200, False)]:
    props = {"position": V(x, top - 24)}
    if active:
        props["is_active"] = "true"
    node(name, None, "Checkpoints", "4_cp", props)

node("Hints", "Node2D")
hints = [
    ("Hint_Start", -60, 340, "Welcome to the Sky Ruins!\\nFalling into the clouds sends you back to the last checkpoint."),
    ("Hint_BirdGap", 340, 340, "A huge gap! Fly across as the Bird,\\nor glide [Space] as the Squirrel into the warm updraft."),
    ("Hint_Bear", 1080, 300, "A ruined wall: Bear smash [J]."),
    ("Hint_Wind", 1440, 300, "Storm winds: no flying!\\nFox dash [K] or Squirrel glide across."),
    ("Hint_Tower", 2180, 300, "The old tower: Tiger climbs [W].\\nThe wind keeps birds away."),
    ("Hint_Pool", 2830, 60, "A sky pool! Fish: hit the gate at the bottom\\nto open the door."),
    ("Hint_Dirt", 3390, 60, "Cloud dirt: dig through as the Mole."),
    ("Hint_Arena", 4660, 200, "The Shadow waits ahead.\\nThe icon over its head shows the only form that can hurt it!"),
]
for name, x, top, text in hints:
    node(name, None, "Hints", "5_sign", {"position": V(x, top - 20), "hint_text": '"%s"' % text})

node("Obstacles", "Node2D")
node("BearWall", None, "Obstacles", "12_bwall", {"position": V(1200, 252), "wall_size": V(24, 96)})
node("ClimbWall_Tower", None, "Obstacles", "9_climb", {"position": V(2286, 180), "wall_size": V(28, 240)})
node("PoolDoor", None, "Obstacles", "8_gdoor", {"position": V(3200, 12), "door_size": V(24, 96)})
node("Mushroom", "Area2D", "Obstacles", props={"position": V(4150, 200), "script": 'ExtResource("24_mush")'})
node("Platform_Gap", "AnimatableBody2D", "Obstacles", props={"position": V(4290, 206), "script": 'ExtResource("25_mplat")', "size": V(64, 12), "travel": V(220, 0), "period": "4.5"})

node("Zones", "Node2D")
node("NoFly_Wind", None, "Zones", "14_nofly", {"position": V(1610, -60), "zone_size": V(300, 760)})
node("NoFly_Tower", None, "Zones", "14_nofly", {"position": V(2110, -70), "zone_size": V(380, 740)})
node("NoFly_Pool", None, "Zones", "14_nofly", {"position": V(3040, -190), "zone_size": V(320, 500)})
node("Updraft_BirdGap", "Area2D", "Zones", props={"position": V(530, 200), "script": 'ExtResource("27_updraft")', "zone_size": V(90, 360)})
node("DeepWater_Pool", None, "Zones", "6_water", {"position": V(3030, 130), "is_deep": "true", "zone_size": V(260, 140)})
node("UnderwaterGate_Pool", None, "Zones", "7_ugate", {"position": V(3040, 180), "target_door_path": 'NodePath("../../Obstacles/PoolDoor")'})
node("Trigger_TigerTower", None, "Zones", "16_trig", {"position": V(2340, 40), "required_form_id": '"tiger"', "source_name": '"tiger_climb_ledge"'})

node("Enemies", "Node2D")
for name, x, top, dist in [("Enemy_B", 1380, 300, 60), ("Enemy_D", 2020, 300, 90), ("Enemy_E2", 3680, 60, 60), ("Enemy_G", 3980, 200, 80)]:
    node(name, None, "Enemies", "13_enemy", {"position": V(x, top - 14), "patrol_distance": "%g" % dist})
for name, x, y, dist in [("Bat_BirdGap", 660, 260, 120), ("Bat_Tower", 2560, -20, 90), ("Bat_Platforms", 4400, 110, 90)]:
    node(name, None, "Enemies", "15_bat", {"position": V(x, y), "patrol_distance": "%g" % dist})
for name, x, top in [("Frog_Start", 240, 340), ("Frog_E1", 2480, 60)]:
    node(name, None, "Enemies", "20_frog", {"position": V(x, top - 8)})

node("Collectibles", "Node2D")
for name, x, y in [("Collectible_BirdGap", 660, 160), ("Collectible_Wind", 1610, 238), ("Collectible_Pillar", 2680, -6),
                   ("Collectible_Pool", 3130, 186), ("Collectible_Dirt", 3524, 48), ("Collectible_Mushroom", 4150, 60)]:
    node(name, None, "Collectibles", "17_col", {"position": V(x, y)})

node("Items", "Node2D")
for name, x in [("Stone_Arena1", 4900), ("Stone_Arena2", 5560)]:
    node(name, None, "Items", "26_item", {"position": V(x, 192), "item_type": '"stone"', "item_name": '"Stone"',
         "item_color": "Color(0.55, 0.55, 0.62, 1)", "item_size": V(10, 8)})

node("Shadow", None, ".", "22_shadow", {"position": V(5320, 175), "arena_left": "4760.0", "arena_right": "5700.0"})
node("BossArena", "Area2D", ".", props={"position": V(4820, 140), "script": 'ExtResource("23_arena")', "boss_path": 'NodePath("../Shadow")',
     "goal_path": 'NodePath("../GoalFlag")', "gate_x": "4745.0", "gate_top": "-200.0", "gate_bottom": "200.0", "boss_title": '"SHADOW"', "gate_color": "Color(0.55, 0.3, 0.85, 0.8)", "boss_subtitle": '"The Stolen Light"'})
node("GoalFlag", None, ".", "19_goal", {"position": V(5640, 168)})
node("Player", None, ".", "2_player", {"position": V(-200, 316)})
node("HUD", None, ".", "3_hud")

lines.append('[gd_scene load_steps=%d format=3]' % (len(ext) + len(subs) + 1))
lines.append("")
for typ, path, eid in ext:
    lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, path, eid))
lines.append("")
for sid, (sw, sh) in subs:
    lines.append('[sub_resource type="RectangleShape2D" id="%s"]' % sid)
    lines.append("size = Vector2(%g, %g)" % (sw, sh))
    lines.append("")
lines.extend(body)
open(OUT, "w").write("\n".join(lines).rstrip() + "\n")
print("wrote", OUT, len(subs), "shapes")
