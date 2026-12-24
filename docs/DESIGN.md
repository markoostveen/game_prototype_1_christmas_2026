# PLENTY - design & build notes

*Feed the world, one belt at a time.* First-person, low-poly factory game (Godot 4.7, GDScript, Forward+).
Runs on Linux and Windows. No external art: every mesh is built in code, every sound is synthesised by `tools/synth_audio.mjs`.

## Pillars
1. **Build anywhere.** Machines are never restricted to areas. Location only gives *bonuses* (fertile soil, near water, high wind).
2. **Machines want your hands.** Everything runs by itself; each station also has a *gadget* (valve, pump, ladle, bellows...).
   Working it well fills the station's **Zest** meter: up to 2x speed, fading over time. Helper bots automate it later.
3. **Optimise.** Belts, splitters, power, overclocks, precision, efficiency goggles, per-minute stats.
4. **Lush place to be.** Seeded island: biomes, river, lakes, wind-blown grass, wildlife, day/night.

## Loop
Grow -> process -> belt to the Launch Pad -> carrot rocket feeds a region -> hearts (currency) + tech unlock -> bigger chains.
Six regions; finishing the last one ends world hunger (win), then sandbox continues.

## Conventions
- Units: metres. Sea level y=0. Island grid 256x256 cells of 2 m, centred on origin. HQ yard at the centre.
- Station local axes: **inputs on -X, outputs on +X, operator side (gadget) on +Z**. Belt/port height 1.0 m.
- Vertex colour is sRGB. Machines: `COLOR.a` < 1 = emissive. Flora: `COLOR.a` = wind sway weight. `UV.x`=1 marks accent trim.
- `LP` (scripts/mesh/lp.gd) builds flat-shaded meshes; triangles are given counter-clockwise seen from outside.
- Simulation is `Factory.tick(dt)`, independent of rendering, so tests can run it headless at any speed.

## Data (see scripts/db.gd, the single source of truth)
Items, recipes, buildings, regions, unlock tiers, upgrade costs.

## Physics layers
1 world, 2 buildings, 3 player, 4 interact, 5 belts, 6 slabs

## Progress log
- World generation, flora, sky, water: done.
- Stations, belts, power, launch pad, gadgets, save/load: done, covered by `tests/test_sim.gd`.
- Player, builder, HUD, tutorial, tablet, audio, wildlife: done, covered by `tests/test_world.gd`.
- Pacing: the bot in `tests/balance.gd` wins in about 100 minutes without upgrades, gadgets or launch bonuses.
- Creatures (`scripts/life/pal*.gd`): 7 species, 14 individuals, talking mats, friendship, Friends tab. Homes are picked once per island and saved.
- Islands (`scripts/isles.gd`, `scripts/travel.gd`, `scripts/village/`, `scripts/life/bird.gd`): six themed islands with villages.
  All seven `World`s stand in one scene, at `Isles.CELLS` on a 512 m grid; `World.ocean()` fills the empty cells.
  `main.world` is the home island, `main.worlds` all of them, `G.world` the one the player is on (`main.locate`).
  `WorldData`, `clear_area` and villages work in metres from the middle of their island; `World.ground/biome/...` and
  `main.ground_at` take scene coordinates. `main.look_from` swaps plants for stand-in trees beyond about 540 m, and
  villagers only live within 340 m of the camera (`Village.AWAKE`). They have no saved state: their place follows from
  the hour (`Village.plan_for`). The village economy (`G.villages`) runs for all islands all the time.
- Flights (`Travel.route`, `Travel._fly`) follow a curve over the real sea. The first skip jumps to the approach, the second lands.
