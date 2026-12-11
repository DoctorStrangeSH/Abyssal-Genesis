"""Original 32px Golem atlases. Run from any directory with Pillow."""
from PIL import Image
from ag_obsidian_art import Canvas, INK, OUT
from ag_ooze_evolution_art import FRAMES


def plate(c, shape, palette, ridge):
    c.poly(shape, palette[0], INK)
    c.line(ridge, palette[1])
    c.dot(*ridge[0], palette[2])


def draw(c, state, f, is_rampart):
    colors = ("#4b6962", "#98b6a2", "#e7d9a8") if is_rampart else ("#68505b", "#af8185", "#e8b593")
    eye = "#d5eabd" if is_rampart else "#ffe0a6"
    dark = "#263b3b" if is_rampart else "#3d303c"
    glow = ("#a9d8bd" if is_rampart else "#efad68") if state != "role_skill" else eye
    if state == "death" and f >= 2:
        for i, (x, y, w) in enumerate([(6, 24, 4), (13, 23, 5), (21, 24, 3), (25, 23, 3)]):
            if i + f < 8:
                plate(c, [(x-2,y),(x,y-4+(f-2)//2),(x+w,y-2),(x+w-1,y+1),(x-1,y+1)],
                      colors, [(x,y-2),(x+w-1,y-1)])
        c.dot(15, 23, glow)
        return
    stride = [(0,1,1,0),(-1,2,2,0),(-2,1,1,0),(-1,0,0,0),
              (0,-1,0,1),(1,-2,0,2),(2,-1,0,1),(1,0,0,0)]
    a,b,la,lb = stride[f] if state == "move" else (0,0,0,0)
    if is_rampart:
        for x, lift in [(8+a,la),(18+b,lb)]:
            plate(c, [(x-1,24-lift),(x,20-lift),(x+5,19-lift),(x+7,22-lift),
                      (x+7,25-lift),(x,25-lift)], colors, [(x,24-lift),(x+5,24-lift)])
    else:
        for x, lift in [(9+a,la),(19+b,lb)]:
            plate(c, [(x-2,24-lift),(x+1,19-lift),(x+5,20-lift),(x+6,24-lift),
                      (x+4,25-lift),(x-2,25-lift)], colors, [(x-1,24-lift),(x+3,23-lift)])
    c.x = {"attack": [-1,-2,0,1,0,0], "hurt": [-2,-1,0,0],
           "role_skill": [0,-1,0,1,0,0]}.get(state, [0]*8)[f]
    c.y = {"idle": [0,0,-1,-1,0,0], "move": [0,-1,-1,0,0,-1,-1,0],
           "attack": [0,-1,-1,1,1,0], "hurt": [1,2,1,0], "death": [0,3],
           "role_skill": [0,-1,-1,0,1,0]}.get(state, [0]*8)[f]
    if is_rampart:
        # Torso shaped like a keep with crenellated shoulders; large moving shield.
        plate(c, [(3,9),(3,6),(6,5),(7,8),(10,8),(10,5),(14,4),(20,5),
                  (21,8),(25,8),(25,6),(28,7),(27,14),(24,17),(22,21),(11,22),(6,18),(3,16)],
              colors, [(4,9),(4,7),(6,6),(7,9),(10,9),(11,7),(14,5),(19,6),(21,9),(25,9),(26,8)])
        c.poly([(7,13),(15,12),(22,14),(21,20),(11,21),(7,18)], dark, INK)
        c.poly([(11,9),(18,8),(21,10),(20,15),(12,15),(10,13)], "#637c72", INK)
        c.line([(14,11),(19,11)], INK, 2)
        c.line([(15,11),(18,11)], eye)
        c.line([(8,16),(10,17),(10,19),(13,20)], "#80968a")
        sx,sy = {"attack": [(0,0),(-1,-1),(0,-2),(1,0),(2,1),(1,0)],
                 "role_skill": [(0,0),(0,-2),(-2,-4),(0,-3),(1,-1),(0,0)],
                 "move": [(0,0),(0,-1),(-1,-1),(0,0),(1,0),(1,-1),(0,-1),(0,0)]}.get(state,[(0,0)]*8)[f]
        c.x += sx
        c.y += sy
        plate(c, [(19,13),(24,11),(28,13),(28,18),(25,22),(23,23),(19,21),(17,17)],
              ("#6c7776", "#ddd0a3", "#f0e2b4"), [(18,17),(20,14),(24,12),(27,14),(27,17),(25,21),(23,22)])
        c.poly([(21,15),(24,14),(26,15),(25,19),(23,20),(20,18)], "#455c54", INK)
        c.line([(23,16),(23,19)], glow)
        c.line([(22,17),(24,17)], glow)
    else:
        # A split upright monolith with angular, unarmored wedge arms.
        plate(c, [(7,9),(10,5),(14,3),(16,7),(18,6),(20,2),(23,3),(25,8),(23,12),
                  (25,16),(21,21),(11,22),(7,18),(5,14)],
              colors, [(6,14),(8,9),(11,6),(14,4),(16,8),(19,7),(21,3),(23,4)])
        c.poly([(9,14),(13,11),(16,13),(17,19),(12,21),(9,18)], dark, INK)
        c.poly([(18,9),(21,7),(23,10),(21,16),(16,18)], "#895e5a", INK)
        c.line([(16,9),(18,11),(16,14),(18,16),(17,20)], "#d08861")
        c.line([(17,10),(18,11),(17,13),(18,15)], glow)
        c.line([(19,9),(22,8)], INK, 2)
        c.dot(21,8,eye)
        c.line([(8,12),(5,14),(5,18),(8,19),(10,16)], "#896077", 2)
        x,y = {"attack": [(0,0),(-2,-3),(-1,-5),(1,2),(2,1),(0,0)],
               "role_skill": [(0,0),(-1,-4),(0,-5),(1,3),(1,1),(0,0)],
               "move": [(0,0),(1,-1),(1,-1),(0,0),(-1,1),(-1,1),(0,0),(0,0)]}.get(state,[(0,0)]*8)[f]
        c.line([(22,12),(25+x,16+y)], dark, 3)
        c.x += x
        c.y += y
        plate(c, [(23,13),(26,12),(28,15),(28,19),(24,22),(21,20),(21,16)],
              colors, [(22,17),(24,14),(26,13),(27,16)])
        c.line([(24,16),(23,18),(24,20)], glow)


if __name__ == "__main__":
    for key, rampart in [("form.rampart_golem",True),("form.faultline_golem",False)]:
        sheet = Image.new("RGBA",(256,192))
        for row,(state,count) in enumerate(FRAMES.items()):
            for f in range(count):
                c = Canvas()
                draw(c, state, f, rampart)
                sheet.paste(c.img,(32*f,32*row))
        sheet.save(OUT/f"{key}.atlas.png", optimize=True)
