"""Original 56px Resonance Guardian and 32px shield notes."""
from math import sin, tau

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#16213a"
NAVY = "#384070"
BLUE = "#516ca1"
EDGE = "#879ecd"
TEAL = "#519db4"
MINT = "#9ee3e4"
WHITE = "#def8ed"
GOLD = "#f4d8a1"
VIOLET = "#a29ad9"
GUARDIAN_FRAMES = dict(SMALL_FRAMES, lull=6, last=6)


def prism(d, x, y, w, h, light):
    a=x-w//2;b=x+w//2;tip=x-1
    d.polygon([(tip,y-h),(b,y-h+6),(b,y-7),(x+1,y),(a,y-5),(a,y-h+6)],fill=NAVY,outline=INK,width=2)
    d.polygon([(tip,y-h+1),(b-1,y-h+6),(x+1,y-h+13),(a+1,y-h+6)],fill=light)
    d.polygon([(a+1,y-h+7),(x+1,y-h+13),(x+1,y-2),(a+1,y-6)],fill=TEAL)
    d.polygon([(x+2,y-h+13),(b-1,y-h+7),(b-1,y-8),(x+2,y-2)],fill=BLUE)
    d.line([(tip,y-h+3),(a+2,y-h+8),(a+2,y-7)],fill=WHITE)
    d.line([(x+3,y-h+12),(b-2,y-h+8)],fill=EDGE)
    d.point((x+1,y-3),fill=light)


def guardian(state,i):
    im=Image.new("RGBA",(56,56));d=ImageDraw.Draw(im)
    lean=drop=0
    if state=="idle":
        drop=[0,-1,-2,-2,-1,0][i]
    elif state=="move":
        lean=round(2*sin(i*tau/8))
        drop=-1-abs(lean)
    elif state=="attack":
        lean=[-2,-1,3,4,2,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]
        drop=2 if i<2 else 1
    elif state=="lull":
        drop=-i//2
    elif state=="last":
        drop=-i//2
        lean=1
    elif state=="death":
        drop=i*3
        lean=-i
    x,y=28+lean,40+drop
    shade=WHITE if state=="lull" and i>1 else (GOLD if state=="last" else MINT)
    if state=="death" and i>=4:
        for xx,yy in [(13,42),(22,41),(32,44),(40,43)]:
            prism(d,xx+(i%2),yy,8,11-i,EDGE)
        return im
    if state!="death":
        d.polygon([(x-22,y-2),(x-12,y-11),(x+11,y-10),(x+21,y+1),(x+8,y+7),(x-10,y+6)],fill=INK)
        d.line([(x-17,y),(x-10,y+3),(x+9,y+3),(x+17,y)],fill=EDGE,width=2)
    prism(d,x-15,min(48,y+1),14,23,EDGE)
    prism(d,x+14,min(47,y+1),16,28,VIOLET)
    prism(d,x,min(y,48),23,32,shade)
    o=min(38,y-4)
    d.polygon([(x-5,o),(x-5,o-11),(x-1,o-15),(x+5,o-13),(x+6,o-2),(x+4,o+1)],
              fill=INK,outline=VIOLET)
    d.line([(x-3,o-10),(x,o-13),(x+3,o-11)],fill=WHITE)
    if state=="last":
        # A tiny figure inside the luminous doorway, not anatomical detail.
        d.rectangle((x+1,o-10,x+3,o-8),fill=GOLD)
        d.polygon([(x+1,o-7),(x+3,o-7),(x+4,o-2),(x,o-2)],fill=GOLD)
    else:
        d.line([(x-2,o-8),(x+2,o-7),(x+2,o-3)],fill=MINT)
    if state in ("lull","last"):
        for j in range(i+1):
            px=x-15+(j*9)%33
            py=max(1,y-34+(j*3+i)%9)
            d.rectangle((px,py,px+1,py+1),fill=shade)
    return im


def note(state,i):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    x=16
    y=24-[0,1,2,1,1,0][i%6]
    if state=="hurt":
        x-=1
        y+=1
    if state=="death" and i>=2:
        for j in range(7-i):
            xx=7+j*4
            yy=21-j%3+i//2
            d.rectangle((xx,yy,xx+1,yy+1),fill=GOLD if j%2 else MINT)
        return im
    d.ellipse((9,25,23,27),fill=NAVY)
    prism(d,x,y,12,16,WHITE)
    d.line([(x-3,y-9),(x,y-8),(x+2,y-10)],fill=GOLD,width=2)
    d.point((x+3,y-5),fill=WHITE)
    return im


if __name__=="__main__":
    write("boss.guardian",guardian,GUARDIAN_FRAMES,56)
    write("enemy.note",note,SMALL_FRAMES,32)
