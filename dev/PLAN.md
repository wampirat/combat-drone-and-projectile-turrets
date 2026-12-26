# State of the mod and plan

Written on 2026-12-25 for version 1.0.3, the newest on the portal. The bugs B1 to B12 are fixed in 1.1.0, see `changelog.txt`; the numbers are used by the tests while a bug is open. "Measured" means seen in Factorio 2.1.28 with `dev/test.ps1` or `dev/shoot.ps1`, the rest was read in the code.

## What there is

`prototypes/` (casing, ammo, launcher, turrets, technology, sounds), `data-final-fixes.lua` (research for grenades also counts for encased ones), `help.lua` (tips and the demonstrations of the Factoriopedia), a migration, texts in English and Polish, a thumbnail. `control.lua` limits the robots of a drone turret, sends them to the enemies in its range and throws the halves of the casing. The pictures are in the mod `combat-drone-and-projectile-turrets-graphics`, rendered with `dev/render`.

| Thing | What it does |
|---|---|
| Sabot casing | Item from 1 iron plate and 2 copper cables; every encased ammo needs one |
| 7 encased ammos | Grenade, cluster grenade, poison, slowdown; defender, distractor, destroyer |
| Capsule launcher | Handheld gun, range 35, takes all encased ammo |
| Projectile turret | Electric, range 5 to 25, a shot per second, grenades and capsules |
| Drone turret | Electric, range 30, a shot every 1.5 s, combat robots |
| 3 technologies | Capsule launcher, then projectile turret, then drone turret |
| Space Age (optional) | Works on platforms; on Aquilo the turrets freeze like gun turrets, with frost of their own |
| Quality (optional mod) | Works with and without Space Age: better turrets reach farther and better ammo does more damage, as in the game. The limit of robots does not grow, decided by the user |
| 4 `drone-turret-capacity-...` technologies | 5 more robots per drone turret each, counted by the script |
| `weapon-shooting-speed-3` to `-6` of the game | Speed up all three turrets and the launcher by 10, 20, 30 and 40 %, so twice as fast with all. The recoil follows the shots by itself; `mine-turret.lua` shortens its pause. Asked for by the user |
| 5 `encased-...` technologies | Encased ammo beyond the grenade, each after the launcher and the vanilla technology of its capsule |

Repository: `wampirat/combat-drone-and-projectile-turrets` on GitHub, public. Portal: the mod of the same name, owner wampirat, titled "(BETA)", described as work in progress, 99 downloads on 2026-12-25, no pictures. Licence: MIT, wampirat, the same in both places.

What works (measured, base game and Space Age): all 7 ammos fire and have their effect, both turrets need power, the dead zone is kept, the launcher fires both kinds of ammo.

## Bugs

None known. B1 to B12 are fixed in 1.1.0.

## Plan

1. **Rewrite:** done, the prototypes were compared before and after.
2. **Clear bugs:** done.
3. **Rules (B5 to B8):** done. Decided by the user: grenades hurt own things by default and a startup setting turns that off (B5); 10 robots per turret and technologies that raise the limit (B7). robots hunt enemies in the range of the turret and return when there are none (B8); the script makes the prey their owner, which they circle. Distractors cannot move. Turrets lead the target (B6).
4. **Renders:** skill `turret-graphics`. Final sheets of both turrets are in the mod, after the user approved the drafts, with a mask for the player's colour. The casing is closed around the load from the muzzle on (frames of the projectile's animation) and opens after 7 ticks: `created_effect` starts a delayed trigger, and `control.lua` throws the halves forward, each a little differently. The particle effect of the game cannot do that, its random offset does not turn with the shot. Projectiles are drawn 1 tile above their position, so `projectile_center` is the muzzle less 1 tile. Wrecks, icons and technology pictures are approved and final. The casing is 0.27 tiles wide, so it fits the bores of 0.26 and 0.23, and its load is drawn at 55 %. The user approved the size of the casing.
5. **Tests:** quality levels and space platforms are checked by `dev/test.ps1`: legendary turrets reach farther, encased grenades grow with quality, both turrets shoot asteroids. Destroyers do not hurt asteroids, which is the same for thrown ones. Left: windows and sounds, by the user in the game.
6. **Release:** thumbnails, portal texts and pictures are ready in `dev/portal`. Left: the user tries the packages in the game and publishes the graphics mod 1.0.0, then the main mod 1.1.0. "(BETA)" in the title of the main mod and "WIP" in its description stay, decided by the user on 2026-12-26.
7. **Mine turret and frost, in 1.1.0:** the user wants them before publishing. The rules are done and tested. The user approved the frost, the look of the mine turret and both thumbnails.
   - The user chose the titles "Sabot Turrets" and "Sabot Turrets: Graphics". The internal names stay, or players would get no update.
   - `mine-turret.lua`: a rectangle 15 to 23 tiles ahead and 20 wide, 8 directions. R and Shift+R turn a built one by 45 degrees (asked for by the user): custom inputs linked to the game controls, and `M.rotate` replaces the turret, because the game turns turrets to 4 directions at most. One turn costs about 0.6 ms, nothing when nobody turns. Fewer than 12 mines: refill to 20. All thrown mines of the force in it count, so neighbours share them. Mines laid by hand do not count (decided by the user). A better turret has a deeper field with more mines, because quality moves its far edge as it does with range.
   - The script counts mines and gives the turret an invisible target, `mine-turret-target`, on the next spot; the game does the rest: aim, recoil, sound, ammo, power. A turret without enemies around sleeps and only a military target wakes it, so each target is one for its first 10 ticks. All other turrets have it in `ignore_target_mask`. Robots of other sources and players can see it in these 10 ticks.
   - A turret with a full field sleeps: each mine in it is registered with `register_on_object_destroyed` and reports when it is gone (idea of the user). Never search mines by radius: that takes about 50 times as long as by area.
   - Speed, `dev/perf.ps1` with 200 turrets of a kind: before this work, mine turrets with full fields took 6.3 ms of script per tick and 141 ms in the slowest one. Slow ticks matter more than the average, so work is spread: at most 4 mine turrets count their mines in a tick, 10 new robots join their squads, 30 casings open, and squads and frost take turns. The rest of the time of shooting turrets is particles and explosions of the game.
   - A turret that is still attacking shoots at a new target without turning to it. So the target goes away with the shot and the next one comes 30 ticks later (`REST`, longer than the cooldown of 20). That makes a shot in about 70 ticks. The attack lasts as long as its animation and the shot comes at its end, so the recoil is the `ending_attack_animation`.
   - The arc that the game shows while placing ends at the far corners of the rectangle; the exact rectangle is drawn while the turret or its ghost is selected.
   - Thrown mines are `thrown-land-mine`: no ghosts, not in blueprints. Their look differs from the mine of the game by the silhouette: a three-sided pyramid with orange corners, hard light and a shadow, chosen by the user. Two round drafts were turned down as too clean and too similar. A mine without room where it lands falls as an item.
   - Freezing: the heating (50 kW) is copied from the gun turret, so the mod loads after Space Age. The game draws frost on the base; `frost.lua` draws it on the head, because the game has no turning frost.
8. **Help in the game, in 1.1.0:** asked for by the user. `prototypes/help.lua` has one scene for the launcher and each turret, used in the Factoriopedia (smaller, because its window has only about 300 x 115 pixels) and in the tips. Errors in a simulation are hard to see: the tests run the code of the scenes on normal surfaces. Units near a player of `create_test_player` go for that player, so do not check scenes with one.

The user wants two mods, logic and graphics, so that a fix of the logic does not make players download the pictures again. The graphics mod has its own version, starting at 1.0.0, and is published first.
