"""Small raster cels: waxed green travelling cloak versus a silver mirror helm."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, DARK = "#222530", "#354442"
CLOTH, SEAM, SILK = "#546b61", "#83968a", "#b4c6a9"
BRASS, GOLD = "#a1754c", "#e0bc79"
STEEL, PLATE, EDGE = "#4d435c", "#877c99", "#c5b7cd"


def courier(c, swing, gait, lift):
    c.poly([(9,17),(14,16),(15,21),(11+gait,25),(8+gait,25),(10,22)],DARK,INK)
    c.poly([(14,19),(17,18),(20-gait,24),(20-gait,25),(15-gait,25)],CLOTH,INK)
    c.poly([(13,10),(19,12),(17,18),(13,20),(6,23),(7,19),(4,20),(6,16)],DARK,INK)
    c.poly([(12,12),(16,13),(15,17),(11,19),(7,20),(8,17)],CLOTH)
    c.line([(6,18),(9,17),(12,14),(14,14)],SEAM)
    c.poly([(12,12),(12,8),(15,5),(18,6),(20,9),(20,12),(17,15)],CLOTH,INK)
    c.line([(13,10),(15,7),(17,7),(19,9)],SEAM)
    c.poly([(16,9),(19,9),(19,11),(17,12),(16,11)],INK)
    c.dot(18,10,SILK)
    x,y=18+swing,15-lift
    c.line([(16,15),(x,16-lift)],INK,4)
    c.poly([(x-2,y),(x,y-2),(x+3,y-1),(x+3,y+1),(x,y+3)],BRASS,INK)
    c.line([(x-1,y),(x+1,y-1),(x+2,y)],GOLD)
    c.dot(x+1,y+1,SILK)


def lancer(c, swing, gait, lift):
    c.poly([(11,18),(15,19),(14+gait,23),(12+gait,25),(8+gait,25)],STEEL,INK)
    c.poly([(17,18),(20,19),(21-gait,23),(23-gait,25),(18-gait,25)],PLATE,INK)
    c.poly([(12,13),(18,12),(21,15),(21,19),(17,22),(11,20),(9,16)],STEEL,INK)
    c.poly([(11,15),(13,13),(17,14),(17,17),(13,18),(11,17)],PLATE,INK)
    c.line([(12,15),(14,14),(16,15)],EDGE)
    c.poly([(12,12),(12,7),(16,4),(20,7),(21,10),(19,13),(16,15)],PLATE,INK)
    c.poly([(14,8),(16,5),(18,7),(17,9),(14,10)],EDGE)
    c.line([(16,10),(19,9),(20,10)],INK)
    c.dot(19,10,"#eee3db")
    c.line([(16,12),(18,12)],STEEL)
    y=19-lift
    c.line([(13+swing,y+3),(23+swing,y-1)],INK,3)
    c.line([(13+swing,y+3),(24+swing,y-1)],"#928281")
    x=min(28,24+swing)
    c.poly([(x-2,y-2),(x+1,y-4),(x+4,y-4),(x+2,y-1),(x-1,y)],PLATE,INK)
    c.line([(x-1,y-2),(x+1,y-3),(x+3,y-3)],EDGE)
    c.dot(18+swing//2,y,EDGE)


def atlas(draw, name):
    img=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            gait=[0,-1,-2,-1,0,1,2,1][f] if state=="move" else 0
            lift=[0,1,2,3,2,0][f] if state=="role_skill" else 0
            swing=[-2,-3,1,4,2,0][f] if state in ("attack","role_skill") else 0
            if state=="move":
                c.y=[0,-1,-1,0,0,-1,-1,0][f]
            if state=="hurt":
                c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
            if state=="death" and f>=3:
                hue = SEAM if draw==courier else PLATE
                if f<=4:
                    c.poly([(7,25),(10,22),(15,24),(20,23),(22,25)],hue,INK)
                    c.line([(10,23),(13,24),(16,24)],SILK if draw==courier else EDGE)
                else:
                    c.dot(14,25,hue)
            else:
                if state=="death":
                    c.y=f*3
                draw(c,swing,gait,lift)
            img.paste(c.img,(32*f,32*row))
    img.save(OUT/name,optimize=True)


SILK_CELS=[
 [(12,19),(18,18)], [(9,20),(14,16),(22,17)],
 [(6,20),(12,18),(17,13),(25,16)], [(5,20),(12,17),(16,15),(23,11),(28,15)],
 [(6,20),(11,17),(17,15),(22,13),(27,12)], [(6,22),(12,19),(19,15),(25,14)],
 [(7,23),(14,20),(21,17),(27,15)], [(10,24),(17,20),(23,19)]
]
GLASS_CELS=[
 [(10,16)], [(8,19),(15,16)], [(7,19),(12,17),(20,12)],
 [(6,21),(12,19),(20,14),(27,12)], [(5,21),(13,18),(19,17),(25,11),(29,15)],
 [(7,22),(12,19),(21,18),(27,13)], [(10,23),(16,21),(22,18),(29,19)], [(12,23),(21,21),(26,21)]
]


def fx(rows, name, glass):
    sheet=Image.new("RGBA",(256,32))
    for f,coords in enumerate(rows):
        c=Canvas()
        for i,(x,y) in enumerate(coords):
            if 1<=f<=5 and glass:
                c.poly([(x-3,y+1),(x+3,y-2),(x+1,y+2)],PLATE)
                c.line([(x-2,y+1),(x+2,y-1)],EDGE if i%2 else "#eee3db")
            elif 1<=f<=5:
                c.poly([(x-3,y+1),(x,y-1),(x+3,y),(x,y+2)],CLOTH)
                c.line([(x-2,y+1),(x,y),(x+2,y)],SILK if i%2 else SEAM)
            else:
                c.dot(x,y,EDGE if glass else SEAM)
        sheet.paste(c.img,(f*32,0))
    sheet.save(OUT/name,optimize=True)


if __name__=="__main__":
    atlas(courier,"form.veil_courier.atlas.png")
    atlas(lancer,"form.mirror_lancer.atlas.png")
    fx(SILK_CELS,"fx.echo_courier.png",False)
    fx(GLASS_CELS,"fx.echo_rank.png",True)
