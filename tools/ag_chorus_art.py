"""Original 56px Chorus and 32px Echo, engraved memory glass and old copper."""
from math import sin, tau

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#20182e"
SHADE = "#373052"
GLASS = "#52406e"
LILAC = "#8673ab"
EDGE = "#b998d2"
MILK = "#eedffa"
COPPER = "#b88567"
GOLD = "#ffdaac"
PINK = "#f4a8d7"
FRAMES = dict(SMALL_FRAMES, grasp=6, drain=6)


def plate(d, x, y, w, h, light, face=True):
    """Etched mask with a pale rim, dark cheek and recessed copper mouth."""
    pts = [(x,y-h),(x+w-1,y-h+3),(x+w,y-4),(x+1,y),(x-w+2,y-3),(x-w,y-h+4)]
    d.polygon(pts, fill=GLASS, outline=INK, width=2)
    d.polygon([(x,y-h+1),(x+w-2,y-h+4),(x+2,y-2),(x-w+3,y-5)],
              fill=LILAC)
    d.line([(x-w+2,y-h+5),(x,y-h+2),(x+w-2,y-h+5)], fill=light)
    d.line([(x-w+2,y-h+6),(x-w+3,y-4),(x+1,y-2)], fill=EDGE)
    if face:
        d.line([(x-3,y-h+7),(x-1,y-h+7)], fill=INK)
        d.line([(x+2,y-h+7),(x+4,y-h+6)], fill=INK)
        d.point((x+1,y-h+8), fill=light)
        d.line([(x-1,y-5),(x+2,y-5)], fill=COPPER)


def chorus(state, i):
    im=Image.new("RGBA", (56,56)); d=ImageDraw.Draw(im)
    lean = round(3*sin(i*tau/8)) if state=="move" else 0
    lift = [0,-1,-2,-2,-1,0][i%6]
    spread = 0
    light = MILK
    if state=="grasp":
        spread=(i+1)//2; light=GOLD
    elif state=="drain":
        spread=2; light=PINK
    elif state=="attack":
        lean=[-2,-1,3,4,2,0][i]; spread=[0,1,2,3,1,0][i]
    elif state=="hurt":
        lean=[-3,-2,-1,0][i]; lift=2
    elif state=="death":
        lean=-i; lift=i*2
    x,y=28+lean,40+lift
    if state=="death" and i>=3:
        for j,(a,b) in enumerate([(10,39),(19,35),(30,43),(41,38),(46,46)]):
            a+=(-1 if j<2 else 1)*(i-3)
            b+=(i-3)*2
            d.polygon([(a-2,b),(a+1,b-5),(a+3,b-4),(a+2,b+1)],fill=(EDGE if j%2 else LILAC))
            d.point((a+1,b-4),fill=GOLD if j%2 else MILK)
        return im
    # Copper crown cage, split into ribs so the dark gaps read independently from the masks.
    d.polygon([(x-19,y-27),(x-11,y-34),(x+3,y-36),(x+15,y-29),(x+21,y-17),
               (x+17,y+1),(x+5,y+5),(x-12,y+4),(x-20,y-8)],fill=INK)
    d.line([(x-19,y-26),(x-10,y-33),(x+3,y-35),(x+15,y-28),(x+20,y-17),
            (x+16,y),(x+5,y+4),(x-12,y+3),(x-19,y-8),(x-19,y-26)],fill=COPPER,width=2)
    for side in (-1,1):
        a = x+side*(17+spread)
        b = y-12 + (i%2)*(1+spread)
        d.line([(x+side*7,y-31),(a,y-24),(a+side*4,b),(a+side*2,b+6),(x+side*13,y+1)],fill=LILAC)
        d.point((a+side*4,b),fill=light)
        plate(d,x+side*(13+spread),y-6+(i+int(side>0))%2,7,17,light)
    plate(d,x+1,y-15,9,16,EDGE)
    plate(d,x,y+1,11,22,light)
    d.line([(x-11,y+2),(x-4,y+6),(x+4,y+6),(x+11,y+2)],fill=SHADE,width=2)
    if state in ("grasp","drain"):
        for j in range(3+i//2):
            a = x-16 + j*7
            b = y-36+(j*5+i)%7
            d.point((a,max(b,1)),fill=light)
    return im


def echo(state,i):
    im=Image.new("RGBA", (32,32)); d=ImageDraw.Draw(im)
    x,y=17,22-[0,1,2,1,0,1][i%6]
    tail=0
    if state=="move":
        tail=[0,1,2,3,3,2,1,0][i]; x+=1
    elif state=="attack":
        x+=[-2,0,3,4,1,0][i]; tail=2
    elif state=="hurt":
        x-=[2,2,1,0][i]; y+=1
    elif state=="death" and i>=2:
        for j in range(7-i):
            a=x-9+j*3
            b=y-4+(j*7+i)%9
            d.line([(a,b),(a+1,b-2)],fill=GOLD if j%2 else EDGE)
        return im
    d.polygon([(x-8,y-7),(x+4,y-10),(x+5,y-3),(x+2,y+2),(x-5-tail,y+5),
               (x-9-tail,y+3),(x-7-tail,y+1),(x-10,y)],fill=SHADE,outline=INK)
    d.line([(x+2,y-4),(x-3,y+1),(x-7-tail,y+4)],fill=LILAC)
    d.point((x-8-tail,y+4),fill=EDGE)
    plate(d,x+1,y-2,7,15,GOLD if state=="attack" else MILK)
    return im


if __name__=="__main__":
    write("boss.chorus",chorus,FRAMES,56)
    write("enemy.echo",echo,SMALL_FRAMES,32)
