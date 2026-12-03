"""Original 16 px slate/mica tiles and 32 px singing crystals for Crystal Caves."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT=Path(__file__).resolve().parents[1]/"art/ag/obsidian"
INK="#161f37"
NAVY="#34395c"
BLUE="#405d7a"
TEAL="#4e99ad"
MINT="#acf1ee"
WHITE="#e5fdf1"
VIOLET="#a597cf"


def jewel(d,x,y,w,h,active=False):
    a=x-w//2;b=x+w//2
    pts=[(x-1,y-h),(b-1,y-h+5),(b,y-4),(x+1,y),(a,y-3),(a,y-h+5)]
    d.polygon(pts,fill=BLUE,outline=INK,width=2)
    d.polygon([(x-1,y-h+1),(b-2,y-h+5),(x+1,y-h+9),(a+1,y-h+5)],fill=MINT if active else "#77b8c5")
    d.polygon([(a+1,y-h+6),(x+1,y-h+10),(x+1,y-2),(a+1,y-4)],fill=TEAL)
    d.line([(x-1,y-h+2),(a+1,y-h+6),(a+1,y-5)],fill=WHITE if active else VIOLET)
    d.line([(x+1,y-h+10),(b-1,y-h+6)],fill=WHITE if active else MINT)


def terrain(i):
    im=Image.new("RGBA",(16,16));d=ImageDraw.Draw(im);rng=Random(892+i)
    if i<5:
        d.rectangle((0,0,15,15),fill=["#353953","#3b405e","#38395d","#3a4259","#303952"][i])
        d.line([(0,14),(6,13),(9,14),(15,12)], fill="#292e4a")
        d.line([(0,4),(4,4),(9,2),(15,4)],fill="#494b6c")
        for _ in range(12):
            d.point((rng.randrange(16),rng.randrange(16)),fill="#4e5774")
        if i==4:
            d.line([(1,5),(2,8),(2,13)],fill="#586680")
    elif i<9:
        d.rectangle((0,0,15,15),fill="#232840")
        d.polygon([(0,4),(4,3),(7,5),(12,3),(15,4),(15,13),(0,14)],fill="#48506a")
        d.line([(0,4),(4,3),(7,5),(12,3),(15,4)],fill="#747e9a",width=2)
        d.line([(0,11),(4,10),(9,12),(15,10)],fill="#303753")
        if i<8:
            x=(i-5)*3+3
            jewel(d,x,12,5,8,False)
            d.point((x+1,7),fill=MINT)
    elif i<=11:
        d.rectangle((0,0,15,15),fill="#242940")
        pts=[[(0,13),(4,12),(8,13),(15,11)],[(14,0),(13,5),(14,10),(13,15)],
             [(1,0),(2,5),(1,10),(2,15)]][i-9]
        d.line(pts,fill="#424f71",width=3)
        d.line(pts,fill="#617995")
    elif i==12:
        d.rectangle((0,0,15,15),fill="#22263c")
        d.line([(2,9),(6,7),(9,8),(14,7)],fill="#2c3250")
    elif i==13:
        d.ellipse((2,6,14,13),fill=INK)
        d.polygon([(5,9),(6,4),(10,1),(13,5),(12,10),(9,13)],fill=VIOLET,outline=INK)
        d.line([(7,8),(8,5),(11,4)],fill=WHITE)
        d.line([(10,5),(10,9),(8,10)],fill=MINT,width=2)
    elif i in (14,15):
        jewel(d,8,13,9,10,i==15)
        jewel(d,12,14,5,7,False)
    return im


def props(k):
    im=Image.new("RGBA",(32,32));d=ImageDraw.Draw(im)
    d.ellipse((4,22,28,30),fill="#1b2640")
    d.line([(7,26),(12,24),(20,24),(25,26)],fill=BLUE,width=2)
    jewel(d,8,25,11,13,k>=2);jewel(d,23,26,12,18,k>=2);jewel(d,16,27,13,24,k>=1)
    if k>=2:
        for x,y in [(8,6),(23,5),(28,15),(4,17)]:
            d.point((x,y),fill=WHITE if k==3 else MINT)
    return im


if __name__=="__main__":
    atlas=Image.new("RGBA",(128,32))
    for k in range(16):
        atlas.paste(terrain(k),(k%8*16,k//8*16))
    atlas.save(OUT/"crystal_caves.atlas.png")
    sheet=Image.new("RGBA",(128,32))
    for k in range(4):
        sheet.paste(props(k),(k*32,0))
    sheet.save(OUT/"crystal_caves.singing.png")
