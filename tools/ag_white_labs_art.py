"""Reproducible, hand-authored pixel tiles and props for White Labs (all PNG)."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
INK = "#162737"
DARK = "#233746"
MID = "#4c6875"
STEEL = "#849da5"
PALE = "#b5c8c8"
LIGHT = "#e0e8df"
GLASS = "#216779"
ICE = "#a8f3ec"
FOAM_SCREEN = "#70b8bd"
AMBER = "#ffd191"
CORAL = "#f48673"


def rim(d, box, fill):
    d.rectangle(box, fill=fill, outline=INK)
    x0,y0,x1,y1=box
    d.line([(x0+1,y1-1),(x0+1,y0+1),(x1-1,y0+1)], fill=STEEL)


def tile(k):
    im = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(im)
    if k <= 4:
        rng = Random(31 + k)
        d.rectangle((0,0,15,15), fill=["#455961","#3e535d","#495c65","#435561","#354c57"][k])
        d.line([(0,15),(15,15)],fill="#293c4a")
        d.line([(0,0),(15,0)],fill="#5d7277")
        d.line([(15,1),(15,14)],fill="#314752")
        for _ in range(10):
            x,y=rng.randrange(1,14),rng.randrange(1,14)
            d.point((x,y),fill="#50666d")
        if k == 4:
            d.line([(1,4),(1,11)],fill="#79a2aa")
            d.line([(13,4),(13,11)],fill="#638994")
        elif k == 3:
            d.line([(4,8),(8,8),(8,10),(12,10)],fill="#425158")
    elif 5 <= k <= 8:
        d.rectangle((0,0,15,15),fill="#273e4f")
        d.rectangle((0,2,15,13),fill=PALE)
        d.line([(0,1),(15,1)],fill=LIGHT)
        d.line([(0,12),(15,12)],fill=MID,width=2)
        d.line([(0,14),(15,14)],fill=INK,width=2)
        if k == 6:
            rim(d,(2,4,13,11),"#335766")
            d.line([(3,9),(7,5),(11,5)],fill="#528793")
            d.line([(8,9),(11,6)],fill=GLASS)
            d.point((11,9),fill=ICE)
        elif k == 7:
            rim(d,(3,4,12,10),DARK)
            for x in range(5,12,2):
                d.line([(x,6),(x,8)],fill=MID)
        else:
            d.line([(3,5),(12,5)],fill=STEEL)
            d.line([(3,8),(12,8)],fill=LIGHT)
            d.point((11,10),fill=GLASS if k==5 else CORAL)
    elif 9 <= k <= 11:
        d.rectangle((0,0,15,15),fill="#263b4d")
        p = [[(0,12),(5,12),(11,13),(15,13)],[(13,0),(13,15)],[(2,0),(2,15)]][k-9]
        d.line(p,fill=MID,width=4)
        d.line(p,fill=STEEL)
    elif k == 12:
        d.rectangle((0,0,15,15),fill="#213242")
        d.line([(2,7),(9,7),(11,8)],fill="#263b4c")
    elif k in (14, 15):
        rim(d,(1,1,14,12),DARK)
        d.rectangle((3,4,12,7),fill=GLASS)
        d.line([(4,5),(11,5)],fill=ICE if k==15 else "#6cc7ca",width=2)
        d.line([(4,9),(10,9)],fill=STEEL)
        d.point((12,10),fill=AMBER)
    elif k in (16,17):
        rim(d,(1,3,14,14),DARK)
        d.rectangle((3,6,9,10),fill=GLASS)
        d.line([(4,7),(6,7),(7,8),(8,8)],fill=ICE if k==17 else AMBER)
        d.point((11,8),fill=ICE if k==17 else CORAL)
        d.point((11,10),fill=STEEL)
        d.line([(4,12),(11,12)],fill=MID)
    elif k == 18:
        rim(d,(2,4,13,14),DARK)
        d.rectangle((4,6,11,11),fill="#426b7b")
        d.line([(5,6),(6,5),(8,5)],fill=ICE)
        d.line([(6,11),(6,8),(7,7),(9,7),(10,9)],fill=AMBER)
        d.line([(3,13),(12,13)],fill=STEEL)
    elif k == 19:
        rim(d,(2,3,13,13),MID)
        d.rectangle((5,5,10,10),fill=GLASS)
        d.line([(8,5),(6,8),(8,8),(7,10)],fill=ICE)
        d.point((11,11),fill=AMBER)
    elif k == 20:
        rim(d,(2,3,13,13),MID)
        d.rectangle((4,5,11,11),fill="#cbb7a6")
        d.point((6,7),fill="#6b6271")
        d.point((9,7),fill="#6b6271")
        d.line([(5,10),(10,10)],fill="#777180")
    elif k in (21,22,23,24,25,26):
        status = (k-21)%3
        d.rectangle((0,4,15,11),fill=INK)
        d.line([(0,5),(15,5)],fill=PALE)
        d.line([(0,10),(15,10)],fill=MID)
        if status != 0:
            fill = "#6b644f" if status==1 else STEEL
            d.rectangle((2,6,13,9),fill=fill)
            for x in [3,6,9,12]:
                d.line([(x,6),(x-1,8)],fill=AMBER if status==1 else DARK)
        for x in [1,14]:
            d.rectangle((x,3,x,12),fill=ICE if status==0 else (AMBER if status==1 else CORAL))
        if k >= 24:
            im = im.transpose(Image.Transpose.ROTATE_90)
    elif k in (27,28):
        # Recessed storage wall module and microscope silhouette.
        rim(d,(1,2,14,13),DARK)
        if k == 27:
            d.rectangle((3,4,12,10),fill=GLASS)
            d.line([(4,7),(7,4),(11,4)],fill=ICE)
            d.line([(5,9),(6,7),(9,7),(10,9)],fill="#529a9d")
        else:
            d.line([(7,5),(10,5),(11,8),(10,10),(5,10)],fill=PALE,width=2)
            d.line([(4,11),(12,11)],fill=STEEL)
            d.point((8,8),fill=ICE)
    return im


def lab_props():
    sheet=Image.new("RGBA",(96,32))
    for k in range(3):
        im=Image.new("RGBA",(32,32))
        d=ImageDraw.Draw(im)
        d.ellipse((6,24,25,30),fill="#192b3a")
        if k<2:
            lamp=ICE if k==1 else AMBER
            d.polygon([(8,22),(11,19),(11,10),(21,10),(22,18),(24,22),(23,27),(8,27)],fill=DARK,outline=INK,width=2)
            d.rectangle((12,15,20,22),fill=MID,outline=INK)
            d.line([(13,17),(17,17),(17,21),(20,21)],fill=STEEL)
            d.polygon([(6,7),(9,4),(22,4),(25,7),(25,13),(22,16),(7,16)],fill=PALE,outline=INK,width=2)
            d.rectangle((9,7,21,12),fill="#153b47",outline=INK)
            d.line([(10,8),(20,8)],fill=FOAM_SCREEN)
            d.line([(11,11),(13,9),(15,11),(19,10)],fill=lamp)
            d.rectangle((20,13,22,14),fill=lamp)
            d.line([(7,23),(24,23),(23,26),(8,26),(7,23)],fill=MID,width=2)
            d.point((11,24),fill=lamp)
            d.point((20,24),fill=lamp)
        else:
            d.polygon([(10,5),(21,5),(23,8),(23,24),(21,27),(9,27),(7,24),(7,9)],fill=PALE,outline=INK,width=2)
            d.rounded_rectangle((10,7,20,24),radius=3,fill="#285769",outline=INK)
            d.line([(12,9),(12,19),(13,21)],fill="#629d9f")
            d.line([(13,9),(17,9),(19,12)],fill=ICE)
            d.line([(18,17),(18,20),(16,22),(14,22)],fill=FOAM_SCREEN)
            d.line([(11,25),(19,25)],fill=MID,width=2)
            d.point((20,26),fill=AMBER)
            d.point((14,13),fill=ICE)
            d.point((16,16),fill=ICE)
        sheet.paste(im,(k*32,0))
    return sheet


if __name__ == "__main__":
    atlas = Image.new("RGBA",(128,64))
    for k in range(32):
        atlas.paste(tile(k),(k%8*16,k//8*16))
    atlas.save(OUT/"white_labs.atlas.png")
    lab_props().save(OUT/"white_labs.props.png")
