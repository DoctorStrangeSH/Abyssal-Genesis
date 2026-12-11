"""Original 16 px cave tiles and anchored animated sprites for Mushroom Depths."""
from math import sin, tau
from random import Random

from PIL import Image, ImageDraw

from ag_hunger_art import OUT, SMALL_FRAMES, write

INK = "#151926"
PURPLE = "#50446f"
LILAC = "#a18bcc"
PETAL = "#d6b8eb"
CREAM = "#fcdfdf"
TEAL = "#456c76"
MINT = "#9ce5d2"


def cap(d, x, y, w, h, light):
    d.polygon([(x-w,y+1),(x-w+2,y-h+2),(x-2,y-h),(x+3,y-h),
               (x+w-2,y-h+3),(x+w,y+2),(x+2,y+4),(x-w+3,y+3)], fill=INK, outline=INK, width=2)
    d.polygon([(x-w+1,y),(x-w+3,y-h+2),(x-2,y-h+1),(x+3,y-h+1),
               (x+w-2,y-h+4),(x+w-1,y+1),(x+2,y+2),(x-w+3,y+1)], fill=PURPLE)
    d.line([(x-w+3,y-h+3),(x-2,y-h+1),(x+3,y-h+1),(x+w-3,y-h+4)], fill=LILAC, width=2)
    d.line([(x-w+2,y+2),(x+2,y+3),(x+w-2,y+2)], fill=MINT if light else TEAL)
    for dx in [-w//2, 0, w//2]:
        if w >= 6:
            d.point((x+dx,y-1), fill=PETAL)


def terrain():
    atlas = Image.new("RGBA", (16*8, 16*2))
    for k in range(16):
        bg = (0,0,0,0) if k >= 13 else ["#292738","#2e2a3c","#2b2c3c","#303042","#272e3d"][k % 5]
        if 5 <= k < 13:
            bg = "#171b29"
        im = Image.new("RGBA", (16,16), bg)
        d = ImageDraw.Draw(im)
        if k <= 4:
            d.line([(0,14),(6,13),(10,15),(15,14)], fill="#222538")
            d.line([(1,4),(4,5),(8,3),(13,4)], fill="#38394e")
            rr = Random(21+k)
            for i in range(11):
                d.point((rr.randrange(16),rr.randrange(16)), fill="#445064" if i % 4 == 0 else "#36384b")
            if k == 4:
                d.line([(0,3),(2,6),(2,11),(0,14)], fill="#324553")
        elif 5 <= k <= 8:
            d.rectangle((0,5,15,12), fill="#302b45")
            d.line([(0,5),(4,4),(10,5),(12,4),(15,5)], fill="#64517c", width=2)
            d.line([(0,11),(4,10),(10,11),(15,10)], fill="#46446a")
            d.line([(0,14),(15,14)], fill="#171927", width=2)
            if k != 8:
                xx = 4+(k-5)*3
                d.line([(xx,8),(xx-1,12),(xx-2,14)], fill=TEAL, width=2)
                d.point((xx-2,13), fill=MINT)
        elif 9 <= k <= 11:
            line = {9:[(0,13),(4,12),(12,13),(15,12)],10:[(14,0),(13,4),(14,10),(13,15)],
                    11:[(1,0),(2,4),(1,10),(2,15)]}[k]
            d.line(line, fill="#3c3656", width=3)
            d.line(line, fill="#554165")
        elif k == 12:
            d.line([(1,8),(6,7),(11,8)], fill="#1e2432")
        elif k == 13:
            d.line([(1,12),(4,10),(6,12),(9,9),(13,11),(15,8)], fill=LILAC, width=1)
            for x,y in [(2,4),(6,5),(9,2),(12,7),(5,13),(13,13)]:
                d.rectangle((x,y,x+1,y+1),fill=LILAC)
        else:
            d.line([(7,7),(8,11),(5,15)], fill=TEAL, width=2)
            d.line([(10,11),(12,14)], fill="#65496f", width=2)
            cap(d, 7, 7, 6, 5, k == 15)
            d.line([(10,10),(12,9),(14,10)], fill=LILAC)
            d.point((5,14), fill=MINT if k == 15 else TEAL)
        atlas.paste(im, (k % 8 * 16,k // 8 * 16))
    atlas.save(OUT/"fungal.atlas.png")


MOTHER_FRAMES = dict(SMALL_FRAMES, cloud=6, bloom=6)


def mother(action, i):
    im = Image.new("RGBA",(48,48))
    d = ImageDraw.Draw(im)
    lean = [0,-1,-1,0,1,1][i] if action == "idle" else 0
    lift = 0
    width = 17
    if action == "move":
        lean = round(3 * sin(i*tau / 8))
        lift = -1-abs(lean)//2
    elif action == "attack":
        lean = [-2,-1,3,4,2,0][i]
        lift = [0,-1,-2,1,1,0][i]
    elif action == "hurt":
        lean = [-3,-2,-1,0][i]
        lift = 2 if i < 2 else 0
    elif action == "cloud":
        lift = -i
        width += i//2
    elif action == "bloom":
        lift = 2
        width += 2
    elif action == "death":
        lift = i*3
        width -= i
    x,y = 24+lean, 34+lift
    for side in [-1,1]:
        step = lean if action == "move" else 0
        base = 24+side*(12+(3 if action == "bloom" else 0))+step
        d.line([(x+side*3,y-9),(base,29+min(5,lift)),(base+side*5,37)], fill=INK, width=7)
        d.line([(x+side*3,y-8),(base,29+min(5,lift)),(base+side*5,36)], fill=PURPLE, width=4)
        d.line([(base,30+min(5,lift)),(base+side*5,36)], fill=TEAL, width=2)
    fy=min(y,39)
    d.polygon([(x-7,y-14),(x+5,y-14),(x+5,fy-6),(x+9,fy),(x+2,fy+2),(x-8,fy)], fill=INK)
    d.polygon([(x-5,y-12),(x+1,y-12),(x+2,fy-7),(x+6,fy),(x-4,fy),(x-6,fy-3)], fill=TEAL)
    d.line([(x-2,y-13),(x-1,fy-5),(x+2,fy-1)], fill=MINT)
    cap(d,x-10,y-13,8,7,action != "death")
    cap(d,x+11,y-13,8,7,action != "death")
    cap(d,x,y-17,width,10,action != "death")
    eye = CREAM if action == "cloud" else MINT
    if action != "death":
        d.rectangle((x+3,y-13,x+5,y-12),fill=eye)
        d.rectangle((x-5,y-13,x-3,y-12),fill=eye)
    if action in ("cloud","bloom"):
        for j in range(4):
            px=x+(j*9-13)
            py=max(1,y-29+(j*3+i*2)%7)
            d.rectangle((px,py,px+1,py+1),fill=CREAM if action=="cloud" else MINT)
    return im


def brooder(action, i, heavy):
    im = Image.new("RGBA",(32,32))
    d = ImageDraw.Draw(im)
    step = round((3 if heavy else 4) * sin(i*tau/8)) if action=="move" else 0
    x = 16 + (2 if action=="attack" and 1<=i<=3 else 0)
    y = (17 if heavy else 18) - abs(step)//2
    if action == "death":
        if i >= 3:
            for j in range(6-i):
                px=10+j*5+i%2
                d.rectangle((px,23-j%2,px+1,24-j%2),fill=MINT if j%2 else PETAL)
            return im
        y += i
    d.line([(x,y),(x-4,22),(10+step,24)], fill=INK, width=5)
    d.line([(x,y),(x+4,22),(22-step,24)], fill=INK, width=5)
    d.line([(x-4,22),(10+step,24)], fill=LILAC, width=2)
    d.line([(x+4,22),(22-step,24)], fill=TEAL, width=2)
    d.rectangle((x-4,y,x+4,y+4), fill=TEAL)
    if heavy:
        cap(d,x-6,y-2,7,5,True)
        cap(d,x+5,y-5,8,6,True)
    else:
        cap(d,x,y-3,6,7,True)
    d.line([(x+1,y+1),(x+4,y+1)],fill=CREAM,width=1)
    return im


if __name__ == "__main__":
    terrain()
    write("boss.plague_mother",mother,MOTHER_FRAMES,48)
    write("enemy.spore_child",lambda state, i: brooder(state,i,False),SMALL_FRAMES,32)
    write("enemy.spore_bearer",lambda state, i: brooder(state,i,True),SMALL_FRAMES,32)
