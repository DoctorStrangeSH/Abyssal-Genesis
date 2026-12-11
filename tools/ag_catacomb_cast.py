"""Generate role-specific 32x32 Catacombs sprite strips (feet at x16 y25)."""
from ag_obsidian_art import OUT, Canvas, strip, basalt, INK, ROCK, EDGE, LIP, GOLD, TEAL, MINT, PALE, FIRE

CLAY = "#96554e"
UMBER = "#553c48"
COPPER = "#bb7955"
BONE = "#cbbda3"
IVORY = "#e9e9d4"
VIOLET = "#836c9b"
ICE = "#a9e0f9"
TAN = "#9c795f"
GAIT = [(-1,1,0),(-2,1,0),(-1,0,-1),(0,0,-1),
        (1,-1,0),(1,-2,0),(0,-1,-1),(0,0,-1)]


def motion(state, f):
    if state=="move":
        a,b,y=GAIT[f]
        return 0,y,a,b
    if state=="attack":
        return [1,1,0,0,-1,0][f],[0,0,1,0,0,0][f],0,0
    if state=="hurt":
        return [-2,-1,-1,0][f],[1,1,0,0][f],0,0
    if state=="death":
        return 0, f*3,0,0
    return 0,-int(f in (2,3)),0,0


def ember(c, x,y, f, cast):
    c.poly([(x-2,y),(x-3,y-3),(x-1,y-5),(x+(f%2),y-7+(f%3)),
            (x+2,y-4),(x+3,y-1),(x+1,y+1)],"#d97d54",INK)
    c.poly([(x-1,y-1),(x-1,y-3),(x+1,y-4),(x+2,y-1),(x,y)],FIRE)
    c.dot(x,y-2,"#fff1c7")
    if cast:
        c.line([(x+3,y-2),(x+5,y-3)],FIRE)
        c.dot(x+6,y-4,"#fff1c7")


def robes(c, role, st, f):
    # Priest: triangular mitre and censer. Sapper: broad field pack and hooked tongs.
    x,y,a,b=motion(st,f)
    if st=="death" and f>=2:
        c.poly([(6,23),(11,19),(16,20),(20,21),(24,23),(24,25),(8,25)],UMBER,INK)
        c.line([(10,24),(12,22),(17,22),(21,24)],CLAY)
        c.line([(20,24),(26,24),(27,22)],GOLD)
        if role=="burner" and f<4:
            c.dot(25,23,FIRE)
        if role=="sapper":
            c.rect((12,20),(15,22),ROCK)
        return
    c.x=x
    c.line([(10+a,24),(13+a,24)],INK,2)
    c.line([(17+b,24),(20+b,24)],INK,2)
    c.y=y
    if role=="burner":
        c.poly([(10,12),(17,10),(21,13),(22,18),(21,22),(25,24),
                (15,25),(7,23),(9,18)],CLAY,INK)
        c.poly([(12,12),(17,11),(20,14),(18,17),(14,18),(10,17)],"#b47462")
        c.poly([(10,18),(14,18),(17,20),(17,24),(9,23)],UMBER)
        c.line([(19,15),(16,17),(16,22),(18,23)],GOLD)
        c.poly([(10,13),(10,9),(14,4),(17,3),(20,7),(22,11),(21,14),(16,14)],"#b57a64",INK)
        c.line([(12,10),(14,6),(17,4),(19,7)],FIRE)
        c.poly([(15,10),(19,9),(21,10),(19,12),(17,12)],INK)
        c.dot(19,10,"#fff1c7")
        ax,ay=[(21,12),(21,11),(23,13),(22,14),(21,15),(21,15)][f] if st=="attack" else (21,14)
        c.line([(19,16),(ax,ay)],INK,3)
        c.line([(19,16),(ax,ay)],COPPER)
        ey=ay+7+(f%3==2)
        c.line([(ax,ay),(ax+1,ey-1)],GOLD)
        c.poly([(ax-2,ey),(ax-1,ey+2),(ax+3,ey+2),(ax+4,ey)],COPPER,INK)
        ember(c,ax+1,ey-1,f,st=="attack" and f<2)
    else:
        working=st=="work"
        if working:
            c.y=1
        basalt(c,6,12,8,11,TAN)
        c.line([(8,13),(12,13),(11,21)],GOLD)
        c.poly([(12,13),(18,11),(21,14),(21,20),(18,23),(12,22),(10,18)],"#737879",INK)
        c.line([(12,14),(14,14),(17,17),(17,21)],GOLD)
        c.poly([(10,13),(10,9),(13,6),(19,6),(21,8),(22,11),(20,14),(15,14)],ROCK,INK)
        c.line([(11,9),(14,7),(18,7),(20,9)],LIP)
        c.line([(14,11),(20,11)],INK,2)
        c.line([(16,11),(19,11)],FIRE)
        tip=[(24,18),(25,19),(26,24),(25,25),(23,19),(23,18)][f] if working or st=="attack" else (24,17)
        c.line([(18,17),tip],INK,3)
        c.line([(18,17),tip],GOLD)
        tx,ty=tip
        c.line([(tx-1,ty),(tx+2,ty-1),(tx+3,ty-3)],LIP)
        c.line([(tx-1,ty),(tx+2,ty+1)],LIP)
        if working and f in (2,3):
            c.dot(28,23,PALE)
            c.dot(26,26,FIRE)


def bones(c, role, st, f):
    x,y,a,b=motion(st,f)
    if st=="death" and f>=2:
        for i,(px,py) in enumerate([(9,23),(14,22),(17,24),(23,23),(26,25)]):
            c.line([(px,py),(px+2,py+1)],BONE if i%2 else IVORY,1)
        if f<=3:
            c.dot(18,21,MINT)
        return
    c.x=x
    c.line([(12+a,20),(12+a,22),(10+a,24),(13+a,25)],INK,3)
    c.line([(13+a,20),(12+a,23)],BONE,1)
    c.line([(17+b,20),(17+b,24),(21+b,25)],INK,3)
    c.line([(17+b,21),(18+b,24),(20+b,24)],BONE)
    c.y=y
    if role=="zero":
        c.poly([(10,13),(13,11),(18,12),(20,16),(21,20),(24,24),(16,24),(10,22),(8,20)],"#41516d",INK)
        c.line([(11,14),(14,14),(17,17),(19,23)],VIOLET,2)
        c.line([(9,19),(12,19),(15,21)],"#64879a")
        c.poly([(10,12),(10,8),(13,5),(18,4),(21,7),(21,11),(18,14),(13,14)],"#334361",INK)
        c.poly([(13,7),(17,6),(20,8),(20,11),(17,13),(14,12),(12,10)],BONE,INK)
        c.line([(15,8),(19,8)],IVORY)
        c.dot(15,9,INK)
        c.dot(18,9,INK)
        c.dot(17,11,MINT)
        c.line([(22,19),(25,16),(27,11 if st!="attack" or f>2 else 18)],TEAL,2)
        c.dot(27,11 if st!="attack" or f>2 else 18,PALE)
    else:
        # Long angular bone-knife and exposed rib cage unlike the living knight.
        c.poly([(11,13),(15,11),(20,13),(21,17),(19,21),(14,22),(11,19)],ROCK,INK)
        for k in range(3):
            c.line([(12,14+k*2),(16,15+k*2),(19,14+k*2)],BONE)
        c.line([(16,13),(16,20)],INK)
        c.dot(16,19,MINT)
        c.poly([(11,12),(11,7),(14,5),(18,5),(21,8),(21,11),(19,12),(18,14),(15,14),(14,12)],BONE,INK)
        c.line([(13,7),(15,6),(18,6),(20,8)],IVORY)
        c.line([(15,9),(20,9)],INK,2)
        c.dot(19,9,MINT)
        h=22 if st!="attack" else 23
        c.line([(18,15),(20,19),(h,17)],BONE,2)
        blade=[(29,14),(27,18),(25,21),(25,12),(26,8),(27,8)][f] if st=="attack" else (27,8)
        bx,by=blade
        width_y = 0 if abs(by-17)>4 else 2
        width_x = 2 if width_y==0 else 0
        c.poly([(h-width_x,17-width_y),(bx-width_x,by-width_y),blade,
                (bx+width_x,by+width_y),(h+width_x,17+width_y)],IVORY,INK)
        c.line([(h,17),(bx,by)],IVORY)
        c.dot(h,17,TEAL)


def mimic(c,st,f):
    x,y,a,b=motion(st,f)
    if st=="disguise":
        x=y=0
    c.x=x
    if st=="death" and f>=2:
        c.poly([(5,22),(9,19),(13,21),(22,20),(26,22),(24,25),(7,25)],UMBER,INK)
        c.line([(9,23),(19,22),(24,23)],GOLD)
        c.rect((17,20),(21,21),ROCK)
        return
    if st!="disguise":
        c.line([(9+a,22),(9+a,24),(6+a,25)],ROCK,2)
        c.line([(21+b,21),(23+b,24),(25+b,25)],ROCK,2)
        c.dot(6+a,25,MINT)
    c.y=y
    op=0 if st=="disguise" else ([6,7,5,3,2,2][f] if st=="attack" else (2+(f%3==2)))
    c.poly([(6,16),(9,13),(23,13),(25,16),(25,22),(23,24),(8,24),(6,21)],"#5b5967",INK)
    c.rect((8,17),(23,21),UMBER)
    c.line([(8,18),(23,18)],INK,2)
    c.line([(8,23),(23,23)],GOLD)
    c.line([(9,19),(9,23)],GOLD)
    c.line([(22,19),(22,23)],GOLD)
    if op:
        c.poly([(8,16-op),(23,16-op),(23,19),(8,19)],INK)
        for idx in range(4):
            px=10+idx*3
            c.line([(px,18-op),(px+1,19-op)],IVORY)
            if op>=5:
                c.dot(px+1,18,MINT)
        if op>=5:
            c.line([(17,17),(23,16),(25,17)],TEAL)
    c.poly([(6,16-op),(8,12-op),(10,11-op),(21,11-op),(24,13-op),(25,16-op),
            (23,17-op),(8,17-op)], "#6e6771",INK)
    c.line([(8,14-op),(10,12-op),(21,12-op),(23,14-op)],LIP)
    c.line([(9,16-op),(22,16-op)],GOLD)
    c.rect((15,15-op),(17,17-op),GOLD)
    c.dot(16,16-op,INK)


def skull(c,st,f):
    if st=="death" and f>=2:
        for i in range(6-f//2):
            c.dot(10+i*3, 21+(i%2)*2, ICE if f<4 else TEAL)
        return
    c.x=[1,2,1,0,-1,0][f] if st=="attack" else 0
    c.y=[0,-1,-2,-2,-1,0,1,1][f]+(f*3 if st=="death" else 0)+(2 if st=="hurt" and f<2 else 0)
    c.poly([(6,17),(9,13),(12,11),(14,7),(16,5),(15,10),(10,16),
            (12,19),(10,23),(5,23),(7,20)], "#3e718f",INK)
    c.line([(8,17),(10,14),(12,13)],ICE)
    c.poly([(10,12),(14,8),(20,8),(24,11),(25,15),(23,18),(23,20),
            (21,22),(16,22),(14,19),(11,17)], BONE,INK)
    c.line([(12,12),(15,9),(20,9),(23,12)], IVORY)
    c.rect((20,13),(23,15),INK)
    c.rect((14,13),(17,15),INK)
    c.dot(22,14,ICE)
    c.dot(16,14,ICE)
    c.dot(20,17,INK)
    c.line([(17,19),(22,19)],INK)
    if st=="attack" and f<3:
        c.line([(22,19),(26,19),(27,18)],ICE,2)
        c.dot(28,19,PALE)


CAST = {
    "enemy.burner": lambda c,s,f: robes(c,"burner",s,f),
    "enemy.sapper": lambda c,s,f: robes(c,"sapper",s,f),
    "species.devourer": lambda c,s,f: bones(c,"skeleton",s,f),
    "species.zero": lambda c,s,f: bones(c,"zero",s,f),
    "species.nerve_stalker": mimic,
    "species.skull": skull,
}


def main():
    OUT.mkdir(exist_ok=True,parents=True)
    for id,draw in CAST.items():
        clips = {"idle":6,"move":8,"attack":6,"hurt":4,"death":6}
        if id=="enemy.sapper":
            clips["work"]=6
        if id=="species.nerve_stalker":
            clips["disguise"]=1
        for state,n in clips.items():
            frames=[]
            for frame in range(n):
                c=Canvas()
                draw(c,state,frame)
                frames.append(c.img)
            strip(frames).save(OUT/f"anim.{id}.{state}.png")
            if state=="idle":
                frames[0].save(OUT/f"{id}.png")


if __name__=="__main__":
    main()
