"""Original 32 px mimic actors and 24×24 hand-keyed impact cels."""
from PIL import Image, ImageOps
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES

# The disguise is a low three-quarter prop. The tray stays grounded while
# the lid opens along its hinge; only legs reach outside the furniture form.
BRASS = "#bb8b52"
GLINT = "#e3c28a"
WARM = "#825237"
QUIET = "#513533"
IRON_DARK = "#2c3742"
IRON_BODY = "#465762"
IRON_EDGE = "#728890"
IRON_LIT = "#a3bbb6"


def gilt_chest(c, gap, gait, f):
    if gait:
        h = f in (1, 2, 5, 6)
        c.line([(12,23),(10,24-int(h)),(8,25-int(h))],INK,2)
        c.line([(20,22),(21,24),(24,24)],INK,2)
        c.dot(10,24-int(h),QUIET)
        c.dot(22,24,WARM)
    c.poly([(9,20),(14,18),(23,19),(23,23),(19,25),(10,24)],QUIET,INK)
    c.poly([(10,21),(18,21),(18,24),(10,23)],WARM)
    c.poly([(19,21),(22,20),(22,23),(19,24)],"#674a38")
    c.line([(10,23),(14,24),(18,24)],"#8e6040")
    c.dot(11,22,"#a16d47")
    c.line([(11,21),(11,24)],"#9a714d")
    c.dot(12,23,"#604739")
    c.dot(17,23,BRASS)
    if gap:
        c.poly([(9,19-gap),(18,20-gap),(23,17-gap),(23,21),(19,23),(10,22)],INK)
        if gap >= 3:
            c.dot(14,21,"#a77649")
            c.dot(16,21,"#e1bf80")
            c.line([(17,20-gap),(17,22-gap)],"#d2b88a")
            c.dot(12,21-gap,"#b5a080")
    c.poly([(8,20-gap),(9,17-gap),(11,15-gap),(17,14-gap),(21,15-gap),
            (24,17-gap),(23,19-gap),(19,22-gap),(9,21-gap)],WARM,INK)
    c.poly([(9,18-gap),(11,16-gap),(17,15-gap),(20,16-gap),(17,18-gap),(10,19-gap)],"#9a6442")
    c.poly([(18,19-gap),(22,16-gap),(23,17-gap),(22,19-gap),(19,21-gap)],"#634634")
    c.line([(9,17-gap),(12,15-gap),(17,14-gap),(20,15-gap)],"#a27850")
    c.line([(12,16-gap),(12,17-gap),(11,18-gap),(11,19-gap)],"#c18e57")
    c.line([(18,15-gap),(16,17-gap),(16,18-gap)],"#a87b4c")
    c.dot(17,18-gap,"#9f5e3b")
    c.line([(10,20-gap),(13,20-gap),(18,21-gap),(22,18-gap)],BRASS)
    c.dot(12,20-gap,GLINT)
    c.rect((14,20-gap),(16,22-gap),BRASS)
    c.dot(15,21-gap,"#2a2530")
    c.dot(14,20-gap,GLINT)


def iron_chest(c, gap, gait, f):
    if gait:
        h = f in (2, 3, 6, 7)
        c.line([(13,22),(10,23),(9,25-int(h))],INK,2)
        c.line([(21,21),(22,23-int(not h)),(25,23-int(not h))],INK,2)
        c.dot(10,24-int(h),IRON_BODY)
        c.dot(23,23-int(not h),IRON_EDGE)
    c.poly([(8,20),(14,18),(23,17),(25,19),(24,22),(21,24),(12,25),(8,23)],IRON_DARK,INK)
    c.poly([(9,21),(12,22),(21,20),(24,19),(23,22),(20,23),(12,24),(9,23)],IRON_BODY)
    c.line([(12,23),(18,22),(22,21)],IRON_EDGE)
    c.dot(12,22,IRON_LIT)
    c.dot(21,21,IRON_LIT)
    c.dot(10,22,"#8a6e57")
    if gap:
        c.poly([(8,20-gap),(13,20-gap),(24,17-gap),(24,21),(20,23),(13,24),(9,22)],INK)
        if gap > 2:
            c.line([(10,20),(16,21),(21,19)],"#566a68")
            c.dot(17,20,"#c5c6a9")
            c.dot(19,19,"#a5be9a")
            c.line([(14,20-gap),(15,22-gap)],IRON_LIT)
            c.dot(19,20-gap,IRON_LIT)
            c.line([(21,20),(23,19),(21,18),(23,17),(22,16)],"#647271")
    c.poly([(8,19-gap),(10,16-gap),(16,14-gap),(22,14-gap),(25,16-gap),
            (25,18-gap),(21,21-gap),(13,22-gap),(8,21-gap)],IRON_DARK,INK)
    c.poly([(9,19-gap),(11,17-gap),(16,15-gap),(21,15-gap),(24,16-gap),
            (21,18-gap),(13,20-gap)],IRON_BODY)
    c.line([(10,18-gap),(14,16-gap),(18,15-gap),(22,15-gap)],IRON_EDGE)
    c.line([(12,21-gap),(18,20-gap),(22,18-gap),(24,17-gap)],IRON_EDGE)
    c.dot(12,20-gap,IRON_LIT)
    c.dot(13,18-gap,"#8f7664")
    c.dot(21,18-gap,IRON_LIT)
    c.line([(19,16-gap),(19,18-gap)],"#293f4c")
    c.rect((16,20-gap),(17,21-gap),"#263238")
    c.dot(16,20-gap,"#99a794")


def actor(c, state, f, gilt):
    gap = 0
    if state == "death":
        if f >= 3:
            shades = (QUIET, WARM, BRASS) if gilt else (IRON_DARK, IRON_BODY, IRON_EDGE)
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
