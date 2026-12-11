"""Original 1× pixel machines, width equal to their playable footprint.
Neutral frame + four active poses; all mechanism activity is wired in Godot.
"""
from ag_obsidian_art import OUT, Canvas, basalt, strip, INK, DARK, ROCK, EDGE, LIP, GOLD, TEAL, MINT, PALE, FIRE, machine

BRONZE = "#a47058"
OLD = "#d2baa0"
LAVENDER = "#b598d2"
VIOLET = "#655675"
MOSS = "#659884"
LEAF = "#a0c98e"
EMBER = "#d27a55"


def base(c,w,y):
    c.poly([(0,y),(4,y-2),(w-5,y-2),(w-1,y),(w-1,y+2),(w-5,y+4),
            (4,y+4),(0,y+2)],DARK,INK)
    c.line([(2,y),(5,y-1),(w-6,y-1),(w-3,y)],EDGE)
    c.line([(4,y+2),(6,y+2)],GOLD)
    c.line([(w-7,y+2),(w-5,y+2)],GOLD)


def facet(c,x,y,variant=0,light=MINT):
    c.poly([(x,y-6),(x+3,y-3),(x+3,y+1),(x,y+5),(x-3,y+2),(x-3,y-2)],TEAL,INK)
    c.poly([(x,y-5),(x+2,y-2),(x,y+1),(x-2,y-2)],light)
    c.line([(x,y+1),(x,y+4)],"#439d9e")
    if variant:
        c.dot(x,y-2,PALE)


def light(c,x,y,f,h=3,color=MINT):
    if f:
        c.dot(x+((f+1)%3)-1,y-(f-1)%h,color)
        if f in (2,4):
            c.dot(x+2,y-2,PALE)


def single(kind,f):
    c=Canvas((16,24))
    base(c,16,19)
    if kind=="mana_crystal":
        c.line([(2,18),(3,12),(5,11)],GOLD,2)
        c.line([(10,11),(12,13),(13,18)],GOLD,2)
        facet(c,7,10-int(f in (2,3)),f)
        c.line([(5,18),(10,18)],TEAL)
        light(c,10,7,f)
    elif kind=="nerve_node":
        basalt(c,3,14,10,7)
        c.poly([(6,18),(6,6),(8,4),(10,6),(10,18)],ROCK,INK)
        c.line([(7,7),(7,17)],LIP)
        for k in range(3):
            y=7+4*k
            c.line([(4,y),(11,y)],GOLD)
            c.dot(8,y,PALE if f and (f-1)%3==k else TEAL)
        c.dot(8,3,MINT if f else EDGE)
    elif kind=="sensor":
        basalt(c,4,15,8,7)
        c.line([(3,17),(2,12),(4,9)],BRONZE,2)
        c.line([(11,9),(13,12),(12,17)],BRONZE,2)
        c.poly([(3,10),(5,6),(10,6),(13,9),(12,13),(9,16),(5,14)],ROCK,INK)
        c.poly([(4,10),(7,8),(10,8),(12,10),(9,13),(6,12)],LIP)
        x=8 if not f else [8,7,8,9,8][f]
        c.rect((x-1,9),(x+1,11),TEAL)
        c.dot(x,10,PALE)
        c.line([(4,13),(8,15),(11,13)],GOLD)
    elif kind=="bone_turret":
        basalt(c,3,13,10,8)
        c.rect((6,12),(9,16),INK)
        recoil=[0,-2,-1,-1,0][f]
        c.poly([(3+recoil,13),(4+recoil,10),(11+recoil,6),(14+recoil,6),
                (14+recoil,9),(7+recoil,14)],OLD,INK)
        c.line([(5+recoil,11),(12+recoil,7)],LIP)
        c.line([(6+recoil,12),(12+recoil,9)],GOLD)
        if f==1:
            c.dot(14,7,PALE)
            c.dot(15,6,MINT)
    elif kind=="guard_post":
        basalt(c,2,14,12,8)
        c.line([(5,16),(5,5),(6,4)],GOLD,2)
        sway=int(f in (2,3))
        c.poly([(6,5),(13,6+sway),(13,14+sway),(10,12+sway),(6,14)],"#355975",INK)
        c.line([(7,6),(11,7+sway)],LIP)
        c.line([(8,8),(10,10),(8,12)],MINT)
        c.rect((4,16),(7,18),GOLD)
    elif kind in ("regen_tissue","soul_well"):
        y=12 if kind=="regen_tissue" else 14
        basalt(c,2,y,12,11 if y==12 else 9)
        col=MOSS if kind=="regen_tissue" else TEAL
        water=LEAF if kind=="regen_tissue" else MINT
        c.poly([(2,y),(5,y-3),(10,y-3),(13,y),(10,y+3),(5,y+3)],OLD,INK)
        c.poly([(4,y),(6,y-2),(10,y-2),(11,y),(9,y+1),(6,y+1)],col)
        c.line([(5,y),(10,y)],water if f else col)
        if kind=="regen_tissue":
            c.line([(7,y-1),(7,y-6),(9,y-7)],MOSS,2)
            light(c,8,y-7,f,color=LEAF)
        else:
            c.line([(5,y+5),(10,y+5)],TEAL)
            light(c,7,y-4,f)
    elif kind=="gene_chamber":
        basalt(c,2,6,12,15)
        c.poly([(5,4),(10,4),(12,7),(12,18),(9,21),(5,20),(3,17),(3,8)],ROCK,INK)
        c.line([(5,5),(10,5),(11,7)],LIP)
        c.rect((5,8),(10,16),TEAL)
        c.line([(6,9),(6,15)],MINT)
        y=10+(f%3)
        c.line([(7,y),(9,y+1),(8,y+3)],PALE)
        c.line([(4,18),(10,18)],GOLD)
    elif kind=="sacrifice_altar":
        c.poly([(1,15),(4,11),(11,11),(14,15),(12,21),(4,21)],ROCK,INK)
        c.poly([(2,15),(5,12),(10,12),(13,15),(10,17),(5,17)],GOLD)
        c.poly([(4,15),(6,13),(9,13),(11,15),(9,16),(6,16)],VIOLET)
        c.line([(5,18),(10,18)],BRONZE)
        c.line([(5,12),(6,8),(8,7),(10,8),(11,12)],OLD)
        c.dot(8,6,LAVENDER if f else EDGE)
    elif kind=="parasite_heart":
        basalt(c,3,15,10,7)
        c.line([(3,18),(3,11),(6,8)],BRONZE,2)
        c.line([(12,18),(13,13),(11,9)],BRONZE,2)
        y=int(f in (2,3))
        c.poly([(4,9+y),(6,6+y),(8,8+y),(10,6+y),(12,8+y),(12,12+y),(8,16+y),(4,12+y)],VIOLET,INK)
        c.line([(6,8+y),(8,10+y),(10,8+y)],LAVENDER)
        c.dot(8,12+y,MINT)
    elif kind=="spore_harvester":
        basalt(c,3,12,10,9)
        c.line([(3,18),(3,10),(5,8),(11,8),(13,10),(13,18)],GOLD,2)
        c.poly([(5,12),(6,10),(9,9),(11,12),(9,15),(6,14)],MOSS,INK)
        c.line([(6,12),(9,11),(10,12)],LEAF)
        light(c,8,8,f,color=LEAF)
        c.rect((6,16),(9,19),DARK)
    elif kind=="thorn_wall":
        for x,y in [(2,9),(5,5),(8,8),(11,6)]:
            c.poly([(x-1,19),(x,y),(x+2,y-2),(x+3,17),(x+2,20)],OLD,INK)
            c.line([(x+1,y+1),(x+1,17)],LIP)
        c.line([(3,15),(12,16)],BRONZE,2)
        c.line([(3,18),(13,19)],GOLD)
    elif kind=="symbiont":
        c.poly([(1,19),(3,15),(3,11),(6,5),(9,6),(11,11),(12,16),(14,19),(10,21),(5,21)],ROCK,INK)
        c.line([(3,18),(5,15),(5,11),(7,8)],MOSS,2)
        c.line([(9,7),(9,12),(12,17)],GOLD)
        c.poly([(6,12),(8,10),(11,13),(8,16)],TEAL,INK)
        c.dot(8,13,PALE if f in (2,4) else MINT)
    elif kind=="void_engine":
        c.poly([(3,18),(3,8),(5,4),(10,4),(13,8),(13,18),(10,20),(6,20)],ROCK,INK)
        c.line([(4,16),(4,9),(6,6),(9,6),(12,9),(12,16)],GOLD)
        c.poly([(6,10),(8,7),(10,10),(11,13),(9,17),(7,17),(5,14)],"#222036")
        c.line([(6,12),(8,9),(10,13),(8,16),(6,13)],VIOLET)
        light(c,8,14,f,color=LAVENDER)
    elif kind=="voss_shard":
        basalt(c,3,15,10,7)
        c.poly([(4,13),(5,8),(8,4),(11,8),(12,13),(9,18),(6,17)],VIOLET,INK)
        c.line([(6,12),(8,6),(10,11),(8,15)],LAVENDER)
        c.dot(8,10,PALE)
        light(c,11,8,f,color=LAVENDER)
    else:
        raise ValueError(kind)
    return c.img


def wide(kind,f):
    if kind=="fusion_chamber":
        c=Canvas((48,36))
        base(c,48,30)
        for x in (4,31):
            basalt(c,x,8,13,24)
            c.rect((x+3,12),(x+9,23),TEAL)
            c.line([(x+4,13),(x+8,13),(x+8,22)],MINT)
            c.line([(x+1,26),(x+10,26)],GOLD)
        basalt(c,19,21,10,11)
        facet(c,23,17,f,LAVENDER)
        c.line([(11,8),(15,5),(32,5),(37,8)],GOLD)
        c.line([(14,15),(18,13),(21,13)],VIOLET)
        c.line([(26,13),(29,13),(32,15)],VIOLET)
        return c.img
    c=Canvas((32,24))
    base(c,32,19)
    if kind=="hunter_nest":
        c.poly([(1,18),(4,10),(8,7),(12,9),(15,15),(20,13),(25,7),(29,10),(30,17),(27,21),(6,21)],ROCK,INK)
        c.line([(4,16),(7,10),(10,9),(13,13),(17,16)],OLD,2)
        c.line([(19,16),(23,11),(25,9),(28,12),(29,16)],OLD,2)
        c.poly([(10,18),(13,15),(20,15),(23,18),(20,20),(13,20)],"#554561")
        c.line([(12,17),(19,17),(21,18)],LAVENDER if f else VIOLET)
        light(c,16,16,f,color=LAVENDER)
    elif kind=="fungal_womb":
        for x,y,r in [(8,13,5),(20,10,8),(26,16,4)]:
            c.line([(x,y),(x-1,19)],OLD,3)
            c.poly([(x-r,y),(x-r+2,y-3),(x,y-6),(x+r-2,y-3),(x+r,y),(x+r-2,y+2),(x-r+2,y+2)],MOSS,INK)
            c.line([(x-r+2,y-1),(x,y-4),(x+r-3,y-2)],LEAF)
            c.dot(x+1,y-2,PALE)
        light(c,16,7,f,color=LEAF)
    elif kind=="alchemy_furnace":
        basalt(c,4,7,24,15)
        c.poly([(8,8),(11,4),(24,4),(27,8),(25,12),(9,12)],ROCK,INK)
        c.line([(10,7),(13,5),(23,5),(25,7)],LIP)
        c.poly([(10,12),(20,12),(23,16),(21,19),(11,19),(9,16)],DARK,INK)
        c.line([(11,17),(21,17)],BRONZE if f==0 else EMBER)
        if f:
            c.poly([(12,17),(14,14-int(f==2)),(16,16),(17,13+f%2),(20,17),(18,18),(14,18)],FIRE)
        c.line([(23,12),(27,12),(27,17),(25,19)],GOLD)
        light(c,20,9,f,color=FIRE)
    else:
        raise ValueError(kind)
    return c.img


SINGLES=("mana_crystal","nerve_node","sensor","bone_turret","guard_post","regen_tissue",
         "soul_well","gene_chamber","sacrifice_altar","parasite_heart","spore_harvester",
         "thorn_wall","symbiont","void_engine","voss_shard")
WIDES=("hunter_nest","fungal_womb","alchemy_furnace","fusion_chamber")
ANIMATED=("mana_crystal","nerve_node","sensor","bone_turret","guard_post","regen_tissue",
          "soul_well","gene_chamber","parasite_heart","spore_harvester","symbiont",
          "void_engine","voss_shard","hunter_nest","fungal_womb","alchemy_furnace",
          "stomach","rune_forge","bone_cradle")


def previous(kind,f):
    im=machine(kind)
    if not f:
        return im
    c=Canvas(im.size)
    c.img.alpha_composite(im)
    if kind=="stomach":
        c.dot(10+2*f,10,LAVENDER)
        c.dot(18-(f%3),8,PALE)
        light(c,14,8,f,color=LAVENDER)
    elif kind=="rune_forge":
        c.line([(14,16),(18,16)],FIRE)
        c.dot(15+(f%3),8,LAVENDER)
        light(c,16,6,f,color=FIRE)
    elif kind=="bone_cradle":
        c.line([(15,15),(16,12),(18,16)],MINT)
        light(c,18,11,f)
    return c.img


def main():
    OUT.mkdir(exist_ok=True,parents=True)
    for k in (*SINGLES,*WIDES):
        draw=single if k in SINGLES else wide
        draw(k,0).save(OUT/f"organ.{k}.png")
    for k in ANIMATED:
        draw=single if k in SINGLES else (wide if k in WIDES else previous)
        strip([draw(k,f) for f in range(5)]).save(OUT/f"machine.{k}.png")


if __name__=="__main__":
    main()
