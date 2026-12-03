"""Reproducible, hand-drawn pixel shapes for the Primordial Core and its Archon."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
INK = "#201928"
NIGHT = "#343048"
VELVET = "#603e58"
WINE = "#86536b"
EDGE = "#a47c8a"
COPPER = "#b17d66"
GOLD = "#eabc87"
SUN = "#fff1bd"
ROOT = "#755070"
GLIMMER = "#a8cced"
WHITE = "#dcf2ff"
FRAMES = dict(SMALL_FRAMES, flare=6, weathered=8, oldflare=6)


def archon(state, i):
    im = Image.new("RGBA", (56, 56))
    d = ImageDraw.Draw(im)
    lean = [0,0,1,1,0,0,-1,-1][i%8]
    drop = 0
    open_stone = state in ("flare","weathered","oldflare")
    old = state in ("weathered","oldflare")
    if state=="attack":
        lean=[-2,-1,3,4,1,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]; drop=2
    elif state=="death":
        lean=-i; drop=i*3
    elif state=="weathered":
        drop=[1,2,2,1,1,2,2,1][i]
    x,y=27+lean,37+drop
    if state=="death" and i>=3:
        for j in range(7-i):
            xx, yy=x-10+j*5,y-(j%2)*2
            d.line([(xx-2,yy-2),(xx+1,yy)],fill=EDGE if j%2 else GOLD,width=2)
            d.point((xx,yy-2),fill=SUN)
        return im
    if state in ("move","weathered"):
        step = [0,2,3,2,0,-2,-3,-2][i]
    else:
        step = 0
    for side in (-1,1):
        a,b=x+side*7+step*side,y+5-abs(step)//2
        d.rectangle((a-2,b-6,a+3,b+1),fill=NIGHT,outline=INK)
        d.point((a+1,b),fill=COPPER)
    # Long split mantle, not a wing; silhouette has flared shoulders and fine gold edging.
    cloak=[(x-14,y-20),(x-7,y-24),(x+8,y-24),(x+16,y-18),(x+12,y-8),
           (x+16+step,y+5),(x+7,y+6),(x,y+3),(x-8,y+7),(x-18-step,y+4),
           (x-12,y-7)]
    d.polygon(cloak,fill=VELVET,outline=INK,width=2)
    d.polygon([(x-13,y-17),(x-5,y-20),(x-7,y-8),(x-14-step,y+3),
               (x-8,y+4),(x,y-1),(x+5,y-17)],fill=WINE)
    d.line([(x-12,y-18),(x-15,y-14),(x-13,y-9),(x-16-step,y+2),(x-9,y+3)],
           fill=GOLD)
    d.line([(x+11,y-15),(x+9,y-9),(x+13+step,y+3),(x+8,y+3)],fill=COPPER)
    shoulders=[(x-14,y-19),(x-9,y-24),(x+7,y-24),(x+14,y-19),
               (x+8,y-15),(x-7,y-15)]
    d.polygon(shoulders,fill=BRASS if not old else WINE,outline=INK,width=2)
    if not old:
        d.line([(x-10,y-21),(x-6,y-23),(x+6,y-23),(x+11,y-20)],fill=GOLD)
        d.line([(x-12,y-19),(x-7,y-16),(x+6,y-16),(x+11,y-18)],fill=COPPER)
    # Small readable face and faint broken halo.
    hy=y-27
    if state!="death":
        d.arc((x-11,hy-8,x+11,hy+5),201,343,fill=(COPPER if old else GOLD),width=2)
        d.point((x,hy-9),fill=SUN)
    d.polygon([(x-7,hy-2),(x-3,hy-6),(x+4,hy-6),(x+7,hy-2),(x+6,hy+5),
               (x+3,hy+7),(x-3,hy+6),(x-7,hy+3)],fill=EDGE,outline=INK,width=2)
    d.polygon([(x-5,hy-2),(x-2,hy-5),(x+3,hy-5),(x+5,hy-2),(x+4,hy+2)],fill=WHITE if old else GOLD)
    d.line([(x+1,hy),(x+4,hy+1)],fill=INK)
    d.line([(x+1,hy+4),(x+4,hy+4)],fill=WHITE if old else COPPER)
    crystal=(x+1,y-14)
    if open_stone:
        crystal=(x+13+(i//2 if state in ("flare","oldflare") else 0),y-13-i//2)
        d.line([(x+6,y-14),(x+9,y-9),crystal],fill=INK,width=5)
        d.line([(x+6,y-14),(x+9,y-9),crystal],fill=GOLD,width=2)
    a,b=crystal
    d.polygon([(a,b-4),(a+3,b),(a,b+4),(a-3,b)],fill=SUN,outline=COPPER)
    d.point((a,b-2),fill=WHITE)
    if state in ("flare","oldflare"):
        for j in range(2+i//2):
            d.point((min(55,a+2+j*2),max(0,b-7+(j*4+i)%9)),fill=SUN)
    return im


BRASS = "#92634b"


def tile(i):
    im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im); r=Random(31109+i)
    if i<5:
        d.rectangle((0,0,15,15),fill=["#433046","#473445","#483448","#453047","#392c40"][i])
        d.line([(0,14),(4,12),(9,14),(15,12)],fill="#38293e")
        d.line([(0,2),(4,1),(12,2),(15,1)],fill="#594156")
        for _ in range(13):
            d.point((r.randrange(16),r.randrange(16)),fill="#61495e")
        if i in (0,3):
            d.line([(0,11),(4,8),(8,9),(12,5),(15,6)],fill=ROOT)
    elif i<13:
        d.rectangle((0,0,15,15),fill="#2c2336")
        if i<9:
            d.rectangle((0,4,15,13),fill="#4b354d")
            d.line([(0,5),(5,3),(10,5),(15,4)],fill="#82627d",width=2)
            d.line([(0,12),(6,11),(10,13),(15,12)],fill="#3b2a42",width=2)
            if i<8:
                xx=5+(i-5)*3
                d.line([(xx-2,5),(xx,7),(xx-1,9),(xx+1,11)],fill=EDGE)
        elif i<12:
            p=[[(0,12),(7,11),(15,13)],[(13,0),(14,7),(13,15)],[(2,0),(1,9),(2,15)]][i-9]
            d.line(p,fill="#593f57",width=3)
            d.line(p,fill="#76516e")
        else:
            d.point((5,11),fill="#4f3a50"); d.point((11,3),fill="#493647")
    elif i<17:
        j=i-13
        p=[(0,14),(5,11),(7,7),(12,5),(15,1)]
        d.line(p,fill=INK,width=5)
        d.line(p,fill=ROOT,width=3)
        d.line([(3,12),(2,7),(4,4)],fill=ROOT,width=2)
        d.line([(9,7),(13,10),(15,9)],fill=ROOT,width=2)
        d.line([(5,11),(7,7),(11,6)],fill=GLIMMER)
        at=[(7,8),(7,7),(8,7),(8,8)][j]
        x,y=at
        d.line([(x-2,y),(x+2,y)],fill=WHITE)
        d.line([(x,y-2),(x,y+2)],fill=WHITE)
        d.point((13,9),fill=GLIMMER)
        d.point((3,6),fill=GLIMMER)
    elif i in (17,18):
        d.line([(2,4),(7,2),(13,4),(11,9),(6,11),(3,13)],fill=ROOT,width=2)
        for x,y in [(4,6),(8,4),(9,8),(6,10)]:
            d.point((x,y),fill=WHITE if i==18 else GLIMMER)
    return im


if __name__=="__main__":
    atlas=Image.new("RGBA",(128,48))
    for k in range(24):
        atlas.paste(tile(k),(k%8*16,k//8*16))
    atlas.save(OUT/"primordial.atlas.png")
    write("boss.archon",archon,FRAMES,56)
