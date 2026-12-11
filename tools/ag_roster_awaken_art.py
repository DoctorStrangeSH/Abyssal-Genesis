"""Small frame-painted brass chips for the creature-card form confirmation."""
from PIL import Image, ImageDraw
from ag_obsidian_art import OUT

# Each stage has its own positions and direction. Keep the portrait's eyes clear.
CELS = [
    [(5, 23), (25, 23)],
    [(4, 22), (26, 20), (6, 9), (24, 7)],
    [(3, 21), (28, 19), (6, 9), (23, 5), (11, 28)],
    [(2, 20), (29, 17), (4, 7), (25, 4), (12, 28), (20, 27)],
    [(2, 17), (30, 14), (3, 6), (27, 3), (10, 29), (23, 28)],
    [(2, 16), (30, 12), (2, 5), (28, 3), (9, 29), (24, 29)],
    [(2, 15), (30, 11), (2, 4), (30, 3), (9, 29)],
    [(1, 13), (31, 10), (2, 3), (29, 3)],
]
sheet = Image.new("RGBA", (256, 32))
for f, pts in enumerate(CELS):
    cel = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(cel)
    for i, (x, y) in enumerate(pts):
        if 1 <= f <= 5 and (f < 4 or i % 2 == 0):
            vx = -1 if x < 16 else 1
            d.polygon([(x-vx, y+1), (x, y-2), (x+2*vx, y-3), (x+vx, y)], fill="#805739")
            d.line([(x, y), (x+vx, y-2)], fill="#e1ae65")
            if 2 <= f <= 3:
                d.point((x+vx, y-2), fill="#ffe5a2")
        else:
            d.point((x,y), fill="#a47148" if f >= 6 else "#deb373")
    sheet.paste(cel, (32*f, 0))
sheet.save(OUT/"fx.roster_awaken.png", optimize=True)
