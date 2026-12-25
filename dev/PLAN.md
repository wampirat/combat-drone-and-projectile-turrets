# State of the mod and plan

Written on 2026-12-25 for version 1.0.3, the newest on the portal. The numbers B1 to B7 are used by the tests. "Measured" means seen in Factorio 2.1.28 with `dev/test.ps1` or `dev/shoot.ps1`, the rest was read in the code.

## What there is

One file, `data.lua` (402 lines), texts in English and Polish, a thumbnail. No script (`control.lua`), no own graphics or sounds.

| Thing | What it does |
|---|---|
| Sabot casing | Item from 1 iron plate and 2 copper cables; every encased ammo needs one |
| 7 encased ammos | Grenade, cluster grenade, poison, slowdown; defender, distractor, destroyer |
| Capsule launcher | Handheld gun, range 35, takes all encased ammo |
| Projectile turret | Red gun turret, electric, range 5 to 25, a shot per second, grenades and capsules |
| Drone turret | Black gun turret, electric, range 30, a shot every 1.5 s, combat robots |
| 3 technologies | Capsule launcher, then projectile turret, then drone turret |

Repository: `wampirat/combat-drone-and-projectile-turrets` on GitHub, public. Portal: the mod of the same name, owner wampirat, titled "(BETA)", described as work in progress, 99 downloads on 2026-12-25, no pictures. Licence: MIT, wampirat, the same in both places.

What works (measured, base game and Space Age): all 7 ammos fire and have their effect, both turrets need power, the dead zone is kept, the launcher fires both kinds of ammo.

## Bugs

| No. | Bug | Evidence |
|---|---|---|
| B1 | The drone turret needs flying robot frames, but its technology does not require robotics, so it can be researched and not built | Measured |
| B2 | Six encased ammos are unlocked by vanilla technologies (defender, military 3 and others) even when the capsule launcher, and so the casing, is not researched | Measured |
| B3 | Explosives research does nothing for encased grenades: +145% for thrown ones, 0 for encased. The gun turret research does not count for these turrets either | Measured, second part read |
| B4 | Turrets and launcher shoot without a sound: no `sound`, and the sound effects of the thrown capsules are not copied | Read |
| B5 | At the shortest allowed distance grenades hurt the turret itself (225 of 400 health left after one fight) and walls: dead zone 5, blast radius 6.5 | Measured |
| B6 | Grenades fall behind a running enemy: 3 shots, no hit. `lead_target_for_projectile_speed` is not set | Measured |
| B7 | No limit on robots: one drone turret had 30 defenders at once and used 40 capsules in a minute on one target | Measured |
| B8 | Defenders and destroyers appear at the target and at once fly back to circle the turret, away from a target 20 tiles off. Distractors stay | Measured |
| B9 | `gun-magazine` does not exist, so the casing icon falls back to an orange iron plate, which hides most of every ammo icon | Measured |
| B10 | `thumbnail.png` is a 1024 x 1024 JPEG with a wrong ending and metadata of an image generator. The game's docs advise 144 x 144 | Checked |
| B11 | Polish texts have mistakes, such as "dostosowywania broń ręcznych" | Read |
| B12 | `info.json` asks for any `base`, not 2.1.28 | Read |

## Plan

1. **Rewrite.** Split `data.lua` into `prototypes/` (ammo as a table, turrets, launcher, technologies), drop the unused fields (`icon_mipmaps`, copied `capsule_action`), and compare the prototypes before and after: nothing may change yet. Tests pass.
2. **Clear bugs:** B1, B2, B3, B4, B9, B11, B12, each with its number removed from the tests.
3. **Rules that need the user's decision:** B5 (larger dead zone, or no damage to own things), B6 (lead the target), B7 and B8 (limit of robots, and whether they stay with the enemy or guard the turret). A limit needs a script, the mod's first.
4. **Renders:** skill `turret-graphics`. One animated draft of the projectile turret first, then the drone turret, launcher, casing and ammo icons, technology pictures, remnants. This also closes B9 for good.
5. **Tests:** Space Age with its quality levels and space platforms, the windows and sounds by the user in the game.
6. **Release:** new thumbnail from a real screenshot (B10), description and pictures in `dev/portal`, version 1.1.0, skill `release-mod`. "(BETA)" and "WIP" go if the user agrees.

One mod is enough: unlike the trains, the sheets of two turrets are a few MB, so a separate graphics mod is not needed.
