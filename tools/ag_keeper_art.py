"""Original 48 px Keeper and 32 px Sentinel, anchored in Obsidian's atlas format."""
from math import sin, tau

from PIL import Image, ImageDraw

from ag_hunger_art import SMALL_FRAMES, write

INK = "#151d29"
DARK = "#323944"
BLUE = "#526674"
METAL = "#8b7964"
COPPER = "#b58d66"
EDGE = "#dbc0a0"
FOAM = "#9ce3eb"
LAMP = "#f8c685"
PALE = "#fff2c7"
KEY = "#22505d"
KEEPER_FRAMES = dict(SMALL_FRAMES, quarantine=6, surge=6)


def plate(d, points, base, trim):
    d.polygon(points, fill=base, outline=INK, width=2)
    d.line(points[:3], fill=trim, width=2)
    d.point((points[0][0]+2, points[0][1]+2), fill=EDGE)


def pipe(d, points, band):
    d.line(points, fill=INK, width=5, joint="curve")
    d.line(points, fill=COPPER, width=3, joint="curve")
    d.line(points, fill=band, width=1, joint="curve")


def keeper(action, i):
    im = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(im)
    lean = stride = lower = 0
    if action == "move":
        stride = round(4*sin(i*tau/8))
        lower = -1 if i in (2, 6) else 0
    if action == "attack":
        lean = [-2,-1,3,4,2,0][i]
    if action == "hurt":
        lean = [-3,-2,-1,0][i]
        lower = 2 if i < 2 else 1
    if action == "quarantine":
        lower = i//2
    if action == "surge":
        lower = -i//2
    if action == "death":
        lower = i*3
        lean = -i
    if action == "idle":
        lower = [0,-1,-1,0,1,1][i]
    x, y = 24+lean, 19+lower
    for side in (-1, 1):
        a = x+side*7
        b = 24+side*9+stride*side
        plate(d, [(a-4,y+12),(a+4,y+11),(b+4,33),(b+5,37),(b-5,37),(b-5,33)], DARK, BLUE)
        d.line([(b-4,36),(b+3,36)], fill=METAL)
    pipe(d, [(x-11,y-1),(x-15,y-4),(x-16,y-10),(x-12,y-11),(x-10,y-8)], METAL)
    plate(d, [(x-13,y-4),(x-6,y-8),(x+8,y-7),(x+13,y-3),(x+10,y+11),
              (x+5,min(y+15,37)),(x-8,min(y+15,37)),(x-13,y+8)], BLUE, COPPER)
    plate(d, [(x-14,y-2),(x-11,y-4),(x-8,y+1),(x-7,y+9),(x-12,y+11),(x-15,y+6)], METAL, EDGE)
    plate(d, [(x+8,y-3),(x+11,y-4),(x+15,y+1),(x+16,y+7),(x+11,y+9),(x+7,y+5)], METAL, EDGE)
    # Round diving helm, with a large glass faceplate, unlike the Sentinel's single slit.
    d.ellipse((x-8,y-13,x+9,y+3), fill=INK)
    d.ellipse((x-7,y-12,x+8,y+2), fill=COPPER, outline=EDGE)
    d.ellipse((x-4,y-10,x+6,y), fill=KEY, outline=INK, width=2)
    if action != "death" or i < 3:
        d.line([(x-2,y-7),(x+1,y-9),(x+3,y-8)],fill=FOAM,width=2)
        d.point((x+4,y-4),fill="#4e8e91")
    if action == "quarantine":
        arm = [(x+10,y+4),(x+13,y+10),(x+12,min(y+17,35)),(x+10,min(y+17,35))]
        pipe(d, arm, FOAM)
        for j in range(i//2+1):
            d.rectangle((x+8+j*2,min(y+18+j,39),x+8+j*2,min(y+19+j,40)),fill=FOAM)
    else:
        end = min(45, x+18+(i//2 if action=="surge" else 0))
        yy = y-12-i//2 if action == "surge" else (y+8 if action=="attack" else y-9)
        pipe(d,[(x+14,y+5),(x+16,y+1),(end,yy)], PALE if action=="surge" else BLUE)
        d.rectangle((end-1,yy-2,end+1,yy),fill=LAMP if action=="surge" else BLUE)
        if action == "surge":
            for j in range(i//2+1):
                d.line([(end-3-j,yy-3-j),(end-4-j,yy-1-j),(end-2-j,yy-1-j)],fill=PALE)
    return im


def sentinel(action, i):
    im = Image.new("RGBA", (32,32))
    d = ImageDraw.Draw(im)
    step = round(3*sin(i*tau/8)) if action=="move" else 0
    x = 16+(2 if action=="attack" and 1<=i<=3 else 0)
    y = 15+(2 if action=="hurt" and i<2 else 0)
    if action=="death":
        y += i*2
        x -= i//2
    for side in [-1,1]:
        a=16+side*4+step*side
        plate(d,[(x+side*3-2,y+4),(x+side*3+2,y+3),(a+2,23),(a+3,25),(a-3,25)],DARK,METAL)
    plate(d,[(x-8,y),(x-5,y-7),(x+4,y-7),(x+8,y-2),(x+9,y+3),(x+5,min(y+8,26)),(x-6,min(y+7,26))],METAL,COPPER)
    d.polygon([(x-5,y-5),(x+4,y-5),(x+6,y-2),(x+5,y+2),(x-5,y+2)],fill=INK)
    d.line([(x-3,y-2),(x+5,y-2)],fill=LAMP if action!="death" or i<3 else DARK,width=2)
    d.line([(x-6,y+4),(x+5,y+4)],fill=COPPER)
    pipe(d,[(x+7,y+1),(x+9,y-1),(min(30,x+12),y-6 if action!="attack" else y+2)],BLUE)
    return im


if __name__ == "__main__":
    write("boss.keeper", keeper, KEEPER_FRAMES, 48)
    write("enemy.sentinel", sentinel, SMALL_FRAMES, 32)
