"""Reproducible, original 16 px terrain atlas for Obsidian's Root Passages."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

CELL = 16
atlas = Image.new("RGBA", (CELL * 8, CELL * 2))
OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian/roots.atlas.png"


def tile(i, bg, paint):
    img = Image.new("RGBA", (CELL, CELL), bg)
    paint(ImageDraw.Draw(img))
    atlas.paste(img, (i % 8 * CELL, i // 8 * CELL))


def floor(d, i, passage=False):
    rng = Random(400 + i)
    d.line([(0, 15), (9, 15), (12, 14), (15, 14)], fill="#222326")
    d.line([(0, 0), (12, 0), (15, 1)], fill="#4a423b")
    d.line([(0, 9), (3, 10), (6, 9), (8, 11)], fill="#29282a")
    d.line([(3, 11), (6, 10)], fill="#514839")
    if passage:
        d.line([(1, 0), (1, 3), (0, 5), (1, 9), (1, 14)], fill="#2c342c")
        d.line([(15, 2), (13, 5), (14, 8), (14, 13), (15, 15)], fill="#4e5034")
    for j in range(13):
        d.point((rng.randrange(2, 14), rng.randrange(2, 14)),
                fill=("#3f4530" if j % 3 == 0 else "#4b4138"))


def face(d, v):
    d.rectangle((0, 6, 15, 13), fill="#34312f")
    d.line([(0, 5), (4, 5), (6, 6), (11, 6), (15, 5)], fill="#595046")
    d.line([(0, 11), (4, 11), (6, 10), (13, 11), (15, 11)], fill="#201e25")
    d.line([(0, 14), (15, 14)], fill="#1b1b20")
    if v < 3:
        # Crown of a root follows the inner lip; the loose end bends down the stone.
        u = 5 + v * 3
        path = [(0, 3), (4, 3), (6, 1 + v), (10, 2), (12, 4), (15, 3)]
        d.line(path, fill="#192620", width=5)
        d.line(path, fill="#635338", width=3)
        d.line(path, fill="#95805a")
        d.line([(u, 3), (u, 7), (u - 3, 10), (u - 2, 14)], fill="#4b412e", width=3)
        d.line([(u, 4), (u, 7), (u - 3, 10), (u - 2, 13)], fill="#85704b")
        d.line([(u, 7), (u + 3, 8), (u + 4, 11)], fill="#8a774a")
        for x, y in [(u - 1, 2), (u + 2, 8), (u - 3, 11), (u + 4, 11)]:
            if x < 16:
                d.point((x, y), fill="#96a465")
    else:
        d.line([(1, 8), (4, 7), (7, 8), (12, 8)], fill="#484637")


def edge(d, side):
    if side == 0:
        d.line([(0, 14), (4, 12), (9, 12), (12, 13), (15, 12)], fill="#584936", width=3)
        d.line([(0, 13), (4, 11), (9, 11), (12, 12), (15, 11)], fill="#716245")
        return
    x = 14 if side == 1 else 1
    dx = -1 if side == 1 else 1
    d.line([(x, 0), (x + dx, 5), (x, 9), (x + dx, 15)], fill="#62573b", width=3)
    d.line([(x, 2), (x + 4 * dx, 6), (x + 5 * dx, 9)], fill="#4a5137", width=2)
    d.point((x + 5 * dx, 9), fill="#859264")


def barrier(d):
    for path in [[(0, 1), (6, 5), (9, 13), (15, 14)], [(15, 1), (11, 4), (7, 7), (1, 13)],
                 [(0, 7), (5, 6), (10, 8), (15, 7)], [(3, 0), (5, 4), (2, 8), (3, 15)]]:
        d.line(path, fill="#1d291e", width=5)
        d.line(path, fill="#66563b", width=3)
        d.line(path, fill="#9b8559")
    for x, y in [(3, 3), (6, 5), (12, 4), (9, 12), (3, 11), (13, 8)]:
        d.rectangle((x, y, x + 1, y + 1), fill="#91aa58")


def bloom(d, i):
    d.line([(8, 1), (7, 5), (8, 9), (6, 13)], fill="#8b774d", width=2)
    d.line([(7, 6), (4, 8), (2, 7)], fill="#7f7d4a", width=2)
    d.line([(8, 9), (12, 7), (14, 7)], fill="#7f7d4a", width=2)
    for x, y in [(5, 10), (10, 7), (2, 8), (8, 12)]:
        d.rectangle((x, y, x + 2, y + 1), fill="#476e54")
        d.point((x + 1, y), fill="#a2d083" if i else "#7db273")
        if i and x in [5, 10]:
            d.point((x + 1, y + 1), fill="#d4eaa7")


def main():
    for i, bg in enumerate(("#393530", "#423934", "#3b3830", "#3c3634")):
        tile(i, bg, lambda d, i=i: floor(d, i))
    tile(4, "#3b352e", lambda d: floor(d, 1, True))
    for i in range(4):
        tile(5 + i, "#262524", lambda d, i=i: face(d, i))
    for i in range(3):
        tile(9 + i, "#252624", lambda d, i=i: edge(d, i))
    tile(12, "#1c2021", lambda d: d.line([(1, 8), (6, 7), (11, 8)], fill="#252626"))
    tile(13, (0, 0, 0, 0), barrier)
    for i in range(2):
        tile(14 + i, (0, 0, 0, 0), lambda d, i=i: bloom(d, i))
    atlas.save(OUT)


if __name__ == "__main__":
    main()
