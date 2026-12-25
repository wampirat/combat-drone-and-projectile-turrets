# State of the mod and plan

Written on 2026-12-25 for version 1.0.3, the newest on the portal. Of the bugs B1 to B12 all but B10 are fixed in 1.1.0, see `changelog.txt`; the numbers are used by the tests while a bug is open. "Measured" means seen in Factorio 2.1.28 with `dev/test.ps1` or `dev/shoot.ps1`, the rest was read in the code.

## What there is

`prototypes/` (casing, ammo, launcher, turrets, technology, sounds), `data-final-fixes.lua` (research for grenades also counts for encased ones), a migration, texts in English and Polish, a thumbnail. `control.lua` limits the robots of a drone turret, sends them to the enemies in its range and throws the halves of the casing. The pictures are in the mod `combat-drone-and-projectile-turrets-graphics`, rendered with `dev/render`.

| Thing | What it does |
|---|---|
| Sabot casing | Item from 1 iron plate and 2 copper cables; every encased ammo needs one |
| 7 encased ammos | Grenade, cluster grenade, poison, slowdown; defender, distractor, destroyer |
| Capsule launcher | Handheld gun, range 35, takes all encased ammo |
| Projectile turret | Electric, range 5 to 25, a shot per second, grenades and capsules |
| Drone turret | Electric, range 30, a shot every 1.5 s, combat robots |
| 3 technologies | Capsule launcher, then projectile turret, then drone turret |
| Quality (optional mod) | Works with and without Space Age: longer range and more damage come from the game, and a drone turret has 1 more robot per quality level (a proposal, the user has not confirmed it) |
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
2. **Clear bugs:** done.
3. **Rules (B5 to B8):** done. Decided by the user: grenades hurt own things by default and a startup setting turns that off (B5); 10 robots per turret and technologies that raise the limit (B7). robots hunt enemies in the range of the turret and return when there are none (B8); the script makes the prey their owner, which they circle. Distractors cannot move. Turrets lead the target (B6).
4. **Renders:** skill `turret-graphics`. Final sheets of both turrets are in the mod, after the user approved the drafts, with a mask for the player's colour. The casing is closed around the load from the muzzle on (frames of the projectile's animation) and opens after 7 ticks: `created_effect` starts a delayed trigger, and `control.lua` throws the halves forward, each a little differently. The particle effect of the game cannot do that, its random offset does not turn with the shot. Projectiles are drawn 1 tile above their position, so `projectile_center` is the muzzle less 1 tile. Wrecks, icons and technology pictures are approved and final. The casing is 0.27 tiles wide, so it fits the bores of 0.26 and 0.23, and its load is drawn at 55 %. The casing in flight waits for the user's OK.
5. **Tests:** quality levels and space platforms are checked by `dev/test.ps1`: legendary turrets reach farther, encased grenades grow with quality, both turrets shoot asteroids. Destroyers do not hurt asteroids, which is the same for thrown ones. Left: windows and sounds, by the user in the game.
6. **Release:** new thumbnail from a real screenshot (B10), description and pictures in `dev/portal`, version 1.1.0, skill `release-mod`. "(BETA)" and "WIP" go if the user agrees.
7. **Mine turret, version 1.2.0:** a third turret, only after 1.1.0 is out. Asked for by the user:
   - it faces one of 8 directions and throws encased land mines into a rectangle in front of it, some distance away;
   - it keeps watch over the number of mines there and throws more when there are too few;
   - mines it has thrown should leave no ghosts when they explode.

   Ideas shown to the user, numbers only as examples, nothing tried in the game: a rectangle of 20 x 8 tiles, 15 tiles away; a script counts all mines of the player in it every few seconds, so neighbouring turrets share them; below 12 it refills to 20; a mine lands on a random free spot; the rectangle is shown when the turret is selected. The diagonal directions need their own counting and drawing. It needs its own model, technology and tests.

The user wants two mods, logic and graphics, so that a fix of the logic does not make players download the pictures again. The graphics mod has its own version, starting at 1.0.0, and is published first.
