"""Packs the frames of render.cpp into sheets with a 256 colour palette, frost with fewer, and writes sheets.lua for the prototypes.
Usage: python pack.py <frames dir> <mod dir>/graphics/entity/<turret> <quant.exe>"""
import glob
import os
import subprocess
import sys
import tempfile
from PIL import Image

frames, out, quant = sys.argv[1:4]
SIZE, ORIGIN = (224, 224), (112, 152)
SHADOW_SIZE, SHADOW_ORIGIN = (144, 104), (56, 56)
FROST_COLOURS = 32  # frost has hardly any colour, nobody sees the difference
os.makedirs(out, exist_ok=True)


def save(sheet, path, colours):
    with tempfile.TemporaryDirectory() as tmp:
        raw, res = os.path.join(tmp, "in"), os.path.join(tmp, "out")
        with open(raw, "wb") as f:
            f.write(sheet.tobytes())
        subprocess.run([os.path.abspath(quant), raw, res, str(colours)], check=True)
        with open(res, "rb") as f:
            palette, pixels = f.read(1024), f.read()
    im = Image.frombytes("P", sheet.size, pixels)
    im.putpalette(b"".join(palette[i:i + 3] for i in range(0, colours * 4, 4)))
    im.save(path, optimize=True, transparency=palette[3:colours * 4:4])


def load(path, ext):
    with open(path, "rb") as f:
        data = f.read()
    if ext != "shadow":
        return Image.frombytes("RGBA", SIZE, data)
    im = Image.new("RGBA", SHADOW_SIZE)
    im.putalpha(Image.frombytes("L", SHADOW_SIZE, data))
    return im


parts = []
for mode in "base", "raise", "shoot", "wreck", "basefrost", "foldedfrost", "shootfrost":
    for ext in ("rgba",) if "frost" in mode else ("rgba", "mask") if mode == "wreck" else ("rgba", "mask", "shadow"):
        files = sorted(glob.glob(os.path.join(frames, f"{mode}-*.{ext}")))
        if not files:  # the mine turret does not fold
            continue
        images = [load(f, ext) for f in files]
        count = len({os.path.basename(f).split("-")[2] for f in files})
        size, origin, scale = (SHADOW_SIZE, SHADOW_ORIGIN, 1) if ext == "shadow" else (SIZE, ORIGIN, .5)
        boxes = [b for b in (i.getchannel("A").getbbox() for i in images) if b]
        x0, y0, x1, y1 = (f(b[k] for b in boxes) for k, f in enumerate((min, min, max, max)))
        if x0 == 0 or y0 == 0 or x1 == size[0] or y1 == size[1]:
            sys.exit(f"{mode} {ext} touches the edge of the canvas: {x0, y0, x1, y1}")
        w, h = x1 - x0, y1 - y0
        line = min(len(images), 4096 // w)
        sheet = Image.new("RGBA", (w * line, h * -(-len(images) // line)))
        for k, im in enumerate(images):
            sheet.paste(im.crop((x0, y0, x1, y1)), (k % line * w, k // line * h))
        name = mode + ("" if ext == "rgba" else "-" + ext)
        save(sheet, os.path.join(out, name + ".png"), FROST_COLOURS if "frost" in mode else 256)
        sx, sy = ((x0 + x1) / 2 - origin[0]) * scale / 32, ((y0 + y1) / 2 - origin[1]) * scale / 32
        parts.append(f'["{name}"] = {{width = {w}, height = {h}, scale = {scale}, shift = {{{sx}, {sy}}}, line_length = {line}, '
                     f'frame_count = {count}, direction_count = {len(files) // count}}}')
with open(os.path.join(out, "sheets.lua"), "w", newline="\n") as f:
    f.write("-- Written by dev/render/pack.py\nreturn {\n    " + ",\n    ".join(parts) + "\n}\n")
