"""Original 32 px mimic actors and 24×24 hand-keyed impact cels."""
from PIL import Image, ImageOps
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES

GOLD = ("#3b2a34", "#794b3d", "#aa7348", "#ceaa67", "#f0d093")
IRON = ("#202c38", "#475965", "#637e84", "#8dafa9", "#bbe1ce")


def actor(c, state, f, gilt):
    dark, side, face, edge, light = GOLD if gilt else IRON
    jaw = 0
    if state == "death":
        if f >= 3:
            for i, (x, y) in enumerate([(7, 23),(13, 24),(19, 22),(23, 24)]):
                if f + i < 8:
                    c.poly([(x-2,y),(x,y-2),(x+3,y-1),(x+1,y+1),(x-2,y+1)],side,INK)
                    c.dot(x,y-1,edge)
            return
        c.y = f
    if state == "move":
        jaw = (2,3,3,2,2,4,3,2)[f]
        c.y = (0,-1,-2,-1,0,-1,-2,-1)[f]
        for x, lift in ((7, int(f in (1, 2))), (21, int(f in (5, 6)))):
            c.poly([(x,21),(x+5,22),(x+3,25-lift),(x-1,25-lift)],dark,INK)
            c.dot(x+1,24-lift,edge)
    elif state == "idle":
        jaw = (1,1,2,3,2,1)[f]
    elif state == "hurt":
        c.x = (-2,-2,-1,0)[f]
        c.y = (0,1,1,0)[f]
        jaw = (3,1,0,1)[f]
    elif state == "attack":
        jaw = (2,4,7,5,0,2)[f] if gilt else (2,6,9,1,0,2)[f]
        c.x = (-1,-2,-1,2,2,0)[f] if gilt else (-2,-2,0,3,1,0)[f]
    elif state == "role_skill":
        jaw = (2,4,6,5,4,2)[f] if gilt else (3,7,9,1,2,3)[f]
        c.x = (0,-1,-1,1,1,0)[f] if gilt else (-2,-2,0,3,2,0)[f]
    if state == "disguise":
        c.y = 1

    c.poly([(5,16),(22,15),(26,18),(26,22),(23,25),(7,25),(4,22)],side,INK)
    c.poly([(6,18),(22,17),(25,19),(25,22),(22,24),(7,24),(5,22)],face)
    c.poly([(21,18),(25,18),(25,22),(22,24),(21,24)],dark)
    c.line([(6,23),(21,23)],edge)
    if gilt:
        c.line([(7,18),(7,24),(9,24)],edge)
        c.line([(19,18),(19,24),(21,23)],edge)
        c.line([(10,21),(17,21)],side)
    else:
        c.poly([(5,20),(9,18),(11,19),(10,22),(7,23)],dark)
        c.poly([(22,19),(25,19),(24,22),(22,24),(18,24)],edge)
        for x in (9,13,17,23):
            c.dot(x,23 if x==23 else 22,light)
    if jaw:
        c.poly([(6,16-jaw),(22,15-jaw),(25,17-jaw),(25,18),(22,21),(8,21),(6,19)],INK)
        c.line([(10,19),(20,19),(23,18)],"#91464e" if gilt else "#406f6e",2)
        for x in ((10,14,18,22) if gilt else (9,12,15,18,21)):
            top = 16-jaw
            if jaw > 2:
                c.line([(x,top),(x+1,top+2+int(not gilt))],light)
            c.dot(x+1,19,edge)
        c.dot(18,18,"#ffe5ad" if gilt else "#beffda")
        c.dot(20,18,"#ffe5ad" if gilt else "#beffda")
    if gilt:
        c.poly([(4,16-jaw),(6,12-jaw),(10,9-jaw),(18,8-jaw),(23,10-jaw),
                (26,14-jaw),(24,17-jaw),(7,18-jaw)],face,INK)
        c.poly([(6,14-jaw),(9,11-jaw),(12,10-jaw),(19,9-jaw),(23,11-jaw),
                (20,13-jaw),(9,16-jaw)],"#9a6249")
        c.line([(5,16-jaw),(8,13-jaw),(12,10-jaw),(18,9-jaw),(24,12-jaw)],edge)
        c.line([(7,17-jaw),(15,16-jaw),(23,15-jaw)],edge,2)
        c.dot(8,15-jaw,light)
        c.poly([(13,14-jaw),(15,13-jaw),(17,15-jaw),(17,18-jaw),(15,19-jaw),(13,18-jaw)],edge,INK)
        c.dot(15,16-jaw,INK)
        c.dot(15,15-jaw,light)
    else:
        c.poly([(4,16-jaw),(5,12-jaw),(11,10-jaw),(15,10-jaw),(19,11-jaw),(25,11-jaw),
                (26,14-jaw),(24,17-jaw),(8,18-jaw)],side,INK)
        c.poly([(6,13-jaw),(11,11-jaw),(17,12-jaw),(24,12-jaw),(22,14-jaw),(8,16-jaw)],face)
        c.line([(5,15-jaw),(8,13-jaw),(12,12-jaw),(18,13-jaw),(24,12-jaw)],edge)
        c.line([(8,17-jaw),(13,16-jaw),(22,16-jaw),(25,14-jaw)],edge,2)
        c.line([(9,14-jaw),(9,17-jaw)],dark)
        c.line([(19,13-jaw),(19,16-jaw)],dark)
        c.rect((14,15-jaw),(16,17-jaw),dark)
        c.dot(15,16-jaw,light)
        for x,y in [(8,16),(12,16),(20,15),(23,15)]:
            c.dot(x,y-jaw,light)


# Five different silhouettes each; the gold turns end-on before fragmenting,
# while the clamp closes from top and bottom and sheds cold steel chips.
LURE = [
    [("dark",[(8,11),(11,7),(15,7),(17,10),(16,14),(12,16),(8,14)]),("main",[(9,11),(12,8),(15,8),(16,10),(14,14),(11,15),(9,13)]),("lit",[(10,11),(12,9),(14,9),(12,11)])],
    [("dark",[(8,11),(13,6),(15,6),(14,10),(10,16),(8,16)]),("main",[(9,12),(12,8),(14,7),(13,10),(10,14)]),("lit",[(10,11),(13,8),(12,10)])],
    [("dark",[(10,7),(15,7),(17,10),(16,14),(11,17),(7,14),(7,10)]),("main",[(10,8),(14,8),(16,10),(15,13),(11,16),(8,13),(8,10)]),("lit",[(9,10),(11,9),(14,9),(12,11),(10,13)]),("main",[(17,7),(20,6),(19,8)]),("main",[(4,14),(7,13),(6,15)])],
    [("main",[(9,11),(12,8),(14,8),(13,12),(10,14)]),("lit",[(10,10),(13,8),(12,10)]),("main",[(16,13),(18,11),(18,14),(16,15)]),("main",[(4,12),(7,11),(6,13)]),("dark",[(20,7),(22,6),(21,8)])],
    [("dark",[(6,15),(9,14),(8,16)]),("main",[(17,9),(19,8),(18,10)]),("dark",[(20,16),(22,15),(22,17)])],
]
SNAP = [
    [("dark",[(2,5),(10,2),(20,5),(21,8),(16,10),(16,7),(12,7),(10,9),(8,7),(4,8)]),("main",[(4,5),(10,3),(18,5),(15,6),(10,5),(5,7)]),("main",[(5,18),(8,16),(12,17),(15,16),(19,18),(13,20),(8,20)])],
    [("dark",[(2,7),(11,4),(20,6),(22,10),(20,11),(18,8),(15,11),(14,9),(11,10),(10,12),(7,10),(4,11)]),("main",[(4,7),(11,5),(18,6),(19,8),(16,8),(15,10),(13,8),(9,10),(7,8)]),("lit",[(5,7),(10,6),(13,6),(8,8)]),("main",[(4,16),(7,15),(10,17),(14,15),(17,17),(20,15),(21,17),(16,19),(6,19)]),("lit",[(10,17),(14,16),(16,17)])],
    [("dark",[(2,10),(9,7),(16,8),(22,11),(22,13),(16,16),(7,16),(2,13)]),("main",[(4,10),(10,8),(16,9),(20,11),(18,13),(14,14),(6,14)]),("lit",[(6,10),(10,9),(14,10),(17,10),(14,12),(9,12),(6,13)]),("lit",[(19,6),(22,5),(21,7)]),("main",[(1,15),(4,14),(3,16)])],
    [("main",[(5,11),(10,9),(14,10),(15,12),(10,14),(6,13)]),("lit",[(7,11),(12,10),(10,12)]),("main",[(16,14),(19,14),(20,16)]),("main",[(2,6),(5,5),(4,7)]),("dark",[(20,8),(22,7),(21,9)])],
    [("dark",[(3,9),(5,8),(5,10)]),("dark",[(7,15),(12,14),(10,16)]),("main",[(19,12),(21,11),(20,13)])],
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
