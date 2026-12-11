"""Original 48 px Tessen and 32 px Archivist in the White Labs palette."""
from math import sin, tau

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#162333"
SHADE = "#2c3949"
SLATE = "#4e6574"
WHITE = "#a8bfc2"
DEEP = "#344457"
GLASS = "#63bbbb"
ICE = "#b6f4eb"
IVORY = "#e7e4c9"
AMBER = "#ffc88c"
ORANGE = "#ce845e"
CLOTH = "#716278"
FACE = "#ad896f"
COLLECTOR_FRAMES = dict(SMALL_FRAMES, sample=6, shard=6)
ARCHIVIST_FRAMES = dict(SMALL_FRAMES, carry=8)


def panel(d, pts, base, trim):
    d.polygon(pts, fill=base, outline=INK, width=2)
    d.line(pts[:3], fill=trim, width=2)
    d.point((pts[0][0]+2, pts[0][1]+2), fill=IVORY)


def cable(d, pts):
    d.line(pts, fill=INK, width=5, joint="curve")
    d.line(pts, fill=SLATE, width=3, joint="curve")
    d.line(pts, fill=WHITE, width=1, joint="curve")


def shard(d, x, y, lit):
    d.polygon([(x,y-5),(x+4,y-2),(x+3,y+3),(x,y+5),(x-4,y)],fill=INK,outline=INK,width=2)
    d.polygon([(x,y-4),(x+3,y-1),(x+2,y+2),(x,y+3),(x-2,y)],fill=IVORY if lit else ORANGE)
    d.line([(x,y-3),(x+1,y-1),(x,y+2)],fill=AMBER)


def collector(state, i):
    im=Image.new("RGBA",(48,48))
    d=ImageDraw.Draw(im)
    lean = lower = stride = 0
    if state=="idle":
        lower=[0,-1,-1,0,1,1][i]
    elif state=="move":
        stride=round(4*sin(i*tau/8))
        lower=1 if i in (0,4) else -1
    elif state=="attack":
        lean=[-2,-1,3,5,3,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]
        lower=2 if i<2 else 1
    elif state=="sample":
        lean=i//2
        lower=-i//3
    elif state=="shard":
        lower=[0,-1,-2,-2,-1,0][i]
    elif state=="death":
        lower=i*3
        lean=-i
    x,y=24+lean,21+lower
    for side in (-1,1):
        a,b=x+side*7,24+side*9+stride*side
        panel(d,[(a-3,y+8),(a+4,y+7),(b+4,33),(b+5,37),(b-5,37),(b-5,33)],SLATE,WHITE)
        d.line([(b-4,36),(b+3,36)],fill=DEEP)
    cable(d,[(x-7,y+6),(x-14,y+3),(x-16,y-7),(x-12,y-11),(x-10,y-7)])
    panel(d, [(x-12,y-7),(x-7,y-10),(x+8,y-9),(x+12,y-5),(x+12,y+7),
              (x+5,min(y+14,38)),(x-8,min(y+13,38)),(x-12,y+8)],DEEP,WHITE)
    panel(d, [(x-14,y-6),(x-9,y-9),(x-4,y-4),(x-8,y+5),(x-13,y+8),(x-16,y+1)],SLATE,IVORY)
    panel(d, [(x+6,y-7),(x+11,y-7),(x+15,y-2),(x+15,y+4),(x+10,y+6),(x+6,y+3)],SLATE,WHITE)
    d.polygon([(x-5,y-11),(x-5,y-16),(x-2,y-18),(x+4,y-17),(x+6,y-13),
               (x+4,y-8),(x-2,y-7)],fill=INK)
    d.polygon([(x-3,y-12),(x-2,y-16),(x+2,y-16),(x+5,y-13),(x+3,y-9),(x-2,y-9)],fill=FACE)
    d.line([(x-3,y-15),(x-1,y-17),(x+3,y-16)],fill=IVORY,width=2)
    d.line([(x,y-12),(x+4,y-12)],fill=ICE,width=1)
    d.line([(x-4,y-4),(x,y+1),(x+4,y-4)],fill=WHITE)
    shard(d,x,y+2,state=="shard" and i not in (0,5))
    tx=min(44,x+16+(i//2 if state=="sample" else 0))
    ty=y-7-(i//3 if state=="sample" else 0) if state=="sample" else y+1
    cable(d,[(x+12,y+1),(x+15,y+5),(tx,ty)])
    d.line([(tx-2,ty),(tx-2,ty-3),(tx+2,ty-3),(tx+2,ty)],fill=ICE if state=="sample" else SLATE,width=2)
    if state=="sample" and i>1:
        d.point((tx,ty-4),fill=ICE)
        if i>3:
            d.point((tx+2,ty-5),fill=AMBER)
    return im


def archivist(state, i):
    im=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(im)
    step=round((4 if state=="carry" else 3)*sin(i*tau/8)) if state in ("move","carry") else 0
    x=16+(2 if state in ("attack","carry") else 0)
    y=17+(i//2 if state=="death" else 0)-abs(step)//3
    if state=="hurt":
        x-=2 if i<2 else 1
    if state=="death" and i>1:
        y+=i
    for side in (-1,1):
        a=16+side*4+step*side
        panel(d,[(x+side*3-2,y+3),(x+side*3+2,y+2),(a+2,23),(a+3,25),(a-3,25)],DEEP,SLATE)
    panel(d,[(x-6,y-2),(x-5,y-9),(x+3,y-9),(x+6,y-4),(x+7,y+2),
             (x+5,min(y+6,26)),(x-7,min(y+6,26))],CLOTH,WHITE)
    d.polygon([(x-5,y-6),(x-1,y-11),(x+3,y-9),(x+6,y-5),(x+4,y-2),(x-3,y-3)],fill=INK)
    d.line([(x-4,y-6),(x-1,y-10),(x+3,y-8)],fill=IVORY,width=2)
    d.line([(x,y-6),(x+4,y-5)],fill=ICE)
    box=x-12
    d.rectangle((box,y-2,box+7,y+5),fill=GLASS if state=="carry" else SLATE,outline=INK,width=2)
    d.line([(box+2,y),(box+5,y),(box+5,y+2)],fill=ICE if state=="carry" else WHITE,width=2)
    d.point((box+4,y+3),fill=AMBER if state=="carry" else DEEP)
    d.line([(x+5,y+2),(x+9,y-2),(x+11,y-2)],fill=SLATE,width=2)
    return im


if __name__=="__main__":
    write("boss.tessen",collector,COLLECTOR_FRAMES,48)
    write("enemy.archivist",archivist,ARCHIVIST_FRAMES,32)
