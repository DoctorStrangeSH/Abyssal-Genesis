"""Original 32 px Obsidian sprites for the four remaining recruitable species."""
from PIL import Image, ImageDraw

from ag_allied_roles_art import FRAMES, body_motion
from ag_hunger_art import SMALL_FRAMES, write

INK = "#222431"
IVORY = "#fff0d4"


def frame(state, i):
    im = Image.new("RGBA", (32, 32))
    dx, dy, step = body_motion(state, i)
    return im, ImageDraw.Draw(im), 16 + dx, 22 + dy, step


def shards(d, y, i, colors):
    for j in range(7 - i):
        x = 7 + j * 5 + (i % 3)
        v = min(28, y) - (j % 2) * 2
        d.polygon([(x-2,v),(x,v-2),(x+2,v-1),(x+1,v+1)], fill=colors[j % len(colors)])


def puffcap(state, i):
    im, d, x, y, step = frame(state, i)
    violet, plum, mint = "#8b668f", "#493951", "#ace2ba"
    if state == "death" and i >= 2:
        shards(d, y, i, (plum, violet, mint))
        return im
    if state == "role_skill":
        y += (2,1,-2,-1,0,0)[i]
    for j in (-1, 1):
        a = x + j * 4 + j * step
        d.line([(x+j*2,y),(a,y+4),(a+j*2,y+4)], fill=INK, width=4)
        d.line([(a,y+3),(a+j*2,y+4)], fill="#bca791", width=2)
    d.polygon([(x-6,y-9),(x+6,y-9),(x+5,y+1),(x+2,y+4),(x-4,y+3),(x-6,y)], fill="#a88c87", outline=INK)
    d.line([(x-4,y-5),(x-4,y+1),(x-2,y+2)], fill="#ddc3a7")
    d.polygon([(x-13,y-8),(x-12,y-12),(x-7,y-17),(x-2,y-19),(x+4,y-18),(x+9,y-14),(x+12,y-8),
               (x+7,y-6),(x-5,y-6),(x-10,y-5)], fill=plum, outline=INK)
    d.polygon([(x-12,y-9),(x-8,y-15),(x-2,y-18),(x+3,y-17),(x+8,y-14),(x+10,y-9),(x-3,y-8)], fill=violet)
    d.line([(x-9,y-12),(x-6,y-15),(x-2,y-17),(x+1,y-17)], fill="#ca9bbe")
    for a,b in [(-8,-11),(-3,-14),(3,-15),(6,-11),(0,-10)]:
        d.rectangle((x+a,y+b,x+a+1,y+b+1), fill=mint if (a+i)%3 == 0 or state == "role_skill" else "#cab0ae")
    d.line([(x,y-4),(x+3,y-4)],fill=INK,width=2)
    d.point((x+3,y-4), fill=IVORY)
    return im


def salamander(state, i):
    im, d, x, y, step = frame(state, i)
    coal, red, glow = "#593d4d", "#b46552", "#ffd084"
    if state == "death" and i >= 2:
        shards(d, y, i, (coal, red, glow))
        return im
    x = min(17, x)
    if state == "role_skill":
        x += (-1,-1,0,1,1,0)[i]
    for n, a in enumerate((-5, 4)):
        stride = step if n == 1 else -step
        d.line([(x+a,y-4),(x+a+stride,y+3),(x+a+2+stride,y+3)], fill=INK, width=4)
        d.line([(x+a+stride,y+2),(x+a+2+stride,y+3)], fill=red,width=2)
    d.line([(x-5,y-5),(x-10,y-5),(x-13,y-7+step//2),(x-14,y-11+step//2)], fill=INK,width=5)
    d.line([(x-6,y-6),(x-10,y-6),(x-13,y-8+step//2),(x-14,y-11+step//2)],fill=red,width=2)
    d.polygon([(x-8,y-7),(x-3,y-12),(x+5,y-13),(x+7,y-16),(x+11,y-15),(x+14,y-11),
               (x+13,y-6),(x+7,y-4),(x+3,y),(x-4,y),(x-8,y-3)], fill=coal,outline=INK)
    d.line([(x-6,y-7),(x-3,y-10),(x+3,y-11),(x+7,y-13),(x+11,y-13)], fill=red,width=3)
    for a,b in [(-5,-7),(-1,-9),(2,-9),(6,-11)]:
        d.point((x+a,y+b), fill=glow if (a+i)%4 != 0 else red)
    d.line([(x+10,y-10),(x+12,y-10)],fill=glow)
    jaw = int(state in ("attack", "role_skill") and 1 <= i <= 4)
    d.line([(x+8,y-7),(x+12,y-6+jaw),(x+13,y-6+jaw)],fill=INK,width=2)
    if jaw:
        d.point((x+12,y-7),fill=IVORY)
    return im


def guard(state, i):
    im, d, x, y, step = frame(state, i)
    dark, blue, teal, ice = "#384357","#616994","#568d97","#bce9e2"
    if state == "death" and i >= 3:
        shards(d, y, i, (dark, blue, teal, ice))
        return im
    for side in (-1,1):
        a = x + side * (5 + step//2)
        d.polygon([(a-3,y-3),(a+2,y-3),(a+3,y+4),(a-4,y+4)],fill=blue,outline=INK)
        d.line([(a-2,y+2),(a+1,y+2)],fill=teal)
    d.polygon([(x-12,y-13),(x-6,y-15),(x-5,y-19),(x+1,y-22),(x+6,y-17),
               (x+7,y-14),(x+12,y-13),(x+12,y-4),(x+6,y-2),(x+4,y+1),
               (x-4,y+1),(x-7,y-2),(x-12,y-4)],fill=dark,outline=INK)
    for a,b,h in [(-11,-9,6),(-6,-9,4),(-2,-13,7),(4,-10,5),(9,-8,6)]:
        ay = y+b
        d.polygon([(x+a-2,ay),(x+a,ay-h),(x+a+3,ay-2),(x+a+2,ay+3),(x+a-1,ay+3)],fill=blue,outline=INK)
        d.line([(x+a,ay-h+1),(x+a-1,ay),(x+a,ay+2)],fill=teal)
        if (a+i)%4 or state == "role_skill":
            d.point((x+a,ay-h+1), fill=ice)
    d.polygon([(x-5,y-9),(x,y-13),(x+5,y-9),(x,y-3)],fill=teal,outline=INK)
    d.line([(x-2,y-8),(x,y-11),(x+2,y-8)],fill=IVORY if state == "role_skill" else ice)
    if state in ("attack","role_skill"):
        d.line([(x+5,y-4),(x+10,y-5-i%3),(x+12,y-5-i%3)], fill=ice,width=2)
    return im


def echo(state, i):
    im, d, x, y, _ = frame(state, i)
    mist, mantle, light = "#77729b", "#49435f", "#cfc1e4"
    y -= 3
    if state == "death" and i >= 2:
        shards(d,y+2,i,(mantle,mist,light))
        return im
    tail = (i%4)*2
    d.polygon([(x-8,y-4),(x-7,y-12),(x-4,y-17),(x+2,y-18),(x+7,y-14),(x+8,y-7),
               (x+5,y-3),(x+5,y+1),(x+1,y+4),(x-5,y+5),(x-11-tail//2,y+7),
               (x-8-tail//2,y+2),(x-10,y+1)],fill=mantle,outline=INK)
    d.line([(x-7,y-8),(x-5,y-14),(x-2,y-16),(x+2,y-16),(x+5,y-13)],fill=mist,width=2)
    d.polygon([(x-2,y-13),(x+2,y-15),(x+6,y-12),(x+6,y-8),(x+3,y-5),(x,y-7)],fill=light,outline=INK)
    d.line([(x+2,y-10),(x+5,y-10)],fill=mantle)
    d.point((x+4,y-10),fill=IVORY)
    d.line([(x-3,y-3),(x-3-tail//2,y+1),(x-7-tail//2,y+4)],fill=mist)
    d.point((x-10-tail//2,y+7),fill=light)
    if state == "attack":
        d.line([(x+4,y-4),(x+8+i%3,y-5),(x+9+i%3,y-7)],fill=light)
    return im


if __name__ == "__main__":
    for key, painter in (("puffcap",puffcap),("salamander",salamander),("crystal_guard",guard),("echo_kin",echo)):
        write("species." + key, painter, SMALL_FRAMES if key == "echo_kin" else FRAMES, 32)
