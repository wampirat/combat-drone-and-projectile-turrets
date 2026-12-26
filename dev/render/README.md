# Renders

The renderer of the mod's graphics: a ray marcher for models made of signed distance functions. Needs `g++` and Python with Pillow.

    g++ -O3 -march=native -ffast-math -static -o render.exe render.cpp
    g++ -O3 -static -o quant.exe quant.cpp
    render.exe <projectile|drone|mine> <base|raise|shoot|wreck|basefrost|foldedfrost|shootfrost> <frames dir> <1 draft|3 final> <threads> [every nth direction]
    render.exe item <name> <frames dir> <1|3> <threads>
    python pack.py <frames dir> <graphics mod>/graphics/entity/<turret> quant.exe
    python pack_items.py <items dir> <graphics mod>

- `render.cpp`: camera, materials, light and shadow. `turrets.h`: the turrets and their wrecks; the mine turret does not fold. `items.h`: icons, technology pictures, the falling half of a casing and the thrown mine on the ground (`mine`, `mine-set`).
- `pack.py` needs the base, raise, shoot and wreck frames of one turret in one folder. It writes sheets with a 256 colour palette (`quant.cpp`), masks, shadows and `sheets.lua` with sizes and shifts. `pack_items.py` does the same for the items.
- All 64 directions of both turrets with 3 samples take many minutes, so run them in the background. Keep frames and programs outside the repository.
- The game shows sprites darker and greyer than the raw picture, the renderer makes up for it. The part under the player's colour is bare metal in the main sheet.

Frost is a layer over the normal picture and has 32 colours instead of 256 (`FROST_COLOURS` in `pack.py`), as in Mobile Factory Train Suite. In the game it looks the same, and it is about a third smaller.
