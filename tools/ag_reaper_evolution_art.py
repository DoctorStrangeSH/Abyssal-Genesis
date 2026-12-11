"""Original 32px Bone Reaper atlases, and hand-keyed raster skill effects."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, BONE, LIGHT = "#1c1922", "#ac9b8a", "#ddd2ad"
DARK, RUST, ASH = "#3e2d38", "#945e54", "#796b66"
IRON, EDGE, TEAL = "#59666c", "#b4c3b9", "#6f9e9d"


def draw(c, f, state, chain):
    stride = [-1,-2,-1,0,1,2,1,0][f] if state == "move" else 0
    swing = [-3,-4,-1,3,2,0][f] if state in ("attack","role_skill") else 0
    planted = state in ("move","idle")
    peak = state=="role_skill" and f in (2,3)
    for x,step in [(12,stride),(17,-stride)]:
        c.line([(x,18),(x+step,23),(x+step+2,24)],INK,3)
        c.line([(x,19),(x+step,23)],ASH)
        c.dot(x+step+1,24,BONE)
    if chain:
        # Thin silhouette. Bent shackle and iron chain replace the solid mantle.
        c.poly([(10,11),(14,10),(19,12),(21,16),(18,20),(14,20),(9,17)],"#39434e",INK)
        c.poly([(10,12),(14,11),(17,13),(15,15),(10,15)],IRON)
        c.line([(11,13),(13,12),(15,12)],EDGE)
        c.line([(10,16),(14,17),(17,17),(19,16)],TEAL)
        c.poly([(15,6),(20,6),(22,9),(20,12),(16,12),(14,10)],BONE,INK)
        c.line([(16,7),(20,7)],LIGHT)
        c.line([(18,9),(21,9)],INK)
        c.dot(21,9,TEAL)
        hand=(20+(1 if peak else 0),15)
        c.line([(17,13),hand],BONE,2)
        x=21+swing
        c.line([hand,(x,17),(x+2,18),(x+4,16 if peak else 20)],INK,3)
        c.line([hand,(x,17),(x+2,18),(x+4,16 if peak else 20)],IRON)
        c.dot(x+2,18,EDGE)
        y=15 if peak else 20
        c.poly([(x+3,y),(x+5,y-2),(x+8,y-2),(x+8,y+1),(x+6,y+3),
                (x+5,y+2),(x+6,y),(x+4,y+1)],IRON,INK)
        c.line([(x+5,y-1),(x+7,y-1)],EDGE)
    else:
        # Stone cowl and split funerary cloth make the close-range form heavier.
        hem = (stride if planted else 0)
        c.poly([(9,14),(12,11),(17,11),(21,14),(20,19),(18-hem,23),
                (16,20),(13+hem,24),(12,21),(8-hem,22),(10,18)],DARK,INK)
        c.poly([(10,14),(13,12),(16,13),(15,17),(11,20),(10-hem,20)],RUST)
        c.line([(11,14),(13,13),(15,13)],"#bc8869")
        c.line([(13,17),(12,20),(13+hem,22)],"#69404a")
        c.poly([(14,11),(13,8),(15,5),(18,4),(22,7),(23,11),(20,13),(16,12)],"#645665",INK)
        c.line([(15,8),(17,6),(20,6)],ASH)
        c.poly([(17,8),(21,8),(22,10),(21,12),(18,11)],BONE,INK)
        c.line([(19,9),(21,9)],INK)
        c.dot(20,9,"#d69d85")
        x=21+swing
        c.line([(17,14),(19,16),(x,16)], BONE,2)
        tip=4+max(0,swing)
        c.line([(x-2,24),(x,17),(x+1,10),(x+1,tip)],INK,3)
        c.line([(x-2,24),(x,17),(x+1,10),(x+1,tip)],"#ad8568")
        c.poly([(x,tip),(x+3,tip),(x+7,tip+2),(x+8,tip+5),
                (x+5,tip+4),(x+1,tip+3),(x,tip+2)],"#85777c",INK)
        c.line([(x+2,tip+1),(x+5,tip+2),(x+7,tip+4)], "#ddd1bc")


def atlas(chain, fname):
    sheet=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if state=="death" and f>=3:
                for x,y,col in [(10,24,RUST if not chain else IRON),(16,23,BONE),(21,22,ASH)]:
                    if f<5:
                        c.poly([(x-1,y),(x+1,y-2),(x+3,y),(x+2,y+2)],col)
                    else:
                        c.dot(x,y,ASH)
            else:
                if state=="move":
                    c.y=[0,-1,-1,0,0,-1,-1,0][f] if chain else [0,0,-1,-1,0,0,-1,-1][f]
                elif state=="hurt":
                    c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
                elif state in ("attack","role_skill"):
                    c.y=[0,-1,-2,-1,0,0][f]
                elif state=="death":
                    c.x=-f
                    c.y=f*2
                draw(c,f,state,chain)
            sheet.paste(c.img,(32*f,32*row))
    sheet.save(OUT/fname,optimize=True)


def skills(chain, fname):
    sheet=Image.new("RGBA",(32*8,32))
    for f in range(8):
        c=Canvas()
        if chain:
            links=[
                [(13,15),(16,15)],[(8,17),(12,16),(17,15),(21,14)],
                [(5,19),(9,18),(13,17),(17,16),(21,15),(25,14)],
                [(6,18),(10,18),(14,17),(18,17),(22,16),(26,16)],
                [(8,19),(12,18),(16,18),(20,17),(24,17)],
                [(9,19),(13,18),(17,18)],[(10,19),(14,19)],[(11,19)]]
            for i,(x,y) in enumerate(links[f]):
                c.poly([(x-2,y),(x,y-1),(x+2,y),(x,y+1)],IRON)
                c.dot(x,y-1,EDGE if f<5 else TEAL)
                if i==len(links[f])-1 and f<6:
                    c.line([(x,y),(x+2,y-2),(x+4,y-2),(x+4,y),(x+2,y+2)],EDGE)
        else:
            cels=[
                [(17,12),(21,11),(20,13),(17,14)],
                [(16,12),(24,10),(22,13),(18,16),(13,16)],
                [(14,13),(24,8),(25,10),(20,15),(15,19),(9,20),(10,17)],
                [(22,11),(24,10),(21,16),(15,21),(8,23),(7,21),(12,18)],
                [(18,16),(20,14),(18,19),(11,23),(6,24),(9,21)],
                [(13,20),(16,17),(15,20),(10,24),(7,24)],
                [(8,23),(11,22),(10,24),(7,24)],
                [(8,24),(9,24),(8,25)]]
            c.poly(cels[f],["#a1685d","#c17f69","#d89f7d","#ce8b74","#a46059","#854d54","#693e49","#51404a"][f])
            if f in (1,2,3):
                c.line(cels[f][0:2],"#f0c49d")
                c.dot(10+2*f,24-f,"#8d5960")
            if 3<=f<=5:
                c.dot(24-f,9-f,ASH)
        sheet.paste(c.img,(32*f,0))
    sheet.save(OUT/fname,optimize=True)


if __name__=="__main__":
    atlas(False,"form.cairn_harvester.atlas.png")
    atlas(True,"form.chain_scythe.atlas.png")
    skills(False,"fx.reaper_gather.png")
    skills(True,"fx.reaper_hook.png")
