"""Original 32 px mimic actors and 24×24 hand-keyed impact cels."""
from PIL import Image, ImageOps
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES

# Material ramps were chosen against the near-black catacomb floor.
# Both lids use a distinct front plane and an offset right plane, not a dome.
OAK_BACK = "#3c3031"
OAK_SIDE = "#594139"
OAK_FACE = "#77513d"
OAK_TOP = "#9c7150"
OAK_EDGE = "#b68a60"
BRASS = "#ae8959"
GLINT = "#d6b77f"
RUST = "#7b5947"
METAL_BACK = "#303941"
METAL_SIDE = "#424e54"
METAL_FACE = "#576569"
METAL_TOP = "#6c7d7a"
METAL_EDGE = "#889691"
CHIP = "#c0bdb0"
DEEP = "#161821"


def carry(c, gait, f, gilt):
    if not gait:
        return
    # Under the box, rather than arms on the outside: a pair of angular
    # root toes or an iron skid, planted on alternating visit frames.
    a = 1 if f in (2,3,6,7) else 0
    b = 1 - a
    if gilt:
        c.line([(10,22),(10,24-a),(8,25-a),(7,25-a)],DEEP,2)
        c.line([(20,22),(21,24-b),(23,24-b)],OAK_BACK,2)
        c.dot(9,24-a,OAK_SIDE)
        c.dot(21,24-b,OAK_FACE)
    else:
        c.line([(10,22),(10,24-a),(8,24-a)],DEEP,2)
        c.line([(21,21),(23,23-b),(25,23-b)],METAL_BACK,2)
        c.dot(9,24-a,METAL_EDGE)
        c.dot(24,23-b,METAL_EDGE)


def gilt_chest(c, gap, gait, f):
    carry(c,gait,f,True)
    # Grain breaks along dark planks, with a much darker unlit return panel.
    c.poly([(8,18),(14,15),(24,17),(25,19),(24,22),(20,25),(8,23)],OAK_BACK,DEEP)
    c.poly([(9,19),(18,20),(19,24),(9,23)],OAK_FACE)
    c.poly([(19,20),(24,17),(24,21),(20,24),(19,24)],OAK_SIDE)
    c.line([(9,21),(14,22),(18,22)],OAK_BACK)
    c.line([(10,21),(11,21)],RUST)
    c.line([(20,22),(23,20)],OAK_BACK)
    c.dot(10,22,OAK_TOP)
    c.dot(17,23,OAK_TOP)
    c.line([(10,19),(10,23)],BRASS)
    c.dot(10,21,GLINT)
    c.dot(11,24,OAK_SIDE)
    c.dot(19,24,BRASS)
    if gap:
        c.poly([(8,18-gap),(13,15-gap),(24,17-gap),(24,20),(19,22),(8,20)],DEEP)
        if gap >= 3:
            c.poly([(9,17),(12,16),(15,17),(13,19),(10,20)],OAK_BACK)
            c.line([(10,21),(15,22),(19,22)],"#bd8863")
            c.dot(13,20,"#bea785")
            c.dot(18,20,"#ceb181")
            c.dot(15,18,"#e4bc73")
            c.dot(16,18,"#a76d3e")
    # Hinge-side shifts less than the front lip when opening.
    hinge = (gap + 1)//2
    c.poly([(7,18-gap),(11,14-hinge),(16,13-hinge),(24,15-hinge),(24,18-hinge),
            (19,21-gap),(8,19-gap)],OAK_BACK,DEEP)
    c.poly([(8,17-gap),(12,14-hinge),(16,14-hinge),(23,15-hinge),
            (19,18-gap),(10,18-gap)],OAK_TOP)
    c.poly([(8,17-gap),(19,18-gap),(19,20-gap),(8,19-gap)],OAK_FACE)
    c.poly([(19,18-gap),(23,15-hinge),(23,17-hinge),(19,20-gap)],OAK_SIDE)
    c.line([(9,17-gap),(13,18-gap),(18,18-gap)],OAK_EDGE)
    c.line([(12,15-hinge),(15,16-hinge),(18,16-hinge)],OAK_FACE)
    c.line([(10,18-gap),(11,16-gap),(13,14-hinge)],BRASS)
    c.dot(11,16-gap,GLINT)
    c.line([(18,19-gap),(19,17-gap),(21,15-hinge)],BRASS)
    c.dot(21,15-hinge,GLINT)
    c.line([(14,15-hinge),(15,13-hinge),(17,13-hinge),(18,15-hinge)],DEEP)
    c.line([(15,13-hinge),(16,13-hinge),(17,14-hinge)],RUST)
    c.rect((14,19-gap),(16,21-gap),BRASS)
    c.dot(15,20-gap,DEEP)
    c.dot(14,19-gap,GLINT)


def iron_chest(c, gap, gait, f):
    carry(c,gait,f,False)
    # Rectangular silhouette, straight seam, inset lock and dark iron planes.
    # Preserve the 18px width and same footing; a tilted lid, not a rising dome.
    c.poly([(8,17),(14,14),(24,15),(25,17),(25,21),(21,25),(8,23)],METAL_BACK,DEEP)
    c.poly([(9,19),(20,21),(20,24),(9,22)],METAL_FACE)
    c.poly([(21,20),(24,17),(24,21),(21,24)],METAL_SIDE)
    c.line([(9,22),(14,23),(19,24)],METAL_EDGE)
    c.line([(21,23),(23,21),(24,20)],METAL_EDGE)
    c.line([(9,20),(9,22)],"#958269")
    c.dot(20,23,CHIP)
    if gap:
        c.poly([(8,16-gap),(14,13-gap),(24,15-gap),(24,21),(20,23),(8,21)],DEEP)
        if gap >= 3:
            c.poly([(9,20),(10,18),(11,19),(11,21)],METAL_EDGE)
            c.poly([(16,20),(17,18),(19,19),(18,22)],METAL_TOP)
            c.dot(10,19,CHIP)
            c.dot(17,19,CHIP)
            c.line([(21,21),(23,20),(21,19),(23,18),(22,17)],"#9a8065")
    hinge = (gap + 1)//2
    c.poly([(8,16-gap),(13,13-hinge),(24,14-hinge),(25,16-hinge),
            (25,18-hinge),(20,21-gap),(8,19-gap)],METAL_BACK,DEEP)
    c.poly([(9,16-gap),(13,14-hinge),(23,15-hinge),(20,17-gap)],METAL_TOP)
    c.line([(10,16-gap),(14,16-gap),(19,17-gap)],CHIP)
    c.poly([(9,17-gap),(19,18-gap),(19,20-gap),(9,18-gap)],METAL_FACE)
    c.poly([(20,18-gap),(24,15-hinge),(24,17-hinge),(20,20-gap)],METAL_SIDE)
    c.line([(10,18-gap),(10,16-gap),(13,14-hinge)],"#998b75")
    c.dot(11,16-gap,CHIP)
    c.line([(18,19-gap),(18,17-gap),(22,15-hinge)],METAL_EDGE)
    c.dot(22,16-hinge,CHIP)
    if gap >= 2:
        c.line([(10,18-gap),(10,20-gap),(12,19-gap)],METAL_EDGE)
        c.line([(16,19-gap),(16,21-gap),(18,20-gap)],METAL_EDGE)
    else:
        c.rect((13,18-gap),(16,21-gap),"#584b3e")
        c.line([(13,18-gap),(16,18-gap)],"#c2a171")
        c.dot(14,19-gap,"#c0ab82")
        c.dot(15,20-gap,DEEP)


def actor(c, state, f, gilt):
    gap = 0
    if state == "death":
        if f >= 3:
            shades = (OAK_BACK, OAK_FACE, BRASS) if gilt else (METAL_BACK, METAL_FACE, METAL_EDGE)
            for i, (x, y) in enumerate([(10,23),(15,24),(20,22),(22,24)]):
                if f + i < 8:
                    c.poly([(x-2,y),(x,y-2),(x+2,y-1),(x+1,y+1),(x-2,y+1)],shades[1],INK)
                    c.dot(x,y-1,shades[2])
            return
        c.y = min(f, 1)
    if state == "idle":
        gap = (1,1,2,2,1,1)[f]
    elif state == "move":
        gap = (1,2,2,1,1,2,2,1)[f]
        c.y = (0,0,-1,-1,0,0,-1,-1)[f]
    elif state == "hurt":
        c.x = (-2,-1,-1,0)[f]
        gap = (2,1,0,0)[f]
    elif state == "attack":
        gap = (0,2,5,3,0,1)[f] if gilt else (0,3,6,1,0,0)[f]
        c.x = (-1,-1,0,1,1,0)[f] if gilt else (-1,-1,0,2,1,0)[f]
    elif state == "role_skill":
        gap = (0,2,5,4,2,0)[f] if gilt else (1,3,6,1,0,1)[f]
        c.x = (0,-1,0,1,1,0)[f] if gilt else (-1,-1,0,2,1,0)[f]
    if gilt:
        gilt_chest(c,gap,state == "move",f)
    else:
        iron_chest(c,gap,state == "move",f)


# Five different silhouettes each; the gold turns end-on before fragmenting,
# while the clamp closes from top and bottom and sheds cold steel chips.
LURE = [
    [("dark",[(10,11),(12,9),(14,10),(14,12),(12,14),(10,13)]),("main",[(11,11),(12,10),(13,10),(13,12),(12,13),(11,12)]),("lit",[(11,11),(12,10),(12,11)])],
    [("main",[(10,13),(12,9),(13,9),(12,12),(11,14)]),("lit",[(11,12),(12,10),(12,11)])],
    [("dark",[(10,10),(13,9),(15,11),(14,13),(11,14),(10,13)]),("main",[(11,11),(13,10),(14,11),(13,13),(11,13)]),("lit",[(11,11),(13,10),(12,12)]),("main",[(16,9),(17,8),(17,9)])],
    [("main",[(11,11),(13,10),(13,12),(12,13)]),("lit",[(11,11),(12,10),(12,11)]),("main",[(15,13),(17,12),(16,14)]),("dark",[(8,12),(9,11),(9,13)])],
    [("dark",[(8,13),(10,12),(9,14)]),("main",[(16,9),(17,8),(16,10)]),("dark",[(17,14),(18,13),(18,14)])],
]
SNAP = [
    [("dark",[(5,8),(10,6),(17,7),(18,9),(15,10),(15,8),(10,9),(8,10)]),("main",[(7,8),(11,7),(16,8),(14,9),(10,8)]),("main",[(8,15),(10,14),(13,15),(16,14),(17,16),(12,17)])],
    [("dark",[(5,9),(10,7),(18,8),(19,11),(16,12),(15,9),(13,11),(11,10),(8,12)]),("main",[(7,9),(11,8),(16,9),(14,10),(12,9),(8,10)]),("lit",[(8,9),(11,8),(12,8)]),("main",[(7,14),(10,13),(12,15),(15,13),(18,14),(16,16),(9,16)])],
    [("dark",[(5,10),(10,8),(17,9),(19,11),(18,13),(13,15),(7,14),(5,12)]),("main",[(7,10),(11,9),(16,10),(17,11),(14,13),(8,13)]),("lit",[(8,11),(11,10),(15,10),(13,12),(9,12)]),("lit",[(18,7),(20,6),(19,8)]),("main",[(4,14),(6,13),(5,15)])],
    [("main",[(8,11),(11,10),(14,11),(14,12),(11,13),(9,12)]),("lit",[(9,11),(12,10),(11,12)]),("main",[(15,13),(17,12),(18,14)]),("dark",[(5,8),(7,7),(6,9)])],
    [("dark",[(6,10),(8,9),(8,11)]),("dark",[(9,14),(12,13),(11,15)]),("main",[(16,12),(18,11),(17,13)])],
]


def effect(id, shapes, palette):
    sheet = Image.new("RGBA",(120,48))
    for f, shape in enumerate(shapes):
        c=Canvas((24,24))
        for shade, pts in shape:
            c.poly(pts,palette[shade])
        sheet.paste(c.img,(24*f,0))
        sheet.paste(ImageOps.mirror(c.img),(24*f,24))
    sheet.save(OUT/f"fx.{id}.png",optimize=True)


if __name__=="__main__":
    for key,gilt in [("form.gilt_decoy",True),("form.iron_snapper",False)]:
        sheet=Image.new("RGBA",(256,224))
        for row,(state,count) in enumerate({**FRAMES,"disguise":1}.items()):
            for f in range(count):
                c=Canvas()
                actor(c,state,f,gilt)
                sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png",optimize=True)
    effect("mimic_lure",LURE,{"dark":"#714939","main":"#c88a51","lit":"#fae0a1"})
    effect("mimic_snap",SNAP,{"dark":"#2c5359","main":"#73a7a4","lit":"#d4ebd0"})
