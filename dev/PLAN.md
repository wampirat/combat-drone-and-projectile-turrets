# State of the mod and plan

Written on 2026-12-25 for version 1.0.3, the newest on the portal. Of the bugs B1 to B12 all but B10 are fixed in 1.1.0, see `changelog.txt`; the numbers are used by the tests while a bug is open. "Measured" means seen in Factorio 2.1.28 with `dev/test.ps1` or `dev/shoot.ps1`, the rest was read in the code.

## What there is

`prototypes/` (casing, ammo, launcher, turrets, technology, sounds), `data-final-fixes.lua` (research for grenades also counts for encased ones), a migration, texts in English and Polish, a thumbnail. `control.lua` limits the robots of a drone turret and sends them to the enemies in its range. No own graphics yet.

| Thing | What it does |
|---|---|
| Sabot casing | Item from 1 iron plate and 2 copper cables; every encased ammo needs one |
| 7 encased ammos | Grenade, cluster grenade, poison, slowdown; defender, distractor, destroyer |
| Capsule launcher | Handheld gun, range 35, takes all encased ammo |
| Projectile turret | Red gun turret, electric, range 5 to 25, a shot per second, grenades and capsules |
| Drone turret | Black gun turret, electric, range 30, a shot every 1.5 s, combat robots |
| 3 technologies | Capsule launcher, then projectile turret, then drone turret |
| 4 `drone-turret-capacity-...` technologies | 5 more robots per drone turret each, counted by the script |
| 5 `encased-...` technologies | Encased ammo beyond the grenade, each after the launcher and the vanilla technology of its capsule |

Repository: `wampirat/combat-drone-and-projectile-turrets` on GitHub, public. Portal: the mod of the same name, owner wampirat, titled "(BETA)", described as work in progress, 99 downloads on 2026-12-25, no pictures. Licence: MIT, wampirat, the same in both places.

What works (measured, base game and Space Age): all 7 ammos fire and have their effect, both turrets need power, the dead zone is kept, the launcher fires both kinds of ammo.

## Bugs

| No. | Bug | Evidence |
|---|---|---|
| B10 | `thumbnail.png` is a 1024 x 1024 JPEG with a wrong ending and metadata of an image generator. The game's docs advise 144 x 144 | Checked |

## Plan

1. **Rewrite:** done, the prototypes were compared before and after.
2. **Clear bugs:** done. The icons of the casing and the ammo are still made from vanilla ones until step 4.
3. **Rules (B5 to B8):** done. Decided by the user: grenades hurt own things by default and a startup setting turns that off (B5); 10 robots per turret and technologies that raise the limit (B7). robots hunt enemies in the range of the turret and return when there are none (B8); the script makes the prey their owner, which they circle. Distractors cannot move. Turrets lead the target (B6).
4. **Renders:** skill `turret-graphics`. Models of both turrets are in `dev/render`, their drafts work in the game and wait for the user's OK; the prototypes still use the tinted gun turret. One animated draft of the projectile turret first, then the drone turret, launcher, casing and ammo icons, technology pictures, remnants. This also closes B9 for good.
5. **Tests:** Space Age with its quality levels and space platforms, the windows and sounds by the user in the game.
6. **Release:** new thumbnail from a real screenshot (B10), description and pictures in `dev/portal`, version 1.1.0, skill `release-mod`. "(BETA)" and "WIP" go if the user agrees.

One mod is enough: unlike the trains, the sheets of two turrets are a few MB, so a separate graphics mod is not needed.
