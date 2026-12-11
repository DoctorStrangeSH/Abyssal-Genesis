"""Reproducible, hand-authored PNGs for the last three enemy silhouettes."""
from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#22212d"
DARK = "#353447"
GREEN = "#3e5954"
MINT = "#829c83"
TAN = "#bb8b6a"
DUST = "#d6b397"
RUST = "#89564e"
RED = "#b66750"
WAX = "#f7e5b7"
GOLD = "#e9ab67"
LILAC = "#c7a2ef"
VIOLET = "#8b68c0"
SEEKER = dict(SMALL_FRAMES, loot_run=8)
BRANN = dict(SMALL_FRAMES, loot_run=8, yield_pose=6)


def body_motion(state,i):
    if state=="attack": return [0,-1,2,3,2,0][i],0,0
    if state=="hurt": return [-2,-1,-1,0][i],1,0
    if state=="death": return -i,i*2,0
    if state in ("move","loot_run"):
        return [0,1,1,1,0,-1,-1,-1][i],0,[0,1,2,1,0,-1,-2,-1][i]
    return 0,-(i%3==2),0


def fragment(d,x,y,i,color):
    for j in range(7-i):
        a,b=x-7+j*4,y-(j%2)*2
        d.line([(a-2,b),(a+1,b-2)],fill=color if j%2 else DARK,width=2)


def satchel(d,x,y):
    d.polygon([(x-4,y-4),(x,y-6),(x+4,y-3),(x+4,y+2),(x,y+4),(x-4,y+2)],fill=DARK,outline=INK)
    d.polygon([(x,y-4),(x+3,y-1),(x,y+2),(x-3,y-1)],fill=VIOLET)
    d.line([(x-2,y-2),(x,y-3),(x+2,y-1)],fill=LILAC)


def seeker(state,i):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    lean,drop,step=body_motion(state,i)
    x,y=16+lean,21+drop
    if state=="death" and i>=3:
        fragment(d,x,y+1,i,MINT)
        return im
    if state!="death":
        for side in (-1,1):
            a=x+side*(4+step)
            d.line([(x+side*2,y-1),(a,y+4),(a+2,y+4)],fill=INK,width=3)
            d.point((a+1,y+3),fill=TAN)
    d.polygon([(x-8,y-11),(x-4,y-13),(x+4,y-11),(x+6,y-7),(x+3,y+1),
               (x-7,y+1),(x-9,y-1)],fill=GREEN,outline=INK)
    d.line([(x-7,y-9),(x-5,y-7),(x-6,y)],fill=MINT)
    d.polygon([(x-5,y-14),(x-3,y-18),(x+4,y-19),(x+7,y-15),(x+6,y-11),(x-1,y-10)],
              fill=DARK,outline=INK)
    d.line([(x-3,y-16),(x+1,y-18),(x+5,y-17)],fill=MINT)
    d.polygon([(x+2,y-15),(x+6,y-14),(x+4,y-11),(x+1,y-12)],fill=DUST)
    d.point((x+4,y-14),fill=INK)
    d.line([(x-4,y-8),(x+3,y-4)],fill=TAN)
    if state=="loot_run":
        satchel(d,x-7,y-6+(i%2))
        d.point((max(1,x-13),y-6-i%3),fill=LILAC)
    else:
        d.line([(x+2,y-8),(x+6,y-4),(x+9,y-6)],fill=TAN,width=2)
        d.point((x+10,y-7),fill=MINT)
    return im


def brann(state,i):
    im=Image.new("RGBA",(40,40));d=ImageDraw.Draw(im)
    lean,drop,step=body_motion(state,i)
    x,y=20+lean,28+drop
    if state=="yield_pose":
        y=28+min(i,3)*2
        x+=min(i,3)
        if i>=2:
            d.line([(x-7,35),(x-2,33),(x+3,35),(x+7,35)],fill=INK,width=4)
            d.line([(x-5,34),(x-2,33),(x+1,34)],fill=TAN,width=2)
            d.line([(x+7,34),(x+13,34),(x+16,31)],fill=MINT,width=2)
            d.line([(x+8,32),(x+9,36)],fill=TAN)
    if state=="death" and i>=3:
        fragment(d,x,y+2,i,TAN)
        return im
    if state!="death" and not (state=="yield_pose" and i>=2):
        for side in (-1,1):
            a=x+side*(5+step)
            d.line([(x+side*2,y-2),(a,min(y+5,35)),(a+3,min(y+5,35))],fill=INK,width=4)
            d.point((a+2,min(y+4,34)),fill=TAN)
    d.polygon([(x-11,y-15),(x-7,y-20),(x+5,y-19),(x+10,y-15),(x+10,y-10),
               (x+4,y+2),(x-11,y+2),(x-13,y-1),(x-8,y-9)],fill=RUST,outline=INK,width=2)
    d.line([(x-10,y-15),(x-9,y-17),(x-6,y-18),(x-2,y-17)],fill=DUST,width=2)
    d.line([(x-8,y-12),(x-10,y-3),(x-6,y)],fill=RED,width=2)
    d.polygon([(x-7,y-19),(x-5,y-25),(x+1,y-27),(x+7,y-25),(x+8,y-19),
               (x+6,y-15),(x,y-14),(x-6,y-17)],fill=INK)
    d.polygon([(x-5,y-21),(x-2,y-25),(x+5,y-24),(x+6,y-18),(x+3,y-16),(x-1,y-17)],fill=TAN)
    d.line([(x-4,y-21),(x-1,y-24),(x+5,y-23)],fill=DUST)
    d.line([(x-5,y-19),(x-2,y-16),(x+2,y-16),(x+5,y-18)],fill=DARK,width=2)
    d.point((x+4,y-20),fill=INK)
    d.line([(x-5,y-15),(x-1,y-8),(x+5,y-5)],fill=MINT,width=2)
    if state=="loot_run":
        satchel(d,x-10,y-10)
    elif state!="yield_pose":
        d.line([(x+6,y-14),(x+10,y-10),(x+13,y-12),(x+16,y-18)],fill=INK,width=4)
        d.line([(x+12,y-11),(x+16,y-18)],fill=MINT)
    return im


def zealot(state,i):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    lean,drop,step=body_motion(state,i)
    x,y=16+lean,22+drop
    if state=="death" and i>=3:
        fragment(d,x,y+1,i,GOLD)
        return im
    if state!="death":
        for side in (-1,1):
            a=x+side*(4+step)
            d.line([(x+2*side,y),(a,y+4),(a+1,y+4)],fill=INK,width=3)
            d.point((a,y+3),fill=GOLD)
    d.polygon([(x-8,y-12),(x-4,y-15),(x+4,y-14),(x+7,y-9),(x+5,y+2),
               (x-6,y+2),(x-8,y-3)],fill=DUST,outline=INK,width=2)
    d.polygon([(x-6,y-12),(x-2,y-13),(x+4,y-11),(x+3,y+1),(x-5,y+1)],fill=WAX)
    d.line([(x-3,y-10),(x+1,y-7),(x,y+1)],fill=RED,width=2)
    d.polygon([(x-6,y-14),(x-4,y-18),(x,y-20),(x+5,y-17),(x+6,y-13),(x+3,y-11),(x-3,y-12)],
               fill=DARK,outline=INK)
    d.line([(x-4,y-16),(x,y-19),(x+4,y-16),(x+4,y-13)],fill=WAX)
    d.point((x+2,y-15),fill=GOLD)
    d.rectangle((x-5,y-16,x-4,y-14),fill=GOLD)
    d.line([(x+7,y-8),(x+10,y-7),(x+12,y-12)],fill=INK,width=3)
    d.line([(x+10,y-7),(x+12,y-12)],fill=GOLD)
    return im


if __name__=="__main__":
    write("enemy.seeker",seeker,SEEKER,32)
    write("enemy.brann",brann,BRANN,40)
    write("enemy.zealot",zealot,SMALL_FRAMES,32)
