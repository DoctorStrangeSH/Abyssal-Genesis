"""Native pixel art for the Wailing Skull's two evolutions and their impacts."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, BONE, WHITE = "#181821", "#b8aa87", "#e7d8ac"
OLD, SHADE, BLUE = "#655f57", "#3c4c58", "#86aeb7"


def lookout(c, f, wake, jaw):
    c.poly([(11,13),(10-wake,17),(7-wake,20),(11-wake,21),(15,18),(15,13)],"#554750")
    c.line([(8-wake,20),(11-wake,19),(13,17)],"#7e665b")
    c.poly([(10,11),(13,9),(17,8),(21,9),(23,11),(22,14),(18,15),
            (17,17),(14,17),(13,15),(10,15)], OLD, INK)
    c.poly([(12,11),(16,9),(20,9),(22,11),(20,13),(17,13),(14,15),(12,14)], BONE)
    c.line([(13,11),(16,10),(19,10)], WHITE)
    c.poly([(17,12),(21,11),(23,12),(21,14),(18,14)], INK)
    c.line([(19,12),(21,12)], "#a1c6c6")
    c.poly([(14,15),(16,15+jaw),(22,14+jaw),(21,16+jaw),
            (18,18+jaw),(16,18+jaw)], OLD,INK)
    c.line([(17,16+jaw),(20,15+jaw)], BONE)
    if f in (2,3) and jaw:
        c.dot(23,14, "#dce7cf")


def bell(c, f, wake, jaw):
    c.poly([(12,15),(11-wake,19),(12-wake,21),(17,19),(19,15)], "#455d65")
    c.line([(13,8),(14,6),(17,5),(18,6),(17,8)], "#c89560")
    c.poly([(12,9),(17,7),(20,8),(22,11),(23,15),(24,17+jaw),
            (22,20+jaw),(15,21+jaw),(10,18+jaw),(11,12)], "#56434a", INK)
    c.poly([(12,10),(16,8),(20,9),(21,12),(19,15),(13,16),(12,14)], "#8a6858")
    c.line([(13,10),(17,9),(19,9)], "#c89560")
    c.poly([(17,11),(20,11),(22,14),(20,16),(16,16)], "#c0ad89", INK)
    c.line([(17,13),(20,13)], "#5d5159")
    c.dot(20,13,BLUE)
    c.poly([(10,17+jaw),(16,18+jaw),(22,16+jaw),(24,17+jaw),
            (22,19+jaw),(15,20+jaw),(11,19+jaw)], "#9f7a58", INK)
    c.line([(11,17+jaw),(16,19+jaw),(22,17+jaw)], "#d0a578")
    if jaw:
        c.line([(16,20+jaw),(17,22+jaw),(18,21+jaw)], BLUE)
    elif f in (1,2,3):
        c.dot(17,21, "#5e7b80")


def atlas(draw, file):
    sheet=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if state=="death" and f>=3:
                for x,y,col in [(12,19,OLD),(17,19,BONE),(20,17,SHADE)]:
                    if f<5:
                        c.poly([(x-(f-3),y+f),(x+1,y+f-2),(x+2,y+f)],col)
                    else:
                        c.dot(x-1,y+4,OLD)
            else:
                wake=([0,1,2,2,1,0,0,-1] if state=="move" else [0,0,1,1,0,0])[f]
                jaw=0
                if state=="move":
                    c.y=([-1,-1,0,1,1,0,-1,-1] if draw==lookout else [0,0,1,1,0,-1,-1,0])[f]
                elif state=="hurt":
                    c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
                elif state in ("attack","role_skill"):
                    jaw=([0,1,2,3,1,0] if state=="role_skill" else [0,1,2,1,0,0])[f]
                    c.x=[0,-1,-2,2,1,0][f] if draw==lookout else [0,0,1,1,0,0][f]
                    c.y=[0,-1,-2,-2,0,0][f] if draw==lookout else [0,0,-1,-1,1,0][f]
                elif state=="death":
                    c.y=f*2
                else:
                    c.y=[0,-1,-1,-1,0,0][f]
                draw(c,f,wake,jaw)
            sheet.paste(c.img,(32*f,32*row))
    sheet.save(OUT/file,optimize=True)


def effects(far,file):
    sheet=Image.new("RGBA",(256,32))
    for f in range(8):
        c=Canvas()
        if far:
            points=[
                [(11,14),(15,14),(17,16),(14,17)],
                [(7,16),(13,13),(20,15),(22,16),(18,18),(12,18)],
                [(5,16),(11,14),(16,12),(20,13),(26,16),(20,18),(9,18)],
                [(8,16),(13,13),(20,12),(26,16),(20,19),(18,17),(12,19)],
                [(13,17),(16,13),(19,12),(22,14),(25,16),(21,18),(16,18)],
                [(17,13),(20,10),(22,13),(21,17),(19,16)],
                [(20,11),(22,10),(24,11),(22,12)],
                [(24,10),(25,9),(26,10),(25,11)]]
            c.poly(points[f], ["#516275",BLUE,BLUE,BLUE,"#aec6b3","#7e9ba8","#526878","#485362"][f])
            if f in (1,2,3,4):
                c.line([(13+f,16),(18+f,15)],"#e5e9d4")
                c.dot(12-f,17,"#72909a")
            if f in (4,5,6):
                c.dot(18,19+f,"#73969f")
                c.dot(13,14-f,BLUE)
        else:
            # Compact shards fan out at struck targets instead of drawing a range ring.
            pts=[
                [(12,22),(14,18),(17,20),(19,18),(20,23)],
                [(10,21),(11,18),(15,14),(16,19),(20,15),(22,20),(20,23),(13,23)],
                [(8,20),(11,15),(14,12),(15,18),(19,12),(23,15),(24,21),(19,23),(10,22)],
                [(7,19),(9,16),(11,16),(10,20),(8,21)],
                [(5,19),(7,17),(9,18),(8,20)],
                [(4,20),(7,20),(6,22)],
                [(3,21),(5,22),(4,23)],
                [(5,25),(6,25),(5,26)]]
            c.poly(pts[f],BLUE if f<4 else SHADE)
            if f in (1,2):
                c.line([(10,20),(14,16),(15,19)],"#ceded2")
                c.line([(18,17),(20,15),(22,18)],"#cbe0dc")
            if f>=3:
                c.poly([(26,17 + f-3),(24,14+f-3),(21+f-3,15+f-3),(23+f-3,19+f-3)],
                       BLUE if f<5 else SHADE)
                c.dot(15,9+f,BLUE if f<6 else SHADE)
        sheet.paste(c.img,(32*f,0))
    sheet.save(OUT/file,optimize=True)


if __name__=="__main__":
    atlas(lookout,"form.ivory_lookout.atlas.png")
    atlas(bell,"form.ossuary_bell.atlas.png")
    effects(True,"fx.skull_far_toll.png")
    effects(False,"fx.skull_break_press.png")
