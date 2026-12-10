"""Small woodland fungi in two materials, with authored PNG motion and impact cels."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK = "#231f29"
CREAM, OCHRE = "#d4c396", "#a58b68"
TEAL, TIP = "#587465", "#a9c7a6"
PLUM, FLESH, GLINT = "#63474f", "#ad7d83", "#d0a6b0"


def draw(c, f, pose, ink):
    stride = [0,-1,-2,-1,0,1,2,1][f] if pose == "move" else 0
    cast = pose == "role_skill"
    # Asymmetric fork feet sit at y25 even while the cap sways.
    for x, shift in [(13, stride), (18, -stride)]:
        c.line([(x,21),(x+shift,24),(x+shift+2,25)],INK,3)
        c.line([(x,22),(x+shift,24),(x+shift+1,24)],OCHRE)
    c.poly([(12,17),(17,16),(20,18),(20,22),(17,24),(13,23),(11,20)],OCHRE,INK)
    c.line([(13,20),(14,22),(16,22)],CREAM)
    c.dot(18,20,INK)
    c.dot(19,20,CREAM)
    if ink:
        # Tilted conical crown: steep near side, long split lip, rib on lit left.
        lift = [-1,-2,-1,1,1,0][f] if cast else 0
        c.poly([(9,17+lift),(12,13+lift),(15,8+lift),(18,8+lift),(20,11+lift),
                (21,15+lift),(24,17+lift),(21,19+lift),(16,19+lift),(12,20+lift),(8,19+lift)],PLUM,INK)
        c.poly([(10,17+lift),(14,12+lift),(16,9+lift),(18,11+lift),(18,15+lift),(16,17+lift),(12,18+lift)],FLESH)
        c.line([(14,13+lift),(16,10+lift),(17,10+lift)],GLINT)
        c.line([(17,17+lift),(20,17+lift),(22,18+lift)],"#8a626c")
        c.line([(11,19+lift),(14,18+lift),(16,18+lift)],"#d5a39a")
        c.dot(19,13+lift,"#95656d")
        c.dot(22,17+lift,GLINT)
    else:
        # Low fan with a visible underside rather than a symmetrical top-down button.
        lift = [0,-1,-2,-2,-1,0][f] if cast else 0
        c.poly([(7,15+lift),(8,12+lift),(12,10+lift),(17,10+lift),(22,12+lift),
                (25,15+lift),(24,17+lift),(21,18+lift),(15,19+lift),(9,18+lift)],TEAL,INK)
        c.poly([(8,14+lift),(10,12+lift),(15,11+lift),(19,12+lift),
                (23,14+lift),(20,15+lift),(13,16+lift),(9,16+lift)],"#829b7c")
        c.line([(10,13+lift),(13,12+lift),(16,12+lift)],TIP)
        c.poly([(10,17+lift),(14,17+lift),(21,15+lift),(24,15+lift),(23,17+lift),(18,18+lift),(13,18+lift)],CREAM)
        for x,y in [(13,17),(16,17),(20,16),(22,16)]:
            c.dot(x,y+lift,OCHRE)
        c.dot(18,13+lift,"#c0d2a4")


def atlas(ink, filename):
    sheet = Image.new("RGBA", (256,192))
    for row,(pose,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c = Canvas()
            if pose == "death" and f >= 3:
                for x,y,col in [(10,24,PLUM if ink else TEAL),(15,22,OCHRE),(20,24,FLESH if ink else TIP)]:
                    if f < 5:
                        c.poly([(x-2,y),(x,y-2),(x+3,y),(x+1,y+1)],col)
                    else:
                        c.dot(x,y,col)
            else:
                if pose == "move":
                    c.y = [0,-1,-1,0,0,-1,-1,0][f]
                elif pose == "attack":
                    c.x,c.y = [-1,-2,2,3,1,0][f], [0,1,-1,-1,0,0][f]
                elif pose == "hurt":
                    c.x,c.y = [-2,-2,-1,0][f], [1,2,1,0][f]
                elif pose == "death":
                    c.y = f*2
                draw(c,f,pose,ink)
            sheet.paste(c.img,(32*f,32*row))
    sheet.save(OUT/filename,optimize=True)


# Individual positions key the fall of droplets and the separate ink blowout.
DEW = [
    [(16,10)], [(13,12),(19,10),(16,5)], [(10,15),(16,7),(21,12),(16,19)],
    [(10,19),(14,12),(16,16),(22,15),(19,22)], [(9,22),(14,17),(16,21),(22,20),(24,18)],
    [(7,23),(13,22),(20,24),(25,23)], [(7,24),(18,23),(24,24)], [(10,24),(22,24)]
]
BLOOM = [
    [(15,22),(18,21)], [(11,22),(17,17),(21,21)], [(8,19),(12,14),(17,17),(20,11),(24,19)],
    [(6,18),(10,13),(14,10),(17,15),(23,12),(26,16)], [(4,18),(9,12),(14,8),(21,8),(25,13),(29,18)],
    [(3,20),(7,16),(12,13),(22,13),(26,15),(30,17)], [(4,23),(8,19),(14,17),(24,18),(29,21)],
    [(7,23),(13,21),(25,22)]
]


def effect(ink, filename):
    sheet = Image.new("RGBA", (256,32))
    for f, points in enumerate(BLOOM if ink else DEW):
        c = Canvas()
        for i,(x,y) in enumerate(points):
            if ink:
                if f in (2,3,4):
                    c.poly([(x-3,y+1),(x-2,y-2),(x+1,y-3),(x+3,y),(x+1,y+3)],PLUM)
                    c.line([(x-1,y),(x,y-1),(x+1,y-1)],FLESH)
                else:
                    c.line([(x-1,y+1),(x,y)],FLESH if f < 6 else PLUM)
                if f in (2,3) and i % 2:
                    c.dot(x,y-2,GLINT)
            else:
                if 1 <= f <= 5:
                    c.poly([(x,y-2),(x+1,y),(x,y+2),(x-1,y+1)],TEAL)
                c.dot(x,y,TIP if f < 6 else TEAL)
                if 2 <= f <= 4 and i % 2 == 0:
                    c.dot(x,y-1,"#e3dbb3")
        sheet.paste(c.img,(32*f,0))
    sheet.save(OUT/filename,optimize=True)


if __name__ == "__main__":
    atlas(False,"form.dew_shelf.atlas.png")
    atlas(True,"form.ink_spore.atlas.png")
    effect(False,"fx.puff_clear.png")
    effect(True,"fx.puff_bloom.png")
