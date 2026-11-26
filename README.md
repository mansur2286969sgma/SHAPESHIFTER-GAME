# Shapeshifter — 2D Platformer Prototype (Godot 4)

A gray-box 2D platformer prototype built in **Godot 4 (GDScript)** to test whether **chaining animal transformations** with a stamina-refund mechanic feels fun and responsive.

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
| `dash` | `K` | Horizontal Dash (**Fox** form only) |
| `dive_attack` | `L` | Dive Attack (**Bird** form only, airborne: hold to aim, release to dive) |
| `interact` | `E` | Pick up / Drop item (**Human** form only) |
| `transform_1`..`4` | `1`..`4` | Transform into the form assigned to Quick Slot 1..4 |
| `form_wheel` | `Q` (hold) | Open Radial Wheel (slow-mo); hover + release to transform, or press `1–4` to assign slot |
| `pause` | `Escape` | Pause Menu (Resume / Return to Village / Main Menu) |
| `debug_unlock_all` | `F9` | Debug: unlock all levels immediately |
| `restart` | `R` | Reload the current scene |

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
  - `checkpoint.gd` / `.tscn` & `goal_flag.gd` / `.tscn`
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
