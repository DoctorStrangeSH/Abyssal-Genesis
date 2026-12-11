"""Original Obsidian inlay and 9-pixel cartography stamps. Run with Pillow."""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
inlay = Image.new("RGBA", (64, 48))
d = ImageDraw.Draw(inlay)
outline = [(0, 14), (14, 0), (49, 0), (63, 14), (63, 33), (49, 47), (14, 47), (0, 33)]
d.polygon(outline, fill="#202633", outline="#101620")
d.line([(1, 14), (14, 1), (49, 1), (62, 14)], fill="#59626e")
d.line([(1, 33), (14, 46), (49, 46), (62, 33)], fill="#141a25")
d.polygon([(4, 15), (15, 4), (48, 4), (59, 15), (59, 32), (48, 43), (15, 43), (4, 32)],
          fill="#293240", outline="#544e4d")
d.polygon([(8, 16), (16, 8), (47, 8), (55, 16), (55, 31), (47, 39), (16, 39), (8, 31)],
          fill="#232c39", outline="#151d27")
d.line((14, 24, 25, 24), fill="#333f49")
d.line((38, 24, 49, 24), fill="#333f49")
for x in (11, 53):
    for y in (12, 36):
        d.polygon([(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)], fill="#17212a", outline="#65594e")
        d.point((x, y), fill="#4b7270")
for x in (19, 44):
    d.line((x, 5, x, 7), fill="#746355")
    d.line((x, 40, x, 42), fill="#454045")
inlay.save(OUT / "hall.core-inlay.png")

stamps = Image.new("RGBA", (45, 9))
for i in range(5):
    image = Image.new("RGBA", (9, 9))
    d = ImageDraw.Draw(image)
    color = ["#bdadce", "#d0b493", "#d5b073", "#83caaa", "#d29b95"][i]
    d.polygon([(2, 0), (6, 0), (8, 2), (8, 6), (6, 8), (2, 8), (0, 6), (0, 2)], fill="#18202b")
    if i == 0:
        d.line([(2, 6), (2, 4), (3, 2), (5, 2), (6, 4), (6, 6)], fill=color)
        d.line((2, 6, 6, 6), fill=color)
        d.point((4, 4), fill=color)
    elif i == 1:
        d.line([(2, 3), (3, 4), (5, 4), (6, 3)], fill=color)
        d.line((4, 4, 4, 6), fill=color)
        d.line((3, 6, 5, 6), fill=color)
    elif i == 2:
        d.rectangle((2, 3, 6, 6), outline=color)
        d.point((4, 4), fill=color)
        d.line((3, 2, 5, 2), fill=color)
    elif i == 3:
        d.polygon([(4, 1), (6, 3), (4, 7), (2, 5)], outline=color)
        d.point((4, 4), fill=color)
    else:
        d.line([(4, 2), (6, 6), (2, 6), (4, 2)], fill=color)
        d.point((4, 5), fill=color)
    stamps.paste(image, (i * 9, 0))
stamps.save(OUT / "map.room-stamps.png")
