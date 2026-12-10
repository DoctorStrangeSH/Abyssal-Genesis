"""Small raster lanterns: a brass travelling case and an asymmetrical arc cage."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, IRON = "#22212b", "#43454e"
COPPER, BRASS, RIM = "#8b6150", "#b88964", "#dbb588"
SHADE, BLUE, PALE = "#465467", "#8caabf", "#c1d9e3"


# Pixel masks share the same ground anchor but deliberately not the same outline.
# The copper lantern has a roof/front/right panel in three values. On the arc
# lamp the dark gap between two isolated ceramic poles is part of the silhouette.
LANTERN = (
    "......iii",
    ".....iBBbi",
    ".....iB..i",
    "..iiiaAaiii",
    ".iAABBAabbaai",
    "iaBaBaBBbcbcci",
    ".iiBBBbbbcciIi",
    "..iAbiiiocciiI",
    "..iAifFfiIciI",
    "..iAiofFiIciI",
    "..iAioFfiIciI",
    "..iAifhfoIciI",
    "..iAifhfiIcIi",
    "..iAiFFfiIcIi",
    "..ibiiiibIcIi",
    "..icBbbaacIIi",
    ".iCBAABbbccIi",
    ".iiibbbccIii",
    "...iiiiii",
)
CORE = (
    "...........ii",
    "..........iPbi",
    ".......ii.iBi",
    "......iPbiBbi",
    "....iiPB.bi",
    "...iPBBii",
    "..iBPbi...iii",
    "..iBPbi..iFfbi",
    ".iPBBi..ifHFfi",
    ".ibBBi..ifFHfi",
    ".icbPi..ifFfi",
    "..icbbi..ifi..ii",
    "..icbBi......iBbi",
    "...iiBbi...iBBBi",
    "....iBbbi.iPBBi",
    ".....icIciBBbi",
    "......iIIccci",
    ".......iIcbi",
    "........iii",
)

BRASS_PIX = {"i":"#211b25","I":"#302b36","a":"#765044","b":"#9d7054","c":"#59424a",
             "A":"#cb965a","B":"#edc48b","C":"#bd8260",
             "o":"#503035","f":"#b95d3f","F":"#ec9b4e","h":"#ffe1a0"}
ARC_PIX = {"i":"#1d202c","I":"#303343","c":"#4d4750","b":"#707c8b","B":"#a1aabc",
           "P":"#d3d5cf","F":"#6ca8b7","f":"#3f697d","H":"#e7e7c7"}


def lamp(c, f, state, arc):
    cast = state == "role_skill"
    if arc:
        for dy,line in enumerate(CORE):
            # The upper crown bends when charged; the ceramic heel hangs beneath.
            dx=1 if (cast and 1 <= f <= 3 and dy <= 6) else 0
            for x,ch in enumerate(line):
                if ch != ".":
                    c.dot(7+x+dx,4+dy,ARC_PIX[ch])
        eye_x, eye_y = 17, 13
        if state=="idle" and f==5:
            c.dot(eye_x,eye_y,ARC_PIX["F"])
        if cast or state=="attack":
            electric=[
                [(16,12),(18,9)], [(16,12),(18,9),(20,9)], [(16,11),(18,8),(20,9),(22,7)],
                [(15,11),(17,9),(20,10),(24,8)], [(17,11),(20,10),(22,11)], [(17,12),(19,10)]
            ][f]
            c.line(electric,ARC_PIX["F"])
            x,y=electric[len(electric)//2]
            c.dot(x,y,ARC_PIX["H"])
        # Copper bindings contrast the cool enamel without outlining the whole thing.
        c.line([(10,15),(12,17)],"#956959")
        c.dot(19,19,"#a48264")
    else:
        shut = state=="closed_lamp" or (cast and f>=2)
        for dy,line in enumerate(LANTERN):
            for x,ch in enumerate(line):
                if ch==".":
                    continue
                if shut and ch in "ofFh":
                    ch=("a","b","a","A","c","b","a")[max(0,min(6,dy-8))]
                elif not shut and ch=="h" and f in (2,3) and state=="idle":
                    ch="F"
                c.dot(9+x,4+dy,BRASS_PIX[ch])
        if shut:
            c.line([(14,15),(17,14)],BRASS_PIX["C"])
            c.dot(17,16,BRASS_PIX["B"])
        elif state in ("idle","move"):
            c.dot(15+(f%2),14,BRASS_PIX["h"])
        # A visible little chain link, slightly off-centre, is part of its silhouette.
        c.dot(15,3,BRASS_PIX["i"])
        c.dot(16,3,BRASS_PIX["A"])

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
