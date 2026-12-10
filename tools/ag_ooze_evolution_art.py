"""Eight authored 32px pixel creatures, anchored to the floor at row 25.

Run this file to regenerate all evolution PNGs (Pillow). The separate family
entry points can still regenerate their smaller pairs. No engine state or
animation timing is changed by the atlas.
"""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT

FRAMES = {"idle": 6, "move": 8, "attack": 6, "hurt": 4, "death": 6, "role_skill": 6}

# Each chassis travels differently. (x translation, dorsal height, width)
MOVE = {
    "ember": [(-1,0,0),(-1,-1,0),(0,-2,-1),(1,-1,0),(2,0,0),(2,1,1),(1,1,1),(0,0,0)],
    "frost": [(-1,0,0),(-1,0,0),(0,-1,0),(0,-1,0),(1,0,0),(1,0,1),(1,0,0),(0,0,0)],
    "corrosive": [(-1,1,1),(-1,-1,0),(0,-1,-1),(1,0,0),(1,1,2),(1,2,2),(0,1,1),(0,0,1)],
    "storm": [(-1,0,0),(0,-2,-1),(1,-3,-1),(2,-2,0),(2,0,1),(1,1,1),(0,0,0),(-1,0,0)],
    "bastion": [(-1,0,0),(-1,0,0),(-1,1,0),(0,1,0),(1,0,0),(1,0,0),(1,1,0),(0,0,0)],
    "spore": [(-1,0,0),(-1,-1,0),(0,-2,0),(0,-1,0),(1,0,1),(2,1,1),(1,0,1),(0,0,0)],
    "prism": [(-1,0,0),(-1,-1,0),(0,-1,0),(0,-1,0),(1,-1,0),(1,0,0),(1,0,0),(0,0,0)],
    "shade": [(-2,1,2),(-2,2,1),(0,1,2),(1,0,1),(2,0,2),(2,1,2),(1,1,2),(0,1,1)],
}

# Attack/cast use individualized key shapes, not a rescaled idle picture.
CAST = {
    "ember": [(-1,0,0),(-1,-1,0),(0,-2,0),(0,0,2),(0,2,2),(0,0,0)],
    "frost": [(0,0,0),(0,-1,0),(0,-2,0),(0,-2,1),(0,0,0),(0,0,0)],
    "corrosive": [(-1,1,0),(-1,-1,0),(0,-2,0),(0,1,2),(1,1,1),(0,0,0)],
    "storm": [(-1,0,0),(0,-2,0),(0,-3,0),(0,-2,0),(1,0,0),(0,0,0)],
    "bastion": [(0,0,0),(0,1,0),(0,1,2),(0,1,2),(0,0,1),(0,0,0)],
    "spore": [(0,0,0),(0,1,0),(0,-1,0),(0,-1,1),(0,1,1),(0,0,0)],
    "prism": [(0,0,0),(0,-1,0),(0,-2,0),(0,-2,0),(0,-1,0),(0,0,0)],
    "shade": [(-1,1,0),(-1,1,1),(1,-1,1),(1,1,2),(0,2,2),(0,1,1)],
}

TINTS = {
    "ember": ("#57313f", "#ffae6b"), "frost": ("#477a97", "#ceeff2"),
    "corrosive": ("#456b53", "#c5e17d"), "storm": ("#58466f", "#f7de91"),
    "bastion": ("#5f7777", "#c5d5b9"), "spore": ("#825969", "#f3bb91"),
    "prism": ("#488b92", "#edddd2"), "shade": ("#4e3b67", "#caa7e9"),
}


def motion(form, state, f):
    if state == "move":
        return MOVE[form][f]
    if state == "role_skill":
        return CAST[form][f]
    if state == "attack":
        if form == "bastion":
            return [(0,0,0),(-1,1,0),(-1,1,0),(2,1,1),(1,1,0),(0,0,0)][f]
        if form == "shade":
            return [(-1,1,1),(-2,1,2),(0,-1,0),(2,1,2),(2,2,2),(0,1,1)][f]
        return [(-1,0,0),(-2,-1,-1),(0,-1,0),(1,0,1),(1,1,1),(0,0,0)][f]
    if state == "hurt":
        return [(-2,1,0),(-1,2,1),(-1,1,0),(0,0,0)][f]
    if state == "death":
        return (0, f * 2, min(f, 2))
    peak = -1 if f in (2, 3) else 0
    return (0, 0 if form == "bastion" else peak, 0)


def shard(c, shape, bright, mid, deep, y=0):
    """A four-corner prism. Split its light and dark facets by one hard ridge."""
    tip, right, base, left = [(x, v + y) for x, v in shape]
    ridge = (tip[0] - 1, (left[1] + right[1]) // 2)
    c.poly([tip, right, base, left], mid, INK)
    c.poly([tip, ridge, left], bright)
    c.poly([ridge, right, base], deep)
    c.line([tip, ridge, base], mid)


def eye(c, x, y, light):
    c.poly([(x-2,y),(x+1,y-1),(x+3,y),(x+2,y+2),(x-2,y+2)], INK)
    c.line([(x,y),(x+2,y)], light)
    c.dot(x+2,y+1,light)


def star(c, x, y, color):
    c.line([(x-1,y),(x+1,y)], color)
    c.line([(x,y-1),(x,y+1)], color)


def ember(c,y,w,f,flash):
    # A forge vent, not fire painted on jelly: the scalloped obsidian roof
    # lifts on recoil and fissures converge to the trailing molten foot.
    c.poly([(3-w,24),(5,21),(9,20+y),(9,15+y),(11,13+y),(11,9+y),(16,7+y),
            (20,8+y),(20,12+y),(23,11+y),(26,16+y),(27,21),(28,23),
            (25,25),(8,25)], "#512639", INK)
    c.poly([(6,23),(11,20),(14,21),(18,18+y),(22,18+y),(26,22),(25,24),(8,24)], "#a64842")
    c.poly([(10,18+y),(10,14+y),(13,12+y),(13,9+y),(17,8+y),(19,10+y),
            (20,15+y),(22,14+y),(25,16+y),(22,19+y),(18,19+y),(15,17+y)], "#8d5b50", INK)
    c.poly([(12,13+y),(14,10+y),(17,9+y),(19,11+y),(18,13+y),(15,12+y)], "#c58664")
    c.line([(8,22),(12,22),(15,19+y),(18,20+y),(20,16+y),(22,16+y)], "#fb995d")
    c.line([(10,23),(14,23),(16,22),(19,23),(23,22)], "#ce654c")
    eye(c,22,18+y,"#ffe09b")
    if flash:
        c.line([(14,11+y),(15,13+y),(18,13+y)], "#fff0a0")
        star(c,16,6+y,"#ffe68a")
        c.dot(10,9+y,"#f79d67")
        c.dot(25,11+y,"#faad6b")
    else:
        c.dot(16,12+y,"#ed9a65")


def frost(c,y,w,f,flash):
    # Thin ice sled and a stepped row of close-set blade silhouettes.
    c.poly([(3,23),(7,21),(10,18+y),(16,18+y),(19,16+y),(23,16+y),
            (27,19),(29,21),(27,24),(23,25),(8,25)], "#315374", INK)
    shard(c,[(9,9),(14,18),(11,22),(7,18)],"#c2e9ee","#76aabe","#526987",y)
    shard(c,[(16,4),(20,15),(16,22),(12,14)],"#f1f8ed","#8ccfdb","#5e9bb8",y)
    shard(c,[(25,8),(25,16),(22,21),(19,17)],"#d8f6f2","#9bdce5","#6298bd",y)
    c.poly([(5,23),(10,21),(15,23),(22,21),(27,22),(24,24),(9,24)], "#77aabd")
    c.line([(6,23),(10,22),(14,23),(22,22),(26,22)], "#b9e5e9")
    eye(c,23,19+y,"#e9fff0")
    if flash:
        for x,z in [(6,12),(21,7),(27,11)]:
            star(c,x,z+y,"#daffff")


def corrosive(c,y,w,f,flash):
    # Stretched pitcher mouth: sloped tail, bright reservoir, two fang lips.
    c.poly([(3,24),(7,21),(10,20+y),(12,16+y),(16,13+y),(20,12+y),(24,13+y),
            (26,15+y),(28,16+y),(27,18+y),(25,19+y),(28,21+y),(27,24),(21,25),
            (8,25)], "#3a5a4a", INK)
    c.poly([(7,23),(12,19+y),(16,15+y),(20,15+y),(23,17+y),(25,22),(22,24),(10,24)], "#639468")
    c.poly([(14,19+y),(15,17+y),(19,16+y),(22,17+y),(20,21+y),(16,22+y)], "#a2b95e", INK)
    c.line([(15,19+y),(17,17+y),(19,17+y)], "#d6e48b")
    c.line([(24,16+y),(27,16+y),(26,17+y)], "#c6dd75")
    c.line([(27,21+y),(24,20+y),(23,20+y)], "#a8cf70")
    c.line([(5,23),(10,22),(13,23),(17,22),(21,23)], "#84b069")
    eye(c,22,15+y,"#e2eda0")
    if flash:
        c.line([(25,19+y),(24,18+y),(28,17+y)],"#ecf597")
        c.dot(28,20+y,"#a4d873")
        c.dot(27,22+y,"#cfe78e")
    elif f in (1, 4):
        c.dot(17,19+y,"#e0eaa0")
        c.dot(19,20+y,"#c5de7f")


def storm(c,y,w,f,flash):
    # Twin poles are suspended clear of the rolling cloud; the gap is real.
    c.poly([(4,22),(7,18+y),(11,17+y),(14,19+y),(18,17+y),(22,18+y),
            (25,16+y),(27,19+y),(28,23),(24,25),(7,25)], "#4e436c", INK)
    c.poly([(7,22),(9,19+y),(13,20+y),(17,20+y),(20,19+y),(24,21+y),
            (26,22),(22,24),(9,24)], "#8674ad")
    c.poly([(7,14+y),(6,11+y),(9,7+y),(12,8+y),(14,11+y),(13,14+y),(10,15+y)],
           "#9d81b1", INK)
    c.poly([(20,13+y),(20,10+y),(23,6+y),(26,8+y),(27,11+y),(25,14+y),(22,14+y)],
           "#b18bb6", INK)
    c.line([(8,12+y),(9,9+y),(11,9+y)],"#dfbfd9")
    c.line([(22,11+y),(23,8+y),(25,9+y)],"#eed5e1")
    glow="#fff1ac" if flash else "#e8d095"
    elbow=1 if f%2 else 0
    c.line([(12,11+y),(16,10+y+elbow),(15,13+y),(20,11+y),(23,11+y)],glow)
    c.line([(9,22),(12,22),(15,23),(19,22),(23,22)],"#a68ec7")
    eye(c,23,20+y,"#fff4bf")
    if flash:
        c.line([(8,9+y),(10,6+y),(8,6+y),(10,4+y)],"#fff4c2")
        c.dot(26,5+y,"#e4b7f4")


def bastion(c,y,w,f,flash):
    # A low moving shield with broad edge plates and one narrow eye slit.
    c.poly([(max(2,3-w),24),(max(3,4-w),19),(6,16+y),(7,13+y),(10,13+y),(10,10+y),(18,10+y),
            (20,12+y),(24,12+y),(27,16+y),(28+w//2,18+y),(28+w//2,24),(25,25),(6,25)],
           "#425b61", INK)
    c.poly([(4,20),(6,17+y),(11,16+y),(14,19+y),(12,23),(6,24)],"#617f7b",INK)
    c.poly([(10,15+y),(11,11+y),(17,11+y),(20,15+y),(18,21+y),(13,22+y),(10,19+y)],
           "#829895",INK)
    c.line([(12,13+y),(13,12+y),(17,12+y),(19,15+y)],"#c5c6ae")
    c.line([(5,20),(7,18+y),(10,18+y)],"#9eb1a6")
    c.poly([(19,16+y),(23,13+y),(26,15+y),(28,19+y),(27,23),(23,24),
            (19,23),(17,19+y)],"#879992",INK)
    c.line([(19,18+y),(23,14+y),(25,15+y),(27,19+y)],"#ded2b1")
    c.line([(23,18+y),(24,20+y),(23,22)],"#526d68")
    c.line([(6,24),(11,24),(15,23),(18,24)],"#658681")
    eye(c,24,17+y,"#eef1be")
    if flash:
        c.line([(4,16+y),(5,13+y),(8,11+y),(10,8+y),(18,8+y),(22,10+y),
                (25,10+y),(29,14+y)],"#c0e0cb")
        c.dot(29,15+y,"#eef1c4")


def spore(c,y,w,f,flash):
    # One umbrella, ribs and a little second bud. The stem stays attached
    # while the cap rocks, so the move does not look like a whole-body slide.
    c.poly([(4-w,24),(7,21),(11,20+y),(13,19+y),(18,19+y),(22,17+y),
            (24,20+y),(27,22),(27,24),(23,25),(7,25)],"#674962",INK)
    c.poly([(8,23),(12,21+y),(15,22+y),(20,21+y),(23,22),(22,24),(9,24)],"#9f7382")
    c.poly([(12,20+y),(13,11+y),(17,10+y),(18,14+y),(16,20+y)],"#a68188",INK)
    c.poly([(5,14+y),(7,10+y),(10,7+y),(15,6+y),(19,8+y),(23,12+y),
            (22,15+y),(18,16+y),(10,16+y),(6,15+y)],"#ad788a",INK)
    c.poly([(7,13+y),(10,9+y),(14,7+y),(18,9+y),(20,11+y),(17,12+y),
            (11,12+y)],"#d6a096")
    c.line([(9,14+y),(12,13+y),(15,14+y),(19,13+y),(21,14+y)],"#edb6a2")
    c.line([(11,15+y),(12,14+y)],"#785e77")
    c.line([(16,15+y),(17,14+y)],"#785e77")
    c.dot(12,10+y,"#f2c99e")
    c.dot(16,9+y,"#edc39c")
    c.poly([(22,16+y),(22,12+y),(25,11+y),(27,13+y),(26,15+y)],"#bf8790",INK)
    c.dot(25,12+y,"#f4ccaa")
    eye(c,23,21+y,"#f7d8ac")
    if flash:
        for x,z in [(9,7),(13,4),(21,5),(26,8)]:
            c.dot(x,z+y,"#f8cb9b")


def prism(c,y,w,f,flash):
    # A jewel held over a clear socket; seven broad facet pixels read better
    # against dark floor than a white patch without contour.
    c.poly([(3-w,24),(5,21),(9,19+y),(12,20+y),(16,16+y),(21,19+y),
            (25,18+y),(27,21),(28,24),(22,25),(7,25)],"#476a76",INK)
    c.poly([(7,23),(10,21),(14,22),(16,19+y),(20,21),(25,22),(22,24),(9,24)],"#81a6a7")
    c.poly([(13,12+y),(16,5+y),(20,5+y),(23,10+y),(22,15+y),(18,19+y),
            (14,16+y)],"#b6d2c4",INK)
    c.poly([(14,11+y),(17,6+y),(19,6+y),(18,11+y),(16,13+y)],"#eddec3")
    c.poly([(19,6+y),(22,10+y),(20,13+y),(18,11+y)],"#caafd8")
    c.poly([(16,13+y),(18,11+y),(20,13+y),(19,16+y),(17,17+y)],"#7eaeac")
    c.line([(15,12+y),(18,11+y),(21,12+y)],"#f2eee0")
    c.line([(7,22),(11,23),(15,22),(20,23),(24,22)],"#a9c6c1")
    eye(c,23,21+y,"#eedea9")
    if flash:
        for x,z,col in [(10,12,"#8accc7"),(19,5,"#f5d399"),(25,10,"#d1b3e3")]:
            star(c,x,z+y,col)


def shade(c,y,w,f,flash):
    # Low masked spear-point and a ribbon tail. The eyes are brighter than
    # the mantle edge so this form does not vanish unintentionally on basalt.
    c.poly([(3,22),(6,22),(8,20+y),(11,20+y),(13,17+y),(15,17+y),
            (18,14+y),(21,14+y),(25,17+y),(27,20+y),(28,21+y),(27,24),(23,25),(11,25),(6,24)],
           "#463654",INK)
    c.poly([(5,23),(10,22),(14,19+y),(17,20+y),(20,16+y),(23,17+y),
            (26,21+y),(24,23),(19,24),(10,24)],"#72588d")
    c.poly([(16,20+y),(18,17+y),(21,15+y),(24,17+y),(25,19+y),(22,22+y),(18,21+y)],
           "#31273f",INK)
    c.line([(18,17+y),(21,15+y),(23,16+y)],"#b196c3")
    c.line([(6,23),(11,22),(13,23),(17,22)],"#9780ad")
    eye(c,23,19+y,"#f4cce1")
    if flash:
        c.line([(6,19+y),(10,19+y),(13,16+y),(16,16+y)],"#caafe4")
        c.line([(21,12+y),(25,13+y),(27,16+y)],"#bd9fd4")
        c.dot(28,14+y,"#ead1ea")


DRAW = {fn.__name__: fn for fn in (ember, frost, corrosive, storm, bastion, spore, prism, shade)}


def remnant(c, form, f):
    dark, light = TINTS[form]
    if form in ("frost", "prism", "bastion"):
        # Shards scatter, rather than leaving a flattened body of glass.
        for i, (x, y) in enumerate([(7,24),(14,23),(20,24),(25,23)]):
            if i + f < 8:
                c.poly([(x-2,y),(x,y-3),(x+3,y),(x+1,y+1)],dark,INK)
                c.dot(x,y-2,light)
    else:
        c.poly([(4,24),(9,22),(13,24),(18,22),(22,24),(27,23),(26,25),(6,25)],dark,INK)
        c.line([(8,24),(12,24),(17,23),(21,24)],light)
        for i, (x, y) in enumerate([(8,21),(14,20),(21,21),(24,20)]):
            if i + f < 8:
                c.dot(x,y-(f-3),light)


def render_atlases(forms=DRAW):
    for form in forms:
        sheet = Image.new("RGBA", (256, 192))
        for row, (state, count) in enumerate(FRAMES.items()):
            for f in range(count):
                c = Canvas()
                if state == "death" and f >= 3:
                    remnant(c, form, f)
                else:
                    dx, y, w = motion(form, state, f)
                    c.x = dx
                    DRAW[form](c, y, w, f, state == "role_skill" and f in (2,3,4))
                # Reject clipped art rather than allowing it to bleed into the next tile.
                x0, y0, x1, y1 = c.img.getbbox()
                if min(x0, y0) < 1 or max(x1, y1) > 31:
                    raise ValueError(f"{form}/{state}/{f}: clipped bounds {(x0,y0,x1,y1)}")
                sheet.paste(c.img, (32 * f, 32 * row))
        sheet.save(OUT / f"form.{form}_ooze.atlas.png", optimize=True)


if __name__ == "__main__":
    render_atlases()
