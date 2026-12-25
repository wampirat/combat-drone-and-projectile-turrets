# State of the mod and plan

Written on 2026-12-25 for version 1.0.3, the newest on the portal. The numbers B5 to B7 are used by the tests. B1 to B4, B9, B11 and B12 are fixed in 1.1.0. "Measured" means seen in Factorio 2.1.28 with `dev/test.ps1` or `dev/shoot.ps1`, the rest was read in the code.

## What there is

`prototypes/` (casing, ammo, launcher, turrets, technology, sounds), `data-final-fixes.lua` (research for grenades also counts for encased ones), a migration, texts in English and Polish, a thumbnail. No script (`control.lua`), no own graphics.

| Thing | What it does |
|---|---|
| Sabot casing | Item from 1 iron plate and 2 copper cables; every encased ammo needs one |
| 7 encased ammos | Grenade, cluster grenade, poison, slowdown; defender, distractor, destroyer |
| Capsule launcher | Handheld gun, range 35, takes all encased ammo |
| Projectile turret | Red gun turret, electric, range 5 to 25, a shot per second, grenades and capsules |
| Drone turret | Black gun turret, electric, range 30, a shot every 1.5 s, combat robots |
| 3 technologies | Capsule launcher, then projectile turret, then drone turret |
| 5 `encased-...` technologies | Encased ammo beyond the grenade, each after the launcher and the vanilla technology of its capsule |

Repository: `wampirat/combat-drone-and-projectile-turrets` on GitHub, public. Portal: the mod of the same name, owner wampirat, titled "(BETA)", described as work in progress, 99 downloads on 2026-12-25, no pictures. Licence: MIT, wampirat, the same in both places.

What works (measured, base game and Space Age): all 7 ammos fire and have their effect, both turrets need power, the dead zone is kept, the launcher fires both kinds of ammo.

## Bugs

| No. | Bug | Evidence |
|---|---|---|
| B5 | At the shortest allowed distance grenades hurt the turret itself (225 of 400 health left after one fight) and walls: dead zone 5, blast radius 6.5 | Measured |
| B6 | Grenades fall behind a running enemy: 3 shots, no hit. `lead_target_for_projectile_speed` is not set | Measured |
| B7 | No limit on robots: one drone turret had 30 defenders at once and used 40 capsules in a minute on one target | Measured |
| B8 | Defenders and destroyers appear at the target and at once fly back to circle the turret, away from a target 20 tiles off. Distractors stay | Measured |
| B10 | `thumbnail.png` is a 1024 x 1024 JPEG with a wrong ending and metadata of an image generator. The game's docs advise 144 x 144 | Checked |

## Plan

1. **Rewrite:** done, the prototypes were compared before and after.
2. **Clear bugs:** done. The icons of the casing and the ammo are still made from vanilla ones until step 4.
3. **Rules that need the user's decision:** B5 (larger dead zone, or no damage to own things), B6 (lead the target), B7 and B8 (limit of robots, and whether they stay with the enemy or guard the turret). A limit needs a script, the mod's first.
4. **Renders:** skill `turret-graphics`. One animated draft of the projectile turret first, then the drone turret, launcher, casing and ammo icons, technology pictures, remnants. This also closes B9 for good.
5. **Tests:** Space Age with its quality levels and space platforms, the windows and sounds by the user in the game.
6. **Release:** new thumbnail from a real screenshot (B10), description and pictures in `dev/portal`, version 1.1.0, skill `release-mod`. "(BETA)" and "WIP" go if the user agrees.

One mod is enough: unlike the trains, the sheets of two turrets are a few MB, so a separate graphics mod is not needed.
