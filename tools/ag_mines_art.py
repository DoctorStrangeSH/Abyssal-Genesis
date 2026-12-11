"""Reproducible 16 px Obsidian atlas for the Flooded Mines."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian/mines.atlas.png"
atlas = Image.new("RGBA", (128, 48))


def paint(i, d):
    rng = Random(112 + i)
    if i < 5:
        tone = ["#303945", "#2c3440", "#323745", "#2e3742", "#2a3340"][i]
        d.rectangle((0, 0, 15, 15), fill=tone)
        d.line([(0, 11), (4, 10), (7, 11), (12, 10), (15, 11)], fill="#222b37")
        d.line([(0, 12), (4, 11), (7, 12), (12, 11), (15, 12)], fill="#3c4651")
        for _ in range(13):
            d.point((rng.randrange(16), rng.randrange(16)), fill="#4a5460")
        if i == 4:
            for x in [2, 13]:
                d.line([(x, 0), (x, 15)], fill="#414b55")
    elif i < 9:
        d.rectangle((0, 0, 15, 15), fill="#202738")
        d.rectangle((0, 4, 15, 13), fill="#3a424c")
        d.line([(0, 4), (15, 4)], fill="#727880", width=2)
        d.line([(0, 10), (15, 10)], fill="#242a35")
        d.line([(0, 13), (15, 13)], fill="#171e2b", width=2)
        if i < 8:
            x = [4, 7, 10][i-5]
            d.rectangle((x, 3, x+2, 12), fill="#655c52")
            d.line([(x, 4), (x, 11)], fill="#9a8265")
            d.point((x+1, 6), fill="#c59e71")
            d.point((x+1, 11), fill="#302b2d")
    elif i < 12:
        d.rectangle((0, 0, 15, 15), fill="#202737")
        path = [[(0, 13), (4, 12), (11, 12), (15, 13)], [(14, 0), (13, 7), (14, 15)],
                [(1, 0), (2, 7), (1, 15)]][i-9]
        d.line(path, fill="#495766", width=3)
    elif i == 12:
        d.rectangle((0, 0, 15, 15), fill="#171e2e")
        d.line([(2, 9), (6, 8), (11, 9), (15, 7)], fill="#202939")
    elif i in [14, 15]:
        d.line([(7, 3), (6, 2), (9, 2), (9, 5)], fill="#aa805a", width=2)
        d.rectangle((4, 5, 11, 11), fill="#283541", outline="#ac8462")
        d.rectangle((6, 7, 9, 9), fill="#d2a66f" if i == 14 else "#ffe1a0")
        d.line([(5, 12), (10, 12)], fill="#695a50")
    elif 16 <= i <= 19:
        d.rectangle((0, 0, 15, 15), fill="#173246")
        for row in range(3):
            y = (row * 5 + 2 + i - 16) % 16
            x = (row * 4 + i * 3) % 10
            d.line([(x, y), (x+3, y), (x+5, y+1)], fill="#2c5b73")
            d.line([(x+1, y+1), (x+4, y+1)], fill="#23506b")
        d.point((11, (i*3)%14+1), fill="#72a5b1")
    elif i >= 20:
        d.rectangle((0, 0, 15, 15), fill="#263544")
        d.rectangle((2, 11, 13, 14), fill="#171f2b", outline="#647681")
        d.rectangle((3, 5, 12, 12), fill="#4a4b4d", outline="#75685b")
        d.line([(2, 11), (2, 5), (5, 2), (10, 2), (13, 5), (13, 11)], fill="#ae8d70", width=2)
        d.line([(4, 6), (11, 6)], fill="#272c32", width=2)
        d.line([(7, 13), (7, 15)], fill="#91785f", width=2)
        for x in [3, 12]:
            d.point((x, 11), fill="#c2a184")
        q = ["#43515b", "#bf957a", "#e7d0a6", "#f7e7b6"][i-20]
        d.rectangle((6, 7, 9, 10), fill="#23323d", outline="#867f75")
        d.line([(7, 8), (8, 8)], fill=q, width=2)
        if i >= 22:
            d.point((5 if i == 22 else 10, 8), fill=q)


if __name__ == "__main__":
    for i in range(24):
        raster = Image.new("RGBA", (16, 16))
        paint(i, ImageDraw.Draw(raster))
        atlas.paste(raster, (i % 8 * 16, i // 8 * 16))
    atlas.save(OUT)
