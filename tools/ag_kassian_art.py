"""Original 48x48 Kassian pose strips and Catacombs relief, aligned to (24, 38)."""
from ag_obsidian_art import Canvas, INK, GOLD, FIRE, strip, OUT

SLATE = "#344357"
STEEL = "#52677b"
SILVER = "#97adba"
BONE = "#e9c48e"
ASH = "#a86a54"
CLOAK = "#573749"
EMBER = "#df774c"


def plate(c, x, y, w, h):
    c.poly([(x+3,y),(x+w-4,y),(x+w-1,y+3),(x+w-2,y+h-4),
            (x+w-5,y+h-1),(x+2,y+h-1),(x,y+h-4),(x,y+3)], SLATE, INK)
    c.poly([(x+3,y+1),(x+w-5,y+1),(x+w-3,y+3),
            (x+w-5,y+5),(x+4,y+4),(x+1,y+5),(x+1,y+3)], STEEL)
    c.line([(x+3,y+1),(x+w-5,y+1)], SILVER)
    c.line([(x+w-2,y+4),(x+w-5,y+h-2),(x+3,y+h-2)], "#202e40")


def halberd(c, pose, hot):
    cx,cy,dx,dy = pose
    ends=(cx-dx*14, cy-dy*14),(cx+dx*16,cy+dy*16)
    c.line(ends,INK,4)
    c.line(ends, GOLD if hot else "#9b7463",2)
    tx,ty=ends[1]
    # Sharp edge and rear hook, drafted in the weapon's local grid.
    def pts(a):
        return [(round(tx+dx*x-dy*y),round(ty+dy*x+dx*y)) for x,y in a]
    c.poly(pts([(-8,0),(-6,-4),(-2,-6),(4,-5),(7,-2),(3,0),(1,4),(-4,5),(-3,1)]),STEEL,INK)
    c.poly(pts([(-5,-3),(-1,-5),(4,-4),(6,-2),(2,-2),(-2,-2)]),FIRE if hot else BONE)
    c.line(pts([(-7,0),(-2,0),(1,-1)]), EMBER if hot else GOLD)
    if hot:
        c.dot(*pts([(4,-7)])[0], "#fff3c9")


def death(c, f, bare):
    if f<2:
        return False
    c.poly([(5,36),(9,32),(18,30),(25,32),(34,31),(42,35),(42,38),
            (32,40),(12,39)],CLOAK,INK)
    plate(c,12,30,17,8)
    plate(c,27,33,12,6)
    if not bare:
        plate(c,7,33,9,5)
    c.line([(17,36),(22,35),(27,35)],GOLD if f<4 else "#725755")
    c.line([(12,41),(33,42),(42,40)], "#926953",2)
    c.poly([(37,38),(44,37),(46,39),(41,42),(38,41)],STEEL,INK)
    return True


def kassian(state, f, bare=False):
    c=Canvas((48,48))
    if state=="death" and death(c,f,bare):
        return c.img
    steps=[(-2,2,0),(-2,3,1),(-1,1,1),(0,0,-1),
           (2,-2,0),(3,-2,1),(1,-1,1),(0,0,-1)]
    a,b,y = steps[f] if state=="move" else (0,0,[0,0,-1,-1,0,0][f%6])
    x=0
    if state=="attack":
        x=[2,2,1,0,-1,0][f]
        y=[1,1,0,-1,0,0][f]
    elif state=="hurt":
        x=[-2,-2,-1,0][f]
        y=[2,2,1,0][f]
    elif state=="death":
        y=f*5
    elif state=="brand":
        y=[0,-1,-1,-1,0,0][f]
    c.x=x
    # Fixed world anchor and grounded alternating steps.
    plate(c,14+a,29,9,10)
    plate(c,24+b,28,10,11)
    c.line([(15+a,36),(20+a,36)],GOLD)
    c.line([(25+b,36),(31+b,36)],GOLD)
    c.y=y
    c.poly([(12,15),(21,15),(32,30),(29,38),(23,34),(14,37),(8,40),(9,32),(7+(a%3),30)],CLOAK,INK)
    c.line([(9,36),(15,32),(18,22)],"#845366")
    c.line([(15,35),(18,33),(21,33)],ASH)
    # Tall split pauldron and a tabard with the Order's broken ray.
    plate(c,14,13,16,19)
    c.poly([(17,25),(25,23),(26,30),(22,34),(18,32)],"#ac735b",INK)
    c.line([(22,25),(22,29),(20,30)], BONE)
    c.dot(23,28,BONE)
    c.poly([(8,16),(10,12),(15,10),(19,12),(20,16),(17,22),(11,22),(8,20)],STEEL,INK)
    c.line([(9,17),(12,13),(15,12),(18,13)],GOLD,2)
    c.line([(10,18),(14,18),(18,16)],SILVER)
    c.line([(11,20),(16,20)],"#28364b")
    if bare:
        c.poly([(17,9),(20,6),(26,6),(29,9),(28,15),(25,19),(20,17),(17,14)],"#ba896c",INK)
        c.poly([(18,10),(19,7),(27,7),(28,9),(24,9),(21,12),(19,15)],"#d8c2a2")
        c.poly([(20,14),(25,14),(28,12),(27,16),(25,18),(22,17)],"#72525a")
        c.line([(24,12),(27,12)],INK)
        c.dot(26,12,FIRE)
        c.line([(20,9),(21,8),(25,8)],BONE)
    else:
        c.poly([(16,15),(16,9),(19,5),(21,4),(24,2),(27,6),(29,10),(30,14),
                (26,19),(20,18)],STEEL,INK)
        c.poly([(18,10),(20,6),(23,5),(26,6),(28,10),(25,10),(23,8),(20,9)],SILVER)
        c.line([(23,5),(24,4),(25,6),(25,10)],GOLD)
        c.poly([(21,12),(28,10),(29,12),(27,15),(22,15)],INK)
        c.line([(24,12),(26,12),(28,11)],FIRE)
        c.line([(22,16),(26,17),(28,15)],GOLD)
    # Foreground silhouette: swinging blade, forearm and visible grip.
    pose=(30,23,0.42,-0.83)
    if state=="brand":
        pose=[(29,23,.5,-.83),(31,21,.36,-.76),(28,22,.02,-.82),
              (24,23,-.28,-.85),(21,22,-.51,-.82),(19,22,-.63,-.75)][f]
    elif state=="attack":
        pose=[(27,24,.75,-.12),(27,25,.75,.24),(28,26,.69,.53),
              (29,24,.65,.14),(28,22,.55,-.58),(29,23,.42,-.83)][f]
    if state=="death":
        pose=(24,26,.71,.43)
    halberd(c,pose,state=="brand" or (bare and state=="attack"))
    hx,hy,*_=pose
    c.poly([(24,17),(28,16),(hx+2,hy-2),(hx+3,hy+2),
            (hx-2,hy+3),(24,22)],SLATE,INK)
    c.line([(25,17),(28,18),(hx,hy)],SILVER)
    c.dot(hx+1,hy+1,GOLD)
    if state=="attack" and f<2:
        c.line([(32,27),(36,29),(40,29),(43,27)],"#cf8a6c" if bare else "#c1a17f")
        if f==0:
            c.dot(44,25,BONE)
    return c.img


def floor_relief():
    c=Canvas((72,52))
    outside=[(0,22),(12,7),(25,1),(46,1),(60,7),(71,22),(71,29),
             (59,44),(45,50),(26,50),(12,44),(0,29)]
    c.poly(outside,"#272f3a","#161c28")
    for x,y,col in [(1,1,"#4f4f54"),(4,3,"#665d57"),(6,5,"#222a37")]:
        p=[(round(35.5+(a-35.5)*(1-x/36)),round(26+(b-26)*(1-y/26))) for a,b in outside]
        c.line(p+[p[0]],col)
    c.poly([(34,6),(37,6),(40,9),(37,12),(34,12),(31,9)], "#667271","#2b3941")
    c.poly([(34,40),(37,40),(40,43),(37,46),(34,46),(31,43)], "#667271","#2b3941")
    for sx in (-1,1):
        for sy in (-1,1):
            x,y=36+sx*23,26+sy*13
            c.line([(x,y+sy*3),(x+sx*3,y),(x,y-sy*3),(x-sx*3,y),(x,y+sy*3)],"#806850")
            c.dot(x,y,"#a5805e")
            c.line([(x-sx*8,y+sy*5),(x-sx*11,y+sy*6),(x-sx*15,y+sy*6)], "#4e5157")
    c.line([(15,23),(21,23),(25,20),(28,20)],"#665d57")
    c.line([(43,32),(49,32),(52,28),(58,28)],"#665d57")
    return c.img


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    for bare in (False,True):
        key="boss.iron_executioner"+(".unhelmed" if bare else "")
        for state,n in [("idle",6),("move",8),("attack",6),("hurt",4),("death",6),("brand",6)]:
            if bare and state=="brand":
                continue
            frames=[kassian(state,f,bare) for f in range(n)]
            strip(frames).save(OUT/f"anim.{key}.{state}.png")
            if state=="idle":
                frames[0].save(OUT/f"{key}.png")
    floor_relief().save(OUT/"hall.core-relief.png")
    helm=kassian("idle",0).crop((16,2,31,16))
    helm.save(OUT/"effect.kassian-helm.png")


if __name__=="__main__":
    main()
