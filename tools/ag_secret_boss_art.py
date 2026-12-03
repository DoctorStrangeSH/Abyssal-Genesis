"""Original 56px pixels for the two optional encounters."""
from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#201c31"
NIGHT = "#312842"
DUSK = "#53416b"
VIOLET = "#8267a7"
LILAC = "#c29fdf"
GLASS = "#74c7bd"
TEAL = "#46847f"
PEARL = "#e0f6eb"
IVORY = "#ada8b5"
SILVER = "#787486"
COPPER = "#d2a583"
VOSS_FRAMES = dict(SMALL_FRAMES, rewrite=6, unstable=8)
KING_FRAMES = dict(SMALL_FRAMES, child=8)


def gem(d, x, y, w, h, shade):
    d.polygon([(x,y-h),(x+w,y),(x,y+h),(x-w,y)],fill=shade,outline=INK)
    d.line([(x-w+1,y),(x,y-h+1),(x+w-1,y)],fill=PEARL)
    d.point((x,y),fill=PEARL)


def motion(state, i):
    if state=="move":
        return ([0,1,2,1,0,-1,-2,-1][i],[-1,0,1,0,-1,0,1,0][i])
    if state=="attack":
        return ([-2,-1,3,4,1,0][i],0)
    if state=="hurt":
        return ([-3,-2,-1,0][i],2)
    if state=="death":
        return (-i,i*3)
    return (0,[0,0,-1,-1,0,0,1,1][i%8])


def voss(state, i):
    im=Image.new("RGBA",(56,56));d=ImageDraw.Draw(im)
    lean,drop=motion(state,i)
    x,y=27+lean,37+drop
    if state=="death" and i>=3:
        for j in range(7-i):
            a,b=x-8+j*4,y-(j%2)*3
            gem(d,a,b,2,3,TEAL)
        return im
    if state!="death":
        step=[0,2,3,2,0,-2,-3,-2][i] if state in ("move","unstable") else 0
        for direction in (-1,1):
            a=x+direction*(5+step)
            d.rectangle((a-2,y-2,a+3,y+6-abs(step)//2),fill=SILVER,outline=INK)
            d.point((a+2,y+4-abs(step)//2),fill=GLASS)
    # Segmented lab mantle, pale enamel and pale-violet shadows.
    d.polygon([(x-11,y-22),(x-5,y-25),(x+6,y-25),(x+12,y-19),(x+9,y-7),
               (x+12,y+4),(x+4,y+3),(x,y-2),(x-5,y+5),(x-12,y+3),(x-10,y-8)],
              fill=SILVER,outline=INK,width=2)
    d.polygon([(x-7,y-23),(x+2,y-22),(x+1,y-9),(x-5,y+3),(x-10,y+2),(x-6,y-9)],fill=IVORY)
    d.line([(x-8,y-22),(x-9,y-18),(x-7,y-12),(x-10,y+1)],fill=PEARL)
    d.line([(x+7,y-17),(x+6,y-10),(x+9,y+1)],fill=GLASS)
    d.polygon([(x-7,y-31),(x-3,y-35),(x+3,y-35),(x+7,y-31),(x+7,y-25),
               (x+3,y-21),(x-2,y-22),(x-7,y-26)],fill=INK)
    d.polygon([(x-5,y-31),(x-2,y-34),(x+2,y-34),(x+5,y-31),(x+4,y-27),(x-4,y-27)], fill=IVORY)
    d.line([(x,y-30),(x+5,y-30)],fill=GLASS,width=2)
    d.point((x+4,y-31),fill=PEARL)
    d.line([(x-5,y-29),(x-4,y-27),(x-2,y-25),(x+2,y-25)],fill=SILVER)
    for k in range(3):
        q=y-18+k*3
        d.line([(x-1,q),(x+3,q-1)],fill=TEAL)
    if state in ("rewrite","unstable"):
        a=x+11+(i//2 if state=="rewrite" else i%2)
        b=y-14-i//3
        d.line([(x+6,y-19),(x+9,y-11),(a,b)],fill=INK,width=5)
        d.line([(x+6,y-19),(x+9,y-11),(a,b)],fill=IVORY,width=2)
        for j in range(2+i%3):
            xx=a+3+(j*4)%9; yy=b-9+(j*5+i)%10
            gem(d,xx,yy,2,3,GLASS)
        if state=="unstable":
            d.line([(x-6,y-20),(x-3,y-16),(x-7,y-14),(x-4,y-9)],fill=LILAC,width=2)
    return im


def king(state, i):
    im=Image.new("RGBA",(56,56));d=ImageDraw.Draw(im)
    lean,drop=motion(state,i)
    x,y=27+lean,36+drop
    if state=="child":
        y=41+(i%3==1)
        stride=[0,1,2,1,0,-1,-2,-1][i]
        for j in (-1,1):
            d.rectangle((x+3*j+stride-1,y-1,x+3*j+stride+2,y+4),fill=NIGHT,outline=INK)
        d.polygon([(x-5,y-12),(x+4,y-13),(x+7,y-7),(x+5,y+1),(x-6,y+1),(x-7,y-6)],
                  fill=DUSK,outline=INK,width=2)
        d.line([(x-4,y-10),(x-2,y-6),(x+3,y-6)],fill=LILAC)
        d.polygon([(x-5,y-16),(x-3,y-20),(x+3,y-20),(x+6,y-16),(x+5,y-13),
                   (x+1,y-11),(x-4,y-12)],fill=COPPER,outline=INK)
        d.line([(x-4,y-17),(x-2,y-19),(x+4,y-18)],fill=NIGHT,width=2)
        d.point((x+3,y-16),fill=INK)
        return im
    if state=="death" and i>=3:
        for j in range(7-i):
            a,b=x-12+j*6,y-(j%3)*2
            d.line([(a-2,b+1),(a+1,b-4)],fill=LILAC if j%2 else VIOLET,width=2)
        return im
    cape=[(x-10,y-26),(x-2,y-28),(x+8,y-25),(x+15,y-20),(x+14,y-11),
          (x+20,y+3),(x+7,y+6),(x-2,y+3),(x-16,y+7),(x-19,y+3),(x-12,y-12)]
    d.polygon(cape,fill=NIGHT,outline=INK,width=2)
    d.polygon([(x-11,y-22),(x-5,y-23),(x-1,y-9),(x-11,y+4),(x-15,y+4),(x-9,y-9)],fill=DUSK)
    d.line([(x-12,y-18),(x-13,y-8),(x-17,y+2),(x-12,y+4)],fill=VIOLET)
    d.line([(x+10,y-20),(x+12,y-14),(x+10,y-8),(x+17,y+2),(x+8,y+5)],fill=LILAC)
    d.line([(x-7,y-17),(x-3,y-15),(x+6,y-14),(x+9,y-16)],fill=VIOLET,width=2)
    gem(d,x+1,y-15,4,5,VIOLET)
    d.polygon([(x-7,y-30),(x-3,y-34),(x+4,y-34),(x+7,y-29),(x+5,y-22),
               (x+1,y-20),(x-5,y-23)],fill=DUSK,outline=INK)
    d.line([(x-7,y-30),(x-8,y-35),(x-3,y-33),(x,y-37),(x+3,y-33),
            (x+8,y-35),(x+7,y-30)],fill=LILAC,width=2)
    d.line([(x,y-27),(x+5,y-27)],fill=PEARL)
    d.line([(x+2,y-25),(x+4,y-24)],fill=VIOLET)
    return im


if __name__=="__main__":
    write("boss.voss_reborn",voss,VOSS_FRAMES,56)
    write("boss.void_king",king,KING_FRAMES,56)
