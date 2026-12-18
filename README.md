# Shapeshifter (Godot 4)

A pixel-art 2D platformer about **shapeshifting**: switch between 7 forms (Human, Bear, Fox, Bird, Fish, Tiger, Mole) to get through four levels, find secrets, buy upgrades in the village and beat the Yeti on the Peak. Chaining transformations smartly refunds stamina.

## Play

Download the latest build from **[Releases](https://github.com/mansur2286969sgma/SHAPESHIFTER-GAME/releases)**: unzip and run `Shapeshifter.exe` (Windows) or `Shapeshifter.x86_64` (Linux). No install needed.

**Controls**: A/D move · Space jump · J attack · K special (dash / throw / turbo) · L bird dive · E pick up · hold Q form wheel · 1–4 quick forms · Esc pause. Gamepad works too; keys can be changed in **Settings**.

| Level | Highlights |
| :--- | :--- |
| 1. Forest | Human, Bear, Fox, Bird basics |
| 2. Coast | Fish and Tiger, water and ropes |
| 3. Peak | All forms, upgrade secrets, **Yeti boss** at the summit |
| 4. Caves | The **Mole** digs through soft dirt; flooded tunnels, shafts, a dirt maze |

Extras: 3-star rating per level, 12 achievements, 14 upgrades, sparks & stomps, chiptune music.

### Building the game yourself
`export_presets.cfg` has Windows and Linux presets. With the 4.7.2 export templates installed: **Project → Export → Export Project**, or from the command line:
```
godot --headless --export-release "Windows Desktop" builds/Shapeshifter.exe
```

---

## How to Open and Run

1. Open **Godot 4** (tested on Godot 4.7.2 Standard).
2. Click **Import** (or **Scan**), select the `D:\Godot\Directories\shapeshifter` folder (`project.godot`), and open the project.
3. Press **F5** (or click the **Play** button in the top-right) to launch from the **Main Menu** (`res://scenes/ui/main_menu.tscn`).
   - To run a specific level directly during editing, open `res://scenes/levels/forest_level.tscn` (or `hub_village.tscn` / `test_level.tscn`) and press **F6**.

---

## Input Actions (`project.godot`)

| Action | Keys | Description |
| :--- | :--- | :--- |
| `move_left` | `A`, `Left Arrow` | Move left |
| `move_right` | `D`, `Right Arrow` | Move right |
| `move_up` | `W`, `Up Arrow` | Fly upward (**Bird** form) |
| `move_down` | `S`, `Down Arrow` | Fly downward / land (**Bird** form) |
| `jump` | `Space` | Jump (variable height; also flies up as Bird) |
| `attack` | `J` | Attack (Human punch / Bear smash / Fox bite / Bird peck) |
| `dash` | `K` | Fox: Dash · Human: Throw held item (upgrade) · Fish: Turbo Swim underwater (upgrade) |
| `dive_attack` | `L` | Dive Attack (**Bird** form only, airborne: hold to aim, release to dive) |
| `interact` | `E` | Pick up / Drop item (**Human** form only) |
| `transform_1`..`4` | `1`..`4` | Transform into the form assigned to Quick Slot 1..4 |
| `form_wheel` | `Q` (hold) | Open Radial Wheel (slow-mo); hover + release to transform, or press `1–4` to assign slot |
| `pause` | `Escape` | Pause Menu (Resume / Return to Village / Main Menu) |
| `debug_unlock_all` | `F9` | Debug: unlock all levels immediately |
| `restart` | `R` | Reload the current scene |

---

## Recent Fixes & Changes

- **Collision shapes are no longer shared between instances.** Water zones, no-fly zones, climbable walls, ropes, etc. now use their own size (before, every instance silently used the size of the last one loaded, so hitboxes did not match the visuals).
- **Enemies hurt on touch** (1 HP, knockback, ~1 s blinking invulnerability). Fox dash, Bird dive and Fish turbo pass through safely. Tune `contact_damage` on `PatrolEnemy` and `hurt_invuln_duration` / `hurt_knockback` on the Player.
- **All 12 upgrades now work** (before they could be bought but did nothing):
  - Human — *Throw Item*: `K` throws the held Stick/Stone; *Sharp Eye*: nearby secrets & collectibles shimmer.
  - Bear — *Heavy Smash*: +2 smash damage, breaks walls with `requires_heavy_smash`; *Strong Push*: faster push, moves crates with `extra_heavy`.
  - Fox — *Double Dash*: two air dashes (one without it); *Dash Strike*: dash damages enemies (without it the dash passes through without damage).
  - Bird — *Soft Landing*: a dive that hits an enemy costs no HP; *Dive Break*: dive impact breaks breakable walls.
  - Fish — *Turbo Swim*: `K` underwater ramming burst; *Grate Breaker*: the burst breaks breakable walls.
  - Tiger — *Strong Claws*: +1 claw damage, cuts cuttables with `requires_strong_claws`; *Wall Run*: 60 % faster climbing, stronger wall-jumps.
- Fox dash / Bear smash / Human punch values are now read from the form resources (`fox_form.gd`, `bear_form.gd`, `human_form.gd`).
- Tiger: on the ground the wall is grabbed only with `W`, so a normal jump next to a wall is a normal jump.
- Hurt / transform / refund flashes are now visible on sprites (not only on the placeholder rectangle).
- `Engine.time_scale` is reset on restart / scene change (no more stuck slow-motion after pressing `R` during hit-stop).
- A picked-up Stick/Stone no longer stays visible on the ground; dropped items no longer land on the player's head.
- Terrain: grass/sand cap only on top (tall walls are no longer striped).
- Forest sets `current_level_id`, so *Return to Village* shows in the pause menu there too.
- Debug "[Form] Held: ..." label above the player is hidden (`show_debug_label` on the Player to turn it back on).
- Water & Climb room: the two-way climbing wall had a gap narrower than the Tiger; moved it so it can be climbed.

---

## v4: Mole, Caves, Yeti, Settings

- **Mole** form: push into soft dirt (left/right/down/up) to dig through it; [J] digs instantly. Upgrades: *Fast Dig*, *Rock Claws* (also cracks breakable walls). Dirt = `DirtField` (`scripts/objects/dirt_field.gd`) made of 24px cells.
- **Level 4 "Caves"** (`scenes/levels/level_4.tscn`, door in the village after the Peak).
- **Yeti boss** (`scripts/objects/yeti_boss.gd`) behind the Peak summit: ice armor breaks only under a Bear smash, then it's stunned and vulnerable. Charges, throws snowballs, slams the ground (jump the shockwaves). Goal appears after the fight; fainting resets it.
- **Settings** (main menu): music / SFX volume, fullscreen, reduce screen shake, key rebinding. Saved in `user://settings.cfg` (`scripts/autoloads/settings.gd`). **Gamepad**: stick/D-pad move, A jump, X attack, B special, Y pick up, LB form wheel, RB dive, Start pause.
- **Achievements** (12, toast popups, list in the main menu), death flash, first-time controls card, new sound effects.

---

## Fun Stuff (v3)

- **Music**: chiptune tracks for the menu, village, each level, combat and level complete (`assets/audio/music/*.ogg`, generated by `python tools/audio/generate_music.py`, needs numpy + ffmpeg; tweak tempo/key/chords in `TRACKS`). Music switches to the combat track when an enemy is close and back afterwards.
- **Stomp**: land on an enemy's head to damage it and bounce (hold Jump to bounce higher; Bear stomps for 2).
- **Sparks**: small glowing pickups along every level (`scripts/objects/spark.gd`, placed automatically on platforms). Each restores a bit of stamina; grab several in a row for a streak (rising pitch, bonus stamina).
- **Frog enemy** (`scenes/objects/frog_enemy.tscn`): hops toward you when you get close.
- **Bounce mushrooms & moving platforms** (`bounce_mushroom.gd`, `moving_platform.gd`), with a small playground above the village.
- **Star rating** at the end of a level: ★ finish, ★ all collectibles, ★ under the par time (`GameState.LEVEL_PAR_TIMES`). Best stars show on the village doors.
- Juice: camera looks ahead, sprites squash/stretch on jump & landing, afterimages while dashing/diving, enemy death bursts, animated menu background.

---

## Visual Style (v2)

All art is generated by Python scripts in `tools/art/` (needs Pillow):

```
python tools/art/generate_art.py          # everything (runs the v2 scripts at the end)
python tools/art/characters_v2.py         # the 6 forms + female human variant
python tools/art/objects_v2.py            # objects, enemies, NPCs, hub house
python tools/art/backgrounds_v2.py clean  # parallax layers + terrain tiles ("bright" = daytime variant)
```

- Night-time palette with moon, stars, layered silhouettes; sky is a full-screen layer, far/mid layers scroll with parallax.
- Ambient particles per level (`scripts/effects/ambient_fx.gd`): fireflies (Forest, Village), sea spray (Coast), snow (Peak).
- Zones are shown with animated effects (`scripts/effects/zone_fx.gd`) instead of coloured boxes: wind streaks = no flying, sparkles + dotted outline = free switching.
- Hint signs show a small text bubble when you walk up to them (tutorial signs have a bouncing "!").
- HUD: hearts, stamina bar, form icons in the quick slots, combo timer only while a combo window is open.
- Checkpoints are lanterns (dim until reached), enemies are thorn beetles and bats.

---

## Level 3: Peak

`res://scenes/levels/level_3.tscn` (script `scripts/levels/peak_level.gd`) — a snowy mountain climb that needs every form:

| Section | Solution |
| :--- | :--- |
| Sheer cliff | Tiger climbs the green wall (`W` + toward the wall) or Bird flies up |
| Strong-wind gap (no-fly, rock overhang above) | Fox jump + dash `K` |
| Cracked wall under an overhang | Bear smash `J` |
| Frozen lake (no-fly blizzard above) | Fish: hit the underwater gate to open the door, then leap out onto the bank |
| Snowy staircase with bats | Any form that jumps well |

**8 collectibles**: 3 on the main route, 5 behind upgrade secrets — steel wall (Bear *Heavy Smash*), chained nook (Tiger *Strong Claws*), underwater grate (Fish *Turbo Swim* + *Grate Breaker*), thin ice over a pit (Bird *Dive Break*), iron-bound crate used as a step to a high ledge (Bear *Strong Push*).

New object options used there: `BreakableWall.requires_heavy_smash / is_secret / use_sprite / tint`, `Cuttable.requires_strong_claws`, `HeavyBox.extra_heavy`.

### Bat enemy

`scenes/objects/flying_enemy.tscn`: flies on a wavy patrol, swoops at the player when close, hurts on touch, 2 HP. Easy prey for the Bird dive or a thrown Stick/Stone.

### Quality of life

- Transforming right next to a wall now slides you sideways a little if the bigger form would otherwise not fit (no more "CANNOT TRANSFORM: BLOCKED" when hugging a wall).
- A Fish swimming up out of deep water leaps out, so it can reach the bank.

---

## How the Bird Form Works

- **Free Flight (Slot 4)**: Small (`20x20`), fast, and light. In Bird form, gravity is disabled and the player can fly freely in all 8 directions (`W`/`A`/`S`/`D` or Arrows) with smooth acceleration and deceleration. Pressing `S` / `Down Arrow` lets the Bird descend and land normally.
- **No-Fly Zones (`scenes/objects/no_fly_zone.tscn`)**: Reusable trigger areas where the Bird cannot fly upward/stay airborne and falls with gravity.
- **Weak Peck (`J`)**: Quick, short-range attack (`1` damage).
- **Dive Attack (`L`, airborne only)**:
  - **Hold `L`** to aim: enemies within range get a red `TARGET` marker.
  - **Release `L`** to dive rapidly toward the marked target (or straight down if no target).
  - Deals critical damage (`3` damage) on enemy hit and triggers `situation_changed("damaged_enemy")` for a stamina refund.
  - **Always deals self-damage (`1` HP)** on both hit and miss, with a flash, knockback, brief stun, and cooldown. If player HP reaches `0`, the player respawns at the last checkpoint with full HP.
- **Flight Landing Refund**: Landing as Bird on ledges unreachable without flight (`FlightLandingZone`) emits `situation_changed("bird_flight_ledge")` to refund Bird's transformation cost.

### Where to Tune Bird Values (`@export`)

- **`scripts/forms/bird_form.gd`**:
  - Flight: `flight_speed`, `flight_acceleration`, `flight_deceleration`, `flight_time_limited` (default `false`), `max_flight_time`, `max_flight_height` (default `0.0` = unlimited).
  - Combat: `peck_damage`, `peck_reach`, `peck_cooldown`, `dive_speed`, `dive_damage`, `dive_self_damage`, `dive_cooldown`, `dive_aim_range`.
- **`scripts/player/player.gd`**:
  - Health & Dive Stun: `max_hp`, `dive_stun_duration`.

---

## Architecture Overview

The project is split into modular folders under `scenes/` and `scripts/`:

- `scripts/forms/` — Extensible form system:
  - `base_form.gd`: Base `Resource` class defining shared stats and virtual hooks (`on_enter`, `on_exit`, `handle_movement`, `attack`, `special_action`, `dive_action`).
  - `human_form.gd`, `bear_form.gd`, `fox_form.gd`, `bird_form.gd`: Individual form definitions extending `BaseForm`.
  - `form_registry.gd`: **Central registry** (`FormRegistry.create_default_forms()`).
- `scripts/player/player.gd` & `scenes/player/player.tscn` — Platforming controller, HP, stamina & chain-window refund logic (`situation_changed(source)` signal), collider-overlap refusal check, dash, flight, dive, and item pickup.
- `scripts/objects/` & `scenes/objects/` — Reusable playground elements:
  - `breakable_wall.gd` / `.tscn` (broken only by Bear)
  - `heavy_box.gd` / `.tscn` (pushed only by Bear)
  - `patrol_enemy.gd` / `.tscn` & `dummy_target.gd` / `.tscn`
  - `pickup_item.gd` / `.tscn` (Stick, Stone, Sky Stone)
  - `free_switch_zone.gd` / `.tscn` (`free_switching = true` puzzle zone)
  - `no_fly_zone.gd` / `.tscn` (blocks Bird upward flight)
  - `flight_landing_zone.gd` / `.tscn` (refund trigger for Bird flight landings)
  - `checkpoint.gd` / `.tscn`, `goal_flag.gd` / `.tscn`, & `puzzle_reset_button.gd` / `.tscn` (resets movable boxes & cut ropes on `[E]`)
- `scripts/ui/hud.gd` & `scenes/ui/hud.tscn` — Minimal HUD (HP bar, stamina bar, form name, slots 1–4, flight indicator, chain window timer, refund/warning feedback, goal banner).
- `scripts/levels/test_level.gd` & `scenes/levels/test_level.tscn` — Single-room test playground.

### How to Add Another Form

1. Create a new script `scripts/forms/<name>_form.gd` extending `"res://scripts/forms/base_form.gd"`.
2. Configure its exported stats (`unlocked = true` by default) and override `handle_movement()`, `attack()`, `special_action()`, or `dive_action()` if needed.
3. Register it in **one place**: `scripts/forms/form_registry.gd` (`FORM_ORDER` + `create_all_forms()`). It will automatically appear in the Radial Wheel (`Q`) and can be assigned to any quick-slot `1–4`.

### Water Zones, Climbable Walls & Cuttable Objects

- **`WaterZone` (`scenes/objects/water_zone.tscn`)**: Set `@export var is_deep = true` (deep water: Fish swims freely in 8 directions, other forms sink and return to shore after `deep_water_return_time = 3.0s`) or `false` (shallow water: walkable, no effect).
- **`UnderwaterGate` + `GateDoor` (`scenes/objects/underwater_gate.tscn`, `gate_door.tscn`)**: Link `target_door_path` on the gate to a `GateDoor` on land. Touching the gate as Fish opens the door and emits `situation_changed("underwater_gate")`.
- **`ClimbableWall` (`scenes/objects/climbable_wall.tscn`)**: Green-striped wall that only **Tiger** can cling to, climb (`W`/`S`), and wall-jump off (`Space`).
- **`Cuttable` (`scenes/objects/cuttable.tscn`)**: Choose `cuttable_type` (`BUSH`, `ROPE`, `NET`). Only **Tiger** claws (`J`) can cut it. For `ROPE`/`NET`, set `target_object_path` to a hanging `HeavyBox` (`is_hanging = true`) to release it on cut.

### Tunable Values (`@export`)
- **Fish & Tiger**: `scripts/forms/fish_form.gd` (`swim_speed`, `flop_speed`), `scripts/forms/tiger_form.gd` (`claw_damage`, `climb_speed`, `wall_jump_velocity`).
- **Water Rules**: `scripts/player/player.gd` (`deep_water_sink_speed`, `deep_water_return_time`).
- **Radial Wheel**: `scripts/ui/form_wheel.gd` (`slow_mo_scale`, `wheel_radius`, `deadzone_radius`).
- **Coast Bounds**: `scripts/levels/coast_level.gd` (`fall_death_y`, `camera_limit_*`).

---

## Level 2: "Coast" Map & Guide (`scenes/levels/coast_level.tscn`)

Left-to-right progression (`X = -320` to `6730`), with 6 total Collectibles (`4` optional/secret, `2` main route):

1. **Start Area (`X = -300..360`)**:
   - Sandy beach, `CP_Start`, radial wheel (`Q`) hint sign, `Enemy1_WaterEdge` (Tiger claws).
2. **Introductions (`X = 360..2400`)**:
   - **a. Deep Water + Tunnel (`X = 360..1150`)**: `NoFly_IntroWater` blocks Bird. Swim as **Fish** through the underwater tunnel (`Trigger_IntroFish` refund) and hit `UnderwaterGate_Intro` to open `GateDoor_Intro` on land → `CP_AfterFish`.
     - **Secret Underwater Cave (`X = 460, Y = 578`)**: Swim down below the pond entrance as **Fish** → **Collectible #5 (Secret)**.
   - **b. Tall Cliff (`X = 1150..1650`)**: `NoFly_IntroClimb` blocks Bird. Climb `ClimbableWall_Intro` as **Tiger** (`Trigger_IntroTiger` refund) → `CP_AfterTigerClimb`.
     - **Optional Branch #1 (2 forms, `X = 1660, Y = -40`)**: Fly up as **Bird**, break `Opt1_BreakWall` as **Bear** → **Collectible #3**.
   - **c. Rope Bridge (`X = 1650..2400`)**: Cut `Rope_Intro` as **Tiger (`J`)** to drop `HangingBridge_Intro` onto `RopeBridgePedestal` (`ResetBtn_IntroRope` resets it) → `Enemy2_Cliff` → `CP_AfterRope`.
3. **Mixed Section (No Hints, `X = 2400..4180`)**:
   - **Chain 1 (Fish → Bear → Tiger)**: Swim `DeepWater_Mix1` as **Fish** to open `GateDoor_Mix1` → push `HeavyBox_Mix1` as **Bear** (`FreeSwitch_Mix1` + `ResetBtn_Mix1`) → climb `ClimbableWall_Mix1` as **Tiger**.
   - **Chain 2 (Bird → Tiger → Fox)**: Fly gap as **Bird** → cut `Rope_Mix2` as **Tiger** to drop `HangingBox_Mix2` → dash/run through `26px` `NoFly_Mix2` corridor as **Fox** → **Collectible #1 (Main Route)** → `CP_AfterMix`.
4. **Two-Ways Section & Dive Pit (`X = 4180..6050`)**:
   - **Two-Way #1 (`X = 4330..4510`)**: Cross gap by **Fox Dash (`K`)** OR **Bird Flight** (`Enemy3_DivePit` below for **Bird Dive `L`**).
   - **Two-Way #2 (`X = 4640..4900`)**: Reach `TW_Ledge2` by **Tiger Climbing** `ClimbableWall_TW2` OR **Bird Flight** → **Collectible #2 (Main Route)**.
   - **Two-Way #3 (`X = 4970..5350`)**: Cross `DeepWater_TW3` by **Fish** swimming OR **Tiger** cutting `Rope_TW3` to drop `HangingBox_TW3` bridge (`FreeSwitch_TW` + `ResetBtn_TW3`).
     - **Optional Branch #2 (3 forms, `X = 5026, Y = -20`)**: Fly/climb up as **Bird**, climb `ClimbableWall_Opt2` as **Tiger**, pass `26px` `Opt2_Ceil` tunnel as **Fox** → **Collectible #4**.
   - **Two-Way #4 (`X = 5500..5950`)**: Pass `BreakableWall_TW4` by **Bear (`J`)** OR climb over via `ClimbableWall_TW4` as **Tiger** → `Enemy4_TW4` → `CP_BeforeEnd`.
5. **Final Beach, Secret Cliff & Goal (`X = 6050..6730`)**:
   - `Enemy5_EndBeach` & `Enemy6_GoalGuard` before `GoalFlag` (`X = 6640`).
   - **Hidden Cliff-Top (`X = 6360, Y = -60`, 2 forms)**: Climb `ClimbableWall_Secret` as **Tiger** (or fly as **Bird**) and cut `Secret_Bush` as **Tiger** → **Collectible #6 (Secret)**.

---

## Level 1: "Forest" Map & Guide (`scenes/levels/forest_level.tscn`)

Left-to-right progression (`X = -280` to `5530`), with 5 total Collectibles (`3` optional/secret, `2` main route):

1. **Start Area (`X = -260..500`)**:
   - Safe flat ground, `CP_Start`, basic controls sign, and `StartStick`.
   - **Secret Area (`X = -230`)**: Walk left from start to find a suspicious cracked wall (`SecretWall`). Break with **Bear (`2` + `J`)** for **Collectible #5 (Secret)**.
2. **Obstacle Introductions (`X = 500..2450`)**:
   - **Bear Wall (`X = 640`)**: Break with **Bear (`2` + `J`)** → `CP_AfterBear`.
   - **Fox Gap (`X = 900..1110`)**: Cross with **Fox Dash (`3` + `K`)** → `CP_AfterFox` (`Enemy1` patrols ahead).
     - **Optional Branch #1 (2 forms, `X = 1260, Y = 120`)**: Fly up with **Bird (`4`)**, break `Opt1_Wall` with **Bear (`2` + `J`)** → **Collectible #3**.
   - **Bird Cliff (`X = 1570..1900`)**: Fly up with **Bird (`4`)** (triggers flight refund) → `CP_AfterBird`.
   - **Bear Heavy Box (`X = 2090`)**: Push crate right with **Bear (`2`)** under the overhang → `CP_AfterBox`.
3. **Combo Section (No Hints, `X = 2450..3950`)**:
   - **Chain 1 (Bird → Bear → Fox)**: Fly across gap with **Bird (`4`)** (refund) → smash `ComboBreakableWall` with **Bear (`2` + `J`)** (refund) → pass `26px` `NoFly_ComboCorridor` as **Fox (`3`)** → **Collectible #1 (Main Route)** & `Enemy2`.
   - **Chain 2 (Fox in No-Fly Zone)**: `NoFly_ComboFoxBear` forces ground movement; `FreeSwitch_ComboFoxBear` prevents soft-locks. Dash across gap as **Fox (`3` + `K`)** → `CP_AfterCombo`.
   - **Optional Branch #2 (3 forms, `X = 3680, Y = 20`)**: Fly up as **Bird (`4`)** → break `Opt2_Wall` as **Bear (`2` + `J`)** → pass `26px` corridor as **Fox (`3`)** → **Collectible #4**.
4. **Two-Ways Section & Dive Pit (`X = 3950..5500`)**:
   - **Two-Way #1 (Gap, `X = 3990..4190`)**: Cross with **Fox Dash (`K`)** OR **Bird Flight (`4`)**.
   - **Two-Way #2 (Ledge, `X = 4410..4690`)**: Reach `TwoWayLedge` by flying as **Bird (`4`)** OR pushing `TwoWayHeavyBox` as **Bear (`2`)** (`FreeSwitch_TwoWay` nearby). Holds **Collectible #2 (Main Route)**; `Enemy3` patrols underneath.
   - **Two-Way #3 & Dive Pit (`X = 4750..4950`)**: Cross gap with **Fox (`K`)** OR **Bird (`4`)**. `Enemy4` patrols inside `DivePitPlatform` below — ideal for **Bird Dive (`L`)**!
   - **Final Stretch (`X = 4950..5440`)**: `CP_AfterTwoWay`, `Enemy5`, and `GoalFlag` (`X = 5440`) which emits `level_completed` and opens the End Screen (Time, Collectibles `x/5`, Restart).

### Tunable Values (`@export`)
- **Level Bounds & Fall Y**: `scripts/levels/forest_level.gd` (`fall_death_y`, `camera_limit_*`).
- **Form Stats**: `scripts/forms/human_form.gd`, `bear_form.gd`, `fox_form.gd`, `bird_form.gd`.
- **Player Physics, HP & Stamina**: `scripts/player/player.gd`.

---

## Game Flow, Autoloads, Save Format & Hub Architecture

### Game Flow Diagram
```text
[ Main Menu ]
   ├── New Game (confirms if save exists) ──┐
   └── Continue (disabled if no save) ──────┴──> [ Hub Village ]
                                                    ├── [E] NPC / Board (dialogue box)
                                                    ├── [E] Unlocked Door ──> [ Level ]
                                                    │                            ├── [Esc] Pause ──> Return to Village (no save) / Main Menu
                                                    │                            └── GoalFlag ──> End Screen ──> Return to Village (saves & unlocks next)
                                                    └── [Esc] Pause ──> Resume / Main Menu
```

### Autoload Singletons (`scripts/autoloads/`)
- **`SaveManager`** (`save_manager.gd`): Reads/writes JSON to `user://save_data.json`. Safely falls back to default data if the file is missing or corrupted.
- **`GameState`** (`game_state.gd`): Holds runtime progression (`unlocked_levels`, `completed_levels`, `collected_ids`, `best_times`), central level registries (`LEVEL_ORDER`, `LEVEL_SCENES`, `LEVEL_NAMES`, `LEVEL_TOTAL_COLLECTIBLES`), and the `F9` debug unlock hotkey.
- **`SceneLoader`** (`scene_loader.gd`): Global `CanvasLayer` that fades to black (`fade_duration`), switches scenes, and fades back in.

### Save File Format (`user://save_data.json`)
```json
{
	"unlocked_levels": ["forest", "level_2"],
	"completed_levels": ["forest"],
	"collected_ids": {
		"forest": ["Collectible_Main1", "Collectible_Secret"]
	},
	"best_times": {
		"forest": 142.35
	}
}
```

### How the `Interactable` System Works
- `scripts/objects/interactable.gd` (`Interactable extends Area2D` on collision layer 4):
  - Displays a floating `PromptLabel` when the player enters and hides it on exit.
  - `Player.handle_interact()` (`E`) prioritizes overlapping `Interactable` nodes before item pickups, calling `interact(player)` in any form.
- Subclasses:
  - `LevelDoor` (`level_door.gd`): Checks `GameState.is_level_unlocked(level_id)` and loads the level via `SceneLoader`.
  - `VillageNPC` (`village_npc.gd`): Emits `dialogue_requested(npc_name, line)`.
  - `CollectiblesBoard` (`collectibles_board.gd`): Formats per-level collectibles and best times from `GameState`.

### How to Add a New Level to the Hub
1. Create the level scene (e.g. `res://scenes/levels/level_4.tscn`) and make sure it calls `GameState.record_level_completion(level_id, elapsed_time, newly_collected)` when its `GoalFlag` is reached.
2. Register the new `level_id` in `scripts/autoloads/game_state.gd`:
   - Add `"level_4"` to `LEVEL_ORDER`
   - Add its scene path to `LEVEL_SCENES`
   - Add its display name to `LEVEL_NAMES`
   - Add its collectible count to `LEVEL_TOTAL_COLLECTIBLES`
3. In `scenes/levels/hub_village.tscn`, instance `scenes/objects/level_door.tscn` under `Doors/` and set its `@export var level_id = "level_4"` and `door_title`.

---

## ASSET GUIDE (Art, Animation & Audio Pipeline)

### 1. Resolution & Pixel Art Display Settings
- **Single source of truth**: `scripts/core/pixel_settings.gd` (`INTERNAL_RESOLUTION = Vector2i(480, 270)`, `OUTPUT_RESOLUTION = Vector2i(1920, 1080)`, `INTEGER_SCALE_FACTOR = 4`).
- **`project.godot` settings**:
  - `window/size/viewport_width = 480`, `window/size/viewport_height = 270`
  - `window/size/window_width_override = 1920`, `window/size/window_height_override = 1080`
  - `window/stretch/mode = "canvas_items"`, `window/stretch/scale_mode = "integer"` (keeps pixel art crisp with nearest-neighbor filtering while rendering UI and world-space sign labels at sharp 1080p resolution; letterboxes with integer scaling on other window sizes).
  - `rendering/textures/canvas_textures/default_texture_filter = 0` (`Nearest`)
  - `rendering/2d/snap/snap_2d_transforms_to_pixel = true`, `snap_2d_vertices_to_pixel = true`

### 2. Folder Tree & Naming Convention
```text
assets/
├── palette.json                          # Shared 28-color pixel art palette (1px outline #141013)
├── sprites/
│   ├── human/                            # 24x32 px per frame (horizontal spritesheets)
│   ├── human_female/                     # 24x32 px per frame (female variant)
│   ├── bear/                             # 40x36 px per frame
│   ├── fox/                              # 32x24 px per frame
│   ├── bird/                             # 24x24 px per frame
│   ├── fish/                             # 28x16 px per frame
│   ├── tiger/                            # 36x28 px per frame
│   ├── enemies/
│   │   ├── patrol_enemy/                 # 28x28 px per frame (idle, run, hurt)
│   │   └── dummy_target/                 # 28x48 px per frame (idle, hurt)
│   ├── npcs/
│   │   ├── villager/                     # 24x32 px per frame (idle)
│   │   └── upgrade_keeper/               # 24x32 px per frame (idle)
│   ├── objects/                          # Static / tiled object PNGs (collectible.png, breakable_wall.png, etc.)
│   └── tilesets/
│       ├── forest_tileset.png            # 64x64 (16x16 tiles)
│       └── coast_tileset.png             # 64x64 (16x16 tiles)
├── backgrounds/
│   ├── forest/                           # layer1.png, layer2.png, layer3.png (320x240)
│   └── coast/                            # layer1.png, layer2.png, layer3.png (320x240)
└── audio/
    ├── sfx/                              # 24 generated 8-bit chiptune .wav files (or .ogg replacements)
    └── music/                            # Adaptive music tracks (.ogg or .wav, optional)
```

### 3. Form Animation Reference (Frame Sizes, Counts & FPS)
All form spritesheets are horizontal strips (`1` row of equal-size frames) stored at `res://assets/sprites/<form>/<animation>.png`. Frame sizes and animation configs live in each form script (`scripts/forms/<form>_form.gd`):

| Form | Frame Size | Animations (`name: frames @ fps`) |
| :--- | :--- | :--- |
| **`human`** & **`human_female`** | `24x32` | `idle` (4 @ 6), `run` (6 @ 10), `jump` (2 @ 8), `fall` (2 @ 8), `land` (2 @ 12), `attack` (4 @ 14), `punch` (4 @ 14), `pickup` (3 @ 10), `carry_idle` (4 @ 6), `carry_run` (6 @ 10), `throw` (3 @ 12), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |
| **`bear`** | `40x36` | `idle` (4 @ 5), `run` (6 @ 8), `jump` (2 @ 8), `fall` (2 @ 8), `land` (2 @ 10), `attack` (5 @ 12), `smash` (5 @ 12), `push` (4 @ 8), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |
| **`fox`** | `32x24` | `idle` (4 @ 6), `run` (6 @ 12), `jump` (2 @ 10), `fall` (2 @ 10), `land` (2 @ 12), `dash` (4 @ 16), `attack` (4 @ 14), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |
| **`bird`** | `24x24` | `idle` (4 @ 6), `run` (4 @ 10), `fly` (6 @ 12), `glide` (3 @ 8), `dive_aim` (3 @ 8), `dive` (4 @ 16), `dive_hit` (3 @ 12), `attack` (4 @ 14), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |
| **`fish`** | `28x16` | `idle` (4 @ 6), `swim_idle` (4 @ 6), `swim` (6 @ 12), `swim_burst` (4 @ 16), `flop` (4 @ 10), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |
| **`tiger`** | `36x28` | `idle` (4 @ 6), `run` (6 @ 12), `jump` (2 @ 10), `fall` (2 @ 10), `land` (2 @ 12), `attack` (4 @ 14), `cut` (4 @ 14), `claw_attack` (4 @ 14), `climb` (4 @ 8), `climb_idle` (4 @ 6), `climb_move` (4 @ 10), `wall_jump` (3 @ 12), `hurt` (2 @ 10), `transform_intro` (6 @ 10) |

### 4. Audio Events & Adaptive Music States (`AudioManager`)
- **SFX Events (`res://assets/audio/sfx/<event>.ogg` or `.wav`)**:
  `jump`, `land`, `attack_hit`, `human_punch`, `human_pickup`, `human_throw`, `bear_smash`, `bear_push`, `fox_dash`, `bird_fly`, `bird_dive`, `fish_swim`, `fish_swim_burst`, `tiger_cut`, `tiger_climb`, `transform_first`, `transform_short`, `refund`, `collect`, `hurt`, `water_splash`, `gate_open`, `level_complete`, `checkpoint`.
- **Adaptive Music States (`res://assets/audio/music/<state>.ogg` or `<level>_<state>.ogg`)**:
  - `village` — played in `hub_village.tscn`.
  - `exploration` (or `forest_exploration`, `coast_exploration`) — default level state.
  - `combat` — automatically crossfades in (`music_crossfade_duration = 1.2s`) when a `PatrolEnemy` is within `combat_detection_range` (`220px`), and fades back to `exploration` after `combat_music_timeout` (`4.0s`) out of range.
  - `level_complete` — triggered on touching `GoalFlag`.

### 5. How to Regenerate Art & Audio or Replace Any File
- **Regenerate all pixel art PNGs**:
  ```bash
  python tools/art/generate_art.py
  ```
- **Regenerate all 8-bit chiptune WAV sound effects**:
  ```bash
  python tools/audio/generate_sfx.py
  ```
- **How to change the shared palette**: Edit hex colors in `assets/palette.json` (and `scripts/core/palette.gd` if used by GDScript) and re-run `python tools/art/generate_art.py`.
- **How to replace any sprite or audio file manually**: Simply drop a new `.png` (matching `frame_size.x * frames` width and `frame_size.y` height) into `assets/sprites/...` or a `.wav`/`.ogg` file into `assets/audio/sfx/` or `assets/audio/music/`. `SpriteLoader` and `AudioManager` load directly from disk and fall back silently if a file is removed.
