"""Original 16 px PNG tiles: cinder stone, old foundry walls and ember vents."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian/ash.atlas.png"
INK = "#231c25"
BASALT = "#302830"
ASH = "#55413d"
EMBER = "#af523a"
HEAT = "#ef8151"
GOLD = "#ffca81"
CROWN = "#ffe4ae"


def tile(i):
    im = Image.new("RGBA",(16,16))
    d = ImageDraw.Draw(im)
    rng=Random(87+i)
    if i < 5:
        d.rectangle((0,0,15,15),fill=["#46353b","#433239","#4b3738","#3f3038","#3b2e35"][i])
        d.line([(0,3),(4,4),(7,3),(12,4),(15,4)],fill="#584145")
        d.line([(0,13),(6,12),(9,14),(15,13)],fill="#342830")
        for _ in range(12):
            d.point((rng.randrange(16),rng.randrange(16)),fill="#624b46")
        if i in (0,3):
            d.line([(2,10),(5,8),(9,8),(12,5)],fill="#34282d")
            d.point((8,8),fill="#865744")
    elif i < 9:
        d.rectangle((0,0,15,15),fill="#26222b")
        d.polygon([(0,5),(3,3),(6,5),(10,4),(15,5),(15,14),(0,14)],fill="#493438")
        d.line([(0,5),(3,3),(6,5),(10,4),(15,5)],fill="#7f5850",width=2)
        d.line([(0,13),(15,13)],fill="#291e28")
        if i < 8:
            x=(i-5)*3+3
            pts=[(x,6),(x+1,8),(x,10),(x+2,12)]
            d.line(pts,fill=INK,width=3)
            d.line(pts,fill=EMBER)
            d.point((x+1,8),fill=HEAT)
        else:
            d.line([(3,8),(10,10),(14,9)],fill="#342832")
    elif 9<=i<=11:
        d.rectangle((0,0,15,15),fill="#2c242d")
        path=[[(0,13),(4,11),(9,13),(15,12)],[(14,0),(13,6),(14,12),(13,15)],
               [(1,0),(2,6),(1,12),(2,15)]][i-9]
        d.line(path,fill="#56373c",width=3)
        d.line(path,fill="#74524b")
    elif i==12:
        d.rectangle((0,0,15,15),fill="#211e27")
        d.line([(0,9),(6,8),(12,9),(15,8)],fill="#2b232e")
    elif i==13:
        for x,y in [(3,6),(6,3),(9,5),(13,8),(3,10),(8,11),(10,13)]:
            d.ellipse((x-2,y-1,x+1,y+1),fill=ASH)
            d.point((x-1,y),fill="#8d6856")
        d.line([(2,13),(5,12),(7,13),(10,12),(14,12)],fill="#6d514a")
    elif i in (14,15):
        d.line([(7,4),(7,11),(5,13),(10,13)],fill="#806156",width=2)
        d.rectangle((4,4,10,8),fill="#503739",outline=INK)
        d.line([(5,6),(9,6)],fill=GOLD if i==15 else HEAT)
        d.point((7,5),fill=CROWN if i==15 else GOLD)
    elif 16<=i<=19:
        d.ellipse((0,3,15,15),fill=INK)
        d.polygon([(1,10),(3,6),(6,4),(12,4),(15,8),(13,13),(3,14)],fill="#765044")
        d.polygon([(3,10),(5,7),(9,6),(12,8),(12,11),(8,13),(4,12)],fill=INK)
        glow=[EMBER,HEAT,GOLD,CROWN][i-16]
        d.line([(3,11),(6,10),(6,8),(8,7),(10,8),(12,8)],fill=glow,width=2)
        d.point((12,11),fill=glow)
        if i>17:
            d.line([(6,6),(5,3),(7,2),(7,0)],fill=HEAT)
            d.point((10,2),fill=GOLD)
    elif 20<=i<=23:
        shifts=[0,1,-1,0]
        j=i-20;s=shifts[j]
        d.ellipse((0,10,15,15),fill="#692f2d")
        d.polygon([(1,13),(2,9),(4,10),(5,6),(7+s,2+j%2),(8+s,5),(11,6),(12,3),
                   (14,9),(14,13),(10,15),(4,15)],fill=EMBER)
        d.polygon([(3,13),(5,9),(6,10),(8+s,5),(9+s,8),(12,6),(13,12),(11,14),(5,14)],fill=HEAT)
        d.polygon([(5,13),(7,10),(8,11),(9,8),(11,11),(12,12),(10,14),(6,14)],fill=GOLD)
        d.line([(7,13),(10,12)],fill=CROWN)
        d.point((3+j,4+j%2),fill=GOLD)
    return im


if __name__=="__main__":
    atlas=Image.new("RGBA",(128,48))
    for k in range(24):
        atlas.paste(tile(k),(k%8*16,k//8*16))
    atlas.save(OUT)
