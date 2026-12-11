"""Frame-authored raster art for Ren: a bone mask in two practical combat silhouettes."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, UMBER, GOLD, EDGE = "#25222a", "#644c3b", "#af895a", "#e0bd85"
CLOAK, CHAR, PLUM, LILAC = "#30424b", "#403747", "#6b536d", "#aa8eac"
BONE, LIGHT = "#b3a68e", "#ebd9b6"


def ren(c, f, state, vigil):
    gait=[0,-1,-2,-1,0,1,2,1][f] if state=="move" else 0
    lift=[0,1,2,3,2,0][f] if state=="role_skill" else 0
    swing=[-2,-3,1,4,2,0][f] if state in ("attack","role_skill") else 0
    c.poly([(11,18),(15,19),(14+gait,24),(12+gait,25),(8+gait,25),(10,22)],CHAR,INK)
    c.poly([(14,19),(18,18),(19-gait,22),(22-gait,25),(17-gait,25),(15-gait,23)],CLOAK,INK)
    if vigil:
        c.poly([(11,12),(18,12),(21,15),(19,20),(16,22),(12,20),(5,23),(8,19),(6,18)],CHAR,INK)
        c.poly([(9,14),(12,12),(15,15),(13,19),(9,20),(11,17),(7,18)],PLUM)
        c.line([(8,20),(11,18),(12,16)],LILAC)
        c.line([(14,16),(18,18),(16,20)],UMBER)
    else:
        c.poly([(8,14),(12,11),(20,12),(23,15),(22,18),(20,21),(16,23),(10,21),(6,19)],CLOAK,INK)
        c.poly([(7,16),(10,13),(15,13),(14,17),(11,19),(8,18)],UMBER,INK)
        c.line([(8,16),(11,14),(13,14)],GOLD)
        c.poly([(15,15),(18,13),(21,14),(21,17),(17,20),(15,19)],GOLD,INK)
        c.line([(17,15),(20,14),(20,16)],EDGE)
        c.line([(15,20),(19,19)],UMBER)
    # Three-quarter ivory mask: off-axis eye slit, warm face plane, dark far cheek.
    c.poly([(11,12),(11,8),(14,5),(18,5),(21,8),(20,12),(17,15),(13,14)],CHAR,INK)
    c.poly([(12,9),(15,6),(18,6),(20,8),(19,12),(17,14),(14,12)],BONE,INK)
    c.poly([(13,9),(15,7),(18,7),(18,9),(16,11),(14,11)],LIGHT)
    c.line([(16,9),(18,9),(19,10)],INK)
    c.dot(18,9,"#d1a26d")
    if vigil:
        c.line([(14,7),(15,9),(14,10),(15,11),(14,12)],CHAR)
        c.dot(16,12,LILAC)
        h=max(15,min(22,18+swing))
        y=19-lift
        c.line([(h-3,y+3),(h+1,y)],INK,3)
        c.poly([(h,y),(h+2,y-2),(h+4,y-8),(h+7,y-9),(h+7,y-5),(h+4,y-1),(h+1,y+1)],PLUM,INK)
        c.line([(h+2,y-1),(h+4,y-5),(h+6,y-8)],LILAC)
        c.line([(h+5,y-7),(h+6,y-8)],LIGHT)
    else:
        x=min(23,20+swing)
        y=13-lift
        c.poly([(x-2,y),(x+3,y-1),(x+6,y+1),(x+5,y+5),(x+2,y+9),(x-2,y+6)],UMBER,INK)
        c.poly([(x-1,y+1),(x+3,y),(x+5,y+1),(x+4,y+4),(x+2,y+7),(x-1,y+5)],GOLD,INK)
        c.line([(x-1,y+2),(x+2,y+1),(x+4,y+2)],EDGE)
        c.line([(x+2,y+2),(x+2,y+6)],UMBER)
        c.dot(x+2,y+3,LIGHT)


def atlas(vigil, name):
    img=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if state=="move":
                c.y=[0,-1,-1,0,0,-1,-1,0][f]
            if state=="hurt":
                c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
            if state=="death" and f>=3:
                hue=PLUM if vigil else UMBER
                if f<5:
                    c.poly([(8,24),(11,22),(17,23),(23,22),(23,25),(11,25)],hue,INK)
                    c.line([(13,23),(16,24),(18,23)],BONE)
                else:
                    c.dot(16,24,hue)
            else:
                if state=="death":
                    c.y=f*3
                ren(c,f,state,vigil)
            img.paste(c.img,(32*f,32*row))
    img.save(OUT/name,optimize=True)


GUARD = [
 [(14,20),(19,20)],[(11,21),(18,18),(22,20)],[(8,20),(12,17),(18,14),(23,17)],
 [(6,19),(10,15),(15,12),(21,11),(25,16),(27,20)],[(5,19),(10,14),(16,11),(23,12),(27,16)],
 [(6,21),(11,17),(16,14),(22,15),(27,18)],[(8,22),(13,19),(21,18),(26,21)],[(12,23),(20,21),(25,23)]
]
SENTENCE = [
 [(15,19)],[(12,19),(16,15),(20,12)],[(8,22),(12,18),(16,15),(22,10),(26,8)],
 [(5,22),(10,20),(15,16),(20,12),(25,9),(29,9)],[(4,23),(10,21),(14,17),(23,12),(28,10)],
 [(5,24),(11,23),(16,19),(24,15),(29,15)],[(8,25),(12,23),(21,21),(27,19)],[(11,25),(18,24),(24,23)]
]


def fx(rows, name, guard):
    img=Image.new("RGBA",(256,32))
    for f,pts in enumerate(rows):
        c=Canvas()
        for i,(x,y) in enumerate(pts):
            if guard and 1<=f<=5:
                c.poly([(x-3,y),(x-1,y-3),(x+2,y-3),(x+3,y-1),(x,y+1)],UMBER)
                c.line([(x-2,y-1),(x,y-3),(x+2,y-2)],EDGE if i%2 else GOLD)
            elif not guard and 1<=f<=5:
                c.poly([(x-3,y+2),(x+1,y-3),(x+4,y-3),(x+1,y+1)],PLUM)
                c.line([(x-2,y+1),(x+1,y-2),(x+3,y-2)],LILAC if i%2 else LIGHT)
            else:
                c.dot(x,y,EDGE if guard else LILAC)
        img.paste(c.img,(f*32,0))
    img.save(OUT/name,optimize=True)


if __name__=="__main__":
    atlas(False,"form.threshold_keeper.atlas.png")
    atlas(True,"form.broken_vigil.atlas.png")
    fx(GUARD,"fx.ren_guard.png",True)
    fx(SENTENCE,"fx.ren_sentence.png",False)
