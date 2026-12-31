# Shapeshifter

A 2D pixel-art adventure made in **Godot 4** about people who carry animals inside them. Run up cliffs as a lynx, smash through as a bear, fly as an eagle, and in the end become a dragon.

![The girl turns into a lynx, runs up a slope and crosses an avalanche](docs/chase.gif)

| | |
| :---: | :---: |
| ![Two dragons fight over the clouds](docs/dragons.png) | ![The stone golem](docs/golem.png) |
| The last battle: two dragons, a rider on each | The stone golem: three parts, each beaten in its own way |
| ![A lynx runs up a slope at night](docs/lynx.png) | ![The village](docs/village.png) |
| The chase: the lynx runs straight up the slope | The village that you rebuild with your friends |

- **A finished story**, about an hour long: a burnt village, friends to save, bosses, choices and an ending that depends on you
- **Presentation**: a separate chase of a few minutes with the best of the movement, in the main menu
- **Movement**: double jumps, wall jumps, rope swings, gliding, climbing, swimming, flying
- **Fights**: combos, parries, and a strike of its own for every animal that you turn into
- **A free world** in one piece: a village to rebuild, hunting, a blacksmith, islands in the sky, a cave under the sea
- English and Russian, keyboard, mouse and gamepad, every key can be changed

## How to start the game, step by step

You need a Windows computer. No programming, nothing to set up. (По-русски: [ниже](#как-запустить-игру-по-шагам).)

**If somebody gave you a file like `Shapeshifter-Windows-v48.zip`:**

1. Right-click the file, choose **Extract All...**, then **Extract**.
2. Open the new folder and double-click **`Shapeshifter.exe`**.
3. If a blue window says *"Windows protected your PC"*, click **More info**, then **Run anyway**. It appears because the game has no paid signature.

**If you only have this page:**

1. Click the green **Code** button at the top of this page, then **Download ZIP**.
2. When it has downloaded, right-click the file, choose **Extract All...**, then **Extract**. Remember where the folder is.
3. Open <https://godotengine.org/download/archive/4.7.2-stable/>, find **Windows** in the list (the ordinary one, not "Windows - .NET") and click **x86_64**. This is Godot, the free program the game is made in.
4. Extract that file too and double-click **`Godot_v4.7.2-stable_win64.exe`**. It does not need to be installed.
5. In the window that opens click **Import**, find the folder from step 2, choose the file **`project.godot`** in it, then **Open** and **Import**.
6. The first time, Godot prepares the pictures and sounds. Wait until the progress bar is gone (a minute or two).
7. Press **F5** (or the ▶ button in the upper right corner). The game starts.

**In the game:** click **New Game** for the whole story (about an hour), or **Presentation** to see the best in a few minutes. Language: **Settings → Language**.

### Как запустить игру по шагам

Нужен компьютер с Windows. Программировать и что-то настраивать не надо.

**Если тебе дали файл вроде `Shapeshifter-Windows-v48.zip`:**

1. Нажми на файл правой кнопкой → **Извлечь все...** → **Извлечь**.
2. Открой новую папку и дважды нажми на **`Shapeshifter.exe`**.
3. Если появилось синее окно «Система Windows защитила ваш компьютер», нажми **Подробнее** → **Выполнить в любом случае**. Оно появляется, потому что у игры нет платной подписи.

**Если есть только эта страница:**

1. Вверху страницы нажми зелёную кнопку **Code**, потом **Download ZIP**.
2. Когда скачается, нажми на файл правой кнопкой → **Извлечь все...** → **Извлечь**. Запомни, где лежит папка.
3. Открой <https://godotengine.org/download/archive/4.7.2-stable/>, найди в списке **Windows** (обычный, не «Windows - .NET») и нажми **x86_64**. Скачается Godot, бесплатная программа, в которой сделана игра.
4. Этот файл тоже распакуй и дважды нажми на **`Godot_v4.7.2-stable_win64.exe`**. Устанавливать его не нужно.
5. В открывшемся окне нажми **Import** (Импорт), найди папку из шага 2, выбери в ней файл **`project.godot`**, потом **Open** и **Import**.
6. В первый раз Godot готовит картинки и звуки. Подожди, пока исчезнет полоса загрузки (минута-две).
7. Нажми **F5** (или кнопку ▶ справа вверху). Игра запустится.

**В игре:** **Новая игра** — вся история (около часа), **Презентация** — самое интересное за несколько минут. Язык меняется в **Настройках**.

## Controls

A/D move · Space jump · LMB (J) light attack · RMB (L) heavy attack, in the air as the Bird: dive · Shift (K) ability / dash · E pick up / talk · 1–3 weapons · 4–6 animals (same key again: Human) · mouse wheel next/previous form · hold F form wheel · tap F last form · hold Q block (Human) · B body parts · M world map · jump again in the air and hold: glide · Esc pause. Gamepad works too; every action can be rebound in **Settings**.

**Forms**: health is shared as a percentage, but every form has its own max hearts and strength.

| Form | Hearts | Strength | Notes |
| :--- | :---: | :---: | :--- |
| Human | 5 | 1 | picks up and throws sticks/stones |
| Bear | 8 | 3 | smashes walls, cracks the Yeti's armor |
| Fox | 4 | 1 | fast, air dash |
| Bird | 3 | 1 (dive 3) | flies, fragile |
| Fish | 4 | 2 | swims, turbo ram |
| Tiger | 6 | 2 | climbs, cuts ropes |
| Mole | 5 | 1 | digs dirt |
| Squirrel | 3 | 1 | hold jump in the air to glide (works in storm winds) |

Later levels are harder: enemies on the Coast have more health; on the Peak, in the Caves and in the Sky Ruins they also hit for 2. The Yeti has 24 HP, ice armor that takes 2 bear smashes to crack (3 once enraged at half health) and shakes free after 3 hits.

**Main animals**: keys 1–3 hold weapons, keys 4–6 three animals; the same key again turns back into the Human. Pick the animals at the totem in the village.

**Languages**: English and Russian (Settings → Language; "Auto" follows the system). Translations live in `locale/ru.po`, generated by `python3 tools/locale/build_po.py` from `tools/locale/ru_strings.py`.

| Level | Highlights |
| :--- | :--- |
| 1. Forest | Human, Bear, Fox, Bird basics |
| 2. Coast | Fish and Tiger, water and ropes |
| 3. Peak | All forms, upgrade secrets, **Yeti boss** at the summit |
| 4. Caves | The **Mole** digs through soft dirt; flooded tunnels, shafts, a dirt maze, **Great Burrower boss** |
| 5. Sky Ruins | Every form once, floating islands, **the Shadow** (final boss), ending |
| Boss Rush | Thornback, Yeti, Great Burrower and Shadow back to back, against the clock (after the ending) |

Extras: Normal/Hard difficulty, unlockable skins, story intro and ending, 3-star rating per level, 17 achievements, statistics, Boss Rush, 14 upgrades, healing berries, sparks & stomps, chiptune music.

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
| `dash` | `Shift`, `K` | Fox: Dash · Human: Throw held item (upgrade) · Fish: Turbo Swim underwater (upgrade) |
| `dive_attack` | `RMB`, `L` | Heavy attack in every form (**Bird** in the air: hold to aim, release to dive) |
| `interact` | `E` | Pick up / Drop item (**Human** form only) |
| `weapon_1`..`3` | `1`..`3` | Draw / put away the weapon in that slot |
| `transform_2`..`4` | `4`..`6` | Turn into that animal, again: back to Human |
| `block` | `Q` | Block (Human); in the rage: tap it to hold the bear back |
| `form_wheel` | `F` (hold) | Open Radial Wheel (slow-mo); hover + release to transform, or press a slot key to assign it |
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

## v51: parry, arrive, leap

- **Parry.** Press block at the very last moment: no damage, time slows down, the enemy stands open and the next hit is twice as strong. Arrows and magic fly back. Bosses and the fists of the stone giant can be parried too.
- **Every animal arrives with a strike.** Change next to an enemy: the bear drops from above, the fox flies through, the eagle throws them up, the tiger leaps with two claws, the mole comes from under their feet. After a hit or a parry the change is free, so animals follow one another.
- **One leap, many animals.** Each new animal in the air brings its own jump, dash or wings.
- **Gates of light** turn the hero into an animal as he flies through. They stand in "Heart of Stone" and in a new run on the board in the village: **The dance**, seven animals on one road.
- Ordinary enemies wait less between their attacks.

## v50: five animals and "Heart of Stone"

![The stone giant](docs/giant.png)

- **Fox, tiger, flying squirrel, mole and fish are drawn anew**, in the style of the bear and the lynx, and move better: the tiger runs up slopes, the fish leaps out of the water in an arc and rams enemies, the squirrel rises on warm air.
- **They are in the main game now.** Five stones with spirits stand in the free world (blue dots on the map). Run after the spirit through its own short level, and the animal is yours for good. There are medals and a ghost of your best try, too.
- Hold the wheel key to choose any animal. Press 4, 5 or 6 while it is chosen to put it on that key.
- **DLC: "Heart of Stone"**, a new tab in the main menu, opens after the finale. The necromancer has found those who believe him, and a hill has stood up. Six parts: the road, three seals (water and air, under the ground, the crag), the stone giant, and the mask.
- **The stone giant**: as big as the screen. Break a fist, it bows, the mask opens, strike the heart.

## v49: the campaign moves like the presentation

- **Slopes, ropes, avalanches in the main story.** With the tiger claws the hero runs up steep slopes. Knobs of rock catch the rope, vines hang from real trees, ledges stand on pillars. Platforms that moved by themselves are gone.
- **Two new parts**: a chase through the crowns of the trees, and a night pass over the mountain.
- **The free world is rebuilt**: slopes up the Lonely Mountain, a road through the treetops, a rope inside the mountain, a river of lava with crusts to jump on.
- **Runs**: a board in the village. Catch the boar, ride rafts down the river, fly the eagle through rings, run the crowns and the pass against the clock, or fight four old enemies in a row. Gold, silver, bronze, and a ghost of your best try.
- **Meetings on the road**: two every day. A stuck cart, a cat up a tree, robbers who want a toll, a wolf in a net, a boulder. Most can be solved in more than one way, and the animals open the best ones.
- **Talks are much shorter.** Most scenes are two to four lines now.
- **Every small game can be skipped** with a button or [Backspace].
- Boars see further and charge faster.

## v48: everything belongs to its place

- Breaking stones are shelves on pillars of rock now, and the shelves in the golem's cave stand on stone.
- **The avalanche** instead of riding platforms: blocks of old snow slide down the slope, ride them or jump from one to the next.
- Vines hang from the boughs of real trees, in the presentation and in the boar forest of the free world.
- A mountain stands behind the walls you jump between.
- This page begins with instructions for people who have never started a game from GitHub.

## v47: the presentation grows a mountain

- **The pendulum**: instead of rings there are knobs of rock. Dash in the air near one: the rope catches, then you swing; forward pumps, jump lets go.
- **A new part, the pass**: pure parkour. Rope, a chimney between two walls, crystals that give back the jump and the dash, springs, riding stones, then everything together. A fall costs only time.
- **Slopes**: the lynx runs up steep slopes instead of hanging on flat walls, with a new animation.
- **Mountains** stand behind the way wherever there are ropes and breaking stones.
- **The golem** is weaker and has three short parts: stuck fists, a rolling ball that must hit the wall, a light in its head to jump on.
- The dark is slower.

## v46: the presentation

A separate short story in the main menu: **Presentation**. It is meant to be shown in a few minutes and never touches the save of the main story.

- **Another heroine**, another vessel: a girl who runs. **Hare legs** make her faster and carry her higher; her animal is a full **lynx** with its own art: it runs straight up walls, claws and pounces.
- **The dark** is always right behind. It never shows what is inside.
- **Forest**: speed, vines, stones that break, rings for the hook. **Rocks**: climbing as the lynx, falling stones, shadow wolves. **Cave**: the stone golem.
- **The stone golem**: only when its fists are stuck in the floor is the light in its chest open.
- Lines are short and never stop the game.
- The menu can start it from the beginning, from the rocks, or right at the golem.
- The green combo and refund numbers are gone from the story: they stay in Test Mode.

## v45: quieter tips

- A tip is shown once in a whole game and leaves by itself in 5 seconds. Before, the map and the vines were explained again after every return to the world.
- Only the keys a scene can't go on without stay until they are pressed.
- Settings: "Tips" turns the rest off completely.

## v44: the right beasts at the right time

- In the lair the hero always has the Bear and the Eagle. The door in the tree waits until the Eagle is found.
- In the fight of two dragons there is only the dragon: no other forms on the board, on the keys or on the wheel.
- When the story is over, all three are yours: the Bear, the Eagle and the dragon.

## v43: the last door — the end of the first story

- **The door in the tree** opens after the night of fire: three shards, and the way to the lair. The old warrior's daughter goes with you, with Excalibur in her hands.
- **The lair**: rivers of lava, stones that crumble, springs of fire, the hall of glass, and the necromancer with his tea.
- **The one who isn't empty**: the necromancer tries to move into the hero. The beasts he once made peace with push the guest out.
- **The red dragon** in his own hall: a sweep of fire, a low flight, a fall with all his weight (then hit him), a rain of embers.
- **The hero becomes the blue dragon.** A fight of two dragons over the evening clouds, a friend on the back of each: blue fire is yours, the sword is hers.
- **The last choice** is yours. Then the titles, and one more small scene after them.
- The dragon stays with you: fly him over the free world. Attack is blue fire, heavy attack is a roar.
- The old warrior and the wizard have something to say when it's all over.
- Test Mode: buttons "The last door", "Lair" and "Two dragons".

## v42: the blue dragon and the night of fire

- **Under the sea** (`scripts/story/sea_cave.gd`, `sea_cave.tscn`): a crack by the old wreck leads to the blue dragon. Three thorns drink his power: one high up, one under water, one only a bear can break. He tells where the marks come from and gives the second shard. His gift: no need for air under water
- **The night of fire** (`scripts/world/night_raid.gd`): three waves of bandits, men with torches who run to the houses, the red dragon over the village, the chief with a burning sword (`chief_boss.gd`). Everyone the hero has helped fights next to him (`ally.gd`): the more friends, the more enemies too
- In the middle of the last fight the hero gives Excalibur to the warrior's daughter
- The red dragon and the necromancer meet the hero for the first time. The third shard, nine leaves on the tree
- Test Mode, World row: Blue dragon, Night of fire. Chapter 3 row: Under the sea

## v41: the wizard's tree

- Every shard of the pendant gives three leaves; twelve places on four branches (`scripts/world/wizard_tree.gd`, `scripts/ui/tree_panel.gd`). Leaves can be moved at any time
- The first leaves bring the crocodile's jaws and the turtle's shell into the story: until now they were only in Test Mode
- Crocodile: dead grip, throw. Turtle: spikes, catapult. Bear: calmer, roar, thick fur. Eagle: longer flight, strength from hits, a dive without a price when it finishes an enemy
- Test Mode, World row: Tree

## v40: a second jump for everyone, the hunt for the she-wolf

- Everybody who walks can jump once more in the air (`AIR_JUMP` in player.gd). The Tiger's second jump is the strongest, the Bear's the weakest. Keep holding the key and the wings open on the way down
- The hunt (`scripts/world/wolf_hunt.gd`): people vanish from the road. Four places to read, a trail of smell only a beast can see, a den under the boar forest
- The she-wolf (`scripts/enemies/wolf_boss.gd`): leaps, pushes off the walls, rushes, calls her pack
- Why she did it, and a choice at the end. The pack remembers it: wolves in the whole world either let you pass or get tougher
- The first of three shards for the wizard, his first memory, and a tree he plants in the village
- A checkpoint the hero flew over counts as soon as he lands behind it
- Test Mode, World row: She-wolf

## v39: the sword in the stone and the blacksmith

- A hidden hall inside the Lonely Mountain, behind a cracked wall only a bear can break. A sword stands there in a beam of light
- A man can't move it. The bear can, but not the way you'd like
- The blacksmith of the bandit camp (`scripts/world/blacksmith.gd`): listen to the guards from the grass or as an eagle, talk to him by day (three questions; what you overheard is an argument), free him at night. Quietly with the overseer's key, or loudly with a bear's paws. A failed talk doubles the guard
- His forge in the village: mends weapons, forges new ones, and a rack keeps four spare weapons
- Excalibur never breaks. If it is lost, it is back in its stone. And its gold belongs to somebody
- First signs of the dragons: a red one over the village, something blue over the sea
- Test Mode, World row: Blacksmith, Excalibur

## v38: how to play, before every mini-game

- Every mini-game (hammer, breathing, saw, arm wrestling, axe throwing, cooking) now opens a window first: the goal, the keys you really have bound, and a small moving picture of the right moment
- Nothing runs behind the window; then 3, 2, 1 and the game starts
- "Don't show again" for each game; [E] during the count opens the rules anyway
- The serum is still cooked from memory: its window does not give the order away

## v37: the winged people and the eagle

A new story in the open world (after the first building, once the bear man's story has begun):
- the guide teaches herbs and how to cook a salve: first what cools, then what warms, then what binds;
- next morning a man with white wings falls into the boar forest: save him from the wolves, find three rare herbs;
- black wings come to the village: hide the guest and answer the questions. If he does not believe you, the guide goes with him;
- the hero cooks the serum himself, by memory, and flies to the islands: warm air, sinking clouds, rings, guards;
- the fight in two parts. In the fall the hero has to let go and becomes a full **eagle** (key 5). It stays with him in the world.
Test Mode: World → White wings, or Chapter 3 → Sky.

## v36: the carpenter and his sawmill

The second friend. After the first building talk to the carpenter: he misses three tools (the map shows them). Then the sawmill is repaired, and at the end a log is sawn with a saw for two.
- The sawmill gives 6 wood every morning (it keeps up to three days), and boards once you are friends.
- Six boards rebuild the bridge over the river. Later buildings will need boards too.
- Test Mode: World → Sawmill.

## v35: the tavern

Build the tavern and go in ([E] at the door). Everyone sits inside.
- **Arm wrestling**: attack on green to push, hold Block through a jerk ("!"). Four opponents: the Townsman, the Carpenter, the Old Warrior who feints, and the Bear Man, whose eyes light up. Tables get broken.
- **Axe throwing**: power, arc, shaky aim, three axes each. Against the Townsman, the Carpenter and the warrior's daughter.
- Only for fun, no money. Test Mode: World → Tavern games.

## v34: the first friend

Talk to the guide once the carpenter is home: he worries about the bear man, and the warrior's daughter agrees. Three steps (acquaintance, pal, friend): a night by the fence, a search in the boar forest with a breathing game, and the post in the old ruins that only two bears can break. A friend's bear lesson makes the hero's Bear calmer, and the bear man helps with the building.
Test Mode: World → Bear man.

## v33: rebuilding the village

Talk to the carpenter in the village and choose what goes up first: the **tavern** or the **two-storey house**. The other one can be built later.
Each takes three days. Day 1: break up the burnt beams (the Bear is three times faster). Day 2: carry logs (the Bear takes two at once). Day 3: carry shingles up the scaffold. Every day ends with the hammer in rhythm.
Test Mode: World → Building starts with enough wood and stone.

## v32: swimming, the world map, real platforming

- **Swimming**: left/right swim, down dives, up rises, Shift is a burst, jump at the surface leaps out. Bubbles over the head show the air. The river, the sea and the outpost river can be swum now.
- **Map on M**: scroll with A/D, the mouse wheel or dragging. Gold names are new places, white ones are known from the story, a tick marks visited ones. Chests, fires and the next errand are shown. In Test Mode a button takes you to any place.
- **Ledges**: hold toward an edge in the air to catch it and climb up (works in every chapter). **Vines**: jump at one, swing, let go with jump.
- **New routes**: a hard way through the inside of the mountain (spikes, vines, moving stones, wall kicks, crystals, a spring), a road in the treetops over the boar forest, a cave under the river, a wreck in the sea. Four new chests.

## v31: the open world

After the end card there is a new button, **Free world** (also in Test Mode: Chapter 3 → World). One piece without loading, from the mountain in the west to the sea in the east:
mountain · ruins · cave under the road · home village · boar forest · abandoned sawmill · bandit camp · old mine with a deep hall · river · outpost · old tower with its cellar · sea shore.

- Day, evening and night follow each other (a day is 9 minutes). Boars come out by day, wolves by night.
- Trees give wood, boulders give stone. An axe is twice as fast on trees, a mace on stone, the Bear on both. They grow back in two days.
- Fires remember the hero (a fall brings him back there); [E] at a fire sleeps till morning. Dead enemies return the next day.
- First errand: find the carpenter at the sawmill. Building houses comes next.
- The bridge ends at the outpost are level with the bank now.

## v30: The crocodile and the turtle (Test Mode)

- **Crocodile jaws** (head, `croc_bite.gd`): with empty hands two light attacks, then a heavy one. The bite holds an ordinary enemy for a second. On a boss the hero hangs on and chews until it grabs him: press the shown key in time or get thrown. A boss is wary for 9 seconds after that; the flying wizard and the Commander behind his guard can't be caught.
- **Turtle shell** (a new slot, Defence): the block turns the hero's back to the enemy. Blocks cost less than half the stamina, but he can't walk. In the air, down + attack is a crash on the shell.
- Only in Test Mode for now; the story does not give them yet.
- Art: the blue dragon (`npcs/blue_dragon`: flight and rest), not used in the game yet.

## v29: The beast inside and the end of the demo

- **The last boss** (`beast_boss.gd`): the hero's own bear, 2.4 times bigger. Three phases: claws, a charge (get up on a ledge) and a leap with waves; then shards of the sky; then moves in a row. It feeds on rage. After a fall the fight goes on from the phase you reached.
- **It can't be killed.** Worn out, it backs away: put your hands down, come up to it and stand three roars. The darkness leaves it, and it lies down.
- **The finale** (`chapter3_end`): an evening at the fire, ash instead of snow, a shadow over the village, the marks light up. Then the end card with your time.

## v28: Chapter three, part four: home, the trainer, the inner demons

- **The village is alive again** (`chapter3_home`): tents, scaffolding, a repaired house, people to talk to (`story_talk.gd`). The old warrior meets his daughter.
- **Two lessons** in the yard: let the Bear out and be a man again in time, then hold it when it breaks loose. The bear man learns beside the hero. Lessons raise `GameState.bear_control`.
- **The inner world** (`chapter3_inner`): fear, guilt and anger. The demons feed on rage: the fuller the red bar, the bigger, faster and tougher they are. Calm down and they shrink.
- **Strikes start from the middle of the body**, so an enemy standing right inside the Bear is hit too.

## v27: Chapter three, part three: the outpost and the tower

- **Watchtowers** (`scripts/stealth/tower_watch.gd`): a sentry sweeps the ground with a lantern. Grass, crates and planks give a shadow; climb up and take the sentry out, and the light goes out. `chapter3_outpost`: a broken bridge, three towers, patrols and the old tower.
- **The cellar** (`chapter3_cellar`): torches can be put out with a blow (`wall_torch.gd`). In the dark the guards see only what is right in front of them, the hero sees everything. The jailer has the keys, the old warrior's daughter waits in the cell.
- **The Commander** no longer lets you bounce on his head: after the second time he cuts upward and jumps away.
- The camp is denser: plank scaffolds instead of floating islands, sleeping bandits, lanterns, tables, racks, barrels.

## v26: Chapter three, part two: the camp

- **Stealth** (`scripts/stealth/`): guards walk their routes with a visible field of view. "?" fills, then "!" and the nearest ones come running. After 6 seconds without seeing the hero they calm down. Tall grass hides a human (not a bear), crates block the view, one blow from behind or out of the grass is a silent takedown. Being noticed only means a normal fight.
- **The camp** (`chapter3_camp`): the old warrior and his daughter, a black cat with a mark (cat eyes), a pitch-dark mine with a hidden chest, a one-on-one duel with the Commander (`captain_boss.gd`).
- **Food is held in the hand**: attack eats it, holding [E] throws it away like a weapon.
- **More enemies in the forest**, and the ambush: bandits come out from behind the trees, the ring of fire slowly closes in.

## v25: Chapter three, part one

- **Morning forest** (`scripts/story/chapter3.gd`): the guide tells about an old trainer; ledges over a ravine, a hidden mace, wild boars.
- **Boar** (`Foe.KINDS["boar"]`): charges in a straight line. If it hits a wall or a rock it is dazed and takes half as much damage again. Always drops meat.
- **Meat** (`scripts/items/`): no inventory yet. Tap [E] to take it into a free slot 1-3 (the slot's key eats it), hold [E] to eat it on the spot.
- **Ambush** (`scripts/story/chapter3_ambush.gd`): too many bandits; at low health time slows down and the player calls the Bear with its key. From here on the Bear belongs to the hero.
- **The Bear's rage** (`scripts/player/beast_rage.gd`): a red bar grows while the hero is the Bear, faster from hits given and taken, and falls while he is a man. At 100 the Bear runs wild for three seconds; tapping **Block** holds it back, otherwise it needs a rest.
- **Control** (`GameState.bear_control`) grows only from blows that hit something, up to 35 % without a teacher.
- The hero's Bear now has the model of the Great Bear from chapter two (`tools/art/chapter2_art.py`), with burning eyes when it is out of control.
- Test Mode: a "Bear" row (Bear, Great Bear, rage on/off, control), the boar, the Wizard and the Great Bear among the bosses, both new levels.

## v24: A brighter world and a wooden interface

- **Forest in layers** (`scripts/effects/backdrop.gd`, art `tools/art/backdrop_forest.py`): sky, clouds, three rows of pines, big trunks, leaves and sun rays, in three times of day. Story levels choose one with `time`: the prologue plays at sunset, the road of chapter two on a clear night. The forest level, Test Mode, the village and the menu use it too.
- **Ground**: one calm shader for all biomes, soft dithered soil that gets darker away from the surface (`TerrainArt._depth_map`), a few big stones, ferns, flowers and mushrooms (`scripts/effects/ground_deco.gd`).
- **Interface** (`scripts/ui/ui_style.gd`): wooden boards, parchment dialogues, `HudBoard` with hearts, weapons 1-3 and animals 4-6. Art `tools/art/ui_wood.py`.
- **Two pixel fonts** with Russian and Kazakh letters (`tools/font/build_fonts.py`), under the SIL Open Font License (`assets/fonts/OFL.txt`).
- **Slashes** are made of whole pixels with a dark rim, so they read on a bright sky.
- Coast, Peak, Caves and Sky Ruins still have their old backgrounds.

## v23: Weapons and darkness

- **Four weapons**, each with its own tempo and heavy blow: light sword, greatsword, mace (staggers even big foes), axe. All numbers are in `scripts/weapons/weapon_registry.gd`.
- **Slots 1–3**, empty at the start. With a weapon in hand the Human fights only with it; the same key puts it away and the claws are back. Wings always work.
- **Wear**: a whole weapon lasts 40 hits, a dropped one 8–10. Missing costs nothing. Rogues sometimes drop a sword or an axe, the brute always drops his mace; chests (`weapon_chest.gd`) hold whole weapons and open once per save.
- **Darkness** (`scripts/effects/darkness.gd`): the first cave is dark; its left part turns the hero back until he has the `cat_eyes` ability (Test Mode: "Cat eyes"). How fast the eyes adapt is `GameState.eye_adapt_time`.
- **Rage**: the bear is held back by tapping **Block**, not by holding it.
- Art: `tools/art/weapons.py`, new hero poses in `tools/art/people.py`.

## v22: Chapter two

- **The road** with the guide at your side, an ambush, then the **Wizard** (`wizard_boss.gd`: bolts, fire runes, teleports) and the **Great Bear** (`bear_boss.gd`: smash, charge into the wall, leap). Dying restarts only the current phase.
- **The rage** (`scripts/story/rage.gd`): touching the mark turns the hero into a huge bear. First the player smashes shades freely; then the shades get faces and tapping **Block** keeps the bear back, but not for ever.
- **The cave** and **the burnt village** close the chapter. The hero is `weak` there: he can only walk.
- `StoryLevel` is the common base of all story levels (ground, props, people, hints, checkpoints, chapter card); `GameState.STORY_SCENES` maps a saved stage to its level.
- Art: `tools/art/chapter2_art.py`.

## v21: New story, chapter one

- **Prologue** (`scenes/levels/prologue.tscn`, `scripts/story/`): a dragon burns the village, bandits take the guide, the hero follows them to their camp. It doubles as the tutorial: running, claws, wings, block, dash, heavy hits. New Game starts here; saves of the old campaign still continue in the old village.
- Full animals are locked in the new story (`GameState.is_form_unlocked`, `story_forms`) and open one by one later. Old levels and bosses are in **Test Mode**.
- **Animal parts only show while used**: hands turn into paws for a strike, wings open for a glide. At rest the hero is a plain human.
- **New characters** (`tools/art/people.py`): one jointed rig with costumes for the hero, guide, wizard, bear man, bandits and villagers. `prologue_art.py` draws the dragon, wolf, houses and camp.
- **Foes** (`scripts/enemies/foe.gd`): wolf, bandit, archer, brute on one state machine (idle, patrol, chase, prepare, attack, recover, stunned, dead). At most two attack at once, every attack has a wind-up and can be blocked; a blocked attacker staggers.
- `Encounter` = a fight that closes the road with fire; `DialogueBox.say(host, lines)` = talks with portraits.

## v20: Body parts, block, Test Mode

- **Partial transformations** (`scripts/body/`): the Human wears animal parts, one per slot (head, arms, back, legs). He starts with **Tiger Claws** and **Eagle Wings**. `BodyPart` is data, `BodyPartRegistry` lists the parts, `BodyParts` draws them and runs their attacks and the glide. Full animal forms stay a separate system. The Body screen opens with **B**.
- **Tiger Claws**: fast right / left swipes, both paws on the heavy attack, no stamina cost. Cutting vines still needs the full Tiger.
- **Eagle Wings**: press jump again in the air and hold to glide. Costs stamina (`glide_drain`), never gains height, does not work in storm zones.
- **Block** (`player_guard.gd`, hold **Q**): stops hits from the front for stamina, breaks when it runs out. The form wheel moved to **F**.
- **Test Mode** (main menu): everything unlocked, own save file (`user://test_mode.json`), **Tab** opens a panel with cheats, damage / speed / gravity, enemies, bosses and level travel.
- **Art**: `tools/art/body_parts.py` makes the overlay sheets; hand poses are shared with `characters_v2.py`.
- To add a part: describe it in `body_part_registry.gd`, draw it in `body_parts.py`, unlock it with `GameState.unlock_body_part(id)`.
- The version before this rework is tagged `v19-old-campaign`.

## v19: Unified terrain, combat strings, skill tree

- **Terrain** (`scripts/core/terrain_art.gd`, `terrain.gdshader`): the ground of every level and the village is painted as one landmass with strata, rounded edges, grass / sand / snow / moss caps and rocky undersides, instead of separate blocks. Floors are extended down to the bottom of the map (with collision). Platform layouts are unchanged.
- **Light / heavy strings**: L L L finisher, L H launcher, L L H crusher, H L follow-up, H H double heavy. Each form has its own heavy move (`HEAVY_MOVES` in `player.gd`). Switching animals in the middle of a string continues it and costs half the stamina.
- **Swing effects** (`slash_fx.gd`) replace the yellow hitbox rectangle.
- **Bird balance**: flight is limited (`max_flight_time` 2.4 s; climbing drains fastest, gliding down slowest) and refills when you land.
- **Skill tree** at the Upgrade Keeper: 40 skills, 5 per form, two branches and a capstone (`upgrade_catalog.gd`).

## v18: Platforming (Hollow Knight / Silksong / Celeste style)

**New moves**
- **Tiger double jump**: one extra jump in the air (also if you turn into the Tiger mid-air).
- **Pogo strike**: in the air hold **Down + attack** to strike down. Hitting an enemy, a glow-lantern or spikes bounces you up and gives back your air moves. The strike stays active for a few frames, so fast falls don't skip targets.
- **Bear slam**: the Bear's down strike is a slam straight down; the landing shockwave hurts enemies around and breaks cracked walls/floors below. Hitting something on the way down bounces you.
- **Grapple hook (Human)**: RMB near a ring zips you to it and flings you past it, Silksong style. The ring you just used is skipped until you land or reach another one. With no ring in reach, RMB is still the dodge dash (or a throw when you hold a stick/stone).

**New objects** (`scripts/objects/`)
- `spring_pad.gd` (straight or angled springs), `crumble_platform.gd` (breaks a moment after you land, comes back), `dash_crystal.gd` (Celeste-style refill: air dash, double jump and the dash cooldown), `pogo_lantern.gd`, `grapple_ring.gd`, `spikes.gd` (hurt and put you back where you stood a moment earlier, with a short control freeze; pogo-able), `trial_chest.gd`, `trial_portal.gd`, `trial_room.gd`.

**Trials** (`tools/levels/build_trials.py`)
- Every level and the village has a **trial portal** near the start (press E). It leads to a closed room high above the level (no-fly zone, spikes, its own camera limits) with a reward chest (2 tokens, once; reset in New Game+) and an exit portal:
  - Village: *Ring Run* (Human grapple), Forest: *Lantern Hop* (pogo), Coast: *Tiger Leaps* (double jump), Peak: *Crystal Dash* (Fox + crystals), Caves: *Crumbling Way*, Sky Ruins: *Sky Gauntlet* (rings, then Tiger + crystal).
  - Achievements *Daredevil* (first trial) and *Peak Performance* (all six).
- On the main path: a pogo lantern, a grapple ring and a dash crystal with sparks right after each level's start, and rings, a lantern and a crystal in the village playground. All optional.
- Every trial is cleared by a bot with normal inputs (and can't be cleared without its animal, or by flying over).
- Note: `build_sky.py` rewrites level 5, so run `build_trials.py` after it.

## v17: Combat & movement overhaul

**Controls**
- Mouse by default: **LMB attack**, **RMB special / dash**, **E** pick up / talk, **mouse wheel** next / previous form. J / K still work as second bindings.
- **Form wheel (hold Q)**: point the mouse at an animal (or anywhere in its direction) or scroll the mouse wheel; **release Q** to transform. Time slows a little, the hero keeps moving. The gamepad stick still works (and holds the hero still while choosing).
- **Rebinding**: every action has two slots, each can be a key or a mouse button (wheel included). Backspace clears a slot. Hint signs and the controls tutorial show your actual bindings.

**Combat** (`scripts/player/player.gd`, "Combat v2")
- **3-hit strings** for every animal: hit, hit, FINISHER (x2 damage, longer reach, knocks enemies away, bigger hit-stop). Every swing steps forward. Attack presses during recovery are buffered.
- **Switch-cancel**: right after landing a hit you can switch animals instantly and for free (no stamina, no cooldown). The next attack is a **SWITCH STRIKE** (x1.5 damage) and the combo keeps going.
- **Style meter** (`scripts/ui/style_meter.gd`): ranks D, C, B, A, S grow with hits, finishers, switch strikes and the number of different animals in the chain; higher ranks add up to +50% damage. Rank A+ refills stamina when the chain ends; rank S gives a token (up to 3 per level) and the *Wild Style* achievement. Getting hit breaks the chain.
- Common enemies (patrollers, frogs, bats) get knocked back by hits.

**Movement**
- Snappier acceleration, braking and turnarounds; speed carried in the air (from dashes, transformations, wall jumps) fades slowly.
- **Wall slide and wall jump** for every land animal. You can't kick off the same side twice in a row, so single walls (Tiger cliffs, towers) still need the Tiger; chimneys can be climbed.
- **Dodge dash** (RMB) for every animal without its own special: on the ground any time, in the air once per jump; you can't be hurt while dashing. Fox, Fish and the Human with a held item keep their own specials.
- **Momentum**: transforming during a dash keeps all the speed.

## v16: Living world

- **Grass** (`scripts/effects/grass_tufts.gd`): blades along every grass strip in the Forest and the village sway in the wind and bend away from the hero's feet.
- **Falling leaves** in the Forest and the village, **cloud wisps** drifting through the Sky Ruins (new `AmbientFX` kinds `leaves`, `wisps`).
- **Cave drips** (`scripts/effects/cave_drips.gd`): drops form under the rock near the camera, fall and splash on the floor. Ceilings and floors are found with raycasts, nothing placed by hand.
- **Water** (`scripts/effects/water_surface_fx.gd`): every water zone gets a wavy surface line, drifting glints and (deep water) rising bubbles.
- **Hero feel**: footstep sounds (a heavy thud for the Bear, quicker steps for the Fox and Squirrel) with a little dust; dust on jump take-off; a coloured shock ring on every transformation (a bigger double ring for a first transformation); a Bear landing from high up leaves a ring and a small shake (`scripts/effects/shock_ring.gd`, sfx `step`, `step_heavy`).

## v15: Boss sprites

- Thornback, Shelljaw and the Great Burrower now use real pixel-art sprite sheets (same outlined style as the Yeti) instead of shapes drawn in code: `tools/art/bosses_v2.py` writes `assets/sprites/enemies/{boar,crab,worm}/`.
  - Boar: idle, scrape (red eye, dust), run (4 frames), dazed (X eyes, wobble), hop.
  - Crab: idle, sideways walk (4 frames), raised claw wind-up, snap, flipped (legs flailing). Tinted blue under water.
  - Worm: head (mandibles open/close, rotated along its path), stuck head (X eyes), textured body segments. When it's stuck in a slab its body now goes straight down into the ground.
- Enraged bosses get a red tint, hits flash them white.

## v14: New Game+

- After the Sky Ruins are cleared, the main menu shows **New Game+ (NG+1)**. A panel explains it before you start.
- **You keep**: all 8 forms (unlocked from the start), upgrades, tokens, skins, achievements, records and the Boss Rush.
- **Starts over**: levels lock again from the Forest; crystals can be collected again and give tokens again.
- **Tougher every cycle** (capped at NG+3): enemies get +40% health per cycle and +1 damage, and move a bit faster; bosses get +35% health per cycle, and from NG+2 hit harder.
- An "NG+1" badge in the HUD and on the level title card; the village Elder greets you differently.
- **Prism skin** (rainbow bands with a sweeping glint) for finishing the Sky Ruins in New Game+. New achievements: *Once More*, *Full Circle*, *Crystal Hoarder* (the Golden skin now stays unlocked through NG+).
- Save field `ng_plus`.

## v13: Shelljaw — every level has a boss

- **Coast boss** (`scripts/objects/crab_boss.gd`): SHELLJAW the King Crab. On the beach its shell is too hard; it scuttles at you and snaps (a raised claw and a red "!" warn you). Then it leaps into the **tide pool** and fires bubbles. Swim into it as the **Fish** and it gets flipped onto the beach, belly up: now everything hurts it, and the Tiger's claws do double. New beach arena with a tide pool at the end of the Coast; achievement *Crab Cracker*.
- Every level now ends with a boss: Thornback (Forest), Shelljaw (Coast), Yeti (Peak), Great Burrower (Caves), Shadow (Sky Ruins). The Boss Rush skips Shelljaw (its arena has no tide pool).
- Par times adjusted for the new boss fights.

## v12: Thornback

- **Forest boss** (`scripts/objects/boar_boss.gd`): THORNBACK, a huge thorny boar at the end of the Forest, the first and gentlest boss. Hitting it while it stands just pricks you. It scrapes the ground (a red "!"), then charges: jump or fly over it so it rams the arena wall and gets dazed, then attack. Every third move it hops and throws thorns. Enraged, it charges twice in a row. New arena with its own checkpoint; achievement *Thorn in the Side*. It opens the Boss Rush (now 4 rounds).
- The controls tutorial box hides when a boss bar appears.

## v11: The Great Burrower

- **Caves boss** (`scripts/objects/burrower_boss.gd`): a giant worm swims under the floor (watch the dust trail) and bursts up under the hero. Its hide can't be hurt. Stand on one of the two glowing **stone slabs**: when it bursts up there it smashes its head and gets stuck for a few seconds. Then hit it; the Mole's claws do double damage. It also surfaces at the edge to spit rocks, and when enraged every dive shakes stalactites loose (warning marks on the floor). Body segments are spaced along the head's path, so it stays one connected worm. New arena at the end of the Caves with its own checkpoint; achievement *Worm Wrangler*. It is also round 2 of the Boss Rush.
- **Updraft** in the Sky Ruins (`scripts/objects/updraft_zone.gd`): warm rising air lifts a gliding Squirrel, so the first big gap can be crossed without the Bird.
- New sfx: `worm_rumble`, `worm_burst`, `worm_clang`.

## v10: Presentation

- **Night lighting** (`scripts/effects/lighting.gd`): each level gets a CanvasModulate night tint (the Caves are really dark) and soft 2D lights on the hero, checkpoint lanterns, crystals, berries, mushrooms, doors and the goal. The sky and HUD keep their colours. Toggle: Settings → Night lighting.
- **Boss intros**: entering an arena freezes the hero for a moment, the camera pans to the boss and a title card appears (Yeti — Guardian of the Summit, Shadow — The Stolen Light). The finishing blow plays in slow motion.
- **Gamepad vibration** on taking damage, hits, stomps, boss intros and boss kills (Settings → Gamepad vibration).
- **Title screen parade**: all eight forms run, fly and glide along the bottom of the main menu.

## v9: Flying Squirrel (8th form)

- **Squirrel** (`scripts/forms/squirrel_form.gd`): small and fragile (3 hearts), cheap to switch into (15). Hold **Jump** in the air to glide; gliding is not flying, so storm winds / No-Fly Zones don't stop it — an alternative to the Fox dash on every wind gap. Upgrades: *Long Glide* (fall slower, glide faster) and *Double Jump*.
- Sprites generated by `ONLY=squirrel python3 tools/art/characters_v2.py`. The form wheel, totem, journal and upgrade shop handle 8 forms.

## v8: Boss Rush, statistics

- **Boss Rush** (`scenes/levels/boss_rush.tscn`, door at the east end of the village, opens after the Sky Ruins): Thornback, the Yeti, the Great Burrower and the Shadow, back to back against the clock. Fainting restarts the whole rush; the best time is saved (achievement *Champion*).
- **Statistics** in the main menu: play time, difficulty, levels, stars, crystals, enemies defeated, falls, form switches, berries, favourite form, Boss Rush best.
- New sounds for berries, spitter seeds and the Shadow's shape changes (`python3 tools/audio/generate_sfx.py berry.wav ...` regenerates single files).
- The F9 debug unlock now only works in editor/debug builds.

## v7: Hard mode, skins, form journal

- **Difficulty** is picked at New Game. *Hard*: enemies ×1.5 health, +1 damage, 15% faster; bosses +30% health and +1 contact damage; no healing berries. Finishing the Sky Ruins on Hard unlocks the *Hardened* achievement.
- **Skins** (chosen at the village totem, a palette shader so they work for every form): Snow (beat the Yeti), Starlight (10 stars), Shadowy (beat the Shadow), Golden (all 31 crystals).
- **Forms journal** in the pause menu: hearts, strength, switch cost, what each form does (with keys) and the upgrades you own.
- **Level progress bar** at the bottom of the HUD with checkpoints and the goal.
- **Pause** shows the level, time, crystals, falls and your best; **speedrun timer** option in Settings.
- **Thorn spitter** enemy (shoots seeds) on the Coast and the Peak.
- Menus work with keyboard and gamepad (something is always focused). Fixed: fainting in the village (e.g. from Bird dives) no longer leaves you stuck at 0 hearts.

## v6: Story, Sky Ruins and the Shadow

- **Story**: New Game opens with an intro (Esc skips). The Elder and the Scout say new things as you progress. Clearing the final level for the first time plays the ending with credits and your run stats.
- **Level 5 "Sky Ruins"** (`scenes/levels/level_5.tscn`, generated by `python3 tools/levels/build_sky.py`): floating islands above the clouds, one section per form — Bird gap, Bear ruin wall, Fox wind gap, Tiger tower, Fish sky-pool gate, Mole cloud-dirt, moving platform — and 6 crystals. Own backgrounds, terrain and music (`tools/art/sky_ruins.py`, `generate_music.py sky_exploration`).
- **Final boss: the Shadow** (`scripts/objects/shadow_boss.gd`): a dark copy of the hero that keeps changing shape. Each shape is hurt only by its counter form, shown by the icon over its head: Shadow Bear ← Tiger, Shadow Fox ← Bear, Shadow Bird ← Bird (or a thrown stone), Shadow Tiger ← Fox. 30 HP, faster below half.
- **Healing berries** grow halfway between checkpoints and restore 35% of your health. Hearts now show halves.
- **Level title card** on the fade into a level (with your best stars).
- 2 new achievements (Light Bringer, Above the Clouds); 31 crystals in total.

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
