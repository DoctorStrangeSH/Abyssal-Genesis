"""Original low-contrast wall tiles and room reliefs for the Obsidian catacombs."""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
STONE = "#363d4e"
LIP = "#536173"
DARK = "#18202b"
RECESS = "#212633"
BONE = "#85818a"
BRONZE = "#886d56"
TEAL = "#648579"

# Draw several masonry rhythms so neighboring wall pieces do not form a bright stripe.
joints = [(5, 11, 8), (1, 9, 12), (4, 13, 6), (7, 14, 3)]
for variant, (a, b, c) in enumerate(joints):
    im = Image.new("RGBA", (16, 16), "#191f2c")
    d = ImageDraw.Draw(im)
    d.rectangle((0, 3, 15, 13), fill=STONE)
    d.rectangle((0, 10, 15, 13), fill="#2e3646")
    d.line((0, 3, 15, 3), fill=LIP)
    d.line((0, 6, 15, 6), fill="#464e5e")
    d.line((0, 10, 15, 10), fill="#222838")
    d.line((0, 14, 15, 14), fill=DARK)
    for x in (a, b):
        d.line((x, 4, x, 9), fill="#272f40")
        d.line((x + 1, 7, x + 1, 9), fill="#444d5e")
    d.line((c, 11, c, 13), fill="#232b39")
    d.point((a - 1, 4), fill="#394253")
    d.point((b - 1, 8), fill="#4d5666")
    if variant == 3:
        d.line((6, 9, 7, 7, 9, 8), fill="#566c6c")
        d.point((7, 7), fill=TEAL)
    im.save(OUT / f"wall.{variant}.png")

# Two-cell inset panels, each deliberately quieter than allies, enemies and damage telegraphs.
atlas = Image.new("RGBA", (128, 16))
for i in range(4):
    tile = Image.new("RGBA", (32, 16))
    d = ImageDraw.Draw(tile)
    d.polygon([(0, 5), (4, 2), (27, 2), (31, 5), (31, 12), (27, 15), (4, 15), (0, 12)], fill=DARK)
    d.line([(1, 6), (5, 3), (26, 3), (30, 6)], fill=LIP)
    d.polygon([(6, 5), (25, 5), (27, 7), (27, 11), (25, 13), (6, 13), (4, 11), (4, 7)], fill=RECESS)
    d.line((7, 13, 24, 13), fill=STONE)
    for x in (4, 27):
        d.point((x, 9), fill=BRONZE)
    if i == 0:  # Core: inward-pointing ribs and a violet crystal stamp.
        for x, sign in ((9, 1), (22, -1)):
            d.line([(x + 2 * sign, 5), (x, 8), (x + 2 * sign, 12)], fill=LIP)
        d.polygon([(15, 5), (19, 8), (16, 12), (12, 9)], fill="#6d627e")
        d.line([(15, 5), (14, 8), (16, 10)], fill="#8b7b9d")
    elif i == 1:  # Crypt: a stylized twin-arched stone niche.
        for x in (9, 17):
            d.line([(x, 12), (x, 8), (x + 2, 6), (x + 4, 6), (x + 6, 8), (x + 6, 12)], fill=LIP)
            d.line((x + 2, 9, x + 4, 9), fill=BONE)
            d.point((x + 3, 11), fill=BONE)
    elif i == 2:  # Shrine: a chalice with low, teal flame like an engraved inlay.
        d.line([(8, 8), (10, 10), (12, 10)], fill=STONE)
        d.line([(23, 8), (21, 10), (19, 10)], fill=STONE)
        d.polygon([(12, 8), (19, 8), (17, 10), (16, 11), (18, 12), (13, 12), (15, 11), (14, 10)], fill=BRONZE)
        d.polygon([(16, 4), (18, 7), (15, 8), (14, 7)], fill=TEAL)
    else:  # Vault: a closed lock between square-ended filigree.
        d.line([(8, 7), (11, 7), (11, 9), (13, 9)], fill=BRONZE)
        d.line([(23, 7), (20, 7), (20, 9), (18, 9)], fill=BRONZE)
        d.arc((13, 4, 18, 10), 180, 360, fill=BRONZE)
        d.rectangle((13, 8, 18, 12), fill="#69584d", outline=BRONZE)
        d.point((16, 10), fill=DARK)
    atlas.paste(tile, (32 * i, 0))
atlas.save(OUT / "catacombs.reliefs.png")

# Quiet background rock, separate from the walkable slate. Base color at cell
# edges prevents hard seams; only a few cells carry a readable basalt facet.
basalt = Image.new("RGBA", (64, 16), "#181e2c")
d = ImageDraw.Draw(basalt)
d.polygon([(4, 9), (7, 6), (11, 7), (12, 11), (9, 13), (5, 12)], fill="#1c2230")
d.line([(5, 9), (7, 7), (10, 8)], fill="#242b39")
d.line([(9, 12), (11, 11)], fill="#141a26")
d.line([(22, 5), (24, 6), (24, 8), (27, 10)], fill="#151b27")
d.point((27, 11), fill="#212735")
d.polygon([(35, 11), (38, 6), (41, 5), (43, 8), (42, 12), (37, 13)], fill="#1b2230")
d.line([(37, 9), (39, 6), (41, 6)], fill="#222938")
d.line([(40, 12), (42, 10)], fill="#141a26")
d.point((53, 9), fill="#222938")
d.point((57, 7), fill="#151a26")
basalt.save(OUT / "catacombs.basalt.png")
