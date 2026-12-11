"""Paint the Catacombs' 8-neighbor masonry atlas and engraved floor marks."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
EMPTY = (21, 27, 38)
# Direction order is shared with catacomb_wall_mask(). A corner only connects
# to adjacent real walkable cells; it can never bridge a doorway.
def distance(mask, x, y):
    north, east, south, west = y + 1, 16 - x, 16 - y, x + 1
    edges = [north, east, south, west]
    cap = [6, 6, 11, 6]
    depth = [cap[i] - d for i, d in enumerate(edges) if mask & (1 << i)]
    for bit, (a, b) in enumerate([(0, 1), (1, 2), (2, 3), (3, 0)], 4):
        if mask & (1 << bit):
            depth.append(min(cap[a] - edges[a], cap[b] - edges[b]))
    return max(depth, default=-1)

wall = Image.new("RGB", (256, 256), EMPTY)
for mask in range(1, 256):
    ox, oy = (mask % 16) * 16, (mask // 16) * 16
    for y in range(16):
        for x in range(16):
            d = distance(mask, x, y)
            if d < 0:
                if d == -1:
                    wall.putpixel((ox + x, oy + y), (14, 19, 28))
                continue
            if d == 0:
                c = (69, 81, 96)   # cut edge, continuous around the perimeter
            elif d == 1:
                c = (51, 61, 77)
            elif (y % 5 == 0) or (x + (y // 5) * 4) % 8 == 3:
                c = (33, 40, 54)
            elif y % 5 == 1:
                c = (59, 68, 84)
            else:
                shade = 3 if ((x * 7 + y * 11) % 17) < 3 else 0
                c = (48 + shade, 57 + shade, 73 + shade)
            wall.putpixel((ox + x, oy + y), c)
wall.save(OUT / "catacombs.joined-walls.png", optimize=True)

# The floor of the shrine: a violet bronze astrolabe inset into the paving,
# eight shaped facets, four real sockets, and a warm chalice instead of circles.
rune = Image.new("RGBA", (40, 40))
d = ImageDraw.Draw(rune)
outline = [(12, 3), (27, 3), (36, 12), (36, 27), (27, 36), (12, 36), (3, 27), (3, 12)]
d.polygon(outline, fill="#252331", outline="#171823")
d.line(outline[:5], fill="#826a85")
d.line(outline[4:] + outline[:1], fill="#4a3e57")
inner = [(14, 7), (25, 7), (32, 14), (32, 25), (25, 32), (14, 32), (7, 25), (7, 14)]
d.line(inner + inner[:1], fill="#5a4968")
d.polygon([(19, 10), (29, 19), (19, 29), (10, 19)], fill="#332b43", outline="#685979")
d.polygon([(19, 12), (22, 16), (19, 18), (17, 16)], fill="#9e87bc")
d.line([(13, 19), (16, 23), (19, 24), (23, 23), (26, 19)], fill="#b79771")
d.line([(15, 19), (24, 19)], fill="#dfc5a1")
d.line([(19, 24), (19, 27)], fill="#957659")
d.line([(16, 28), (22, 28)], fill="#b79771")
for x, y in ((19, 5), (34, 19), (19, 34), (5, 19)):
    d.polygon([(x, y-2), (x+2, y), (x, y+2), (x-2, y)], fill="#6c567b", outline="#261f30")
    d.point((x, y), fill="#a990b8")
rune.save(OUT / "catacombs.shrine-inlay.png")

# Five matching bevelled plaques; separate interior glyphs remain distinct
# without relying on color: gem, skull, chalice, spikes, latch.
badges = Image.new("RGBA", (80, 16))
for i, (hi, mid) in enumerate([("#aed7c8", "#67968f"), ("#e0cdb0", "#927f70"),
                              ("#d5bbec", "#8d74a4"), ("#e7b182", "#ab765b"), ("#e2cb98", "#a48a61")]):
    tile = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(tile)
    plaque = [(4, 1), (11, 1), (14, 4), (14, 11), (11, 14), (4, 14), (1, 11), (1, 4)]
    d.polygon(plaque, fill="#252332", outline="#171823")
    d.line(plaque[:4], fill=mid)
    d.line(plaque[4:] + plaque[:1], fill="#443b45")
    if i == 0:
        d.polygon([(7, 3), (11, 6), (9, 11), (6, 12), (4, 8), (5, 5)], fill=mid)
        d.line([(7, 4), (6, 7), (6, 10)], fill=hi)
        d.line([(6, 7), (10, 6)], fill=hi)
    elif i == 1:
        d.polygon([(5, 4), (10, 4), (12, 6), (12, 8), (10, 10), (10, 11), (5, 11), (5, 10), (3, 8), (3, 6)], fill=mid)
        d.line((5, 4, 10, 4), fill=hi)
        d.point([(5, 7), (9, 7), (7, 10)], fill="#211e27")
    elif i == 2:
        d.line([(4, 7), (6, 9), (8, 9), (11, 7)], fill=hi)
        d.line((7, 9, 7, 11), fill=mid)
        d.line((5, 12, 9, 12), fill=hi)
        d.polygon([(7, 3), (9, 5), (7, 6), (6, 5)], fill=hi)
    elif i == 3:
        for x, y in ((4, 7), (7, 4), (10, 6)):
            d.polygon([(x, y), (x+1, 10), (x-1, 10)], fill=mid)
            d.point((x, y+1), fill=hi)
        d.line((3, 11, 11, 11), fill=hi)
    else:
        d.arc((5, 3, 10, 9), 180, 360, fill=hi)
        d.rectangle((4, 7, 11, 11), fill=mid, outline=hi)
        d.point((7, 9), fill="#211e27")
    badges.paste(tile, (16*i, 0))
badges.save(OUT / "catacombs.floor-signs.png")
