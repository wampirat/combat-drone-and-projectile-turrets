# Sabot Turrets

Factorio mod, on the portal before 1.1.0 as Combat Drone And Projectile Turrets (the internal name stays), with three electric turrets, a handheld launcher and "encased" (sabot) ammo that lets them fire vanilla grenades, capsules and combat robots.

- Two mods, both folders without a version in their names: `combat-drone-and-projectile-turrets` has the logic, and `combat-drone-and-projectile-turrets-graphics` only pictures. The main mod needs the graphics mod. A change of pictures raises the version of the graphics mod and the dependency in the main one. `dev/PLAN.md` has its contents, the known bugs and the order of work: read it first and keep it up to date.
- Target: Factorio 2.1.28 and newer. Check every API use in the docs of the installed game, `doc-html\*.json` in the Factorio folder, not from memory.
- The main mod is published. Do not rename or remove its mod name, items, entities, recipes or technologies without the user's OK and a migration.
- After changing the mod, test it with the `test-in-game` skill. A fixed bug loses its number in the test, and a new rule gets a check. `dev/README.md` describes the development setup.
- Player-visible changes go into `changelog.txt`, and new texts into both `locale/en` and `locale/pl`.
- Skills: `new-turret-or-ammo` for new content, `turret-graphics` for looks, `test-in-game`, `deploy-mod` to copy the mod into the user's game, `release-mod` for the mod portal. Only the user publishes.
- **No personal data of the user** in the mod, its packages, the portal texts or the repository. They are shown as `wampir`. Commits use the name `wampir` and the GitHub noreply address, set in the local git config: check `git var GIT_AUTHOR_IDENT` before the first commit in a new clone. No paths from the user's profile and no picture metadata either.
- The user does not like an AI look: graphics and thumbnails should look like the game, and promotional pictures are real screenshots.
- When several threads work here, each uses its own worktree in `.claude/worktrees`. Do not switch the branch of the main folder.
- Keep the disk tidy: delete drafts, raw frames and test output when the work is merged.
