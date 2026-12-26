---
name: release-mod
description: Prepare a release of Sabot Turrets for the mod portal - check version, changelog, tests and personal data, build the zip, bring the portal description and thumbnail up to date. Use when the user wants to publish or release the mod or asks what is missing for it ("wydaj moda", "przygotuj wydanie", "opublikuj", "opis na portal"). Only the user uploads. To try the mod in the local game, use deploy-mod.
---

# Prepare a release

Only the user publishes, on mods.factorio.com. Claude prepares everything and gives a short list of clicks.

1. **What is live:** `curl -s https://mods.factorio.com/api/mods/combat-drone-and-projectile-turrets/full`. It can show the old version for some minutes after a release, so before saying that something is missing ask the user to look at the page.
2. **State of main.** Release only what is merged.
3. **Two mods:** the graphics mod goes first, because the main mod needs it. If the pictures did not change, only the main mod is released. Everything below counts for each mod that is released.
4. **Version.** `info.json` is newer than the portal and has its entry in `changelog.txt`.
5. **Tests:** `dev/test.ps1` and pictures with `dev/shoot.ps1`. Tell the user about every `KNOWN` line that is left.
6. **Zip**, without touching the user's game:

   ```powershell
   New-Item -ItemType Directory -Force .factorio-test\release | Out-Null
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/deploy-mod/deploy.ps1 -ModsDir .factorio-test\release
   ```
7. **No personal data.** The user is shown as `wampir`. Look through the zip, the portal texts and the new commits: no real name, no private email address, no paths from the user's profile, no metadata in pictures. `git log --format='%an %ae %ce' origin/main..HEAD` shows only the GitHub noreply address. Report anything found before it goes out.
8. **Portal page:** description, one-line summary and pictures in `dev/portal`. The text describes exactly the released version. Pictures are real screenshots; the user does not like an AI look. Pictures linked from GitHub need a fixed commit that is never rewritten: push first, then write the links.
9. **Thumbnail:** a real PNG, 144 x 144, from a screenshot.
10. **Give the user** the folder `publish` in the main folder of the project (not in git), as in Mobile Factory Trains: one numbered folder for each mod in the order of upload, with the zip, `opis.md` (description), `podsumowanie.txt` (summary) and `obrazki` (pictures). With it goes a guide in Polish as a document, step by step with links to the portal. After they say it is published, check step 1, and push the tag `v<version>`.

Do not write to players or answer in the portal's discussion. Offer the user a draft instead.
