# Forager

A Godot 4 game written in typed GDScript with a code-first workflow. You never need the Godot editor: scenes, scripts and settings are text files, and everything runs from the command line.

**Status:** a playable character can run around an island, cut down trees and mine copper and iron. A villager gathers ore (pickaxe) and wood (axe) and brings each load back to the tent, past nine animated crafting stations and a small pond. Conveyor belts carry items; one runs from the camp's iron ore into the tent. The villager puts ore on a belt that leads to the tent whenever that is a shorter walk. Bushes are ready but switched off (`bushes_enabled` in `world_screen.gd`). Hearts in the top left corner show the player's health (nothing causes damage yet). Shadows of procedurally generated clouds drift over the island.

## The interface

While you play, the screen holds exactly two things: the **hearts** in the top left corner and your **hotbar** along the bottom. Nothing else opens on its own.

There are only two ways to open a menu:

1. **Your inventory**, at any time, with Tab, I or E (Esc closes it).
2. **A physical object in the world.** Walk up to it and click it:

| Object | What it opens |
|---|---|
| **Camp tent** | Camp upgrades, buildings, workers, defense and tower building, feasts and the lore tree, expeditions, gear, camp upgrades, the Living Charter and bounty contracts, the relic forge and ascension, sound and saving. |
| **Coastal ship** | Trading: load and launch cargo, sell goods, the trader caravan's offers, and *Set Sail* to the next island. |
| **Supply chest** | Its own storage, side by side with your pack. Click a stack to move it across. |
| **A placed building** | Its level and production, worker assignment, upgrade and demolition. |
| **A placed tower** | Level, target mode, its Lv.3 path choice, and dismantling. |
| **A work station** | The bench's own crafting jobs. |

Menus close with Esc, when you click the same object again, or when you walk away. A short one-line hint appears only while you are placing a building, a tower or a belt.

**Controls:** WASD, arrow keys or the left gamepad stick to move. Hold space, the left mouse button or the left gamepad face button (X on Xbox) to chop. M mutes the sound, F fast-forwards time, H sounds the rally horn.

**Mouse:** the tile under the cursor gets a border, and the view leans slightly towards the cursor. Set how far and how fast with `max_lean` and `lean_speed` on the `Camera` node in `app/src/screens/world/world_screen.tscn`.

**Camp:** click the tent to upgrade the island's stage, construct buildings and ship goods for gold. Stone, driftwood, berries and later iron, amber and pearls are gathered from deposits with the tool button. Pick a building in the camp menu, then click a free spot (right-click or Esc cancels). Stage upgrades, buildings and challenges pay Reputation. Buildings need a worker to produce: placing one auto-staffs it with an idle worker, and **right-clicking a building, deposit or ruin** in the world assigns/frees a worker — hired villagers visibly walk there and gather on their own. Buildings can be upgraded to Lv.3 (faster, more housing/comfort) or demolished for a refund by clicking the building itself. The camp menu's Living Charter section shows the current objective; claim it there.

**Chest:** stand next to the wooden chest by the tent and press the tool button to open or close it (4-frame lid animation). The chest menu follows the lid. It also shuts when you walk away. See [asset credits](app/assets/environment/chest/CREDITS.md).

**Voyage screen:** click the moored ship and choose *Set Sail*. The screen between worlds then opens: spend Reputation on the perk tree (click to unlock, right-click to refund, drag to move), choose Artifacts and Challenges, then Set Sail to a new island. Tab switches pages and Esc goes back; the island is paused meanwhile. Reputation is earned by growing the island (below).

**Conveyor belts:** select the belts in the hotbar, then click to place one, or hold and drag to lay a line. R turns, right-click or X removes. Q puts one of the selected item on the nearest belt within reach, or on the ground. Belts that end at the tent unload into the inventory; elsewhere the item drops onto the ground, where walking over it picks it up. Placed belts are not saved.

**Player look:** the slightly taller character is the default. To use the original, point `look` in `app/src/game/player/player.tscn` to `res://data/player_looks/original.tres`.

## Requirements

- [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), standard build (not .NET)

The scripts call `godot`. If it isn't on your `PATH` under that name, set `GODOT_BIN` to the full path of the executable:

```bat
:: Windows (cmd). Use the _console.exe so output shows up in the terminal.
set "GODOT_BIN=C:\Tools\Godot_v4.8-stable_win64_console.exe"
```

```bash
# Linux / macOS
export GODOT_BIN=/path/to/Godot_v4.8-stable_linux.x86_64
```

## Run and check

The Godot project lives in `app/`. Run these commands from the repository root.

| Task | Windows (cmd) | Windows (PowerShell) | Linux / macOS |
|---|---|---|---|
| Run the game | `app\run.bat` (or double-click) | `.\app\run.ps1` | `./app/run.sh` |
| Run all checks | `app\check.bat` | `.\app\check.bat` | `./app/check.sh` |

The launcher scripts in `app/` auto-detect Godot 4 on `PATH`, in `app/` or the repo root, and in standard install folders (falling back to `GODOT_BIN` if set). The existing helper scripts in `app/tools/` remain available as well.

### GPU selection (`mobile` + `--gpu-index 1`)

The project uses Godot's **`mobile`** renderer (Vulkan/D3D12/Metal), which supports Godot's native `--gpu-index` flag. The run scripts pass `--gpu-index 1` by default.

To check which GPU indices your system exposes, run with `--verbose`:

```bat
app\run.bat --verbose
```

To override the GPU index for a single run, pass `--gpu-index` explicitly:

```bat
app\run.bat --gpu-index 0
```

```powershell
.\app\run.ps1 --gpu-index 0
```

```bash
./app/run.sh --gpu-index 0
```

The checks import the project, run the tests and boot the main scene, all headless. They fail on any error **or warning**.

The underlying Godot commands:

```bash
godot --headless --path app --import     # needed after a fresh clone or when files are added
godot --path app                         # run the game
godot --headless --path app --script res://tests/framework/test_runner.gd
godot --headless --path app --script res://tests/framework/test_runner.gd -- --filter=screen_host
```

## Structure

```text
README.md
.gitignore
app/                     The Godot project
  project.godot          Engine settings, title and version
  assets/                Art, with a CREDITS.md for each source
  data/                  Game data as resources, such as item definitions and player looks
  src/
    main/                Composition root: wires the app and picks the first screen
    game/                Gameplay objects and rules, such as the player, trees and items
    core/                Reusable infrastructure with no game rules
    screens/             One folder per full screen, with its .tscn and .gd together
  tests/
    framework/           Small built-in test runner, no add-ons
    unit/                Tests for a single class
    integration/         Tests for scenes and the whole project
  tools/                 Run and check scripts
```

`Main` owns a `ScreenHost`, which shows one screen at a time. To add a screen, create `app/src/screens/<name>/` and call `screen_host.show_screen(scene)` from `Main`.

## Conventions

- **Type everything.** GDScript warnings are compile errors, including untyped declarations and unsafe access (see `[debug]` in `app/project.godot`).
- **Keep dependencies one-way.** `main` → `screens` → `game` → `core`. Screens report events with signals and don't reference each other.
- **Keep game rules out of scenes.** Put logic in plain classes so it can be tested without a scene. They belong in `app/src/game/`.
- **Avoid autoloads** unless something really must be global.
- **Commit `.uid` and `.import` files.** Godot generates them and uses them to track references. `.godot/` is only a cache and is ignored.

## Writing tests

Add a `test_*.gd` file under `app/tests/unit/` or `app/tests/integration/`. The runner finds it automatically:

```gdscript
extends TestCase

func test_addition() -> void:
	assert_eq(1 + 1, 2)
```

Each `test_*` method gets a fresh instance inside the scene tree and may use `await`. Override `before_each()` and `after_each()` for setup and cleanup. A test fails on a failed assertion, on any engine error or warning, or if it asserts nothing.

## Credits

Character sprites by [SnowHex](https://snowhex.itch.io/pixel-plains), from Pixel Plains. See the [asset credits](app/assets/characters/pixel_plains/CREDITS.md) for the licence terms.

Tree sprites by [Zed](https://zedpxl.itch.io/). **No licence was found for them**, so get permission or replace them before publishing. See the [asset credits](app/assets/environment/zed_trees/CREDITS.md).

Item sprites by [Saiko Chan](https://twitter.com/SaikoChanArt). **No licence was found for them** either. See the [asset credits](app/assets/items/saiko_tools/CREDITS.md).

More item sprites and the heart by "Pit". **No licence was found for them** either. See the [asset credits](app/assets/items/pit_items/CREDITS.md).

Machine and prop sprites by [Penusbmic](https://penusbmic.itch.io/stranded-factory-pack), extracted from `stranded_sprites.zip`. **This is a paid pack**, so check the licence before publishing. See the [machine credits](app/assets/machines/stranded/CREDITS.md) and [prop credits](app/assets/environment/stranded_props/CREDITS.md).

Bush sprite from [Vecteezy](https://www.vecteezy.com/vector-art/66914960-simple-bush-in-pixel-art-style). **This is paid artwork**, so get the licence or replace it before publishing. See the [bush credits](app/assets/environment/vecteezy_bush/CREDITS.md).

Modular island tiles and blossom tree sprite by **h4rd3r** (from [Pinterest pin 52846995619811345](https://de.pinterest.com/pin/52846995619811345/)). **No licence was found for it**, so get permission or replace it before publishing. See the [island credits](app/assets/environment/h4rd3r_tiles/CREDITS.md).

### Clicky Islands Gameplay Loop

The world includes the complete Clicky Islands incremental city-builder loop alongside movement and axe chopping:

- **Click & Hover-Click Gathering:** Left-click berries, wheat, fish, iron ore, amber, pearl oysters or ancient ruins. Chopping trees with the axe (`Space`) also yields Wood.
- **Workers & Automation:** Hire villagers (capped by Hut/Cottage housing, boosted by Island Comfort), then **right-click** any resource node or building to assign/unassign an idle worker.
- **Production Chains & 16 Buildings (+5 Decorations):** Snap-place `Hut`, `Cottage`, `Lumber Mill`, `Masonry`, `Farm`, `Bakery`, `Brewery`, `Smeltery`, `Jeweler`, `Market` (auto-sell at Stage 4), `Cauldron` (brew blessings at Stage 3), `Watchtower` (Reputation + discovers Ancient Ruins), `Apiary`/`Meadery` (honey chain), `Windmill` (Wheat → Flour) and `Smokehouse` (Fish → Smoked Fish), plus beauty-boosting decorations. Every building upgrades to Lv.3 and can be demolished for a refund.
- **Shipping Boat:** Click the moored wooden ship to open its trading menu: load goods, launch a run for Gold, sell directly to the crew, or take the caravan's offers. Unlock Markets at Village II to automate sales.
- **12 Island Stages (`Camp` → `Eternal Realm`):** Upgrade stage by stage for new buildings, resources, bonuses, and Victory/Endless mode.
- **Voyage / Meta Progression (`Set Sail`):** Spend permanent **Reputation** on a 22-perk **Meta Tree** (right-click owned leaf perks to refund), crack **Fossils** from Ancient Ruins at the **Researcher's Table** for 15 permanent **Artifacts**, toggle run **Challenges**, and regenerate larger procedural modular islands with autosave + manual Save (`user://clicky_save.json`).

### The Living Charter (0.3.0) — roughly 50 hours, guided

Every system now feeds one **50-objective Charter**, claimed strictly in order at the camp tent for gold, gems, lore, XP and Reputation. Progress is lifetime-based, so it happily spans many islands and ascensions: gather and build (Ch. I), work the chains and brew blessings (Ch. II), hold the shore against waves and bosses (Ch. III), survive the Northgard year — seasons, winter, lore, gear, feasts (Ch. IV), raise a Kingdom and master the forge (Ch. V), chase 50/100 waves, Mastery 40 and Realm 5 in Endless (Ch. VI), complete the Eternal Hearth — decorations, beauty, the Trader Caravan, storms and mastered workers (Ch. VII), then chase the Smoke & Elder horizons — smoked fish, Elder Krakens, treasure hunting and the Eternal Realm (Ch. VIII). See [docs/living_charter.md](docs/living_charter.md) for the full roadmap.

New/refined systems in this pass:

- **Workers in the world:** hired villagers/golems are visible, walk to their job, harvest deposits and dig ruins on their own, and staff production buildings. Right-click any deposit, ruin or building to assign/unassign.
- **Building levels (Lv.1–3) & demolish:** upgrade any building for speed, multiplied housing/comfort, bigger market sales and more lore — or tear it down for a 50% refund and rebuild your base differently.
- **BTD6 tower specializations:** at Lv.3 pick Path A or B for every tower (Sharpshooter/Multishot arrows, Mortar/Cluster cannons, Deep Chill/Ice Shards frost, Arc Storm/Overcharger tesla, Siege Piercer/Deadeye ballista, Solar Lance/War Aura beacon, and the honey-powered Hive Tower's Royal Guard/Honey Trap bee swarms); paths double in strength at Lv.5 and can be re-specialized for gold.
- **Elite wave affixes:** every 10th wave is Swift, Armored, Regenerating, Giant, Phasing (ghostly raiders immune to slows) or Brooding (raiders burst into scouts on death) — call the raid from the camp tent and plan your towers (and Rally Horn) around it.
- **0.3.0 additions:** Trader Caravan rotating offers, weather fronts (rain crops, storms slow workers), worker professions with XP levels, decorations & beauty tiers, the Hive Tower with honey costs, Windmill/Smokehouse production chains, Storm Heron & Stone Golem raiders, and a fully synthesized sound bank (**M** to mute).
- **Island Temperaments:** each island rolls two seeded mutators (Bountiful, Golden Shoals, Raider Seas, Lore-Rich, Fertile, Stony, Frostbitten, Guild Port), previewable on the Voyage screen before you set sail — reroll the seed, pick your island's flavour, replay forever.
- **Polish:** feasts now keep the camp warm in winter, the camp menu follows the Charter, and chopping/mining, town production, defense, seasons and the meta-progression all pay into the same lifetime counters and achievements.
