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
    """Lantern Gel: cranberry glass, a drifting ember and one soft leading lip."""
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
    # Rounded asymmetric droop from the approved drawing. A mirrored wine-red
    # edge separates the transparent feeling from actual rendering alpha.
    c.poly([(left,17),(left+2,15),(7,14+rear),(8,11+rear),(10,9+rear),
            (13,8+rear),(16,9+front),(18,11+front),(20,13+front),
            (right,15),(right+1,17),(right-1,18),(14,18),(13,17),(6,18)],"#551e2f","#24151f")
    c.poly([(left+2,17),(8,15+rear),(9,12+rear),(11,10+rear),(13,9+rear),
            (16,10+front),(18,12+front),(19,13+front),(right,16),(right-1,17),
            (14,17),(12,16),(8,17)],"#742b38")
    c.poly([(7,16),(9,14+rear),(10,11+rear),(12,10+rear),(17,11+front),
            (19,13+front),(18,16),(15,17),(10,16)],"#5b202b")
    c.line([(left+3,17),(8,17),(11,16),(13,17),(15,17),(19,17),(right,16)],"#ad4b48")
    c.line([(7,15+rear),(8,12+rear),(10,10+rear),(12,9+rear),(14,9+rear)],"#c8775f")
    c.line([(13,9+rear),(15,10+front),(16,10+front),(17,11+front)],"#e5a56e")
    c.dot(15,10+front,"#ffdda0")
    c.dot(16,11+front,"#ffd098")
    c.dot(19,12+front,"#a8614e")
    # Internal ember radiates through the volume of the gel; its halo stays
    # warm rather than whitening the whole unit. Separate movement from crest.
    seed_x = [10,10,11,12,12,11,10,10][f]
    seed_y = min(15, 14+y//2) - int(flash)
    c.poly([(seed_x-4,seed_y+2),(seed_x-2,seed_y),(seed_x-1,seed_y-2),
            (seed_x+2,seed_y-2),(seed_x+3,seed_y),(seed_x+4,seed_y+2),
            (seed_x+1,17),(seed_x-2,17)],"#87352e")
    c.line([(8,16),(seed_x-2,seed_y+1),(seed_x,seed_y),(seed_x+2,seed_y+2),(15,16)],"#af4b30")
    c.line([(seed_x-1,seed_y+1),(seed_x-1,seed_y),(seed_x,seed_y-1),
            (seed_x+1,seed_y),(seed_x+1,seed_y+1),(seed_x,seed_y+1)],"#e28342")
    c.dot(seed_x,seed_y,"#ffe3a2" if flash else "#ffbd68")
    c.dot(seed_x,seed_y-1,"#fff0b8" if flash else "#e99b4d")
    hinge = min(15, max(13, 14+front))
    # Two lantern eyes, small and deliberately aligned at near combat scale.
    if state == "idle" and f == 5 or state == "hurt" and f < 2:
        c.line([(15,hinge),(16,hinge)],"#49232a")
        c.line([(18,hinge),(19,hinge)],"#49232a")
    else:
        for xx in (16,19):
            c.line([(xx-1,hinge-1),(xx-1,hinge+1),(xx,hinge+1)],"#451a28")
            c.line([(xx,hinge-1),(xx,hinge)],"#f5bf70")
    if flash and f in (2,3):
        c.dot(11,7+rear,"#e99d66")
        c.dot(16,7+rear,"#f7cd8b")


def glints(c, state, f, far, near, ink, light):
    # The far eye reads as a single reflected point. A paired lid is used
    # only in the blink or recoil; keep eyes quiet in the skill silhouette.
    if state == "idle" and f == 5 or state == "hurt" and f < 2:
        for x,y in (far,near):
            c.line([(x-1,y),(x,y)],ink)
    else:
        for x,y in (far,near):
            c.rect((x-1,y),(x,y+1),ink)
            c.dot(x,y,light)


def frost(c,y,w,f,flash,state):
    # Slush moves beneath an off-center ice comb; the front prow melts back
    # under recoil while the last crystal trails by a frame.
    ridge=y-1 if f in (2,3) else y
    prow=min(0,y)+int(f in (4,5))
    c.poly([(2,17),(5,15),(7,12+y),(10,10+y),(14,11+y),(17,11+prow),
            (20,13+prow),(21,16),(19,18),(6,18)],"#366474","#1b293c")
    c.poly([(4,17),(7,14+y),(10,13+y),(14,14+y),(16,12+prow),(18,13+prow),
            (19,16),(16,17),(8,18)],"#5b9c9f")
    for x,z,h,k in [(6,14,4,y),(10,13,7,ridge),(14,13,4,y+int(f==3))]:
        a=(x+1,z-h+k)
        c.poly([a,(x+3,z-1+k),(x+1,z+2+k),(x-1,z+k)],"#638d9d","#27394a")
        c.line([a,(x,z-1+k),(x+1,z+k)],"#cee1d5")
        c.line([(x+2,z-2+k),(x+3,z-1+k)],"#83bac0")
    c.line([(5,17),(8,16),(12,17)],(149,194,183,165))
    c.dot(10+f%3,15,"#a4d5cc" if not flash else "#e1ece0")
    face=min(15,14+prow)
    glints(c,state,f,(15,face),(18,face-1),"#283545","#e5eee0")
    if flash:
        c.line([(9,9+ridge),(11,6+ridge)],"#edf5e6")
        c.dot(16,6+y,"#d1e5d7")
        c.dot(20,10+prow,"#92c4c7")


def corrosive(c,y,w,f,flash,state):
    # Two gas blisters exchange volume inside olive gel, which pours forward
    # in the attack instead of bouncing as a rigid sheet.
    back=y+int(f in (3,4))
    front=y-int(f in (2,3))
    c.poly([(1,17),(4,16),(6,13+back),(9,11+back),(12,12+back),(14,10+front),
            (16,10+front),(19,11+front),(20,13+front),(21+w//2,16),
            (20,18),(6,18)],"#4e5936","#252b24")
    c.poly([(3,17),(7,14+back),(10,13+back),(13,14+back),(15,12+front),
            (18,12+front),(19,13+front),(19,16),(16,17),(9,18)],"#78894f")
    c.line([(7,13+back),(9,12+back),(11,13+back)],"#c2bd77")
    c.line([(15,11+front),(17,11+front),(18,12+front)],"#a7af65")
    bubble=8+f%4
    bubble_y=min(16,14+back)
    c.poly([(bubble-1,bubble_y),(bubble,bubble_y-1),(bubble+1,bubble_y),
            (bubble,bubble_y+1)],"#a3a456","#5c693f")
    c.dot(bubble,bubble_y,"#d5c87b")
    c.dot(13,16-int(f in (1,2)),"#a9af64")
    c.line([(5,17),(9,17),(13,18),(16,17)],(171,170,84,170))
    face=min(15,14+front)
    glints(c,state,f,(15,face),(18,face-1),"#352f27","#e2d592")
    if flash:
        c.line([(16,16),(18,15),(20,15),(21,16)],"#d8d27b")
        c.dot(20,9+front,"#c9cb7b")
        c.dot(22,12+front,"#a6bd6d")


def storm(c,y,w,f,flash,state):
    # The rear pole rises just before the front while the purple gel pools
    # under both; the amber link never reads as an extra pair of eyes.
    back=y-int(f in (1,2))
    front=y-int(f in (3,4))
    c.poly([(3,17),(5,15),(7,13+back),(10,11+back),(13,12+y),(15,11+front),
            (18,12+front),(21,16),(20,18),(6,18)],"#5d4771","#281f36")
    c.poly([(5,17),(8,14+back),(10,13+back),(14,14+y),(16,12+front),
            (18,13+front),(19,16),(15,17),(7,18)],"#8a69a2")
    c.line([(8,14+back),(9,13+back),(11,14+back)],"#baa0c6")
    c.poly([(6,10+back),(7,7+back),(9,6+back),(10,8+back),(10,10+back),
            (8,11+back)],"#71677d","#2b2535")
    c.poly([(14,11+front),(14,8+front),(17,6+front),(19,7+front),
            (18,9+front),(15,12+front)],"#85748e","#2b2535")
    c.line([(7,9+back),(8,7+back),(9,8+back)],"#aaa3b7")
    c.line([(15,9+front),(17,7+front),(18,7+front)],"#c4a5ab")
    c.line([(9,9+back),(11,9+back),(12,8+y+f%2),(12,10+y),(15,9+front)],
           "#efd19a" if flash else "#c5a27f")
    c.dot(8+f%4,16,"#c59fac")
    c.line([(7,17),(10,17),(13,18)],(162,122,171,166))
    face=min(15,14+front)
    glints(c,state,f,(15,face),(18,face-1),"#35283f","#ead3de")
    if flash:
        c.line([(8,8+back),(11,5+y),(12,5+y)],"#d9b795")
        c.dot(18,4+front,"#e4caa4")
        c.dot(20,9+front,"#c0a0af")


def bastion(c,y,w,f,flash,state):
    # Armour plates keep their weight while the jade gel squeezes through
    # the leading gap. The inset eyes are not carved on the plates.
    front=y-int(f in (2,3))
    foot=2 if w else 3
    c.poly([(foot,17),(4,14+y),(6,12+y),(8,12+y),(9,8+y),(14,8+y),
            (16,10+y),(18,10+front),(20,11+front),(21,14+front),
            (22,17),(20,18),(6,18)],"#4f716b","#263339")
    c.poly([(4,15),(6,13+y),(8,13+y),(9,15+y),(8,17),(5,17)],
           "#75867c","#303d40")
    c.poly([(8,13+y),(10,9+y),(14,9+y),(16,11+y),(14,14+y),
            (10,16+y)],"#818c80","#344447")
    c.line([(10,11+y),(11,10+y),(13,10+y)],"#bbc2ac")
    c.poly([(15,13+front),(17,11+front),(19,11+front),(21,12+front),
            (21,14+front),(19,15+front),(15,16)],"#71827a","#334948")
    c.line([(17,12+front),(19,12+front),(20,13+front)],"#a8ae9c")
    c.poly([(8,17),(11,16),(14,16),(16,15+front),(19,14+front),
            (21,17),(19,18),(13,17)],"#689a81")
    c.dot(10+f%4,17,"#9dbe99")
    c.line([(9,17),(12,17),(14,18)],(148,185,158,160))
    face=min(16,15+front)
    glints(c,state,f,(16,face),(19,face-1),"#2b453e","#e8e1ae")
    if flash:
        c.line([(4,12+y),(7,10+y),(9,7+y),(14,7+y),(16,9+y)],"#b6c8af")
        c.line([(17,8+front),(20,8+front),(22,11+front)],"#d4d7b4")


def spore(c,y,w,f,flash,state):
    # The cap rocks independently as rose gel sloshes under the stem.
    tilt=y-int(f in (1,2))
    nose=y-int(f in (3,4))
    c.poly([(3,17),(5,15),(8,14+y),(11,13+y),(14,13+nose),(17,11+nose),
            (19,13+nose),(21,16),(20,18),(7,18)],"#744951","#352a38")
    c.poly([(5,17),(8,15+y),(11,14+y),(14,15+nose),(17,13+nose),
            (19,14+nose),(20,16),(16,17),(8,18)],"#aa7175")
    c.poly([(10,16),(11,10+tilt),(13,9+tilt),(14,12+tilt),(13,15)],
           "#a89580","#5c4850")
    c.poly([(5,11+tilt),(6,8+tilt),(9,6+tilt),(13,6+tilt),(15,7+tilt),
            (18,10+tilt),(15,12+tilt),(11,11+tilt),(8,12+tilt)],
           "#a6776b","#513c45")
    c.line([(7,9+tilt),(9,7+tilt),(12,7+tilt),(14,8+tilt)],"#d8ad92")
    c.line([(7,10+tilt),(9,10+tilt),(11,9+tilt),(14,10+tilt),(16,10+tilt)],
           "#795354")
    c.dot(7+f%4,16,"#d99b88" if not flash else "#f0c4a0")
    c.line([(6,17),(9,17),(12,18)],(191,133,126,160))
    face=min(15,14+nose)
    glints(c,state,f,(15,face),(18,face-1),"#513544","#f4dac1")
    if flash:
        for x,z in [(7,6),(10,4),(15,5),(21,9)]:
            c.dot(x,z+tilt,"#dfb88d")


def prism(c,y,w,f,flash,state):
    # The lens hangs on a slanted interface; opalescent gel wicks up to
    # support it through a turn. Sparkle is one moving split of the light.
    lens=y-int(f in (2,3))
    front=y-int(f in (3,4))
    c.poly([(3,17),(5,15),(8,14+y),(10,12+y),(14,13+y),(17,11+front),
            (19,12+front),(21,16),(20,18),(6,18)],"#426c75","#253747")
    c.poly([(5,17),(7,15+y),(10,14+y),(14,15+y),(16,13+front),(18,13+front),
            (20,16),(16,17),(8,18)],"#75aaa9")
    c.poly([(8,12+lens),(10,9+lens),(17,4+lens),(19,6+lens),
            (17,11+lens),(12,14+lens)],"#8cadab","#435962")
    c.poly([(9,12+lens),(11,10+lens),(17,5+lens),(16,8+lens),
            (12,12+lens)],"#dcd0b8")
    c.poly([(12,13+lens),(16,9+lens),(18,7+lens),(17,10+lens)],"#948f9f")
    c.line([(10,12+lens),(13,10+lens),(16,8+lens)],"#eee0c0")
    c.dot(8+f%4,16,"#dfc9ac" if f%2 else "#a5d1b5")
    c.line([(6,17),(9,17),(12,18)],(167,213,195,170))
    face=min(15,14+front)
    glints(c,state,f,(15,face),(18,face-1),"#354858","#eee0cf")
    if flash:
        c.line([(12,9+lens),(14,7+lens),(18,5+lens)],"#f0dab2")
        c.dot(7,8+lens,"#b2d0b9")
        c.dot(20,8+lens,"#d1b8cf")


def shade(c,y,w,f,flash,state):
    # A violet wave glides out of a long translucent tail, close to the
    # ground. The face is only visible near the advancing crest.
    crest=y-int(f in (3,4))
    tail=y+int(f in (3,4))
    c.poly([(1,17),(5,17),(7,16+tail),(9,16+tail),(11,14+tail),(13,12+crest),
            (15,11+crest),(17,11+crest),(19,13+crest),(20+w//2,15),
            (22,17),(18,18),(6,18)],"#514264","#271f38")
    c.poly([(3,17),(7,17),(10,16+tail),(13,14+crest),(16,12+crest),
            (18,13+crest),(20,16),(19,17),(15,17),(11,17),(7,18)],
           "#7d648f")
    c.line([(6,17),(9,16+tail),(11,16+tail),(14,13+crest),
            (16,12+crest),(18,13+crest)],"#a38cb2")
    c.dot(10+f%4,16,"#aa85ac")
    c.line([(5,17),(8,17),(11,18)],(164,132,180,158))
    face=min(15,14+crest)
    glints(c,state,f,(15,face),(18,face-1),"#382b48","#e4c5dc")
    if flash:
        c.line([(3,15+tail),(6,15+tail),(8,13+tail),(11,13+tail)],"#c5a8bf")
        c.dot(20,12+crest,"#b390b5")
        c.dot(21,10+crest,"#8e72a0")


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
                    DRAW[form](c, y, w, f, flash, state)
                # Reject clipped art rather than allowing it to bleed into the next tile.
                x0, y0, x1, y1 = c.img.getbbox()
                if min(x0, y0) < 1 or max(x1, y1) > 31 or x1 - x0 > 23:
                    raise ValueError(f"{form}/{state}/{f}: clipped bounds {(x0,y0,x1,y1)}")
                sheet.paste(c.img, (32 * f, 32 * row))
        sheet.save(OUT / f"form.{form}_ooze.atlas.png", optimize=True)


if __name__ == "__main__":
    render_atlases()
