"""Small raster lanterns: a brass travelling case and an asymmetrical arc cage."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, IRON = "#22212b", "#43454e"
COPPER, BRASS, RIM = "#8b6150", "#b88964", "#dbb588"
SHADE, BLUE, PALE = "#465467", "#8caabf", "#c1d9e3"
COAL, FLAME = "#7e5756", "#e7b46b"


def lamp(c, f, state, arc):
    cast = state == "role_skill"
    if arc:
        # Broad tilted ceramic base, off-centre arm and two suspended poles.
        c.poly([(8,17),(13,14),(22,15),(24,17),(22,20),(13,22),(8,20)],IRON,INK)
        c.poly([(10,17),(14,15),(21,16),(22,18),(14,19),(10,19)],SHADE)
        c.line([(13,20),(19,19),(22,18)],BRASS)
        c.line([(12,17),(9,14),(9,10),(12,7),(15,7)],INK,3)
        c.line([(12,16),(10,13),(10,10),(13,8),(15,8)],COPPER)
        c.line([(19,16),(22,14),(23,11),(22,8),(20,7)],INK,3)
        c.line([(19,16),(21,14),(22,11),(21,8),(19,8)],BLUE)
        c.poly([(14,11),(16,9),(20,10),(21,13),(18,16),(14,14)],SHADE,INK)
        c.poly([(15,12),(17,10),(20,11),(19,14),(17,14)],BLUE)
        c.dot(18,12,PALE)
        if cast or state == "attack":
            extent = [0,1,3,2,1,0][f]
            c.line([(15,9),(16,7-extent),(18,8),(19,6-extent)],BLUE)
            c.dot(18,8,PALE)
        elif f in (2,3):
            c.dot(13,10,BLUE)
    else:
        # Angled brass weather case: narrow side panel under the beveled roof.
        shut = state == "closed_lamp" or (cast and f >= 2)
        c.poly([(10,11),(14,8),(19,8),(23,11),(23,18),(20,21),(11,20),(9,17)],COPPER,INK)
        c.poly([(10,12),(13,10),(19,10),(20,18),(17,20),(11,19)],BRASS,INK)
        c.poly([(20,11),(23,11),(22,18),(20,20),(19,16)],"#6b4d48",INK)
        c.poly([(10,11),(14,8),(19,8),(22,10),(19,12),(13,12)],BRASS,INK)
        c.line([(13,10),(15,9),(18,9)],RIM)
        c.poly([(13,13),(18,12),(19,16),(17,18),(13,17)],IRON)
        if shut:
            c.poly([(12,13),(18,13),(19,16),(16,18),(12,17)],COPPER,INK)
            c.line([(13,14),(17,14)],RIM)
            c.line([(13,16),(16,16)],BRASS)
            c.dot(18,16,"#edcc92")
        else:
            c.poly([(14,13),(17,13),(18,16),(16,17),(13,16)],COAL)
            c.poly([(14,15),(16,13),(17,15),(16,16)],FLAME)
            c.dot(16,15,"#f0d7a2")
        c.line([(12,20),(18,21),(20,20)],RIM)
        c.line([(14,8),(15,5),(18,5),(19,8)],INK,3)
        c.line([(15,7),(16,5),(18,6)],BRASS)


def sheet(arc, file):
    states = dict(FRAMES)
    if not arc:
        states["closed_lamp"] = 1
    result = Image.new("RGBA",(256,32*len(states)))
    for row,(state,count) in enumerate(states.items()):
        for f in range(count):
            c = Canvas()
            if state == "death" and f >= 3:
                for x,y,col in [(12,24,IRON),(16,22,BLUE if arc else BRASS),(20,24,SHADE if arc else COPPER)]:
                    if f < 5:
                        c.poly([(x-2,y),(x,y-2),(x+3,y),(x+1,y+1)],col)
                    else:
                        c.dot(x,y,col)
            else:
                if state in ("idle","move"):
                    c.y = [0,-1,-1,0,1,1,0,-1][f]
                elif state == "attack":
                    c.x,c.y = [-1,-2,2,3,1,0][f],[0,-1,-1,0,1,0][f]
                elif state == "role_skill":
                    c.x,c.y = ([0,-1,-1,2,1,0] if arc else [0,-1,-1,0,0,0])[f],[0,-1,-1,0,0,0][f]
                elif state == "hurt":
                    c.x,c.y = [-2,-2,-1,0][f],[1,2,1,0][f]
                elif state == "death":
                    c.y = 2*f
                lamp(c,f,state,arc)
            result.paste(c.img,(32*f,32*row))
    result.save(OUT/file,optimize=True)


# Each profile is a separate cel; metal slivers fall, arc filaments fork and collapse.
TONGUES = [
    [(12,14),(15,11),(19,13)], [(10,14),(14,10),(19,10),(22,13)],
    [(7,15),(13,9),(17,8),(22,11),(25,16)], [(5,16),(10,11),(17,7),(23,9),(27,14),(23,19)],
    [(5,19),(11,10),(16,8),(23,12),(27,16),(26,21)], [(6,20),(12,15),(19,12),(25,18),(28,22)],
    [(8,22),(13,17),(21,18),(26,23)], [(11,24),(16,22),(23,23)]
]
ARCS = [
    [(13,15),(16,13),(18,14)], [(9,15),(13,12),(16,14),(20,10),(23,12)],
    [(6,15),(10,13),(14,14),(17,10),(20,12),(26,8)], [(4,17),(9,13),(12,14),(15,9),(19,12),(23,9),(28,10)],
    [(4,18),(11,15),(16,17),(19,13),(22,16),(27,13),(30,14)], [(7,20),(13,16),(17,18),(23,15),(28,17)],
    [(10,20),(15,18),(21,20),(27,18)], [(13,22),(19,21),(24,22)]
]


def effects(arc, file):
    atlas=Image.new("RGBA",(256,32))
    for f,path in enumerate(ARCS if arc else TONGUES):
        c=Canvas()
        if arc and 1 <= f <= 5:
            c.line(path,SHADE,3)
            c.line(path,BLUE)
            c.line(path[2:4],PALE)
            x,y=path[3]
            c.line([(x,y),(x+1,y+4),(x+4,y+2),(x+6,y+5)],BLUE)
        elif arc:
            for x,y in path:
                c.dot(x,y,BLUE)
        else:
            for i,(x,y) in enumerate(path):
                if f in (1,2,3) and i % 2:
                    c.poly([(x-1,y),(x+1,y-2),(x+3,y-1),(x+1,y+2)],COPPER)
                    c.line([(x,y),(x+2,y-1)],RIM)
                else:
                    c.dot(x,y,BRASS if f < 6 else COPPER)
        atlas.paste(c.img,(32*f,0))
    atlas.save(OUT/file,optimize=True)


if __name__ == "__main__":
    sheet(False,"form.shutter_lamp.atlas.png")
    sheet(True,"form.arc_cage.atlas.png")
    effects(False,"fx.lamp_shutter.png")
    effects(True,"fx.lamp_crossfire.png")
