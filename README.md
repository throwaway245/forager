# Forager

A Godot 4 game written in typed GDScript with a code-first workflow. You never need the Godot editor: scenes, scripts and settings are text files, and everything runs from the command line.

**Status:** a playable character can run around a small field and cut down trees with an axe.

**Controls:** WASD, arrow keys or the left gamepad stick to move. Hold space, the left mouse button or the left gamepad face button (X on Xbox) to chop.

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

| Task | Windows | Linux / macOS |
|---|---|---|
| Run the game | `app\tools\run.bat` | `app/tools/run.sh` |
| Run all checks | `app\tools\check.bat` | `app/tools/check.sh` |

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
