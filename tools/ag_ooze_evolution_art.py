"""Eight native-scale pixel creatures in 32px cells, anchored at row 25.

Run this file to regenerate all evolution PNGs (Pillow). The separate family
entry points can still regenerate their smaller pairs. No engine state or
animation timing is changed by the atlas.
"""
from PIL import Image
from ag_obsidian_art import Canvas, OUT

FRAMES = {"idle": 6, "move": 8, "attack": 6, "hurt": 4, "death": 6, "role_skill": 6}

# Each chassis travels differently. (x translation, dorsal height, width)
MOVE = {
    "ember": [(-1,0,0),(-1,-1,0),(0,-2,-1),(1,-1,0),(2,0,0),(2,1,1),(1,1,1),(0,0,0)],
    "frost": [(-1,0,0),(-1,0,0),(0,-1,0),(0,-1,0),(1,0,0),(1,0,1),(1,0,0),(0,0,0)],
    "corrosive": [(-1,1,1),(-1,-1,0),(0,-1,-1),(1,0,0),(1,1,2),(1,2,2),(0,1,1),(0,0,1)],
    "storm": [(-1,0,0),(0,-2,-1),(1,-3,-1),(2,-2,0),(2,0,1),(1,1,1),(0,0,0),(-1,0,0)],
    "bastion": [(-1,0,0),(-1,0,0),(-1,1,0),(0,1,0),(1,0,0),(1,0,0),(1,1,0),(0,0,0)],
    "spore": [(-1,0,0),(-1,-1,0),(0,-2,0),(0,-1,0),(1,0,1),(2,1,1),(1,0,1),(0,0,0)],
    "prism": [(-1,0,0),(-1,-1,0),(0,-1,0),(0,-1,0),(1,-1,0),(1,0,0),(1,0,0),(0,0,0)],
    "shade": [(-2,1,2),(-2,2,1),(0,1,2),(1,0,1),(2,0,2),(2,1,2),(1,1,2),(0,1,1)],
}

# Attack/cast use individualized key shapes, not a rescaled idle picture.
CAST = {
    "ember": [(-1,0,0),(-1,-1,0),(0,-2,0),(0,0,2),(0,2,2),(0,0,0)],
    "frost": [(0,0,0),(0,-1,0),(0,-2,0),(0,-2,1),(0,0,0),(0,0,0)],
    "corrosive": [(-1,1,0),(-1,-1,0),(0,-2,0),(0,1,2),(1,1,1),(0,0,0)],
    "storm": [(-1,0,0),(0,-2,0),(0,-3,0),(0,-2,0),(1,0,0),(0,0,0)],
    "bastion": [(0,0,0),(0,1,0),(0,1,2),(0,1,2),(0,0,1),(0,0,0)],
    "spore": [(0,0,0),(0,1,0),(0,-1,0),(0,-1,1),(0,1,1),(0,0,0)],
    "prism": [(0,0,0),(0,-1,0),(0,-2,0),(0,-2,0),(0,-1,0),(0,0,0)],
    "shade": [(-1,1,0),(-1,1,1),(1,-1,1),(1,1,2),(0,2,2),(0,1,1)],
}

TINTS = {
    "ember": ("#593b35", "#cd8858"), "frost": ("#536b76", "#b8c5c6"),
    "corrosive": ("#53603a", "#aaa362"), "storm": ("#5b5369", "#c6a674"),
    "bastion": ("#5b685f", "#9aa28f"), "spore": ("#6d5458", "#b79480"),
    "prism": ("#587779", "#bcb19e"), "shade": ("#483c56", "#927e99"),
}


def motion(form, state, f):
    if state == "move":
        return MOVE[form][f]
    if state == "role_skill":
        return CAST[form][f]
    if state == "attack":
        if form == "bastion":
            return [(0,0,0),(-1,1,0),(-1,1,0),(2,1,1),(1,1,0),(0,0,0)][f]
        if form == "shade":
            return [(-1,1,1),(-2,1,2),(0,-1,0),(2,1,2),(2,2,2),(0,1,1)][f]
        return [(-1,0,0),(-2,-1,-1),(0,-1,0),(1,0,1),(1,1,1),(0,0,0)][f]
    if state == "hurt":
        return [(-2,1,0),(-1,2,1),(-1,1,0),(0,0,0)][f]
    if state == "death":
        return (0, f * 2, min(f, 2))
    peak = -1 if f in (2, 3) else 0
    return (0, 0 if form == "bastion" else peak, 0)




# Geometry is drawn directly on the 24px native field (not a resized bitmap).
# The brightest pigment occurs where a facet actually turns toward the light.
EDGE = "#181821"


def ember(c,y,w,f,flash,state):
    # The gel travels through the body while the foot drags on the floor.
    # Rear and front crests peak a beat apart; the trapped ember follows.
    if state == "move":
        rear, front = [(0,1),(-1,1),(-1,0),(0,-1),(1,-1),(1,0),(0,1),(0,0)][f]
    elif state == "attack":
        rear, front = [(0,0),(-1,1),(-1,0),(1,-1),(1,0),(0,0)][f]
    elif state == "idle":
        rear, front = [(0,0),(-1,0),(-1,1),(0,1),(1,0),(0,0)][f]
    else:
        rear, front = (0,0)
    rear += y
    front += y
    left = 2 if w > 0 else 3
    right = 21 if w > 0 else 20
    # Muted deep-red shell and a directional reflected rim. The brown-red
    # return edge is translucent; the dark border keeps it on light tiles.
    c.poly([(left,17),(left+1,15),(7,14+rear),(8,11+rear),(10,9+rear),
            (13,8+rear),(16,9+front),(18,10+front),(19,13+front),
            (right,15),(right+1,17),(right-1,18),(6,18)],"#682b39","#221723")
    c.poly([(left+2,17),(7,15+rear),(9,12+rear),(10,10+rear),(13,9+rear),
            (15,10+front),(16,12+front),(18,12+front),(20,15),(19,17),
            (16,18),(8,18)],"#a34a44")
    c.poly([(5,16),(8,14+rear),(9,11+rear),(12,9+rear),(15,10+front),
            (14,12+front),(11,12+rear),(9,14+rear),(8,16)],"#cb6d54")
    c.line([(8,13+rear),(9,11+rear),(11,10+rear),(13,10+rear)],"#e5a181")
    c.dot(10,12+rear,"#eeb48d")
    # Glowing seed lags behind the surface and rises when the skill charges.
    seed_x = [10,10,11,12,12,11,10,10][f]
    seed_y = min(16, 15 + y // 2) - int(flash)
    c.poly([(seed_x-3,16),(seed_x-2,seed_y),(seed_x,seed_y-2),
            (seed_x+2,seed_y),(seed_x+2,16),(seed_x,17)],"#c75c3d")
    c.line([(seed_x-1,seed_y+1),(seed_x,seed_y),(seed_x+1,seed_y+1)],"#f0ae6a")
    c.dot(seed_x,seed_y-1,"#f2c186" if not flash else "#ffe1a0")
    c.line([(7,17),(9,17),(12,18),(16,17),(18,17)], (211,105,73,170))
    # A two-pixel glint rather than white saucer eyes; the farther eye sits
    # one pixel higher. Eyelids stay readable at the game's native zoom.
    hinge = min(15, 13 + front)
    if state == "idle" and f == 5 or state == "hurt" and f < 2:
        c.line([(14,hinge),(15,hinge)],"#492333")
        c.line([(18,hinge-1),(19,hinge-1)],"#492333")
    else:
        c.rect((14,hinge),(15,hinge+1),"#3c2230")
        c.rect((18,hinge-1),(19,hinge),"#3c2230")
        c.dot(15,hinge,"#f4cb9c")
        c.dot(19,hinge-1,"#f4cb9c")
    if flash:
        c.dot(11,7+rear,"#e39b69")
        c.dot(14,6+rear,"#efa971")
        c.dot(21,9+front,"#c97857")


def frost(c,y,w,f,flash):
    c.poly([(2,17),(5,15),(8,15+y),(11,13+y),(15,14+y),(18,13+y),
            (21,16),(20,18),(5,18)],"#35454c",EDGE)
    # Three overlapping blades, staggered rather than symmetrical.
    for x,z,h,width in [(6,14,4,3),(10,14,8,4),(16,15,6,4)]:
        a=(x+1,z-h+y); b=(x+width,z-1+y); d=(x+1,z+2+y)
        c.poly([a,b,d,(x-1,z+y)],"#688790",EDGE)
        c.line([a,(x,z-1+y),(x+1,z+y)],"#aac2c3")
        c.line([(x+2,z-2+y),b,d],"#48626f")
    c.line([(5,17),(9,16),(12,17),(17,16),(19,17)],"#76959b")
    if flash:
        c.line([(8,11+y),(10,9+y),(11,6+y)],"#d4ded0")
        c.dot(15,5+y,"#a4ced0"); c.dot(21,11+y,"#74a4b1")


def corrosive(c,y,w,f,flash):
    c.poly([(1,17),(5,15),(8,13+y),(10,11+y),(14,12+y),(17,10+y),(20,12+y),
            (20+w//2,14),(22,16),(20,18),(7,18)],"#343c30",EDGE)
    c.poly([(4,16),(9,14+y),(12,15+y),(15,13+y),(19,14),(20,16),(16,17),(8,17)],"#5b6840")
    c.poly([(9,14+y),(10,12+y),(12,12+y),(13,13+y),(11,14+y)],"#a19960")
    c.poly([(15,13+y),(17,11+y),(19,12+y),(19,13+y),(16,14+y)],"#75814d")
    c.line([(6,17),(9,16),(11,16)],"#8f9050")
    c.dot(17,13+y,"#b2a46e"); c.dot(15,16,"#958f54")
    if flash:
        c.line([(16,16),(18,15),(20,15),(21,16)],"#c3bf6c")
        c.dot(20,9+y,"#b6b26a"); c.dot(22,12+y,"#8ba85c")


def storm(c,y,w,f,flash):
    c.poly([(3,17),(6,15),(8,15+y),(10,13+y),(14,14+y),(17,13+y),(20,16),
            (21,17),(18,18),(6,18)],"#47414c",EDGE)
    c.line([(6,16),(9,16),(11,15+y),(14,16),(18,15),(20,16)],"#776678")
    # Two suspension points, with warm contact sparks and cool serpentine rock.
    c.poly([(6,10+y),(7,7+y),(9,6+y),(10,8+y),(10,10+y),(8,11+y)],"#6b6271",EDGE)
    c.poly([(14,11+y),(14,8+y),(17,6+y),(19,7+y),(18,9+y),(15,12+y)],"#716477",EDGE)
    c.line([(7,9+y),(8,7+y),(9,8+y)],"#a494a0")
    c.line([(15,9+y),(17,7+y),(18,7+y)],"#ab9c99")
    c.line([(9,9+y),(11,9+y),(12,8+y+f%2),(12,10+y),(15,9+y)],"#e1ba7e" if flash else "#a78768")
    if flash:
        c.line([(8,8+y),(11,5+y),(12,5+y)],"#c3a484")
        c.dot(18,4+y,"#d8bd9b"); c.dot(20,9+y,"#b2a0a9")


def bastion(c,y,w,f,flash):
    c.poly([(2,17),(4,14+y),(6,12+y),(8,12+y),(9,8+y),(14,8+y),(16,10+y),(19,9+y),
            (21,11+y),(21+w//2,15),(20,18),(6,18)],"#3d4544",EDGE)
    c.poly([(4,15),(6,13+y),(8,13+y),(9,15+y),(8,17),(5,17)],"#657168",EDGE)
    c.poly([(8,13+y),(10,9+y),(14,9+y),(16,11+y),(14,14+y),(10,16+y)],"#748078",EDGE)
    c.line([(10,11+y),(11,10+y),(13,10+y)],"#a1a696")
    c.poly([(15,13+y),(17,11+y),(19,10+y),(21,12+y),(20,15),(17,17),(14,16)],"#626d66",EDGE)
    c.line([(17,12+y),(19,11+y),(20,12+y)],"#9a9d8b")
    c.line([(8,17),(12,16),(14,17)],"#526962")
    if flash:
        c.line([(4,12+y),(7,10+y),(9,7+y),(14,7+y),(16,9+y)],"#a9b5a3")
        c.line([(17,8+y),(20,8+y),(22,11+y)],"#c1c4a4")


def spore(c,y,w,f,flash):
    c.poly([(3,17),(6,15),(9,14+y),(12,14+y),(15,13+y),(18,14+y),
            (21,16),(20,18),(7,18)],"#494143",EDGE)
    c.line([(7,16),(10,15+y),(13,16),(17,15+y),(19,16)],"#816467")
    c.poly([(10,16),(11,10+y),(13,9+y),(14,12+y),(13,15)],"#897772",EDGE)
    # Thin, tilted bracket fungus; keep the outer lip broken and the gills dark.
    c.poly([(5,11+y),(6,8+y),(9,6+y),(13,6+y),(15,7+y),(18,10+y),(15,12+y),
            (11,11+y),(8,12+y)],"#937065",EDGE)
    c.line([(7,9+y),(9,7+y),(12,7+y),(14,8+y)],"#bd977e")
    c.line([(7,10+y),(9,10+y),(11,9+y),(14,10+y),(16,10+y)],"#644c51")
    c.poly([(16,13+y),(17,11+y),(19,11+y),(20,12+y),(19,14+y)],"#86685e",EDGE)
    c.dot(18,12+y,"#ad8b70")
    if flash:
        for x,z in [(7,6),(10,4),(15,5),(21,9)]:
            c.dot(x,z+y,"#c4a075")


def prism(c,y,w,f,flash):
    c.poly([(3,17),(6,15),(9,15+y),(11,13+y),(14,14+y),(17,13+y),(20,15),
            (21,17),(18,18),(7,18)],"#3d4d52",EDGE)
    c.line([(7,16),(10,16),(12,15+y),(14,16),(17,15+y),(19,16)],"#677e7f")
    c.poly([(8,12+y),(10,9+y),(17,4+y),(19,6+y),(17,11+y),(12,14+y)],"#799896",EDGE)
    c.poly([(9,12+y),(11,10+y),(17,5+y),(16,8+y),(12,12+y)],"#c2b9a2")
    c.poly([(12,13+y),(16,9+y),(18,7+y),(17,10+y)],"#878394")
    c.line([(10,12+y),(13,10+y),(16,8+y)],"#d7cfb2")
    if flash:
        c.line([(12,9+y),(14,7+y),(18,5+y)],"#e0ceaa")
        c.dot(7,8+y,"#9eb1a6"); c.dot(20,8+y,"#b39caf")


def shade(c,y,w,f,flash):
    c.poly([(1,17),(5,17),(7,15+y),(10,15+y),(12,13+y),(14,12+y),(16,12+y),
            (18,14+y),(20+w//2,15),(22,17),(18,18),(6,18)],"#332c42",EDGE)
    c.poly([(4,17),(8,16+y),(10,16+y),(14,13+y),(16,13+y),(19,15+y),(20,17),(15,17),(12,16+y)],
           "#594962")
    c.line([(6,17),(9,16+y),(11,16+y),(14,13+y),(16,13+y),(18,14+y)],"#82708c")
    c.line([(14,16),(17,15+y),(19,16)],"#40384d")
    if flash:
        c.line([(3,15+y),(6,15+y),(8,13+y),(11,13+y)],"#a18ca4")
        c.dot(20,12+y,"#8c7898"); c.dot(21,10+y,"#685e84")


DRAW = {fn.__name__: fn for fn in (ember, frost, corrosive, storm, bastion, spore, prism, shade)}


def remnant(c, form, f):
    dark, light = TINTS[form]
    if form in ("frost", "prism", "bastion"):
        # Shards scatter, rather than leaving a flattened body of glass.
        for i, (x, y) in enumerate([(5,17),(9,16),(14,17),(18,16)]):
            if i + f < 8:
                c.poly([(x-2,y),(x,y-3),(x+3,y),(x+1,y+1)],dark,EDGE)
                c.dot(x,y-2,light)
    else:
        c.poly([(3,17),(7,16),(9,17),(13,16),(17,17),(20,16),(19,18),(5,18)],dark,EDGE)
        c.line([(6,17),(9,17),(13,17),(16,17)],light)
        for i, (x, y) in enumerate([(6,14),(10,13),(15,14),(18,13)]):
            if i + f < 8:
                c.dot(x,y-(f-3),light)


def render_atlases(forms=DRAW):
    for form in forms:
        sheet = Image.new("RGBA", (256, 192))
        for row, (state, count) in enumerate(FRAMES.items()):
            for f in range(count):
                c = Canvas()
                c.x, c.y = 4, 7
                if state == "death" and f >= 3:
                    remnant(c, form, f)
                else:
                    dx, y, w = motion(form, state, f)
                    c.x += dx
                    flash = state == "role_skill" and f in (2,3,4)
                    if form == "ember":
                        ember(c, y, w, f, flash, state)
                    else:
                        DRAW[form](c, y, w, f, flash)
                # Reject clipped art rather than allowing it to bleed into the next tile.
                x0, y0, x1, y1 = c.img.getbbox()
                if min(x0, y0) < 1 or max(x1, y1) > 31 or x1 - x0 > 23:
                    raise ValueError(f"{form}/{state}/{f}: clipped bounds {(x0,y0,x1,y1)}")
                sheet.paste(c.img, (32 * f, 32 * row))
        sheet.save(OUT / f"form.{form}_ooze.atlas.png", optimize=True)


if __name__ == "__main__":
    render_atlases()
