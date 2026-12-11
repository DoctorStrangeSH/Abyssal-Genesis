"""Original 16px Dawn's Drill tiles and 56px Morning Star animation."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#201921"
SLATE = "#3e3940"
ASH = "#686067"
IRON = "#8f746b"
BRASS = "#b1805e"
LIGHT = "#e9c58f"
EMBER = "#d97850"
SUN = "#fff1bd"
FRAMES = dict(SMALL_FRAMES, boring=6, dawn=6, overheat=8)
OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"


def plate(d, points, color=BRASS):
    d.polygon(points, fill=color, outline=INK, width=2)
    a, b = points[:2]
    d.line([(a[0]+1,a[1]+1),(b[0]-1,b[1]+1)], fill=LIGHT if color==BRASS else IRON)


def morning_star(state, i):
    im=Image.new("RGBA", (56,56)); d=ImageDraw.Draw(im)
    lean = [0,0,1,1,0,0,-1,-1][i%8]
    drop = 0
    open_shell = 0
    throat = LIGHT
    if state=="attack":
        lean=[-2,-2,3,5,2,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]; drop=2
    elif state=="boring":
        lean=[-2,-1,0,1,2,3][i]; throat=SUN
    elif state=="dawn":
        open_shell=i//2; throat=SUN
    elif state=="overheat":
        open_shell=3; throat=EMBER if i%2 else LIGHT
    elif state=="death":
        drop=i*2; lean=-i
    x,y=26+lean,37+drop
    if state=="death" and i>=3:
        for j in range(7-i):
            a=11+j*8; b=45+(i+j)%4
            d.polygon([(a-3,b),(a,b-5),(a+4,b-4),(a+6,b)],fill=SLATE,outline=INK)
            d.line([(a-1,b-2),(a+2,b-3)],fill=EMBER)
        return im
    if state!="death":
        for j, xx in enumerate((-14, -4, 8, 15)):
            step=int(state in ("move","overheat") and (i+j*2)%8 in (2,3,4))
            a=x+xx; b=y-3
            d.line([(a,b),(a+(-2 if j%2==0 else 4),b+7-step*3)],fill=INK,width=6)
            d.line([(a,b+3),(a+2,b+6-step*3)],fill=IRON,width=2)
            d.rectangle((a-2,b+6-step*3,a+4,b+8-step*3),fill=SLATE,outline=INK)
    plate(d,[(x-18,y-21),(x+9,y-22),(x+19,y-14),(x+16,y-3),(x+6,y+1),(x-16,y-3)],SLATE)
    plate(d,[(x-13,y-25-open_shell),(x+5,y-25-open_shell),(x+11,y-20-open_shell),
             (x+10,y-12-open_shell),(x-17,y-13-open_shell),(x-18,y-19-open_shell)])
    for h in range(3):
        q=y-16+h*4
        d.line([(x-15,q),(x+3,q+1),(x+7,q-1)],fill=INK,width=2)
        d.line([(x-11,q),(x+1,q+1)],fill=throat if state in ("dawn","overheat") else IRON)
    if state!="death":
        plate(d,[(x-8,y-31-open_shell),(x+2,y-31-open_shell),(x+3,y-26-open_shell),
                 (x-8,y-26-open_shell)],SLATE)
        for j in range(2 if state=="overheat" else 1):
            a=x-5+j*5; b=y-33-open_shell-(i+j)%3
            if b>=2:
                d.point((a,b), fill=throat)
    # Dawnstone and visible spiral, separate from the body/cool-toned legs.
    k=max(-1,min(3,lean))
    z=min(x+24+k,54)
    plate(d,[(x+6,y-16),(x+15,y-16),(z,y-9),(z-3,y-7),(x+14,y-5),(x+6,y-7)])
    for j in range(3):
        a=x+9+j*4
        v=(i+j)%3 if state in ("boring","dawn","attack") else j%2
        d.line([(a,y-14+j),(a+4-v,y-8+j//2)],fill=ASH if v==0 else LIGHT,width=1)
    d.polygon([(z-5,y-12),(z,y-9),(z-5,y-7),(z-7,y-9)],fill=throat,outline=INK)
    d.point((z-3,y-9),fill=SUN)
    if state in ("boring","dawn","overheat"):
        for j in range(i%3+2):
            a=min(55,z+(j%3)); b=y-13+(j*4+i)%9
            d.point((a,b),fill=throat)
    return im


def tile(i):
    im=Image.new("RGBA", (16,16)); d=ImageDraw.Draw(im); rng=Random(918+i)
    if i<5:
        d.rectangle((0,0,15,15),fill=["#41383b","#463b3d","#493e3e","#473c3e","#352e32"][i])
        d.line([(0,14),(7,13),(15,14)],fill="#30292c")
        d.line([(0,1),(7,2),(15,1)],fill="#56494a")
        for _ in range(10):
            d.point((rng.randrange(16),rng.randrange(16)),fill="#655250")
        if i in (0,2):
            d.line([(2,4),(2,11),(3,12),(12,12)],fill="#332b31")
            d.point((3,4),fill=IRON)
            d.point((12,11),fill=IRON)
    elif i<13:
        d.rectangle((0,0,15,15),fill="#2d2630")
        if i<9:
            d.rectangle((0,5,15,12),fill="#4e4143")
            d.line([(0,4),(15,4)],fill=BRASS,width=2)
            d.line([(0,12),(15,12)],fill=SLATE,width=2)
            if i<8:
                x=4+(i-5)*3
                d.rectangle((x,5,x+2,11),fill=INK)
                d.point((x+1,7),fill=LIGHT)
        elif i<12:
            p=[[(0,12),(15,12)],[(14,0),(14,15)],[(1,0),(1,15)]][i-9]
            d.line(p,fill=SLATE,width=3)
            d.line(p,fill=IRON)
        else:
            d.point((3,5),fill=SLATE)
            d.point((11,13),fill=SLATE)
    elif i==13:
        d.polygon([(2,10),(5,5),(12,4),(13,9),(9,13),(4,13)],fill=BRASS,outline=INK,width=2)
        d.line([(6,6),(10,5),(11,7),(8,11)],fill=SUN,width=2)
        d.point((6,11),fill=LIGHT)
    elif i in (14,15):
        d.rectangle((3,3,12,10),fill=SLATE,outline=INK)
        d.line([(3,3),(12,3)],fill=BRASS)
        for x in (5,8,10):
            d.line([(x,5),(x,8)],fill=SUN if i==15 else EMBER)
    elif i<20:
        d.rectangle((0,0,15,15),fill="#3e2d31")
        d.line([(0,13),(4,11),(10,14),(15,10)],fill="#58383a",width=2)
        for j in range(3):
            y=(j*5+i)%16
            d.line([(0,y),(5,(y+1)%16),(11,y),(15,(y+1)%16)],fill="#744d49")
        d.line([(2,11),(6,8),(10,8),(13,6)],fill=EMBER)
        d.point((6+(i-16),8),fill=LIGHT)
    return im


if __name__=="__main__":
    atlas=Image.new("RGBA",(128,48))
    for k in range(24):
        atlas.paste(tile(k),(k%8*16,k//8*16))
    atlas.save(OUT/"dawn_drill.atlas.png")
    write("boss.drill",morning_star,FRAMES,56)
