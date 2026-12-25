# Packs the turning head of the defense wagon: 64 directions, used as the animations of the hidden turret.
# Usage: python pack_turret.py <head frames dir> <lens frames dir> <mod dir> <quant.exe>
import os
import subprocess
import sys
import tempfile
from PIL import Image, ImageFilter

head, lens, mod, quant = sys.argv[1:5]
out = os.path.join(mod, "graphics", "entity", "defense-wagon")
os.makedirs(out, exist_ok=True)


def save(sheet, path):
    """Saves with a 256 colour palette."""
    with tempfile.TemporaryDirectory() as tmp:
        raw, res = os.path.join(tmp, "in"), os.path.join(tmp, "out")
        with open(raw, "wb") as f:
            f.write(sheet.tobytes())
        subprocess.run([os.path.abspath(quant), raw, res], check=True)
        with open(res, "rb") as f:
            palette, pixels = f.read(1024), f.read()
    im = Image.frombytes("P", sheet.size, pixels)
    im.putpalette(b"".join(palette[i:i + 3] for i in range(0, 1024, 4)))
    im.save(path, optimize=True, transparency=palette[3::4])


def load(folder, i, ext, mode, size):
    with open(os.path.join(folder, f"{i:03}.{ext}"), "rb") as f:
        return Image.frombytes(mode, size, f.read())


def solid(color, alpha):
    im = Image.new("RGBA", alpha.size, color)
    im.putalpha(alpha)
    return im


def glow(i):
    """The lit lens with a halo. Black background, because it is drawn additively."""
    a = load(lens, i, "rgba", "RGBA", (160, 224)).getchannel("A")
    halo = a.filter(ImageFilter.GaussianBlur(7)).point(lambda v: min(255, int(v * 1.6)))
    im = solid((255, 50, 25), halo)
    im.alpha_composite(solid((255, 170, 140), a.filter(ImageFilter.GaussianBlur(.8))))
    return im


def pack(key, file, images, origin, scale):
    size = images[0].size
    boxes = [b for b in (i.getchannel("A").getbbox() for i in images) if b]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    if x0 == 0 or y0 == 0 or x1 == size[0] or y1 == size[1]:
        sys.exit(f"{key} touches the edge of the canvas: {x0, y0, x1, y1}")
    w, h = x1 - x0, y1 - y0
    sheet = Image.new("RGBA", (w * 8, h * 8))
    for k, im in enumerate(images):
        sheet.paste(im.crop((x0, y0, x1, y1)), (k % 8 * w, k // 8 * h))
    save(sheet, os.path.join(out, file))
    sx, sy = ((x0 + x1) / 2 - origin[0]) * scale / 32, ((y0 + y1) / 2 - origin[1]) * scale / 32
    return f'{key} = {{file = "{file}", width = {w}, height = {h}, scale = {scale}, shift = {{{sx}, {sy}}}}}'


n = range(64)
parts = [
    pack("head", "defense-wagon-turret.png", [load(head, i, "rgba", "RGBA", (160, 224)) for i in n], (80, 200), 0.5),
    pack("shadow", "defense-wagon-turret-shadow.png", [solid((0, 0, 0), load(head, i, "shadow", "L", (200, 112))) for i in n], (30, 60), 1),
    pack("glow", "defense-wagon-turret-glow.png", [glow(i) for i in n], (80, 200), 0.5),
]
with open(os.path.join(out, "turret.lua"), "w", newline="\n") as f:
    f.write("-- Written by pack_turret.py\nreturn {\n  " + ",\n  ".join(parts) + "\n}\n")
