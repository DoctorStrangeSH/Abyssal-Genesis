"""Brass Thrall variants: dry dock shield and water coil at native resolution."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK, CAVE = "#1a2026", "#39404b"
BRASS, GOLD, EDGE = "#a3845f", "#c5a275", "#e7c796"
PATINA, TEAL, SILVER = "#45777b", "#8baea8", "#c1d9cb"


def draw(c, f, state, flood):
    gait = [0,-1,-2,-1,0,1,2,1][f] if state == "move" else 0
    cast = state == "role_skill"
    swing = [-2,-3,0,2,1,0][f] if state == "attack" else 0
    brace = [0,1,2,2,1,0][f] if cast else 0
    for x,s in [(11,gait),(17,-gait)]:
        c.line([(x,18),(x+s,22),(x+s+3,24)],INK,4)
        c.line([(x,19),(x+s,22),(x+s+3,24)],CAVE,2)
        c.dot(x+s+2,23, PATINA if flood else BRASS)
        c.line([(x+s,25),(x+s+3,25)],INK)
    if flood:
        # Forward shell and round side coil create an offset worker/exosuit silhouette.
        c.poly([(8,11),(12,9),(16,11),(17,16),(13,19),(9,18),(7,15)],"#363943",INK)
        c.poly([(9,11),(13,11),(14,13),(13,17),(10,17),(8,15)],PATINA,INK)
        c.line([(9,13),(13,12)],TEAL)
        c.line([(9,15),(13,14)],BRASS)
        c.poly([(13,12),(18,10),(22,12),(24,16),(20,21),(15,20),(12,17)],"#52686a",INK)
        c.poly([(14,13),(17,12),(21,13),(21,16),(17,18),(14,16)],PATINA)
        c.line([(15,13),(18,12),(20,13)],TEAL)
        c.line([(15,17),(18,18),(20,17)],GOLD)
        c.poly([(16,6),(20,5),(23,7),(24,11),(21,13),(17,12),(15,9)],"#657f7d",INK)
        c.poly([(18,7),(21,6),(23,8),(22,10),(18,10)],TEAL,INK)
        c.line([(19,8),(22,8)],SILVER if brace else "#97bfa8")
        c.line([(19,11),(21,11)],BRASS)
        x=22+swing
        c.line([(20,15),(x,16),(x+1,19)],INK,3)
        c.line([(20,15),(x,16),(x+1,19)],TEAL,2)
        c.poly([(x,18),(x+3,18),(x+4,20),(x+2,22),(x,21)],PATINA,INK)
        c.dot(x+2,19,SILVER if brace else TEAL)
        if brace:
            c.line([(9,8),(12,6),(14,6)], "#77a7a5")
    else:
        shoulder= -brace
        c.poly([(7,13+shoulder),(11,10+shoulder),(17,10),(22,13),
                (24,17),(20,21),(11,21),(8,19)],"#51484b",INK)
        c.poly([(8,14+shoulder),(12,11+shoulder),(16,12),(15,16),(11,18),(8,16)],BRASS,INK)
        c.line([(9,14+shoulder),(12,12+shoulder),(14,13)],EDGE)
        c.poly([(14,7),(17,5),(21,6),(23,9),(22,12),(18,13),(15,11)],BRASS,INK)
        c.line([(16,7),(18,6),(21,7)],EDGE)
        c.line([(18,9),(22,9)],INK,2)
        c.dot(21,9,"#d59167")
        # Broad angled shield has a lit rim, offset plane and one mechanical seam.
        x=20+swing
        y=12+brace
        c.poly([(x-2,y),(x+2,y-2),(x+6,y),(x+7,y+6),
                (x+4,y+11),(x,y+12),(x-2,y+9)],"#5b4b4d",INK)
        c.poly([(x-1,y),(x+2,y-1),(x+5,y+1),(x+5,y+6),
                (x+3,y+10),(x,y+11),(x-1,y+8)],BRASS)
        c.poly([(x+3,y),(x+5,y+1),(x+5,y+6),(x+3,y+9),(x+2,y+7)],"#897157")
        c.line([(x,y+2),(x+2,y+1),(x+4,y+2)],EDGE)
        c.line([(x+1,y+5),(x+4,y+5)],"#66545a")
        c.dot(x+2,y+5,GOLD)
        if brace:
            c.line([(x,y+11),(x-1,y+13)],EDGE)
            c.line([(x+4,y+9),(x+5,y+12)],BRASS)


def atlas(flood,fname):
    sheet=Image.new("RGBA",(256,192))
    for row,(state,count) in enumerate(FRAMES.items()):
        for f in range(count):
            c=Canvas()
            if state=="death" and f>=3:
                for x,y,col in [(10,24,PATINA if flood else BRASS),(16,23,CAVE),(21,22,TEAL if flood else GOLD)]:
                    if f<5:
                        c.poly([(x-1,y),(x+1,y-2),(x+3,y),(x+2,y+2)],col)
                    else:
                        c.dot(x,y,CAVE)
            else:
                if state=="move": c.y=[0,-1,-1,0,0,-1,-1,0][f]
                elif state=="hurt": c.x,c.y=[-2,-2,-1,0][f],[0,2,1,0][f]
                elif state=="attack": c.y=[0,-1,-1,0,1,0][f]
                elif state=="role_skill": c.y=([-1,-2,-2,-1,0,0] if flood else [0,0,1,1,1,0])[f]
                elif state=="death": c.y=f*2
                draw(c,f,state,flood)
            sheet.paste(c.img,(32*f,32*row))
    sheet.save(OUT/fname,optimize=True)


def skills(flood,fname):
    sheet=Image.new("RGBA",(32*8,32))
    for f in range(8):
        c=Canvas()
        if flood:
            cels=[
                [(15,22),(17,20),(19,23)],
                [(9,22),(12,21),(14,17),(16,21),(19,20),(21,17),(24,22),(19,24),(12,24)],
                [(6,23),(11,21),(13,16),(16,19),(18,19),(20,14),(22,18),(25,18),(27,22),(19,24),(12,24)],
                [(5,22),(10,19),(12,20),(14,15),(16,19),(19,16),(23,18),(29,21),(22,24),(13,24)],
                [(7,23),(11,19),(16,21),(20,17),(22,20),(27,22),(25,24),(14,24)],
                [(8,23),(12,21),(17,23),(21,21),(25,23),(21,25),(14,24)],
                [(8,24),(12,23),(17,24),(21,23),(25,24),(21,25)],
                [(10,24),(16,24),(18,25),(12,25)]]
            c.poly(cels[f],PATINA if f<6 else CAVE)
            strokes=[
                [(16,21),(18,22)],[(12,22),(14,19),(16,21),(20,20),(22,22)],
                [(8,23),(12,21),(13,17),(17,21),(20,16),(22,19),(25,20)],
                [(8,22),(11,20),(15,21),(19,18),(23,20),(27,22)],
                [(9,22),(13,21),(16,23),(21,20),(24,22)],
                [(12,22),(17,23),(21,22)],[(10,24),(15,23),(19,24)],[(13,24),(16,24)]]
            c.line(strokes[f],SILVER if f in (2,3) else TEAL if f<6 else PATINA)
        else:
            plates=[
                [(12,21),(18,21),(20,23),(15,24),(11,23)],
                [(8,21),(17,20),(23,21),(25,23),(20,25),(10,25),(7,23)],
                [(5,21),(11,20),(14,22),(20,21),(24,20),(28,22),(24,25),(10,26),(4,24)],
                [(6,22),(11,21),(14,23),(20,22),(26,21),(27,23),(22,25),(9,26)],
                [(7,22),(12,22),(15,24),(21,22),(25,23),(21,25),(11,25)],
                [(8,24),(12,23),(15,24),(20,23),(23,24),(19,25),(12,25)],
                [(10,24),(13,24),(16,25),(20,24),(22,25),(15,26)],
                [(12,25),(17,25),(19,26),(13,26)]]
            c.poly(plates[f],CAVE if f>4 else "#6c5a53",INK if f<5 else None)
            if f<5:
                c.line(plates[f][0:2],EDGE if f in (2,3) else BRASS)
                c.line([(16,24),(22,23)],BRASS)
            if 1<=f<=4:
                for x,y in [(8-f,22-f),(23+f,21-f),(15,20-f)]:
                    c.dot(x,y,GOLD if f<4 else BRASS)
        sheet.paste(c.img,(32*f,0))
    sheet.save(OUT/fname,optimize=True)


if __name__=="__main__":
    atlas(False,"form.drydock_sentinel.atlas.png")
    atlas(True,"form.flood_coil.atlas.png")
    skills(False,"fx.thrall_anchor.png")
    skills(True,"fx.thrall_flood.png")
