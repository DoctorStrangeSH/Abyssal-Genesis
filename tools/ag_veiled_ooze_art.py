"""Authored 32px Prism and Shade atlases."""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES, pose


def prism(c,state,f):
    dx,y,w=pose(state,f)
    c.x=dx
    if state=="death" and f>=3:
        for i,(x,yy) in enumerate([(7,23),(14,22),(19,23),(24,24)]):
            if f+i<8:
                c.poly([(x-2,yy),(x,yy-3),(x+3,yy),(x+1,yy+1)],"#8fbeb3",INK)
                c.dot(x,yy-1,"#e2ecb6")
        return
    c.poly([(4-w,24),(5,21),(9,18+y),(11,12+y),(15,8+y),(20,9+y),(24,13+y),
            (25,18+y),(27+min(1,w),21),(26+min(1,w),24),(23,25),(8,25)],"#476d79",INK)
    c.poly([(8,22),(11,18+y),(13,20+y),(15,11+y),(20,10+y),(24,14+y),(23,20+y),(25,23),(21,24),(10,24)],"#739da2")
    c.poly([(13,20+y),(12,15+y),(15,9+y),(20,10+y),(23,14+y),(20,20+y),(16,22+y)],"#96c6bf",INK)
    c.poly([(13,16+y),(16,10+y),(19,11+y),(17,16+y),(16,20+y)],"#cfdfbe")
    c.poly([(17,16+y),(19,11+y),(22,14+y),(20,18+y)],"#bca3d1")
    c.line([(14,16+y),(17,16+y),(21,15+y)],"#edf2d1")
    c.line([(16,20+y),(17,17+y),(19,17+y)],"#639597")
    c.line([(22,19+y),(24,19+y)],INK,2);c.dot(23,18+y,"#f6e8ac")
    c.line([(7,22),(10,23),(16,22),(21,23),(24,22)],"#a0bcc0")
    if state=="role_skill" and f in (2,3,4):
        for x,z,col in [(10,12,"#8accc7"),(19,6,"#f0d7b4"),(25,11,"#d1b3e3")]:
            c.poly([(x-1,z+y),(x,z+y-2),(x+1,z+y),(x,z+y+1)],col)


def shade(c,state,f):
    dx,y,w=pose(state,f)
    c.x=dx
    if state=="death" and f>=3:
        c.poly([(4,24),(9,22),(12,24),(17,22),(21,24),(25,23),(26,25),(6,25)],"#483857",INK)
        c.line([(9,23),(13,24),(17,23),(22,24)],"#806a9d")
        return
    l,r=4-w,26+int(w>0)
    c.poly([(l,24),(l,21),(7,19),(10,19+y),(10,14+y),(14,11+y),(18,15+y),
            (21,14+y),(24,18+y),(r,21),(r,24),(23,25),(6,25)],"#443754",INK)
    c.poly([(6,23),(11,20+y),(12,16+y),(15,13+y),(17,16+y),(22,16+y),(25,20+y),(24,23),(20,24),(10,24)],"#675487")
    c.poly([(11,20+y),(15,15+y),(17,17+y),(20,18+y),(18,22+y),(13,22+y)],"#342a47",INK)
    c.line([(12,17+y),(15,14+y),(17,16+y)],"#a484bd")
    c.line([(20,17+y),(23,18+y),(24,20+y)],"#9a7fbe")
    c.line([(19,20+y),(23,20+y)],INK,2)
    c.dot(22,20+y,"#e2bfda")
    c.line([(5,23),(8,22),(13,23),(17,22),(21,23),(25,22)],"#9174ab")
    if state=="role_skill" and f in (2,3,4):
        c.line([(6,18+y),(10,16+y),(13,12+y)],"#ad89c6")
        c.line([(20,13+y),(24,14+y),(27,17+y)],"#b8a0d4")
        c.dot(27,14+y,"#dfbde4")


if __name__=="__main__":
    for key, draw in [("form.prism_ooze",prism),("form.shade_ooze",shade)]:
        sheet=Image.new("RGBA",(256,192))
        for row,(state,count) in enumerate(FRAMES.items()):
            for f in range(count):
                c=Canvas()
                draw(c,state,f)
                sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png",optimize=True)
