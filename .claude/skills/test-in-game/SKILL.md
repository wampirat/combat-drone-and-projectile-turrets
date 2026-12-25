---
name: test-in-game
description: Test Combat Drone And Projectile Turrets in the real Factorio without touching the user's own game - check the rules of turrets, ammo and technologies and take screenshots. Use after changing the mod's Lua, prototypes or graphics, or when asked to test or show it ("przetestuj moda", "sprawdź w grze", "zrób zrzuty"). Not for installing the mod for the user, that is deploy-mod.
---

# Test the mod in the game

The scripts start their own game with their own mods, saves and settings in `.factorio-test\`.

| Changed | Run |
|---|---|
| Lua, prototypes, texts | `dev/test.ps1` (`-Variant base` runs less) |
| Graphics, icons, positions | `dev/shoot.ps1` (`-Zoom 4`, `-At <tick>`) |

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File dev/test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File dev/shoot.ps1
```

- `-Mod <folder>` tests another copy of the mod. Copies with different parent folder names can run at the same time; two runs of the same copy cannot.
- Read the last line, `RESULT: OK` or `RESULT: FAILED`, and the `KNOWN` lines: these are bugs from `dev/PLAN.md`. After fixing one, remove its number from the check, so that it fails if the bug returns.
- Open the pictures and look at them. OK only means that they were taken.

## Writing checks

- A new rule or a fixed bug gets a `case` in `dev/combat-drone-and-projectile-turrets-cases/control.lua`. Cases stand 150 tiles apart and run at the same time.
- A target stands still with `disabled_by_script = true`; `active` is read only in 2.1.
- Defenders do nearly nothing to a behemoth biter because of its armour. Use a big spitter to see whether robots attack.
- Robots leave their target and circle the turret, so look for them over time and not only at the end.
- A character without a player shoots when `shooting_state` is set every tick.
- For another scene copy `dev/combat-drone-and-projectile-turrets-shots` to your scratchpad and pass it with `-Scene` and `-Ticks`. The folder is named like its mod, it logs `SHOT DONE` some ticks after the last screenshot, and `SHOT FAIL <why>` for whatever went wrong.

The tests do not cover sounds, windows and looks.

## Rules

- The user may be playing. Never close a Factorio you did not start, and never use `%APPDATA%\Factorio`.
- Look at free memory first, and run one game with graphics at a time.
- A screenshot run leaves up to 2 GB, mostly `atlas-cache.dat`. When the work is done delete `.factorio-test`, but first the links in its `mods` folders: they lead to the real sources.
- When something fails, report the lines from the log. Do not change a check only to make it pass.
