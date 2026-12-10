"""Original 32px elemental Ooze sprites for the Obsidian campaign."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT, INK

FRAMES = {"idle": 6, "move": 8, "attack": 6, "hurt": 4, "death": 6, "role_skill": 6}

def pose(state, f):
    # shift, lift, stretch; grounded in every pose, including impact.
    return {
        "idle": [(0,0,0),(0,0,0),(0,-1,-1),(0,-1,-1),(0,0,0),(0,1,1)],
        "move": [(-1,0,1),(-1,-1,0),(0,-2,-1),(1,-1,0),(2,0,2),(2,1,2),(1,1,1),(0,0,0)],
        "attack": [(-1,0,0),(-2,-2,-1),(-1,-1,0),(2,0,2),(2,1,1),(0,0,0)],
        "hurt": [(-2,1,1),(-1,2,2),(-1,1,1),(0,0,0)],
        "death": [(0,0,0),(0,3,1),(0,5,2),(0,6,2),(0,7,2),(0,8,2)],
        "role_skill": [(-1,-1,0),(-1,-2,-1),(0,-3,0),(2,0,2),(1,2,2),(0,1,1)],
    }[state][f]

def ember(c,state,f):
    dx,y,w=pose(state,f)
    c.x=dx
    if state=="death" and f>=3:
        c.poly([(4,24),(9,20),(14,23),(19,21),(26,24),(25,25),(6,25)],"#512831",INK)
        for x,z in [(8,23),(13,24),(18,23),(23,24)][:7-f]:
            c.dot(x,z,"#e17748")
        return
    c.poly([(4-w,24),(5-w,20),(8,18+y),(9,12+y),(14,9+y),(18,10+y),
            (23,14+y),(24,17+y),(27+w,21),(27+w,24),(23,25),(8,25)],"#5b3035",INK)
    c.poly([(6,22),(10,18+y),(13,15+y),(17,14+y),(21,15+y),(24,20),(23,23),(17,24),(9,24)],"#ab5038")
    c.poly([(9,17+y),(9,14+y),(13,11+y),(17,10+y),(21,13+y),(19,16+y),
            (15,14+y),(12,17+y)],"#8d5c4c",INK)
    c.line([(10,13+y),(14,11+y),(17,11+y)],"#c99571")
    c.line([(9,22),(13,20),(14,17+y),(17,16+y),(19,18+y),(22,18+y)],"#f19151")
    c.line([(7,23),(11,23),(14,22),(18,23),(23,22)],"#bd613d")
    glow="#ffe2a0" if f in (2,3) or state=="role_skill" else "#ed9960"
    c.line([(14,19),(15,17+y),(17,17+y)],glow)
    c.rect((20,19+y),(23,21+y),INK)
    c.line([(21,19+y),(23,19+y)],glow)
    if state=="role_skill" and f in (2,3,4):
        c.dot(10,8+y,glow); c.dot(17,6+y,"#d88666"); c.dot(23,11+y,glow)

def frost(c,state,f):
    dx,y,w=pose(state,f)
    c.x=dx
    if state=="death" and f>=3:
        for x,z in [(7,24),(17,24),(22,21),(13,22)][:7-f]:
            c.poly([(x-2,z),(x,z-3),(x+3,z-1),(x+1,z+1)],"#79b8cb",INK)
        return
    c.poly([(3-w,24),(5,20),(10,18+y),(12,13+y),(14,16+y),(19,11+y),
            (23,13+y),(24,18+y),(28+w,21),(25,25),(8,25)],"#365676",INK)
    # The crest has actual facets and a prismatic tip, not the original Ooze's outline.
    c.poly([(10,20),(11,11+y),(13,6+y),(16,11+y),(17,17+y),(14,20)],"#77acc5",INK)
    c.poly([(12,12+y),(13,7+y),(14,12+y),(13,17+y),(12,18+y)],"#c5f1ef")
    c.poly([(14,19),(18,10+y),(24,6+y),(23,13+y),(24,17+y),(20,21)],"#79c8df",INK)
    c.poly([(19,12+y),(24,7+y),(21,15+y),(17,19+y)],"#d2f3f5")
    c.poly([(6,22),(12,20),(15,22),(21,20),(25,22),(23,24),(9,24)],"#5a99af")
    c.line([(5,23),(10,22),(12,23),(17,23),(20,22),(24,22)],"#a0d4de")
    c.line([(22,19+y),(25,19+y)],INK,2)
    c.line([(23,18+y),(25,18+y)],"#effdff")
    if state=="role_skill" and f in (2,3,4):
        for x,z in [(8,10),(19,5),(26,10)]:
            c.poly([(x-1,z+y),(x,z+y-2),(x+1,z+y),(x,z+y+1)],"#bceaf4")

if __name__=="__main__":
    for key,draw in [("form.ember_ooze",ember),("form.frost_ooze",frost)]:
        sheet=Image.new("RGBA",(256,192))
        for row,(state,count) in enumerate(FRAMES.items()):
            for f in range(count):
                c=Canvas()
                draw(c,state,f)
                sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png",optimize=True)
