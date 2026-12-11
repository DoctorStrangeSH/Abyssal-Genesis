"""Original 32px Grave Captain and Crypt Duelist sprite atlases."""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES


def draw(c,state,f,captain):
    bone="#b1ae95"
    lit="#e4d8b1"
    dim="#726f66"
    robe="#6d434b" if captain else "#374d5a"
    trim="#d0a578" if captain else "#7ea5a8"
    gait=[(-1,1,1,0),(-2,1,2,0),(-1,1,1,0),(0,0,0,0),
          (1,-1,0,1),(1,-2,0,2),(1,-1,0,1),(0,0,0,0)]
    a,b,la,lb=gait[f] if state=="move" else (0,0,0,0)
    if state=="death" and f>=3:
        for i,(x,y) in enumerate([(7,24),(12,23),(17,24),(23,22)]):
            if f+i<8:
                c.poly([(x-2,y),(x,y-2),(x+3,y-1),(x+2,y+1),(x-1,y+1)],dim,INK)
                c.line([(x-1,y),(x+1,y-1)],lit)
        c.dot(10,24,trim)
        return
    if state in ("idle","move"):
        c.y=-int(f in (2,3))
    elif state=="hurt":
        c.x=[-2,-2,-1,0][f]; c.y=[1,2,1,0][f]
    elif state=="attack":
        c.x=[-1,-1,0,1,0,0][f]; c.y=[0,-1,-1,1,1,0][f]
    elif state=="role_skill":
        c.x=[0,-1,0,0,0,0][f]; c.y=[0,-1,-1,0,1,0][f]
    elif state=="death":
        c.x=-f; c.y=f*2
    body_y=c.y
    c.y=0
    for x,lift in [(10+a,la),(18+b,lb)]:
        c.line([(x+1,19),(x,24-lift),(x+4,24-lift)], INK, 3)
        c.line([(x+1,20),(x,23-lift),(x+3,24-lift)],dim,2)
        c.dot(x+3,24-lift,bone)
    c.y=body_y
    if captain:
        # Banner is held behind the skull. The notch and crossbar stay visible
        # when the other hand swings, so the role reads at game scale.
        up=[0,-1,-2,-1,0,0][f] if state=="role_skill" else 0
        c.line([(5,21),(5,5+up)],INK,2)
        c.line([(5,21),(5,5+up)],"#9a765c")
        c.poly([(5,5+up),(12,5+up),(11,8+up),(13,10+up),(6,11+up),(5,9+up)],robe,INK)
        c.line([(6,6+up),(10,6+up)],trim)
        c.line([(8,7+up),(8,9+up)],"#e5b080")
        c.poly([(9,13),(13,10),(19,10),(23,13),(21,19),(17,22),(11,21),(9,18)],"#48474f", INK)
        c.poly([(9,13),(13,11),(17,13),(15,17),(12,17)],"#766a64",INK)
        c.line([(10,13),(13,12),(15,13)],trim)
        c.poly([(11,15),(13,16),(15,16),(16,20),(14,22),(10,21)],robe,INK)
        c.poly([(15,5),(21,5),(23,7),(22,11),(19,13),(15,11),(14,8)],bone,INK)
        c.line([(16,6),(20,6),(21,7)],lit)
        c.line([(18,9),(22,8)],INK,2)
        c.dot(21,8,"#dbb685")
        c.line([(17,11),(20,11)],dim)
        hand=[(21,17),(21,12),(24,9),(24,16),(24,19),(21,17)][f] if state=="attack" else (21,16)
        x,y=hand
        c.line([(19,13),(x,y)],INK,3)
        c.line([(19,13),(x,y)],bone)
        c.poly([(x-1,y),(x+1,y-2),(x+6,y-2),(x+4,y+1),(x+1,y+2)],"#85767a",INK)
        c.line([(x+2,y-1),(x+5,y-1)],trim)
    else:
        # Angled hood and long, thin sword replace the standard's solid shape.
        c.poly([(7,17),(10,12),(13,9),(17,10),(22,13),(21,18),(16,20),(9,22)],robe,INK)
        c.poly([(8,18),(11,14),(14,12),(17,13),(16,17),(13,19),(8,21)],"#546476",INK)
        c.line([(9,18),(12,15),(15,14)],trim)
        c.poly([(13,10),(14,6),(18,4),(22,6),(23,10),(20,13),(16,12)],"#61717a",INK)
        c.poly([(16,8),(20,7),(22,9),(21,11),(18,12),(16,10)],bone,INK)
        c.line([(18,9),(21,9)],INK)
        c.dot(21,9,"#d4dfca")
        x,y=([(20,15),(20,11),(21,8),(21,16),(21,17),(20,15)][f] if state=="attack" else
            ([(20,15),(20,13),(21,12),(21,13),(20,15),(20,15)][f] if state=="role_skill" else (20,15)))
        c.line([(17,14),(x,y)],INK,3)
        c.line([(17,14),(x,y)],lit)
        c.line([(x-1,y+2),(x+2,y-1)],INK,2)
        c.line([(x+1,y),(x+7,y-4)],INK,3)
        c.line([(x+1,y),(x+7,y-4)],"#b6cbc7")
        c.dot(x+6,y-4,"#e2efe0")
        c.dot(x+1,y,trim)


if __name__=="__main__":
    for key,captain in [("form.grave_captain",True),("form.crypt_duelist",False)]:
        sheet=Image.new("RGBA",(256,192))
        for row,(state,count) in enumerate(FRAMES.items()):
            for f in range(count):
                c=Canvas();draw(c,state,f,captain);sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png",optimize=True)
