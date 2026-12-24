# PLENTY

*Feed the world, one belt at a time.* A low-poly factory game for Linux and Windows, made with Godot 4.7.

You run an old cannery on a lush island. Grow crops, belt them through machines, and load the results into a
giant carrot rocket. Every launch lowers world hunger and unlocks better food, from carrots to feast boxes.

## Play

| | Linux | Windows |
|---|---|---|
| Start | `./run.sh` | `run.bat` |
| Built game | `build/linux/plenty.x86_64` | `build\windows\plenty.exe` |

The start scripts use the built game if it exists, otherwise they run the project through Godot 4.7 or newer
(`./run.sh --dev` always does). A GPU with Vulkan support is needed. Graphics presets are in Settings.

## Controls

| Key | Action | Key | Action |
|---|---|---|---|
| WASD, Shift, Space | Walk, sprint, jump | Q | Build menu |
| E | Use a gadget, open a machine, pick food | 1-9 | Hotbar |
| Left / right mouse | Place / go back | B | Conveyor |
| Wheel, R | Turn 15° / 90° | C, middle mouse | Copy a machine |
| Ctrl | Place without snapping | X | Dismantle, full refund |
| PgUp / PgDn | Conveyor pole height | G | Efficiency goggles |
| Tab | Tablet: world, production, islands, map, help | V / F | Third person / head lamp |
| T | Whistle for Gusty, the bird that flies you to other islands | | |

## How it works

- **Build anywhere** on the procedurally generated island. Fertile soil, water and hilltops give bonuses.
- **Every machine runs by itself**, and has a gadget to play with: valves, bellows, a ladle, a cow. Playing well
  fills its *zest*, which makes it up to twice as fast for a while.
- **Upgrade** speed, precision, or buy a helper bot that works the gadget for you.
- **Creatures** live all over the island. They hop on word buttons to talk (`ME PLAY YOU`); press a word to
  answer, or pet them. They grow fond of you, bring hearts, and `LOOK` leads you towards hidden treasure.
- **Six inhabited islands**, one per region. They lie around yours in the same sea.
  Press T, hop on the bird and pick one; look around with the mouse on the way, or press E to skip ahead. Villagers work, play, eat together,
  dance by the fire and sleep, and your rockets land in their village. Pick which island gets the food on the tablet.
  Fed islands build houses and send hearts; hungry ones mope. Machines can only be built at home, and keep running
  while you travel.
- The game saves every minute, when you feed a region, and when you quit from the pause menu.

## Development

| Command | What it does |
|---|---|
| `tools/check.sh` | Compile every script |
| `tools/test.sh` | Simulation tests: belts, power, recipes, saves |
| `tools/world_test.sh [island...]` | Gameplay tests on a real island |
| `godot --headless --path . res://tests/balance.tscn` | A bot plays the whole economy and prints the pacing |
| `node tools/synth_audio.mjs` | Regenerate all sounds (needs ffmpeg) |
| `tools/offscreen.sh -s 640x640 res://tests/icons.tscn` | Regenerate the icons (Linux, needs gamescope) |
| `tools/export.sh` | Build the Linux and Windows releases |

All game data (prices, recipes, regions) lives in `scripts/db.gd`. Design notes are in `docs/DESIGN.md`.
There is no imported art: meshes are built in code and sounds are synthesised. The fonts, Fredoka and Lilita One,
are under the Open Font License (see `assets/fonts`).
