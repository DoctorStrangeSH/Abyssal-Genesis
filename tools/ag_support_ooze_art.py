"""Authored 32px Bastion and Spore Ooze sprite strips."""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES, pose


def bastion(c, state, f):
    shift, height, spread = pose(state, f)
    c.x = shift
    if state == "death" and f >= 3:
        for i, (x,y) in enumerate([(7,23),(14,22),(19,24),(24,23)]):
            if i+f < 8:
                c.poly([(x-2,y),(x,y-3),(x+3,y-1),(x+2,y+2),(x-2,y+2)],"#546d6b",INK)
                c.line([(x-1,y),(x+1,y-1)],"#a0b8ad")
        return
    l,r=4-spread,26+int(spread>0)
    c.poly([(l,24),(l,20),(7,17+height),(8,12+height),(12,10+height),(17,9+height),
            (22,11+height),(25,16+height),(r,21),(r,24),(23,25),(8,25)], "#435f60", INK)
    for outline, tint, ridge in [
        ([(7,19),(8,15),(12,12),(15,14),(14,20),(11,22),(8,22)],"#708986",[(9,16),(12,13),(14,14)]),
        ([(12,13),(16,10),(21,11),(24,15),(21,20),(17,21),(13,19)],"#839694",[(14,14),(17,11),(20,12),(22,15)]),
        ([(18,19),(22,15),(25,16),(26,20),(23,23),(19,24)],"#667e7b",[(19,20),(22,16),(24,16)])]:
        pts=[(x,y+height) for x,y in outline]
        c.poly(pts,tint,INK);c.line([(x,y+height) for x,y in ridge],"#b5c5b6")
    c.line([(7,23),(11,24),(15,22),(19,23),(24,22)],"#688d86")
    c.line([(20,20+height),(23,19+height)],INK,2)
    c.dot(22,19+height,"#e1ebbe")
    if state=="role_skill" and f in (2,3,4):
        c.line([(6,16+height),(7,13+height),(10,10+height),(14,8+height)],"#d0e5c4")
        c.line([(20,8+height),(24,10+height),(27,14+height),(28,19+height)],"#a8c7ba")


def spore(c, state, f):
    shift,height,spread=pose(state,f)
    c.x=shift
    if state=="death" and f>=3:
        c.poly([(4,24),(9,22),(13,24),(17,22),(22,24),(26,23),(25,25),(6,25)],"#785769",INK)
        for x,y in [(8,22),(13,19),(17,22),(23,20)]:
            c.dot(x,y-(f-3),"#e6b29a")
        return
    c.poly([(4-spread,24),(7,20),(11,18+height),(14,16+height),(20,17+height),
            (25,20),(27,22),(27,24),(24,25),(7,25)],"#734f6b",INK)
    c.poly([(7,23),(12,20+height),(16,20+height),(21,19+height),(24,22),(21,24),(9,24)],"#a97983")
    c.poly([(8,17+height),(10,13+height),(14,11+height),(18,13+height),(20,16+height),
            (16,18+height),(11,18+height)],"#c4908e",INK)
    c.line([(10,16+height),(12,13+height),(15,12+height),(17,14+height)],"#ecc2a8")
    c.line([(12,17+height),(15,16+height),(18,16+height)],"#935d76")
    c.poly([(17,13+height),(17,10+height),(20,8+height),(24,9+height),(26,12+height),
            (25,14+height),(22,15+height),(19,14+height)],"#bd7d83",INK)
    c.line([(18,12+height),(20,9+height),(23,10+height)],"#f1bdaa")
    c.dot(23,11+height,"#f1e0a7");c.dot(13,14+height,"#fae3b5")
    c.line([(21,20+height),(24,20+height)],INK,2)
    c.dot(23,20+height,"#ffdfaf")
    if state=="role_skill" and f in (2,3,4):
        for x,y in [(8,10),(16,7),(23,6),(26,8),(28,13)]:
            c.dot(x,y+height,"#f6d2a3")


if __name__=="__main__":
    for key, draw in [("form.bastion_ooze",bastion),("form.spore_ooze",spore)]:
        sheet = Image.new("RGBA",(256,192))
        for row,(state,count) in enumerate(FRAMES.items()):
            for f in range(count):
                c=Canvas()
                draw(c,state,f)
                sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png",optimize=True)
