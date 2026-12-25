---
name: turret-graphics
description: Make or change the graphics of Combat Drone And Projectile Turrets - 3D model, render of all directions, shadows, raising and shooting animations, icons, remnants, technology pictures. Use for the look of a turret, the launcher, casing or ammo ("grafika wieżyczki", "render", "ikona", "animacja", "wygląd").
---

# Turret and item graphics

Everything is rendered from own models. Never copy the game's art into the mod. `dev/render/README.md` says how to use the renderer.

## Order of work

1. **Model.** Look at the gun, laser and rocket turrets in the game first. What the user wants, from the trains mod: in the style of the game and not like AI art; used, with dirt and rust; animated from the first draft; clear at a glance which turret is which, not only by colour.
2. **Draft** in a copy of the mod: 1 sample per axis, every fourth direction.
3. **See it in the game** with `dev/shoot.ps1 -Mod <copy>`, folded and shooting.
4. **Show the user a picture from the game and wait for their OK.** Drafts are cheap, a few rounds are normal.
5. **Final** render, 3 samples per axis, all directions, in the background, with a new folder for the frames. Then step 3 again.
6. **Clean up** after the merge: raw frames, copies, test output. Commit the model and renderer together with the sheets.

## What a turret needs

Check the fields in `doc-html\prototype-api.json` (`AmmoTurretPrototype`, `TurretGraphicsSet`, `RotatedAnimation8Way`). The gun turret of the base game, `data/base/prototypes/entity/turrets.lua`, is the pattern:

- `graphics_set.base_visualisation`: the base, which does not turn;
- `folded_animation`, `preparing_animation`, `folding_animation`: 4 directions, raising in 5 frames;
- `prepared_animation`, `attacking_animation`: 64 directions, 2 frames with recoil;
- a shadow layer (`draw_as_shadow`) for each, and a mask with `apply_runtime_tint` for the player's colour;
- `projectile_center` and `projectile_creation_distance` at the muzzle, less 1 tile of height, because projectiles are drawn 1 tile above their position. Check the first tick of a shot in 8 directions;
- corpse, water reflection, icon 64 x 64, technology picture 256 x 256.

## Settled values from the trains renderer

- 64 units are one tile, z is up, sheets have `scale = 0.5`. The camera looks down at 45 degrees, so a height of h tiles is drawn `h * sqrt(0.5)` higher.
- Light for shadows is `{-1, 0, 2}`, which matches the game.
- A turning head uses `View::head`: 64 directions, clockwise from north, without the stretching of wagons.
- Dirt moves with the part. For a moving part turn the point back to where it was at rest before taking the noise, or the part shimmers. Compare several frames, a still picture does not show it.
- Pack with the 256 colour palette of `quant.cpp`: much smaller files without a visible loss.
- Save PNG files without metadata.
