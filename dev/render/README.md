# Renders

`from-trains` is the renderer of the turning turret of the defense wagon in Mobile Factory Trains, by the same author. It is the starting point for the turrets of this mod and is not used by the mod yet. Checked here: it builds and draws the head. Needs `g++` and Python with Pillow.

    g++ -O3 -march=native -ffast-math -static -o render.exe render.cpp
    render.exe defense-wagon <frames dir> <1 draft|3 final> <threads> <0,8,16,...|all> head

- `render.cpp`: camera, materials, light and shadow. `scenes.h`: the models; `turret` is the head that turns, `defense` has its round base. The other models are wagons and can go.
- Mode `head` writes 64 directions over a full turn, `.rgba` 160 x 224 and `.shadow` 200 x 112 at half resolution. `lens` is a mask for a glow.
- `pack_turret.py`: frames to sheets with a 256 colour palette (`quant.cpp`) and a Lua file with sizes and shifts.

Still to be written for this mod: a base without a wagon, the raising animation (folded, preparing, folding), recoil, the player colour mask, the icon and the remnants. Put it in `dev/render` and then delete `from-trains`.
