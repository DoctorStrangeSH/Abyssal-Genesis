"""Original 56px basalt Colossus and 32px Ash Brood, no vector assets."""
from math import sin, tau

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#211c29"
DEEP = "#392b39"
SLATE = "#59404a"
RIM = "#94635a"
DUST = "#b98c78"
EMBER = "#b84d37"
ORANGE = "#fa8451"
HOT = "#ffe2a3"
COLOSSUS_FRAMES = dict(SMALL_FRAMES, erupt=6)


def plate(d, points, base, trim):
    d.polygon(points, fill=base, outline=INK, width=2)
    d.line(points[:4], fill=trim, width=2)
    d.point((points[0][0]+2, points[0][1]+2), fill=DUST)


def crack(d, pts, heat):
    d.line(pts, fill=INK, width=4, joint="curve")
    d.line(pts, fill=heat, width=2, joint="curve")
    if heat==HOT:
        d.point(pts[-1], fill="#fff3c9")


def colossus(state, i):
    im=Image.new("RGBA",(56,56))
    d=ImageDraw.Draw(im)
    lean=lower=step=0
    if state=="idle":
        lower=[0,0,-1,-1,0,1][i]
    elif state=="move":
        step=round(5*sin(i*tau/8))
        lower=1 if i in (0,4) else -1
    elif state=="attack":
        lean=[-2,-1,4,5,3,1][i]
        lower=[1,0,-1,1,1,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]
        lower=2 if i<2 else 1
    elif state=="erupt":
        lower=[3,3,2,1,-1,-3][i]
    elif state=="death":
        lower=i*3
        lean=-i
    x,y=28+lean,25+lower
    heat=HOT if state=="erupt" and i>=2 else (ORANGE if state!="death" or i<4 else RIM)
    for s in (-1,1):
        a,b=x+s*8,28+s*11+step*s
        plate(d,[(a-6,y+9),(a+5,y+7),(b+6,39),(b+7,44),(b-6,45),(b-7,39)],DEEP,SLATE)
        crack(d,[(b-2,39),(b+1,41),(b+4,41)], heat if state=="erupt" else EMBER)
    plate(d,[(x-13,y-12),(x-3,y-17),(x+6,y-16),(x+14,y-10),(x+16,y+3),
             (x+9,min(y+15,45)),(x-8,min(y+14,45)),(x-15,y+5)],SLATE,RIM)
    # Shoulder silhouette: one jagged vent and one flat slag slab.
    plate(d,[(x-20,y-5),(x-18,y-15),(x-15,y-21),(x-9,y-14),(x-6,y-6),
             (x-8,y+5),(x-14,min(y+11,43)),(x-21,y+2)],DEEP,RIM)
    r=min(49,x+19+(i//2 if state=="attack" else 0))
    plate(d,[(x+7,y-9),(x+14,y-12),(r,y-8),(r+2,y-2),(r,y+7),
             (x+13,min(y+13,45)),(x+9,y+8)],DEEP,RIM)
    plate(d,[(x-6,y-16),(x-3,y-20),(x+4,y-20),(x+8,y-15),(x+7,y-8),(x-6,y-9)],DEEP,RIM)
    d.line([(x-2,y-13),(x+4,y-13)],fill=heat,width=2)
    crack(d,[(x-7,y-7),(x-4,y-4),(x,y-5),(x+4,y-1),(x+7,y-2)],heat)
    crack(d,[(x,y-4),(x-2,y+2),(x+2,y+6),(x+1,min(y+10,43))],heat)
    crack(d,[(r-2,y-5),(r-3,y),(r-6,y+2)],heat)
    if state=="erupt":
        for j in range(i+1):
            px=x-13+(j*7)%29
            py=max(1,y-22-(j*5+i)%7)
            d.rectangle((px,py,px+1,py+1),fill=HOT if j%2 else ORANGE)
    return im


def brood(state,i):
    im=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(im)
    step=round(4*sin(i*tau/8)) if state=="move" else 0
    x=16+(2 if state=="attack" and 1<=i<=3 else 0)
    y=17-abs(step)//2
    if state=="hurt":
        x-=1
        y+=1
    if state=="death":
        y+=min(4,i)
        if i>=3:
            for j in range(7-i):
                px=8+j*4
                d.rectangle((px,23-j%3,px+1,24-j%3),fill=HOT if j%2 else EMBER)
            return im
    for s in (-1,1):
        a=16+s*6+step*s
        d.line([(x+s*3,y+1),(a,21),(a+s*2,24)],fill=INK,width=4)
        d.line([(a,21),(a+s*2,24)],fill=RIM,width=2)
    plate(d,[(x-8,y+2),(x-6,y-4),(x-1,y-10),(x+2,y-7),(x+6,y-7),
             (x+8,y),(x+5,y+6),(x-2,y+6)],SLATE,RIM)
    d.line([(x+2,y-2),(x+6,y-2)],fill=HOT)
    crack(d,[(x-5,y),(x-1,y-1),(x+1,y+2),(x+4,y+2)],ORANGE)
    return im


if __name__=="__main__":
    write("boss.colossus",colossus,COLOSSUS_FRAMES,56)
    write("enemy.brood",brood,SMALL_FRAMES,32)
