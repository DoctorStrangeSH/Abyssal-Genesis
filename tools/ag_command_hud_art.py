"""Original Obsidian command HUD artwork. Rebuild from repo root with Pillow."""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/ui"
OUT.mkdir(parents=True, exist_ok=True)
DARK = "#101018"
METAL = "#4c3531"
COPPER = "#9d7354"

# Nine-sliced blackened metal: thin rails, stepped corners and small copper rivets.
frame = Image.new("RGBA", (24, 24))
d = ImageDraw.Draw(frame)
outer = [(4, 0), (19, 0), (23, 4), (23, 19), (19, 23), (4, 23), (0, 19), (0, 4)]
d.polygon(outer, fill="#130f18")
inner = [(5, 2), (18, 2), (21, 5), (21, 18), (18, 21), (5, 21), (2, 18), (2, 5)]
d.polygon(inner, fill="#191c25")
d.line([(2, 6), (2, 5), (5, 2), (18, 2), (21, 5), (21, 6)], fill="#60493e")
d.line([(2, 17), (2, 18), (5, 21), (18, 21), (21, 18), (21, 17)], fill="#423235")
d.line([(8, 4), (15, 4)], fill="#302a31")
d.line([(8, 19), (15, 19)], fill="#11131a")
for x in (5, 18):
    for y in (5, 18):
        d.point((x, y), COPPER if y < 10 else METAL)
frame.save(OUT / "command_frame.png")

atlas = Image.new("RGBA", (100, 20))

def icon(index, draw):
    tile = Image.new("RGBA", (20, 20))
    draw(ImageDraw.Draw(tile))
    atlas.paste(tile, (20 * index, 0))

def essence(d):
    # Magenta droplet held in a split obsidian ring.
    d.polygon([(10, 1), (16, 7), (18, 12), (15, 17), (11, 19), (6, 18), (2, 14), (3, 9)], DARK)
    d.line([(4, 12), (4, 15), (7, 17), (12, 17), (16, 14), (16, 11)], METAL, width=2)
    d.line([(5, 13), (5, 15), (7, 16), (10, 16)], COPPER)
    d.polygon([(10, 3), (14, 8), (14, 12), (12, 15), (8, 15), (6, 13), (6, 9)], "#553e7c")
    d.polygon([(10, 4), (12, 9), (11, 13), (8, 13), (7, 11), (8, 7)], "#9e78cf")
    d.line([(9, 8), (8, 10)], "#e8c9ff")

def mana(d):
    # Square-bottom potion silhouette: never a second gem.
    d.polygon([(6, 1), (13, 1), (13, 5), (17, 9), (17, 16), (14, 19), (5, 19), (2, 16), (2, 9), (6, 5)], DARK)
    d.rectangle((7, 2, 12, 4), "#ae8060")
    d.line([(7, 5), (7, 7), (4, 10), (4, 15), (6, 17), (13, 17), (15, 15), (15, 10), (12, 7), (12, 5)], "#3b7186")
    d.polygon([(5, 11), (8, 10), (11, 12), (14, 11), (14, 15), (12, 16), (6, 16), (5, 15)], "#51c8d6")
    d.line([(5, 10), (6, 9), (6, 7)], "#b8e5e8")
    d.point((8, 13), "#d4ffff")
    d.point((11, 15), "#328299")

def shards(d):
    d.polygon([(8, 0), (14, 5), (14, 8), (18, 7), (19, 13), (15, 18), (9, 19), (3, 14), (2, 7)], DARK)
    d.polygon([(8, 2), (12, 6), (12, 11), (8, 17), (4, 13), (4, 7)], "#c58b52")
    d.polygon([(8, 2), (8, 10), (4, 13), (4, 7)], "#f1ce79")
    d.polygon([(8, 10), (12, 11), (8, 17)], "#925939")
    d.polygon([(16, 9), (18, 12), (14, 17), (11, 17), (12, 13)], "#8a593c")
    d.line([(16, 9), (14, 12), (14, 14)], "#e1a766")
    d.point((7, 6), "#ffedb4")

def ore(d):
    d.polygon([(5, 3), (12, 2), (17, 5), (19, 12), (16, 17), (12, 19), (5, 17), (1, 12), (2, 7)], DARK)
    d.polygon([(6, 5), (12, 4), (16, 7), (17, 12), (15, 16), (11, 17), (6, 15), (3, 11), (4, 8)], "#4a4351")
    d.polygon([(6, 6), (9, 5), (11, 6), (9, 9), (11, 10), (10, 13), (6, 12), (4, 10)], "#c67f58")
    d.line([(6, 7), (7, 6), (9, 6), (8, 8)], "#ffca86")
    d.polygon([(13, 9), (16, 11), (14, 14), (11, 14), (12, 11)], "#a85e48")
    d.line([(13, 10), (15, 11)], "#e4a470")

def impulse(d):
    d.polygon([(11, 0), (17, 0), (14, 7), (18, 7), (18, 10), (7, 19), (3, 19), (6, 12), (2, 12), (2, 9)], DARK)
    d.polygon([(12, 2), (15, 2), (11, 9), (16, 9), (6, 17), (9, 11), (4, 11)], "#64bbad")
    d.polygon([(12, 2), (13, 2), (9, 10), (14, 10), (8, 14), (10, 10), (6, 10)], "#d0f0da")
    d.point((2, 5), "#d6ac6d")
    d.point((17, 14), "#d6ac6d")

for index, draw in enumerate((essence, mana, shards, ore, impulse)):
    icon(index, draw)
atlas.save(OUT / "command_resources.png")

# Cast-bronze emblems with pale cut edges. Every button is still text-labelled.
marks = Image.new("RGBA", (16 * 7, 16))
d = ImageDraw.Draw(marks)
silhouettes = (
    [(3,3),(7,3),(13,8),(7,13),(3,13),(3,10),(6,8),(3,6)], # forward
    [(8,1),(13,6),(13,9),(8,14),(3,9),(3,6)],              # new seed
    [(8,1),(10,6),(14,8),(10,10),(8,14),(6,10),(1,8),(6,6)], # echo
    [(9,2),(6,6),(6,9),(10,12),(14,10),(12,13),(8,14),(4,12),(2,8),(3,5),(6,2)], # sleep
    [(2,3),(6,3),(8,5),(10,3),(14,3),(14,12),(10,12),(8,14),(6,12),(2,12)], # archive
    [(6,2),(9,2),(10,4),(12,4),(13,6),(12,8),(13,10),(12,12),(10,12),(9,14),(6,14),(5,12),(3,12),(2,10),(3,8),(2,6),(3,4),(5,4)], # gear
    [(2,2),(10,2),(10,5),(8,5),(8,4),(4,4),(4,12),(8,12),(8,11),(10,11),(10,14),(2,14)], # exit
)
for i, shape in enumerate(silhouettes):
    x = i * 16
    poly = [(x+px,py) for px,py in shape]
    d.polygon(poly, fill="#7e624e", outline="#3d3332")
    d.line(poly[:3], fill="#e1bd86")
    if i == 1: d.line([(x+8,4),(x+8,10),(x+6,12)], fill="#b0decd")
    if i == 2: d.point((x+8,8), fill="#e2edde")
    if i == 4:
        d.line([(x+8,6),(x+8,12)], fill="#31292a")
        d.line([(x+4,6),(x+6,6)], fill="#e1bd86")
        d.line([(x+10,6),(x+12,6)], fill="#e1bd86")
    if i == 5: d.rectangle((x+6,6,x+9,9), fill="#211e27")
    if i == 6: d.line([(x+6,8),(x+13,8),(x+11,6)], fill="#e1bd86")
marks.save(OUT / "command_menu.png")
