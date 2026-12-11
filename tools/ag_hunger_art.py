"""Original, deterministic Root Passages sprites; anchored at 38 / 25 px."""
from math import sin, tau
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/ag/obsidian"
INK = "#17201e"
BARK = "#493831"
OCHRE = "#a37550"
MOSS = "#717c43"
LIGHT = "#c5e085"
AMBER = "#ffba6f"
CREAM = "#ffebb2"
SEED = "#b68b53"
BOSS_FRAMES = {"idle": 6, "move": 8, "attack": 6, "hurt": 4, "death": 6, "swell": 6}
SMALL_FRAMES = {k: v for k, v in BOSS_FRAMES.items() if k != "swell"}


def root(d, pts, width, color=OCHRE):
    d.line(pts, fill=INK, width=width + 3, joint="curve")
    d.line(pts, fill=BARK, width=width, joint="curve")
    d.line([(x, y - 1) for x, y in pts], fill=color, width=max(1, width // 3))


def hunger(state, i):
    im = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(im)
    j = i / (BOSS_FRAMES[state] - 1)
    lift = [0, -1, -2, -2, -1, 0][i] if state == "idle" else 0
    stride = 0
    spread = 0
    lean = 0
    if state == "move":
        stride = round(5 * sin(i * tau / 8))
        lift = -abs(stride) // 3
        lean = 1
    elif state == "attack":
        lean = [-2, -1, 4, 5, 2, 0][i]
        lift = [2, 1, -2, -1, 0, 0][i]
    elif state == "hurt":
        lean = [-3, -2, -1, 0][i]
        lift = [2, 1, 0, 0][i]
    elif state == "swell":
        lift = -round(j * 6)
        spread = round(j * 4)
    elif state == "death":
        lift = round(j * 13)
        spread = round(j * 4)
        lean = -round(j * 3)
    y = 22 + lift
    x = 24 + lean
    for end, elbow, w in [(5 + stride, 12, 4), (13 - stride, 17, 5), (24 + stride, 23, 6),
                          (36 - stride, 32, 5), (43, 36, 4)]:
        end = max(3, min(44, end))
        foot = 37 - (2 if state == "move" and end < 23 and stride < 0 else 0)
        root(d, [(x, y + 1), (elbow, 28 + lift // 2), (end, foot - 5), (end - 3, foot)], w)
    for dx, dy, endx in [(-8, -8, 7), (-5, -12, 12), (1, -13, 21), (6, -10, 30)]:
        top = max(3, y + dy)
        root(d, [(x + dx // 2, y + 3), (x + dx - spread // 2, top + 5),
                 (endx + lean, top + 1), (endx + lean + 2, top)], 3)
    shell = [(x-14-spread, y+1), (x-10-spread, y-7), (x-5, y-10), (x+7, y-10),
             (x+14+spread, y-4), (x+15+spread, y+4), (x+9, min(37, y+10)),
             (x-6, min(37, y+11)), (x-11-spread, min(37, y+7))]
    d.polygon(shell, fill=INK, outline=INK, width=2)
    d.polygon([(x-12-spread,y+1),(x-8-spread,y-6),(x-3,y-9),(x+6,y-9),
               (x+11+spread,y-5),(x+13+spread,y+1),(x+7,y+6),(x-6,y+7)], fill=BARK)
    for k in range(4):
        yy = y - 7 + k * 3
        root(d, [(x-9-spread, yy+5), (x-4, yy+1), (x+2, yy),
                 (x+9+spread, yy+2)], 3 if k < 2 else 2, OCHRE if k < 2 else MOSS)
    if state == "death" and i >= 4:
        pupil = "#4d4735"
    else:
        pupil = CREAM if state == "swell" else LIGHT
    jaw_x = x + 7 + spread // 2
    jaw_y = y + (2 if state == "attack" and 1 <= i <= 3 else 0)
    d.polygon([(jaw_x-7,jaw_y-5),(jaw_x+3,jaw_y-7),(jaw_x+8,jaw_y-3),
               (jaw_x+9,jaw_y+2),(jaw_x+3,jaw_y+6),(jaw_x-6,jaw_y+4)], fill=INK)
    d.line([(jaw_x-5,jaw_y-4),(jaw_x+3,jaw_y-6),(jaw_x+7,jaw_y-3)], fill=OCHRE, width=2)
    d.line([(jaw_x-5,jaw_y+3),(jaw_x+3,jaw_y+5),(jaw_x+7,jaw_y+2)], fill=MOSS, width=2)
    d.polygon([(jaw_x-3,jaw_y),(jaw_x+1,jaw_y-3),(jaw_x+5,jaw_y),(jaw_x+1,jaw_y+3)], fill=pupil)
    if state != "death":
        for xx, yy in [(x-10-spread, y-6), (x-3, y-11), (x+5+spread, y-6)]:
            if state == "swell":
                rad = 1 + i // 2
                d.ellipse((xx-rad-1,yy-rad-1,xx+rad+1,yy+rad+1), fill=INK)
                d.ellipse((xx-rad,yy-rad,xx+rad,yy+rad), fill=SEED)
                d.point((xx-1,yy-1), fill=CREAM)
            else:
                d.point((xx, yy), fill=LIGHT)
    return im


def offshoot(state, i):
    im = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(im)
    step = round(4 * sin(i * tau / 8)) if state == "move" else 0
    lift = 4 if state == "death" else ([-1, -2, -3, -2, -1, 0, 0, -1][i] if state == "move" else i % 2)
    x = 16 + ([0, 1, 3, 3, 1, 0][i] if state == "attack" else 0)
    y = 17 + lift
    if state == "death" and i >= 3:
        for xx, yy in [(10-i, 24), (15, 23), (20+i, 24)]:
            d.line([(xx, yy), (xx+2, yy-1)], fill=OCHRE, width=2)
        return im
    root(d, [(x-2,y),(10,22),(6+step,24)], 2, MOSS)
    root(d, [(x+1,y),(17,22),(22-step,24)], 2, MOSS)
    root(d, [(x+2,y),(21,21),(25+step//2,23)], 2)
    d.polygon([(x-6,y),(x-5,y-6),(x-9,y-9),(x-3,y-8),(x,y-6),(x+2,y-9),
               (x+6,y-9),(x+4,y-5),(x+8,y-2),(x+7,y+2),(x+2,y+5),(x-4,y+2)],
              fill=INK, outline=INK, width=2)
    d.polygon([(x-5,y-1),(x-4,y-5),(x-6,y-8),(x-2,y-7),(x-1,y-4),
               (x+4,y-4),(x+6,y-2),(x+6,y+1),(x+2,y+3),(x-2,y+2)], fill=SEED)
    d.line([(x-5,y-2),(x-2,y-4),(x+3,y-4)], fill=MOSS)
    d.line([(x+1,y),(x+6,y)], fill=INK, width=2)
    d.line([(x+2,y-1),(x+5,y-1)], fill=AMBER, width=1)
    d.point((x+4,y-1), fill=CREAM)
    return im


def write(id_, painter, frames, size):
    atlas = Image.new("RGBA", (8 * size, len(frames) * size))
    for row, (state, count) in enumerate(frames.items()):
        for i in range(count):
            atlas.paste(painter(state, i), (i * size, row * size))
    atlas.save(OUT / (id_ + ".atlas.png"))
    painter("idle", 0).save(OUT / (id_ + ".png"))


if __name__ == "__main__":
    write("boss.first_hunger", hunger, BOSS_FRAMES, 48)
    write("enemy.offshoot", offshoot, SMALL_FRAMES, 32)
