"""Generate the editable, original pixel sprites for the Obsidian art pass.

Frame anchors: actors (16, 25); portal 32x24; Core float in rows 0..22.
Run from any directory: python tools/ag_obsidian_art.py (requires Pillow).
"""
from pathlib import Path
import sys
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
INK = "#101522"
DARK = "#202c3e"
ROCK = "#384e66"
EDGE = "#59758b"
LIP = "#8ea7b0"
GOLD = "#c69b6b"
TEAL = "#328c94"
MINT = "#81dbd0"
PALE = "#d5fff2"
FIRE = "#f4b474"


class Canvas:
    def __init__(self, size=(32, 32)):
        self.img = Image.new("RGBA", size)
        self.d = ImageDraw.Draw(self.img)
        self.x, self.y = 0, 0

    def transform(self, pts):
        return [(x + self.x, y + self.y) for x, y in pts]

    def poly(self, pts, fill, outline=None):
        self.d.polygon(self.transform(pts), fill, outline)

    def line(self, pts, fill, width=1):
        self.d.line(self.transform(pts), fill, width)

    def dot(self, x, y, color):
        self.d.point((x+self.x, y+self.y), color)

    def rect(self, a, b, fill):
        self.d.rectangle(self.transform([a, b]), fill)


def basalt(c, x, y, w, h, light=EDGE):
    c.poly([(x+2,y),(x+w-3,y),(x+w-1,y+2),(x+w-1,y+h-3),(x+w-3,y+h-1),(x+1,y+h-1),(x,y+h-3),(x,y+2)], ROCK, INK)
    c.poly([(x+2,y+1),(x+w-3,y+1),(x+w-2,y+3),(x+3,y+3),(x+1,y+5),(x+1,y+3)], light)
    c.line([(x+w-2,y+4),(x+w-3,y+h-2),(x+2,y+h-2)], DARK)


def golem(c, state, f):
    # Fixed world anchor: the planted heel stays at row 25; only the passing
    # foot clears the floor. The hammer arm moves farther than the torso.
    gait = [(-2,1,0,1,0),(-2,2,0,1,1),(-1,1,0,2,0),(0,0,0,1,-1),
            (1,-2,1,0,0),(2,-2,1,0,1),(1,-1,2,0,0),(0,0,1,0,-1)]
    l,r,ll,rl,body = gait[f] if state == "move" else (0,0,0,0,0)
    if state == "idle":
        body = [0,0,-1,-1,0,0][f]
    if state == "death" and f >= 2:
        for x,y,w,h in [(6,22,6,4),(12,20+min(f-2,2),8,5),(21,23,5,3),(18,24,4,2)]:
            basalt(c,x,y,w,h)
        c.dot(15,23, MINT if f == 2 else TEAL)
        return
    if state == "attack":
        body = [1,-1,-2,1,1,0][f]
    elif state == "hurt":
        body = [1,2,0,0][f]
    elif state == "death":
        body = f*3
    basalt(c,8+l,19-ll,7,7)
    basalt(c,17+r,19-rl,8,7)
    c.x = [-1,-2,-1,1,1,0][f] if state == "attack" else (-min(f+1,2) if state == "hurt" else 0)
    c.y = body
    basalt(c,5,12,8,9)
    c.poly([(9,11),(13,8),(20,9),(24,13),(22,18),(18,22),(11,20),(9,17)], ROCK, INK)
    c.poly([(11,11),(14,10),(19,10),(21,12),(18,14),(12,14)], EDGE)
    c.line([(10,17),(14,20),(19,19),(21,17)], DARK, 2)
    c.line([(7,14),(10,15),(10,18)], "#6c828a")
    c.poly([(16,13),(19,15),(16,19),(14,16)], GOLD, INK)
    c.poly([(16,14),(18,15),(16,17),(15,16)], MINT)
    c.dot(16,15, PALE)
    basalt(c,13,5,9,8,LIP)
    c.rect((17,9),(20,10),INK)
    c.line([(18,9),(20,9)], MINT)
    ax,ay = [(19,12),(20,7),(23,5),(23,14),(23,16),(21,14)][f] if state == "attack" else (21-int(r>0), 13+int(r<0))
    c.line([(21,13),(ax+3,ay+4)], DARK, 4)
    c.line([(21,13),(ax+3,ay+4)], ROCK, 2)
    basalt(c,ax,ay,7,8)
    c.line([(ax+1,ay+3),(ax+4,ay+3),(ax+5,ay+2)], GOLD)
    c.dot(ax+4,ay+4, "#6a654f")


def slime(c, state, f):
    # Two height controls keep the rear compressed while the front pours over
    # the ground. The bottom contour is anchored, except in the death strip.
    rear, front, span, dx = {
        "idle": [(8,9,0,0),(8,9,0,0),(9,10,-1,0),(9,10,-1,0),(8,9,0,0),(7,8,1,0)],
        "move": [(8,8,0,-1),(10,7,1,-1),(10,9,-1,-1),(9,11,-1,0),(7,11,1,1),(6,9,2,2),(7,8,2,1),(8,8,1,0)],
        "attack": [(9,7,0,-1),(10,6,1,-2),(8,10,1,0),(5,9,2,2),(6,8,2,2),(7,8,1,1)],
        "hurt": [(8,7,1,-1),(7,6,2,-2),(7,8,1,-1),(8,9,0,0)],
        "death": [(8,8,0,0),(6,6,1,0),(4,4,2,0),(2,2,3,0),(1,1,3,0),(1,1,2,0)],
    }[state][f]
    lx, rx, a, b = 7-span+dx, 24+span+dx, 25-rear, 25-front
    if state == "attack" and f == 3:
        rx += 1
    c.poly([(lx,24),(lx,22),(lx+2,21),(lx+4,a+1),(lx+7,a),(rx-7,b),(rx-4,b+1),
            (rx-2,min(22,b+4)),(rx,23),(rx,24),(rx-3,25),(lx+3,25)], "#247a84", INK)
    if rear <= 4:
        c.line([(lx+3,24),(rx-3,24)], "#4bacad")
        for a,b in [(lx+1,22),(rx-3,21),(rx+2,24)]:
            c.dot(a,b, TEAL)
        return
    c.poly([(lx+2,23),(lx+5,a+3),(lx+8,a+1),(rx-7,b+1),(rx-4,b+2),(rx-2,22),(rx-4,23)], "#49bcb7")
    c.line([(lx+5,a+4),(lx+7,a+2),(lx+10,a+2)], "#a2e8d6")
    c.dot(lx+6,a+5,MINT)
    c.poly([(lx+4,24),(lx+10,22),(rx-5,23),(rx-3,24)], "#28596f")
    ey = min(21,b+5) if state != "attack" or f < 2 else min(22,b+6)
    for x in (rx-8, rx-4):
        c.rect((x,ey),(x+1,ey+1),INK)
        if state != "hurt":
            c.dot(x,ey,PALE)
    if state == "attack" and f == 3:
        c.line([(rx-4,22),(rx-2,22),(rx-1,23)], MINT)
    c.dot(lx+8,22, "#f5cf7a")


def order(c, state, f, role):
    dark, mid, light = {
        "knight": ("#604557","#9a665d","#e9ae82"),
        "pilgrim": ("#503f54","#7c5866","#d9a07d"),
        "raider": ("#663d48","#a35451","#eca576"),
    }[role]
    gait = [(-1,1,0),(-2,1,0),(-1,0,-1),(0,0,-1),(1,-1,0),(1,-2,0),(0,-1,-1),(0,0,-1)]
    a,b,y = gait[f] if state == "move" else (0,0,-int(state=="idle" and f in [2,3]))
    if state == "death" and f >= 2:
        c.poly([(6,23),(13,20),(18,21),(23,24),(24,25),(8,25)], dark,INK)
        c.line([(11,24),(18,23),(22,24)],mid)
        c.rect((15,22),(18,23),GOLD)
        return
    c.x = [-1,-1,1,3,2,0][f] if state == "attack" else -int(state=="hurt")
    c.rect((11+a,20),(14+a,25), INK)
    c.rect((16+b,20),(20+b,25), INK)
    c.line([(11+a,24),(13+a,24)], light)
    c.line([(17+b,24),(19+b,24)], mid)
    c.y = y + (f*3 if state=="death" else 0)
    c.poly([(12,10),(19,10),(22,14),(21,21),(16,23),(10,21),(9,16)], dark, INK)
    c.poly([(12,12),(18,11),(20,14),(18,18),(12,18),(10,16)],mid)
    c.line([(13,12),(16,12),(19,13)], light)
    c.line([(11,19),(14,20),(19,19)], INK)
    c.dot(16,19,GOLD)
    if role == "knight":
        basalt(c,12,5,10,9,light)
        c.line([(16,9),(20,9)],INK)
        c.line([(17,10),(20,10)],FIRE)
        c.poly([(8,13),(13,13),(15,15),(14,20),(11,23),(8,21),(7,17)],mid,INK)
        c.line([(9,14),(9,19),(11,21)],light)
        c.line([(10,16),(12,16)],GOLD)
    else:
        c.poly([(11,12),(11,8),(14,5),(18,5),(21,8),(22,12),(19,14),(13,14)],mid,INK)
        c.line([(13,8),(15,6),(18,6),(20,8)],light)
        c.line([(16,10),(20,10)],INK,2)
        c.dot(19,10,FIRE)
        if role=="raider":
            c.line([(12,15),(14,18),(16,20)],light)
    sx, sy = ([(22,15),(20,12),(24,13),(23,17),(24,18),(23,17)][f] if state=="attack" else (22+b,17))
    if role == "pilgrim":
        c.line([(sx,23),(sx,9)],INK,3)
        c.line([(sx,23),(sx,10)],GOLD)
        c.poly([(sx-1,8),(sx,6),(sx+1,8),(sx+1,10),(sx-1,10)],FIRE,mid)
    else:
        c.line([(sx-2,sy+3),(sx,sy),(sx+4,sy-6 if state!="attack" or f!=3 else sy)],INK,3)
        c.line([(sx,sy),(sx+4,sy-6 if state!="attack" or f!=3 else sy)],light)
        c.dot(sx,sy,GOLD)


def wisp(c,state,f):
    lift = [0,-1,-2,-2,-1,0,1,1][f]
    if state=="death" and f>=2:
        for k in range(5-f//2):
            c.dot(10+k*4,19+(k%2)*2, TEAL if f>3 else MINT)
        return
    c.y = lift + (f*3 if state=="death" else 0)
    c.x = [0,-1,2,4,2,0][f] if state=="attack" else 0
    c.poly([(7,17),(12,16),(10,13),(13,8),(16,5),(16,9),(20,11),(23,15),(23,19),(20,22),(16,23),(12,21),(10,20)],TEAL,INK)
    c.poly([(12,16),(15,11),(16,10),(20,12),(22,15),(22,18),(19,20),(16,21),(13,19)],MINT)
    c.poly([(15,15),(17,12),(20,14),(21,16),(19,19),(16,19)],PALE)
    c.dot(18,16,INK)
    c.dot(20,16,INK)
    c.dot(7,19,MINT)
    c.dot(9,22,TEAL)


def crystal(c, dx, dy):
    c.x, c.y = dx,dy
    c.poly([(15,1),(23,7),(23,13),(18,21),(14,22),(8,15),(8,8)],TEAL,INK)
    c.poly([(15,2),(16,12),(9,14),(9,8)],"#5eb9b5")
    c.poly([(16,12),(22,7),(22,13),(18,20),(15,21)],"#267a87")
    c.poly([(15,3),(21,7),(16,11),(12,8)],MINT)
    c.poly([(15,4),(17,7),(16,12),(14,10)],PALE)
    c.line([(9,14),(15,15),(16,12),(20,12)], "#96e5d7")
    c.x,c.y=0,0


def core():
    c=Canvas()
    crystal(c,0,0)
    c.dot(6,9,MINT)
    c.dot(26,12,TEAL)
    c.poly([(0,27),(5,23),(26,23),(31,26),(31,29),(26,31),(6,31),(0,29)],DARK,INK)
    c.line([(2,27),(6,24),(25,24),(29,27),(25,28),(6,28),(2,27)],EDGE)
    c.line([(10,24),(13,26),(19,26),(22,24)],GOLD)
    c.line([(7,29),(10,29)],MINT)
    c.line([(22,29),(25,29)],MINT)
    return c.img


def core_fractures():
    """Two hand-keyed damage overlays, clipped to occupied crystal pixels."""
    base = core().crop((0, 0, 32, 23))
    atlas = Image.new("RGBA", (64, 23))
    for stage in range(2):
        c = Canvas((32, 23))
        crack = [(19,5),(17,8),(18,10),(15,12),(16,14),(14,17),(15,19)]
        c.line(crack, "#183e4c", 2)
        c.line([(19,6),(17,8),(18,10),(15,12),(16,14)], "#d0cc9d" if stage == 0 else "#fdc487")
        c.line([(16,11),(13,11),(11,9)], "#295968" if stage == 0 else "#8c4751")
        if stage:
            c.line([(19,6),(21,8),(21,11),(19,13),(20,16),(18,19)], "#2b243b", 2)
            c.line([(19,6),(21,8),(21,11),(19,13),(20,16),(18,19)], "#ea986b")
            c.line([(15,12),(12,14),(12,17)], "#a86364")
            c.dot(17,8,"#ffe2a6")
            c.dot(20,11,"#ffe2a6")
            c.dot(15,13,"#fff0c1")
            c.dot(16,15,"#f6bb85")
        for y in range(base.height):
            for x in range(base.width):
                if base.getpixel((x, y))[3] == 0:
                    c.img.putpixel((x, y), (0, 0, 0, 0))
        atlas.paste(c.img, (32 * stage, 0))
    return atlas


def machine(tag, frame=0):
    w = 32 if tag in ("stomach","incubator","rune_forge","bone_cradle") else 16
    h = 24
    c=Canvas((w,h))
    cx=w//2
    c.poly([(0,20),(4,17),(w-5,17),(w-1,20),(w-1,22),(w-5,23),(4,23),(0,22)],DARK,INK)
    c.line([(2,20),(5,18),(w-6,18),(w-3,20)],EDGE)
    if tag=="incubator":
        c.poly([(5,20),(5,9),(10,3),(15,1),(21,2),(26,7),(27,20),(21,20),(21,9),(18,5),(13,5),(10,9),(10,20)],ROCK,INK)
        c.line([(6,18),(6,9),(11,4),(15,2),(20,3),(25,7),(26,17)],LIP)
        c.line([(9,19),(9,9),(13,5),(18,5),(22,9),(22,19)],GOLD)
        c.poly([(11,18),(11,10),(14,6),(17,6),(21,10),(21,18),(19,20),(12,20)],"#19262e")
        c.line([(12,17),(12,10),(15,7),(17,7),(20,10),(20,17)],"#3a565d")
        if frame:
            # Three stepped sheets of turquoise light, clipped to the arch.
            c.poly([(12,16),(12,11),(15,8),(18,9),(20,12),(20,17),(18,19),(13,19)],"#254d55")
            for k in range(3):
                y=15-(frame*2+k*3)%7
                x=13+(k*2+frame)%5
                c.line([(x,y+2),(x+1,y),(x+2,y-1)], (TEAL,MINT,PALE)[k])
        c.line([(11,21),(20,21)],MINT if frame else "#527477")
        c.dot(15,3,PALE)
    elif tag=="stomach":
        basalt(c,5,9,22,13)
        c.poly([(5,10),(9,7),(23,7),(27,10),(23,14),(9,14)],GOLD,INK)
        c.poly([(8,10),(11,9),(21,9),(24,10),(21,12),(11,12)],"#645878")
        c.line([(11,10),(17,10),(19,11)],"#d0a6de")
        c.line([(6,15),(9,17),(21,17),(25,15)],GOLD)
        c.rect((14,18),(17,20),INK)
        c.dot(15,19,MINT)
    elif tag=="ore_drill":
        basalt(c,2,5,12,15)
        c.line([(4,6),(8,3),(12,4),(14,7)],GOLD,2)
        c.rect((5,7),(10,11),INK)
        c.line([(6,9),(9,9)],FIRE if frame else "#6d5144")
        shift = 1 if frame == 2 else 0
        c.poly([(4,12+shift),(11,12+shift),(10,17+shift),(8,21+shift),(6,18+shift)],LIP,INK)
        for k in range(3):
            y=13+(k*2+frame)%6+shift
            c.line([(6+(y>16),y),(10-(y>16),y-1)],DARK)
        if frame:
            # Fresh ore chips fly off the bit close to the plinth.
            chips = [((3,19),(12,20)), ((2,17),(13,18)), ((4,15),(14,16))][frame-1]
            for i, (x, y) in enumerate(chips):
                c.dot(x,y, FIRE if i == 0 else "#bc9066")
            c.dot(8,21,"#eab681")
    elif tag=="rune_forge":
        basalt(c,4,8,24,13)
        c.poly([(5,9),(10,5),(24,5),(27,9),(21,13),(7,13)],GOLD,INK)
        c.poly([(10,8),(21,7),(24,9),(19,11),(9,11)],DARK)
        c.line([(13,8),(15,8),(16,10),(18,10)],MINT)
        c.poly([(11,14),(21,14),(21,17),(18,19),(13,19),(11,17)],INK)
        c.line([(13,16),(19,16)], "#c5744e")
        c.line([(14,17),(18,17)], FIRE)
    elif tag=="bone_cradle":
        basalt(c,4,12,24,9)
        for x in (6,20):
            c.poly([(x,18),(x,8),(x+3,4),(x+7,3),(x+7,7),(x+4,10),(x+4,18)],EDGE,INK)
            c.line([(x+1,12),(x+1,9),(x+4,6),(x+6,5)],LIP)
        c.poly([(13,15),(16,10),(20,14),(19,18),(15,19)],TEAL,INK)
        c.line([(16,12),(15,15),(17,16)],MINT)
    return c.img


def wall(i):
    c=Canvas((16,16))
    c.rect((0,0),(15,15),"#181f2d")
    c.rect((0,3),(15,13),"#354052")
    c.line([(0,3),(15,3)],"#4e5e70")
    c.line([(0,5),(15,5)],"#3f4e62")
    c.line([(0,10),(15,10)],"#283145")
    c.line([(0,13),(15,13)],"#252e3d")
    c.line([(0,14),(15,14)],"#111825")
    a=4+i*2
    c.line([(a,6),(a,9)],"#263042")
    c.line([(15-a,11),(15-a,13)],"#242c39")
    if i==3:
        c.rect((5,5),(10,11),"#202a39")
        c.line([(6,10),(8,7),(9,10)],TEAL)
        c.dot(8,7,MINT)
    return c.img


def cavern_edge(side):
    c=Canvas((16,16))
    c.rect((0,0),(15,15),"#181f2d")
    if side=="south":
        c.poly([(0,8),(15,8),(15,15),(0,15)],"#374357")
        c.line([(0,8),(15,8)],"#617183")
        c.line([(0,11),(15,11)],"#253044")
        c.line([(4,9),(4,11)],"#253044")
        c.line([(10,12),(10,15)],"#222c3f")
    if side in ("east","west"):
        x=10 if side=="east" else 0
        c.rect((x,0),(x+5,15),"#344153")
        edge=x+5 if side=="east" else x
        c.line([(edge,0),(edge,15)],"#516275")
        c.line([(x,4),(x+5,4)],"#273145")
        c.line([(x,11),(x+5,11)],"#263145")
    return c.img


def brazier(f):
    c=Canvas((16,28))
    c.poly([(6,18),(9,18),(10,22),(8,25),(7,25),(5,22)],ROCK,INK)
    c.line([(6,21),(9,21)],GOLD)
    c.poly([(4,18),(5,16),(10,16),(11,18),(9,20),(6,20)],GOLD,INK)
    c.poly([(5,16),(5,13),(6,12),(6+(f%2),8-(f%3)),(9,12),(10,11),(10,16),(8,18),(7,18)],"#c26948")
    c.poly([(7,17),(6,15),(8,11+(f%2)),(9,15),(8,17)],FIRE)
    c.dot(8,15,"#fff1c2")
    c.dot(7+(f+1)%3,5+f%2,"#a47b5c")
    return c.img

def strip(images):
    w,h=images[0].size
    out=Image.new("RGBA",(w*len(images),h))
    for i,img in enumerate(images):
        out.paste(img,(i*w,0))
    return out


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    names = {
        "species.bone_crawler": golem,
        "species.blood_tick": slime,
        "species.lymphatic": wisp,
        **{"enemy."+role: (lambda c,s,f,role=role: order(c,s,f,role)) for role in ["knight","raider","pilgrim"]},
    }
    allies_only = "--allies-only" in sys.argv
    for key, draw in names.items():
        if allies_only and key not in {"species.bone_crawler", "species.blood_tick"}:
            continue
        for state,n in [("idle",6),("move",8),("attack",6),("hurt",4),("death",6)]:
            frames=[]
            for f in range(n):
                c=Canvas()
                draw(c,state,f)
                frames.append(c.img)
            strip(frames).save(OUT/f"anim.{key}.{state}.png")
            if state=="idle":
                frames[0].save(OUT/f"{key}.png")
    if allies_only:
        return
    altar = core()
    altar.save(OUT/"organ.heart.png")
    core_fractures().save(OUT/"organ.heart-fractures.png")
    from ag_logo import hexc, shade_word, word_mask
    top = shade_word(word_mask("ABYSSAL", 3, 3), hexc("e2fff4"), hexc("6da6a6"), hexc("f5fff4"), hexc("3f6572"))
    bottom = shade_word(word_mask("GENESIS", 2, 4), hexc("eac99e"), hexc("9d7456"), hexc("fff1d2"), hexc("6d4a3d"))
    logo = Image.new("RGBA", (top.width+4, top.height+bottom.height+9))
    logo.alpha_composite(top, (1,0))
    logo.alpha_composite(bottom, (1,top.height+1))
    d = ImageDraw.Draw(logo)
    y = logo.height-3
    d.line([(3,y),(top.width-3,y)], fill="#685647")
    d.line([(3,y),(23,y)], fill=GOLD)
    d.polygon([(top.width-2,y),(top.width,y-2),(top.width+2,y),(top.width,y+2)], fill=MINT)
    logo.save(OUT/"title-logo.png")
    for tag in ["incubator","stomach","ore_drill","rune_forge","bone_cradle"]:
        machine(tag).save(OUT/f"organ.{tag}.png")
    strip([machine("incubator",i) for i in range(4)]).save(OUT/"field.gate.png")
    strip([machine("ore_drill",i) for i in range(4)]).save(OUT/"field.drill.png")
    for side in ["void","south","east","west"]:
        cavern_edge(side).save(OUT/f"wall.{side}.png")
    for f in range(6):
        brazier(f).save(OUT/f"catacombs.torch{f}.png")
    for i in range(4):
        wall(i).save(OUT/f"wall.{i}.png")
        c=Canvas()
        c.rect((0,0),(31,31),["#293142","#2d3647","#2a3141","#2e3645"][i])
        c.line([(0,31),(31,31)],"#242b39")
        c.line([(31,0),(31,30)],"#242b39")
        c.line([(0,0),(30,0)],"#354153")
        c.line([(0,1),(0,29)],"#323c4b")
        c.line([(31,20+i),(27,20+i),(24,17+i),(20,17+i)],"#252d3b")
        c.line([(24,18+i),(21,20+i),(21,22+i)],"#2c3544")
        c.line([(4+i,6+i),(10+i,6+i)],"#334054")
        c.line([(6,26-i),(11,26-i)],"#303b4a")
        for x in range(2):
            for y in range(2):
                c.img.crop((16*x,16*y,16*x+16,16*y+16)).save(OUT/f"slab.{i}_{x}{y}.png")


if __name__=="__main__":
    main()
