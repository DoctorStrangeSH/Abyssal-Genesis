"""Original 16 px PNGs for the Nerve Labyrinth: stone, glass, all thread joins."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT=Path(__file__).resolve().parents[1]/"art/ag/obsidian/nerve.atlas.png"
INK="#231a31"
MID="#52415d"
VIOLET="#a66dcc"
PALE="#cf9fe8"
WHITE="#f3d9fb"
COPPER="#b17e73"
PORTS=((15,8),(0,8),(8,15),(8,0))


def tile(i):
    im=Image.new("RGBA",(16,16));d=ImageDraw.Draw(im);rng=Random(311+i)
    if i<5:
        d.rectangle((0,0,15,15),fill=["#393048","#42354d","#3c3145","#49384b","#342a42"][i])
        d.line([(0,14),(5,12),(9,14),(15,13)],fill="#30263e")
        d.line([(0,1),(6,2),(11,1),(15,2)],fill="#55445d")
        for _ in range(12):
            d.point((rng.randrange(16),rng.randrange(16)),fill="#614d66")
        if i==4:
            d.line([(2,0),(2,6),(1,9),(2,13)],fill="#755373")
    elif i<9:
        d.rectangle((0,0,15,15),fill="#2c233a")
        d.rectangle((0,4,15,13),fill="#49354f")
        d.line([(0,4),(4,3),(8,4),(11,3),(15,4)],fill="#8f6c87",width=2)
        d.line([(0,12),(15,12)],fill="#32253e",width=2)
        if i<8:
            x=(i-5)*3+4
            d.line([(x,4),(x+1,7),(x-1,9),(x,12)],fill=COPPER,width=2)
            d.point((x,8),fill=PALE)
        else:
            d.line([(3,7),(9,7),(10,9)],fill="#6e5169")
    elif i<=11:
        d.rectangle((0,0,15,15),fill="#30243d")
        p=[[(0,12),(4,11),(9,13),(15,12)],[(14,0),(13,6),(14,12),(13,15)],
           [(1,0),(2,6),(1,12),(2,15)]][i-9]
        d.line(p,fill="#553a59",width=3)
        d.line(p,fill="#735370")
    elif i==12:
        d.rectangle((0,0,15,15),fill="#241d33")
        d.line([(1,9),(6,8),(11,9),(15,8)],fill="#2d233a")
    elif i==13:
        d.rectangle((1,2,14,13),fill=INK,outline=COPPER)
        d.line([(3,4),(13,4)],fill="#745468")
        for x,y in [(4,6),(8,6),(11,6),(4,9),(7,9),(11,9)]:
            d.line([(x,y),(x,y+1),(x+1,y+1)],fill=PALE)
    elif i in (14,15):
        d.line([(7,2),(7,12)],fill="#9b6b63",width=2)
        d.polygon([(7,3),(11,6),(9,11),(5,11),(3,6)],fill=INK,outline=COPPER)
        d.polygon([(7,4),(9,6),(7,9),(5,6)],fill=WHITE if i==15 else VIOLET)
        d.point((7,6),fill=WHITE)
    else:
        mask=i-16
        for bit,(x,y) in enumerate(PORTS):
            if not (mask & (1<<bit)):
                continue
            if bit in (0,1):
                p=[(8,8),(11 if bit==0 else 4,7),(x,y)]
                q=[(8,9),(10 if bit==0 else 4,10),(x,y+1)]
            else:
                p=[(8,8),(7,11 if bit==2 else 4),(x,y)]
                q=[(9,8),(10,11 if bit==2 else 4),(x+1,y)]
            d.line(p,fill=INK,width=4)
            d.line(q,fill="#74485f",width=2)
            d.line(p,fill=VIOLET,width=2)
            d.line(p,fill=PALE)
            d.point(p[1],fill=WHITE)
        d.ellipse((6,6,10,10),fill=INK)
        d.polygon([(8,6),(10,8),(8,10),(6,8)],fill=VIOLET)
        d.point((8,7),fill=WHITE)
    return im


if __name__=="__main__":
    atlas=Image.new("RGBA",(128,64))
    for k in range(32):
        atlas.paste(tile(k),(k%8*16,k//8*16))
    atlas.save(OUT)
