# Development

Needs Factorio 2.1.28 or newer and VS Code with the extensions from `.vscode/extensions.json`.

- **First time:** open this folder in VS Code and pick the "Steam" Factorio version in the status bar. That generates the API completion files.
- **Play and debug (F5):** starts Factorio with only this mod and its graphics, from `.factorio-dev/mods`. The normal mods folder is not used.
- **Tests:** `.\dev\test.ps1`, or the VS Code test task; about half a minute. Headless games on base, on base with Quality and on Space Age check single rules, each on its own spot, see `dev/combat-drone-and-projectile-turrets-cases/control.lua`. It also compares the keys of both languages. The Space Age run has the setting for friendly fire turned off. `KNOWN B5` is a failure caused by bug B5 of `PLAN.md`; it does not fail the run. The tests do not cover sounds, looks and windows.
- **Screenshots:** `.\dev\shoot.ps1` shows both turrets shooting in 8 directions and folded in 4, and the items on the ground. Pictures land in `.factorio-test\shots\script-output`.
- **Speed:** `.\dev\perf.ps1` measures the script time of rows of turrets, idle and busy, next to gun turrets. `-Mod <folder>` measures another copy, to compare before and after.
- **Another copy of the mod:** all scripts take `-Mod <folder>`. A graphics mod beside that folder is used, or else the one of this folder.
- **Factorio in another folder:** set `FACTORIO_EXE` for the scripts, and `factorio.versions` in `.vscode/settings.json`.
- **Versions:** a new version is a change of `info.json` and an entry in `changelog.txt`. Bug fixes raise the last number, new content or changed rules the middle one.
- **Renderer:** `dev/render/README.md`.
