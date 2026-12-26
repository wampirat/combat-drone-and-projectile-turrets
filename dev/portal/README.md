# Portal pages

| | Main mod | Graphics mod |
|---|---|---|
| Title | Sabot Turrets (BETA) | Sabot Turrets: Graphics |
| Summary | Turrets that fire grenades, capsules, combat robots and land mines in sabot casings. | Graphics for Sabot Turrets. Does nothing on its own. |
| Description | `description.md` | `description-graphics.md` |
| Pictures | `fight.jpg`, `mines.jpg`, `casing.jpg`, `frost.jpg` | none |
| Category | Content | Internal |
| Licence | MIT | MIT |
| Source | https://github.com/wampirat/combat-drone-and-projectile-turrets | the same |

The pictures are screenshots of staged scenes in the game, without the interface.

The thumbnails show the three turrets with the name and a frame, orange for the main mod and blue for the graphics, in the style of Mobile Factory Train Suite. To make them again:

    .\dev\shoot.ps1 -Scene dev\portal\thumb-scene -Ticks 310              pictures in .factorio-test\shots\script-output\thumb, 0165 is the one in use
    .\dev\shoot.ps1 -Scene dev\portal\thumb-scene -Ticks 310 -SpaceAge    the frozen turrets, in the folder frost; copy the first pictures away before
    python dev\portal\thumbnails.py <picture> <frozen picture> .
