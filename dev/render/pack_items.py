"""Makes icons (64 x 64), technology pictures (256 x 256) and the sheet of the falling sabot from the items of render.cpp.
Usage: python pack_items.py <items dir> <mod dir>"""
import os
import sys
from PIL import Image, ImageFilter

items, mod = sys.argv[1:3]
TECHNOLOGY = {"capsule-launcher": "capsule-launcher", "projectile-turret": "projectile-turret", "drone-turret": "drone-turret",
              "mine-turret": "mine-turret", "land-mine-sabot": "encased-land-mine",
              "poison-capsule-sabot": "encased-capsules", "cluster-grenade-sabot": "encased-cluster-grenade",
              "defender-capsule-sabot": "encased-defender", "distractor-capsule-sabot": "encased-distractor",
              "destroyer-capsule-sabot": "encased-destroyer"}
for folder in "icons", "technology", "particle":
    os.makedirs(os.path.join(mod, "graphics", folder), exist_ok=True)


def fit(im, size, margin):
    """The picture as large as the square allows. Resized with premultiplied alpha, so edges do not turn dark."""
    box = im.getbbox()
    side = max(box[2] - box[0], box[3] - box[1]) * size / (size - 2 * margin)
    x, y = (box[0] + box[2] - side) / 2, (box[1] + box[3] - side) / 2
    big = Image.new("RGBA", (512, 512))
    big.paste(im, (128, 128))
    return big.convert("RGBa").resize((size, size), Image.LANCZOS, (x + 128, y + 128, x + side + 128, y + side + 128)).convert("RGBA")


for file in sorted(os.listdir(items)):
    name = file[:-5]
    with open(os.path.join(items, file), "rb") as f:
        data = f.read()
    im = Image.frombytes("RGBA", (256, len(data) // 1024), data)
    if name == "petal":
        size = 64
        sheet = Image.new("RGBA", (size * 8, size * 2))
        for k in range(16):
            cell = im.crop((0, k * 256, 256, k * 256 + 256))
            box = cell.getbbox()
            if box[0] < 96 or box[1] < 96 or box[2] > 160 or box[3] > 160:
                sys.exit(f"petal {k} does not fit: {box}")
            sheet.paste(cell.crop((96, 96, 160, 160)), (k % 8 * size, k // 8 * size))
        sheet.save(os.path.join(mod, "graphics", "particle", "sabot-half.png"), optimize=True)
        continue
    if name == "flight":
        # Two frames: the closed casing, and nothing for the time after it has opened
        sheet = Image.new("RGBA", (128, 64))
        sheet.paste(im.crop((96, 96, 160, 160)), (0, 0))
        sheet.save(os.path.join(mod, "graphics", "particle", "sabot-closed.png"), optimize=True)
        continue
    icon = fit(im, 64, 2).filter(ImageFilter.UnsharpMask(.8, 60, 0))
    icon.save(os.path.join(mod, "graphics", "icons", name + ".png"), optimize=True)
    if name in TECHNOLOGY:
        fit(im, 256, 14).save(os.path.join(mod, "graphics", "technology", TECHNOLOGY[name] + ".png"), optimize=True)
