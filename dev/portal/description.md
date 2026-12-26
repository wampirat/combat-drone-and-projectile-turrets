## Sabot Turrets (WIP)

> **Developer Transparency Note:** This mod is an **experimental Work in Progress (WIP)** built as an exploration into AI-assisted game development. The codebase, structures, and configurations were generated using advanced AI tools under the close supervision and architecture design of a human software developer. Expect continuous iteration, balancing, and updates as we refine the experience!

Grenades, capsules, combat robots and land mines are strong, but throwing them by hand does not scale. This mod puts them into **sabot casings** and fires them from three electric turrets and a handheld launcher.

## Turrets

- **Projectile turret:** fires encased grenades, cluster grenades, poison and slowdown capsules, one per second. Range 5 to 25 tiles, so it cannot hit what stands right in front of it. It leads running targets.
- **Combat drone turret:** launches encased defenders, distractors and destroyers. Range 30. Defenders and destroyers hunt the enemies within the range of their turret and return when there are none.
- **Mine turret:** keeps a minefield in front of it full. It faces one of 8 directions, the rotate key (R) turns it even when it is built, and it throws land mines into a rectangle 15 to 23 tiles away and 20 tiles wide. With fewer than 12 mines left there it refills to 20. Mines of neighbouring turrets count too, mines laid by hand do not, and thrown mines leave no ghosts. They are three-sided, so you can tell them apart. Select the turret to see the rectangle.

All of them need power and take ammo from inserters.

## Launcher and ammo

- **Capsule launcher:** a handheld weapon for all encased ammo, range 35.
- **Sabot casing:** 1 iron plate and 2 copper cables. One casing and one capsule make one encased round. The casing opens in flight and falls off.

## Research

- The capsule launcher comes first, then the projectile turret, then the combat drone turret. The mine turret and encased land mines have technologies of their own.
- Each stronger capsule has an encased version with its own technology.
- Explosives research improves encased grenades as much as thrown ones.
- Weapon shooting speed 3 to 6 speed up the turrets and the launcher, up to twice as fast.
- A combat drone turret waits while 10 of its robots are in the field. Four technologies raise this limit by 5 each.

## Good to know

- Encased grenades also hurt your own buildings, as thrown ones do. A startup setting turns that off.
- **Quality** is supported with and without Space Age: better turrets reach farther, better mine turrets keep a deeper field with more mines, and better ammo is stronger.
- **Space Age** is optional. On Aquilo the turrets freeze and need heating like the turrets of the game. The projectile and the combat drone turret work on space platforms. Destroyers do not hurt asteroids, so load defenders or distractors there.
- Before 1.1.0 this mod was called Combat Drone And Projectile Turrets. Saves from version 1.0.3 keep what they had researched.
- The graphics are in a mod of their own, which the game downloads together with this one.
- English and Polish.

The turrets are 3D models rendered for this mod, also made with the help of AI tools. The pictures here are real screenshots.

Bugs and ideas are welcome in the discussion or on GitHub.
