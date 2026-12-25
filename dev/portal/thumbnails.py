# Thumbnails of both mods from two screenshots of the three turrets: crop, name in the font of the game, frame.
# The style is the one of Mobile Factory Train Suite. Usage: python thumbnails.py <picture> <frozen picture> <output folder>
import os
import sys
from PIL import Image, ImageDraw, ImageFont
FONT = "D:/SteamLibrary/steamapps/common/Factorio/data/core/fonts/TitilliumWeb-Bold.ttf"
L, S = Image.Resampling.LANCZOS, 1152  # working size, 8 times the thumbnail
X, Y, SIDE = 97, 35, 920
DARK = (28, 24, 20)
MODS = [("combat-drone-and-projectile-turrets", ("SABOT", "TURRETS"), 165, (226, 142, 38)),
        ("combat-drone-and-projectile-turrets-graphics", ("SABOT TURRETS", "GRAPHICS"), 126, (74, 142, 178))]
for shot, (mod, lines, size, colour) in zip(sys.argv[1:3], MODS):
    im = Image.open(shot).convert("RGB").crop((X, Y, X + SIDE, Y + SIDE)).resize((S, S), L)
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(FONT, size)
    for line, y in zip(lines, (195, 960)):
        b = d.textbbox((0, 0), line, font=font)
        d.text(((S - b[2] - b[0]) / 2, y - (b[1] + b[3]) / 2), line, font=font, fill=(244, 238, 224), stroke_width=10, stroke_fill=DARK)
    d.rectangle((0, 0, S - 1, S - 1), outline=DARK, width=44)
    d.rectangle((8, 8, S - 9, S - 9), outline=colour, width=28)
    os.makedirs(f"{sys.argv[3]}/{mod}", exist_ok=True)
    im.resize((144, 144), L).save(f"{sys.argv[3]}/{mod}/thumbnail.png", optimize=True)
