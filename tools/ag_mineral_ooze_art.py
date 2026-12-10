"""Authored 32px Corrosive and Storm Ooze sprite strips."""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES, pose


def corrosive(c, state, f):
    shift, height, spread = pose(state, f)
    c.x = shift
    if state == "death" and f >= 3:
        c.poly([(4,24),(8,22),(11,24),(15,22),(21,24),(26,23),(27,25),(5,25)], "#417458", INK)
        c.line([(8,24),(12,24),(16,23),(20,24)], "#abdb75")
        c.dot(25,24,"#cde9a4")
        return
    l, r = 5-spread, 26+int(spread>0)
    c.poly([(l,24),(l,21),(8,17+height),(9,12+height),(12,11+height),(14,13+height),
            (17,10+height),(21,11+height),(23,15+height),(23,19+height),(r,21),(r,24),(23,25),(7,25)], "#35544e", INK)
    c.poly([(7,22),(10,15+height),(13,14+height),(16,17+height),(20,13+height),(22,18+height),(25,22),(21,24),(10,24)], "#52896a")
    c.poly([(9,18+height),(11,13+height),(13,12+height),(15,15+height),(13,18+height),(11,17+height)], "#76ac78", INK)
    c.poly([(15,16+height),(17,12+height),(20,12+height),(22,15+height),(19,18+height)], "#8fb577", INK)
    c.line([(11,15+height),(13,14+height)], "#c1d69b")
    c.line([(17,14+height),(19,13+height),(21,14+height)], "#c7da80")
    c.line([(6,23),(10,21),(12,23),(15,21),(18,22),(21,20),(25,22)], "#aece63")
    c.line([(10,21),(11,18+height),(14,17+height)], "#8cb95b")
    c.rect((20,18+height),(23,20+height),INK)
    c.line([(21,18+height),(23,18+height)], "#e8efa0")
    c.dot(7,22,"#d7e799")
    if state == "role_skill" and f in (2,3,4):
        for x,y in [(25,13),(27,17),(25,21)]:
            c.poly([(x,y-2),(x+1,y),(x,y+1),(x-1,y)], "#cfe78e")


def storm(c, state, f):
    shift, height, wide = pose(state, f)
    c.x = shift
    if state == "death" and f >= 3:
        c.poly([(4,24),(11,22),(16,24),(23,22),(27,24),(26,25),(5,25)], "#5e507e", INK)
        c.line([(9,24),(14,23),(17,24),(21,23)],"#c5a1d0")
        c.dot(22,22,"#ffdf95")
        return
    c.poly([(4-wide,23),(6,19),(10,17+height),(9,13+height),(10,9+height),(13,6+height),
            (16,9+height),(17,13+height),(16,17+height),(20,16+height),(20,12+height),
            (23,9+height),(26,13+height),(25,18+height),(27,21),(28,24),(24,25),(7,25)], "#4e426b", INK)
    c.poly([(6,22),(9,20),(13,19),(17,21),(20,19),(25,20),(26,22),(23,24),(10,24)], "#8571af")
    c.poly([(11,16+height),(11,10+height),(13,8+height),(15,10+height),(16,14+height),(14,17+height)], "#a089bb", INK)
    c.poly([(20,17+height),(21,13+height),(23,11+height),(25,14+height),(24,18+height)], "#a382b4", INK)
    c.line([(12,13+height),(13,10+height),(14,11+height)],"#d2aed4")
    c.line([(22,14+height),(23,12+height)],"#e3bdd8")
    hot = "#fff1b1" if (state=="role_skill" or f in (1,3)) else "#dcc08c"
    c.line([(13,14+height),(16,12+height),(18,13+height),(20,10+height),(23,12+height)],hot)
    c.line([(10,22),(14,21),(16,23),(20,21),(23,22)],"#a58cbe")
    c.rect((21,18+height),(24,20+height),INK)
    c.line([(22,18+height),(24,18+height)],hot)
    if state=="role_skill" and f in (2,3,4):
        c.line([(8,10+height),(10,8+height),(8,7+height),(10,5+height)],hot)
        c.dot(22,8+height,hot)
        c.dot(19,5+height,"#d3a7eb")


if __name__ == "__main__":
    for key, draw in [("form.corrosive_ooze", corrosive), ("form.storm_ooze", storm)]:
        sheet = Image.new("RGBA", (256, 192))
        for row, (state, count) in enumerate(FRAMES.items()):
            for f in range(count):
                c = Canvas()
                draw(c, state, f)
                sheet.paste(c.img, (32*f, 32*row))
        sheet.save(OUT / f"{key}.atlas.png", optimize=True)
