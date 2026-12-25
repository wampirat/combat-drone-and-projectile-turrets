---
name: new-turret-or-ammo
description: Add a turret, encased ammo or other weapon to Combat Drone And Projectile Turrets, or change how one works - rules, prototypes, technology, texts, tests, graphics, version. Use when the user asks for new content or balance changes ("dodaj wieżyczkę", "nowa amunicja", "nowy dron", "zmień balans"). For looks only, use turret-graphics.
---

# Add or change a turret or ammo

1. **Rules.** Decide range, dead zone, rate, power and cost next to the vanilla turrets, and check in `doc-html` and a small test that the engine allows it. Take the closest choice from what exists, and ask the user only about rules they could want otherwise.
2. **Code**, texts in both languages, and a `case` for each rule in the tests. `dev/test.ps1` must pass before any final render.
3. **Graphics**, skill `turret-graphics`: draft, the user's OK, final.
4. **Version and changelog**, see `dev/README.md`. Then update the table in `dev/PLAN.md`.

## Rules learned from this mod

- Every ingredient of a recipe must be makeable when its technology is done, also the casing. The tests check it.
- An own ammo category gets no damage research. Add its effects to the technologies that improve the vanilla category (`grenade` for explosives), and `turret-attack` effects for the turret.
- An explosion hurts the turret and walls next to the target, unless its `area` trigger has `force = "not-same"` in an own projectile.
- A projectile aimed at a position misses running enemies without `lead_target_for_projectile_speed`.
- Robots with `follows_player` (defender, destroyer) come back to whoever launched them, also to a turret, unless a script changes `combat_robot_owner`: they circle and shoot around whatever it is, also an enemy. The game sets no limit for robots from turrets; `control.lua` does both.
- Copy the sounds of a vanilla capsule together with its projectile: they are a second entry of its `action`.
- Tint layers and copied gun turret parts are placeholders, not final graphics.
- Published names stay. A rename needs the user's OK and a file in `migrations/`.
- Content for Space Age needs an optional dependency, and must be left out when that is off.
