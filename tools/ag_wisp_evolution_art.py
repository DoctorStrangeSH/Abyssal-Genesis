"""Original 1× pixel cels for the two Soul Wisp evolutions."""
from PIL import Image
from ag_obsidian_art import Canvas, OUT
from ag_ooze_evolution_art import FRAMES

INK = "#171b26"
BRONZE = "#a18057"
GOLD = "#e0b573"
GLASS = "#51414c"
TEAL = "#48787b"
MINT = "#9dc3ae"
PORCELAIN = "#d2ccb1"
WHITE = "#f7e5b7"


def vigil(c, f, tail, open_):
    # A bronze vigil lamp under a single hinge, with smoke tracing its wake.
    c.poly([(13,17),(12-tail,21),(9-tail,23),(15-tail,22),
            (19,17),(18,15)], GLASS)
    c.line([(13,18),(12-tail,21),(10-tail,22)], "#85626a")
    c.poly([(12,9),(16,7),(20,9),(18,10),(14,10)], BRONZE, INK)
    c.line([(13,9),(16,8),(18,9)], GOLD)
    c.poly([(12-open_,11),(19+open_,11),(21+open_,14),(19,19),
            (14,20),(11-open_,17),(10-open_,14)], "#403242", INK)
    c.poly([(12-open_,12),(15,11),(14,15),(12-open_,16)], "#967066")
    c.poly([(16,11),(19,12),(19,15),(17,18),(15,18),(15,15)], "#ac6857")
    wick = 1 if f in (2,3,4) else 0
    c.poly([(15,16),(15,13-wick),(16,14-wick),(17,12-wick),
            (18,15),(17,18),(16,18)], GOLD)
    c.line([(16,16),(17,15)], WHITE)
    c.line([(11-open_,16),(13,19),(17,19),(19,17)], BRONZE)
    c.line([(14,19),(17,19)], GOLD)
    c.dot(16,6,BRONZE)
    if open_:
        c.line([(10-open_,12),(9-open_,14),(10-open_,16)], GOLD)
        c.dot(20+open_,12,GOLD)


def wayfinder(c, f, tail, spread):
    # Two uneven porcelain fins fold around a narrow sea-glass body.
    c.poly([(14,14),(12-spread,11-tail),(8-spread,10-tail),(9-spread,14),
            (12,17),(16,18)], "#697875", INK)
    c.poly([(9-spread,11-tail),(12-spread,12-tail),(14,15),(11,14)], MINT)
    c.line([(9-spread,11-tail),(11-spread,12-tail)], PORCELAIN)
    c.poly([(16,12),(18+spread,10),(23+spread,9-tail),(22+spread,13),
            (19,16),(18,18),(15,17)], TEAL, INK)
    c.poly([(19+spread,11),(22+spread,10-tail),(21+spread,12),
            (18,15),(17,15)], PORCELAIN)
    c.line([(19,15),(21+spread,13)], MINT)
    c.poly([(16,10),(19,13),(18,17),(16,21),(14-tail,20),(13,16),
            (14,12)], "#384a57", INK)
    c.poly([(16,11),(18,13),(16,17),(15,16),(15,13)], MINT)
    c.line([(16,12),(16,13)], WHITE)
    c.line([(15,17),(15-tail,20),(13-tail,22)], "#528c86")
    if f in (0,1,4,5):
        c.dot(12-tail,23,"#476f72")


def atlas(is_vigil, path):
    sheet = Image.new("RGBA", (256, 192))
    for row, (state, count) in enumerate(FRAMES.items()):
        for f in range(count):
            c = Canvas()
            if state == "death" and f >= 2:
                for x,y,col in ([(15,18,GOLD),(13,21,BRONZE),(18,23,GLASS)]
                                if is_vigil else [(11,17,MINT),(17,19,TEAL),(21,20,PORCELAIN)]):
                    if f<5:
                        c.dot(x + (f-2)*(1 if x>15 else -1), y+f-2,col)
                        if f<4:
                            c.dot(x,y+f-1, col)
            else:
                tail = ([0,1,2,2,1,0,0,-1][f] if state == "move" else [0,0,1,1,0,0][f])
                shape = 0
                if state == "move":
                    c.y = ([0,-1,-1,0,0,1,1,0] if is_vigil else [0,-1,-2,-2,-1,0,0,0])[f]
                    shape = 0 if is_vigil else [0,0,1,2,2,1,0,0][f]
                elif state == "attack":
                    c.x = [-1,-2,-1,2,2,0][f]
                    c.y = [0,-1,-1,0,1,0][f]
                    shape = [0,0,1,2,1,0][f]
                elif state == "role_skill":
                    c.y = [0,0,-1,-2,-2,-1][f]
                    shape = [0,1,2,2,2,1][f]
                elif state == "hurt":
                    c.x, c.y = [-2,-1,-1,0][f], [1,1,0,0][f]
                elif state == "death":
                    c.y = f*2
                else:
                    c.y = [0,0,-1,-1,0,0][f]
                (vigil if is_vigil else wayfinder)(c, f, tail, shape)
            sheet.paste(c.img,(32*f,32*row))
    sheet.save(OUT/path,optimize=True)


def effects(is_vigil,path):
    # Independent cels: a shutter opening onto warm light, or brittle
    # rime peeling away from both sides of the ally. No aura rings.
    sheet=Image.new("RGBA",(8*32,32))
    for f in range(8):
        c=Canvas()
        if is_vigil:
            flames=[
                [(15,19),(14,17),(16,15),(17,17),(16,20)],
                [(14,20),(13,16),(16,11),(18,14),(18,18),(16,21)],
                [(13,22),(11,19),(13,15),(16,9),(17,13),(20,12),(20,17),(17,21)],
                [(11,21),(10,18),(13,15),(15,11),(18,9),(17,13),(21,13),(19,18),(16,21)],
                [(13,20),(11,17),(14,15),(18,10),(18,14),(20,14),(17,19)],
                [(15,18),(13,15),(16,13),(18,12),(17,16)],
                [(16,15),(15,13),(17,11),(18,13)],
                [(17,12),(16,11),(17,10),(18,11)]
            ]
            c.poly(flames[f],["#a06751", GOLD, GOLD, GOLD, "#d69864",
                              "#b97653", "#876154", "#624951"][f])
            if 1 <= f <= 4:
                c.line([(14,18),(16,16),(17,13)],WHITE)
                c.dot(19+f,13-f,"#b78261")
                c.dot(10-f,19-f,"#b78261")
        else:
            cels=[
                ([(12,16),(13,13),(14,16),(13,20)],[(18,15),(20,13),(20,19),(18,20)]),
                ([(9,14),(12,12),(14,15),(12,18),(10,22)],[(18,14),(21,10),(23,13),(22,18),(19,21)]),
                ([(8,13),(11,11),(12,14),(10,17),(7,18)],[(21,13),(24,10),(26,12),(24,16),(22,17)]),
                ([(5,13),(9,10),(9,14),(7,16)],[(23,12),(27,9),(28,11),(26,15)]),
                ([(4,14),(7,13),(6,16)],[(25,13),(28,11),(28,14)]),
                ([(3,16),(5,15),(4,18)],[(27,15),(29,13),(29,16)]),
                ([(3,18),(4,19),(3,20)],[(28,17),(29,16),(29,18)]),
                ([(4,21),(5,22),(4,22)],[(29,20),(30,20),(29,21)])
            ]
            for shard in cels[f]:
                c.poly(shard, MINT if f<3 else TEAL)
                if f<5: c.line(shard[0:2], PORCELAIN if f<2 else MINT)
            if 1 <= f <= 4:
                c.dot(12-f,20+f,TEAL)
                c.dot(19+f,19+f,TEAL)
        sheet.paste(c.img,(32*f,0))
    sheet.save(OUT/path,optimize=True)


if __name__ == "__main__":
    atlas(True, "form.vigil_wisp.atlas.png")
    atlas(False, "form.wayfinder_wisp.atlas.png")
    effects(True, "fx.wisp_vigil.png")
    effects(False, "fx.wisp_clear.png")
