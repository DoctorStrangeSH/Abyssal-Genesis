"""Facet-driven raster atlases for the Crystal Sentinel's two distinct bodies."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, SHADOW = "#232433", "#3c4355"
STONE, VEIN, CUT = "#667981", "#91aaa9", "#c5d3c5"
DARK, GLASS, EDGE, PALE = "#4e465d", "#776683", "#a38daf", "#d4bad2"


def sentinel(c, f, state, split):
    gait=[0,-1,-2,-1,0,1,2,1][f] if state=="move" else 0
    cast=[0,1,4,3,1,0][f] if state=="role_skill" else 0
    swing=[-1,-3,1,3,1,0][f] if state=="attack" else cast
    for x,s in [(10,gait),(18,-gait)]:
        c.line([(x,19),(x+s,22),(x+s+3,24)],INK,5)
        c.poly([(x-2,20),(x+1,19),(x+s+3,23),(x+s+3,25),(x+s,25)],DARK if split else STONE,INK)
        c.dot(x+s+1,24,EDGE if split else VEIN)
    if split:
        # Tall skewed prism, with one broken shoulder and a long asymmetric facet.
        c.poly([(9,17),(12,11),(18,9),(22,12),(21,20),(16,23),(10,22)],DARK,INK)
        c.poly([(12,13),(15,12),(19,13),(18,20),(14,22),(11,19)],GLASS)
        c.line([(13,14),(15,13),(18,14),(17,18),(14,19)],EDGE)
        c.poly([(12,12),(12,7-cast//2),(16,3-cast//2),(20,6),(20,11),(17,14)],GLASS,INK)
        c.poly([(13,8),(16,4-cast//2),(17,7),(15,11),(13,11)],EDGE)
        c.poly([(16,9),(18,7),(19,8),(18,11),(16,12)],DARK)
        c.dot(18,9,PALE)
        x=22+swing
        c.poly([(18,15),(x-2,12),(x+2,10),(x+3,14),(x+2,18),(x-1,21),(19,20)],GLASS,INK)
        c.poly([(x-2,14),(x+1,12),(x+2,14),(x,17),(x-2,18)],EDGE)
        c.dot(x+1,13,PALE)
        c.line([(8,17),(9,14),(11,13)],GLASS,2)
    else:
        # Supporting stone arch capped by offset horizontal mineral bands.
        c.poly([(5,13),(9,10),(17,10),(23,12),(26,16),(24,21),(19,23),(9,22),(5,19)],SHADOW,INK)
        c.poly([(6,14),(9,11),(15,12),(16,16),(12,19),(6,18)],STONE,INK)
        c.poly([(7,14),(10,12),(14,13),(13,15),(9,16),(7,16)],VEIN)
        c.line([(8,14),(10,13),(12,13)],CUT)
        c.poly([(12,11),(13,7),(17,6),(21,7),(23,10),(20,13),(16,14)],STONE,INK)
        c.poly([(13,9),(16,7),(19,7),(21,9),(17,10),(14,10)],VEIN)
        c.line([(17,11),(21,10)],INK)
        c.dot(19,11,CUT)
        x=min(23,21+swing)
        y=15-cast//2
        c.poly([(x-3,y),(x,y-2),(x+4,y-1),(x+6,y+2),(x+4,y+6),(x,y+8),(x-3,y+6)],STONE,INK)
        c.poly([(x-2,y),(x+1,y-1),(x+4,y),(x+4,y+2),(x,y+4),(x-2,y+3)],VEIN)
        c.line([(x-1,y+1),(x+1,y),(x+3,y+1)],CUT)
        c.line([(x,y+5),(x+3,y+4)],SHADOW)
        if cast:
            c.dot(x+2,y+1,CUT)


def atlas(split, name):
    img=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if state=="death" and f>=3:
                for x,y,col in [(10,24,DARK if split else STONE),(16,23,GLASS if split else VEIN),(22,22,EDGE if split else CUT)]:
                    if f<5:
                        c.poly([(x-2,y),(x,y-2),(x+3,y),(x+1,y+1)],col)
                    else:
                        c.dot(x,y,col)
            else:
                if state=="move": c.y=[0,-1,-1,0,0,-1,-1,0][f]
                elif state=="hurt": c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
                elif state=="death": c.y=f*2
                sentinel(c,f,state,split)
            img.paste(c.img,(32*f,32*row))
    img.save(OUT/name,optimize=True)


# Stitch grows from staggered bricks in the damaged footprint, while the
# fracture has a crisp first impact followed by collapsing purple facets.
STITCH=[
 [(15,22),(19,22)], [(12,22),(19,20),(21,22)],
 [(10,22),(14,17),(19,20),(23,16)], [(8,22),(12,19),(17,18),(20,15),(25,18),(26,22)],
 [(8,21),(12,17),(18,15),(23,16),(26,20)], [(10,22),(14,18),(19,16),(23,18),(28,21)],
 [(10,23),(16,19),(24,20)], [(12,24),(20,21),(25,23)]
]
SHATTER=[
 [(15,19)], [(11,18),(15,14),(21,17)], [(9,19),(13,13),(17,10),(21,15),(26,18)],
 [(5,18),(10,12),(16,8),(22,12),(27,16)], [(4,18),(8,13),(14,10),(23,10),(28,17)],
 [(4,21),(9,16),(13,13),(24,14),(29,21)], [(6,23),(11,19),(18,16),(25,20),(29,23)],
 [(10,24),(16,19),(25,23)]
]


def fx(split, name):
    img=Image.new("RGBA",(256,32))
    for f,pts in enumerate(SHATTER if split else STITCH):
        c=Canvas()
        for i,(x,y) in enumerate(pts):
            if split and 1<=f<=5:
                c.poly([(x-2,y-1),(x+2,y-3),(x+1,y+2)],GLASS)
                c.line([(x-1,y),(x+1,y-2)],PALE if i%2 else EDGE)
            elif not split and 1<=f<=5:
                c.poly([(x-2,y),(x-1,y-3),(x+2,y-4),(x+4,y-2),(x+1,y+1)],STONE)
                c.line([(x-1,y-2),(x+2,y-3)],CUT if f>=3 else VEIN)
            else:
                c.dot(x,y,EDGE if split else VEIN)
        img.paste(c.img,(32*f,0))
    img.save(OUT/name,optimize=True)


if __name__=="__main__":
    atlas(False,"form.vault_buttress.atlas.png")
    atlas(True,"form.fracture_prism.atlas.png")
    fx(False,"fx.crystal_stitch.png")
    fx(True,"fx.crystal_shatter.png")
