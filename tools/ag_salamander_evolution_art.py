"""Pixels for two living salamander silhouettes and their ember effects."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, COLD, SHALE = "#23202a", "#534a54", "#796777"
ASH, CLAY, BRONZE = "#7a5454", "#a96f59", "#c48e69"
EMBER, COAL, LIGHT = "#d59161", "#573741", "#eac591"


def lizard(c, f, mode, dart):
    stride=[0,-1,-2,-1,0,1,2,1][f] if mode=="move" else 0
    lift=[0,-1,-2,-2,-1,0][f] if mode=="role_skill" else 0
    snout=[0,-1,1,3,1,0][f] if mode in ("attack","role_skill") else 0
    tail=[0,-1,-1,0,1,1,0,-1][f] if mode in ("move","idle") else 0
    if dart:
        # Long slate belly with one dark hanging fold, not a row of highlights.
        c.poly([(11,20),(6,20),(3,17+tail),(2,15+tail),(4,16+tail),(8,17),(12,17)],COLD,INK)
        c.line([(4,17+tail),(8,18),(11,18)],SHALE)
        c.poly([(7,19),(10,16),(15,15),(19,16),(22,18),(18,22),(11,22)],COLD,INK)
        c.poly([(9,18),(13,16),(18,17),(20,18),(17,19),(10,20)],SHALE)
        c.line([(11,17),(15,16),(18,17)],"#a28b83")
        for x,s,y in [(10,-stride,23),(17,stride,24)]:
            c.line([(x,21),(x+s-1,y),(x+s+2,y)],INK,3)
            c.line([(x,21),(x+s-1,y),(x+s+1,y)],ASH)
        x,y=20+snout,16+lift
        c.poly([(x-2,y),(x+1,y-2),(x+4,y-2),(x+6,y),(x+5,y+3),(x+1,y+4),(x-2,y+2)],COLD,INK)
        c.poly([(x-1,y),(x+1,y-1),(x+4,y-1),(x+5,y),(x+3,y+1),(x,y+1)],SHALE)
        c.dot(x+2,y,LIGHT)
        c.line([(x+3,y+2),(x+5,y+1)],INK)
    else:
        # Low coal-brown haunch under one stepped ridge; layered plated back.
        c.poly([(12,20),(7,21),(4,19+tail),(6,19+tail),(9,18),(12,16)],COAL,INK)
        c.poly([(8,20),(10,16),(15,14),(20,15),(23,19),(20,22),(13,23),(9,22)],ASH,INK)
        c.poly([(9,19),(12,16),(16,15),(21,17),(21,19),(17,21),(12,22)],CLAY)
        c.poly([(10,17),(12,14),(13,14),(15,11+lift),(18,12+lift),(19,14),(21,14),(22,17),(16,18)],COAL,INK)
        c.line([(12,15),(14,15),(16,13+lift),(18,14+lift),(21,16)],BRONZE)
        c.dot(15,16,EMBER)
        c.dot(19,16,EMBER)
        for x,s in [(11,stride),(19,-stride)]:
            c.line([(x,21),(x+s-1,24),(x+s+2,25)],INK,3)
            c.line([(x,21),(x+s-1,24),(x+s+1,24)],CLAY)
        x,y=21+snout,17+lift
        c.poly([(x-2,y),(x,y-2),(x+3,y-2),(x+5,y),(x+5,y+2),(x+1,y+3),(x-2,y+2)],CLAY,INK)
        c.line([(x,y-1),(x+2,y-1),(x+4,y)],BRONZE)
        c.dot(x+2,y,LIGHT)
        c.dot(x+4,y+1,COAL)


def atlas(dart, file):
    img=Image.new("RGBA",(256,192))
    for row,(mode,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if mode=="death" and f>=3:
                for x,y,col in [(10,24,COLD if dart else COAL),(15,22,SHALE if dart else CLAY),(20,24,ASH)]:
                    if f<5:
                        c.poly([(x-2,y),(x,y-1),(x+2,y),(x+1,y+1)],col)
                    else:
                        c.dot(x,y,col)
            else:
                if mode=="move":
                    c.y=[0,-1,-1,0,0,-1,-1,0][f]
                elif mode=="hurt":
                    c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
                elif mode=="death":
                    c.y=f*2
                lizard(c,f,mode,dart)
            img.paste(c.img,(32*f,32*row))
    img.save(OUT/file,optimize=True)


SILT=[
 [(8,22),(14,23),(24,22)], [(7,22),(13,20),(18,23),(25,21)],
 [(6,21),(10,18),(14,21),(19,20),(24,18),(27,22)],
 [(6,23),(10,18),(14,16),(18,18),(22,15),(26,20)],
 [(8,23),(12,21),(15,17),(20,18),(24,20)], [(10,23),(14,22),(18,21),(22,23)],
 [(11,24),(17,22),(24,24)], [(12,24),(20,23)]
]
DART=[
 [(9,15),(13,14),(18,14)], [(6,15),(9,13),(15,12),(21,12),(26,13)],
 [(3,17),(9,14),(14,11),(20,11),(27,11),(29,12)], [(8,17),(14,15),(19,12),(24,11),(27,13)],
 [(14,16),(19,13),(24,10),(28,15),(30,14)], [(13,17),(19,12),(24,9),(28,16)],
 [(13,19),(18,14),(23,12),(27,18)], [(17,19),(22,17),(26,18)]
]


def fx(dart, file):
    img=Image.new("RGBA",(256,32))
    for f,pts in enumerate(DART if dart else SILT):
        c=Canvas()
        if dart and f<4:
            c.line(pts,COAL,4)
            c.line(pts,EMBER,2)
            c.line(pts[-3:],LIGHT)
        elif dart:
            for i,(x,y) in enumerate(pts):
                c.line([(x-1,y+1),(x+1,y-1)],EMBER if f<6 else CLAY)
                if f==4 and i%2==0:
                    c.dot(x,y,LIGHT)
        else:
            for i,(x,y) in enumerate(pts):
                if f in (2,3,4) and i%2==0:
                    c.poly([(x-2,y+1),(x-1,y-3),(x+1,y-3),(x+4,y),(x+1,y+3)],SHALE)
                    c.dot(x+1,y-1,CLAY)
                c.dot(x,y,EMBER if f<5 else COLD)
        img.paste(c.img,(32*f,0))
    img.save(OUT/file,optimize=True)


if __name__=="__main__":
    atlas(False,"form.kiln_crest.atlas.png")
    atlas(True,"form.ash_needle.atlas.png")
    fx(False,"fx.sal_quench.png")
    fx(True,"fx.sal_dart.png")
