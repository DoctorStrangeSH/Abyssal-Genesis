"""Reproducible, hand-authored PNGs for the Reaper, Thrall, and Lantern."""
from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#222431"
BONE = "#cbbba2"
IVORY = "#fff0d4"
AMBER = "#dca778"
MAROON = "#80535b"
NIGHT = "#383047"
STEEL = "#66717d"
BRASS = "#a57958"
GOLD = "#d9b07c"
CYAN = "#9ce5df"
JADE = "#497d81"
GLASS = "#7b719f"
LIGHT = "#cab9e5"
FRAMES = dict(SMALL_FRAMES, role_skill=6)


def body_motion(state,i):
    if state=="attack": return [-2,-1,2,3,1,0][i],0,0
    if state=="hurt": return [-2,-2,-1,0][i],1,0
    if state=="death": return -i,i*3,0
    if state=="move":
        return [0,1,1,0,0,-1,-1,0][i],-(i%4==2),[0,1,3,1,0,-1,-3,-1][i]
    return 0,-(i%3==2),0


def pieces(d,x,y,i,color):
    for j in range(7-i):
        a,b=x-7+j*4,y-(j%2)*2
        d.line([(a-2,b),(a+1,b-2)],fill=color if j%2 else STEEL,width=2)


def blade(d, x, y, angle):
    # The long crook and cold edge are deliberately wider than the hands.
    tip=[(-7,-21),(1,-24),(5,-18),(6,-11),(5,-4),(-2,-13)][angle]
    a,b=x+tip[0],y+tip[1]
    d.line([(x-5,y+5),(x+1,y-6),(a,b)],fill=INK,width=4)
    d.line([(x-5,y+5),(x+1,y-6),(a,b)],fill=AMBER,width=2)
    d.polygon([(a-2,b),(a+4,b-4),(a+9,b-3),(a+10,b),(a+3,b-1),(a,b+3)],fill=STEEL,outline=INK)
    d.line([(a+4,b-3),(a+8,b-2),(a+9,b)],fill=IVORY)
    d.point((a+2,b+1),fill=BONE)


def reaper(state,i):
    im=Image.new("RGBA",(40,40));d=ImageDraw.Draw(im)
    lean,drop,step=body_motion(state,i)
    x,y=19+lean,28+drop
    if state=="death" and i>=3:
        pieces(d,x,y-(i-3),i,BONE)
        return im
    if state!="death":
        for side in (-1,1):
            a=x+side*(4+step)
            d.line([(x+side*2,y),(a,y+5),(a+3,y+5)],fill=INK,width=4)
            d.line([(x+side*2,y+2),(a,y+4),(a+2,y+4)],fill=BONE,width=2)
    d.polygon([(x-7,y-14),(x-2,y-19),(x+5,y-17),(x+7,y-13),(x+7,y-1),
               (x-2,y+2),(x-9,y+1),(x-10,y-4)],fill=NIGHT,outline=INK,width=2)
    d.line([(x-7,y-12),(x-8,y-6),(x-6,y-2)],fill=MAROON,width=2)
    for k in range(3):
        q=y-12+k*3
        d.line([(x-3,q+1),(x,q),(x+4,q+1)],fill=BONE)
    d.polygon([(x-6,y-16),(x-6,y-21),(x-2,y-25),(x+3,y-25),(x+7,y-21),
               (x+7,y-16),(x+4,y-15),(x+4,y-13),(x-1,y-13),(x-2,y-15)],
              fill=BONE,outline=INK)
    d.line([(x-4,y-21),(x-2,y-23),(x+3,y-23),(x+5,y-21)],fill=IVORY)
    d.line([(x+1,y-19),(x+5,y-19)],fill=INK,width=2)
    d.point((x+4,y-19),fill=AMBER)
    d.line([(x+1,y-15),(x+3,y-15)],fill=MAROON)
    if state!="death":
        phase=[0,1,2,3,4,5][i] if state in ("attack","role_skill") else 1
        blade(d,x+1,y-1,phase)
        d.line([(x-4,y-11),(x-1,y-5),(x+3,y-6)],fill=BONE,width=2)
    return im


def thrall(state,i):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    lean,drop,step=body_motion(state,i)
    x,y=16+lean,22+drop
    if state=="death" and i>=3:
        pieces(d,x,min(y,29),i,BRASS)
        return im
    if state!="death":
        for side in (-1,1):
            a=x+side*(4+step)
            d.rectangle((a-2,y-2,a+3,y+4-abs(step)//2),fill=STEEL,outline=INK)
            d.point((a+2,y+3-abs(step)//2),fill=GOLD)
    d.polygon([(x-9,y-14),(x-5,y-17),(x+6,y-17),(x+10,y-13),(x+7,y-4),
               (x+5,y+2),(x-6,y+2),(x-9,y-4)],fill=BRASS,outline=INK,width=2)
    d.line([(x-8,y-13),(x-6,y-15),(x-3,y-15),(x,y-13)],fill=GOLD,width=2)
    d.rectangle((x-5,y-11,x+5,y-2),fill=STEEL,outline=INK)
    d.rectangle((x-3,y-10,x+3,y-4),fill=JADE)
    for j in range(3):
        d.line([(x-2+j*2,y-9),(x-2+j*2,y-5)],fill=CYAN if j==i%3 else JADE)
    d.polygon([(x-6,y-15),(x-6,y-20),(x-1,y-22),(x+4,y-21),(x+7,y-17),
               (x+6,y-14),(x-4,y-13)],fill=BRASS,outline=INK)
    d.line([(x-4,y-19),(x-1,y-21),(x+4,y-20),(x+5,y-18)],fill=GOLD)
    d.line([(x-3,y-16),(x+5,y-16)],fill=CYAN,width=2)
    if state in ("attack","role_skill"):
        ex=min(27,x+9+i%3)
        d.rectangle((ex-4,y-11,ex+1,y-7),fill=STEEL,outline=INK)
        d.line([(ex-1,y-9),(ex+1,y-8),(ex+3,y-10)],fill=CYAN)
        if state=="role_skill": d.point((ex+2,y-12-i%3),fill=IVORY)
    return im


def lantern(state,i):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    lean,drop,_=body_motion(state,i)
    x,y=16+lean,19+drop
    if state=="death" and i>=2:
        pieces(d,x,min(y,26),i,LIGHT)
        return im
    flare=state in ("attack","role_skill")
    tip=y-12
    d.polygon([(x,tip),(x+7,y-8),(x+7,y-2),(x+2,y+2),(x-5,y+1),
               (x-8,y-4),(x-6,y-9)],fill=GLASS,outline=INK)
    d.polygon([(x,tip+1),(x+3,y-6),(x+1,y),(x-3,y-4)],fill=IVORY if flare else LIGHT)
    d.line([(x-6,y-7),(x-2,y-9),(x+1,y-10),(x+5,y-7)],fill=GOLD)
    d.line([(x-5,y-2),(x-2,y),(x+4,y-1)],fill=CYAN)
    d.point((x+1,y-6),fill=IVORY)
    d.line([(x-4,y+2),(x-6,y+5),(x-4-(i%3),y+7)],fill=GLASS)
    d.point((x-7-(i%3),y+8),fill=LIGHT)
    if flare:
        for j in range(3):
            d.point((x+8+j*2,y-7+(i+j*3)%7),fill=IVORY if j%2==0 else CYAN)
    return im


if __name__=="__main__":
    write("species.reaper",reaper,FRAMES,40)
    write("species.thrall",thrall,FRAMES,32)
    write("species.lantern",lantern,FRAMES,32)
