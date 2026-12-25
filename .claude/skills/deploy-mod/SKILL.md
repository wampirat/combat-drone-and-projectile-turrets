---
name: deploy-mod
description: Package Combat Drone And Projectile Turrets and copy it into Factorio's mods folder, so the user can try it in the game. Use when the user asks to deploy, install or copy the mod to their local game ("wgraj moda do gry", "skopiuj moda", "chcę przetestować w Factorio"). Not for publishing on the mod portal, that is release-mod.
---

# Deploy the mod to the local game

1. If the mod changed since the last test, run `dev/test.ps1` first. Do not deploy a failing build unless the user asks for it.
2. Run from the project root:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/deploy-mod/deploy.ps1
   ```

   It builds a `<name>_<version>.zip` for the mod and for its graphics mod, copies both to `%APPDATA%\Factorio\mods` and compares the hashes. Other versions there stay.
3. If it says Factorio is running, ask the user to close the game. Never close it yourself.
4. If it says that this version is on the portal with other contents, raise the version in `info.json` and `changelog.txt`, then run it again.
5. Tell the user which version was copied, and pass on what the script says about the mod being disabled or pinned. They change that in the game's Mods menu. Do not edit `mod-list.json`.

Do not start the game unless the user asks.
