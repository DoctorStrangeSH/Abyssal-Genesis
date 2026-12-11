#!/usr/bin/env python3
"""Design 6.8: the Abyssal Genesis logo and application icon, pixel art in the pack's style.

Writes
  art/ag/ui/logo.png   1x pixel logo (the menu draws it at an integer scale)
  icon.png             256x256 window / project icon (32x32 art at 8x)
  icon.ico             Windows icon (16..256)
Letters come from fonts/Tiny5.ttf (OFL) blown up to blocky strokes, then shaded like carved, lit stone.
Our own art: safe to commit (no pack pixels)."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(ROOT, "fonts", "Tiny5.ttf")
OUT = (18, 12, 28, 255)

def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def lerp(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(4))

def word_mask(text, scale, spacing=1):
    f = ImageFont.truetype(FONT, 8)
    glyphs = []
    for ch in text:
        im = Image.new("L", (12, 12), 0)
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        d.text((1, 0), ch, font=f, fill=255)
        bb = im.getbbox()
        glyphs.append(im.crop((bb[0], 2, bb[2], 7)))
    w = sum(g.width for g in glyphs) + spacing * (len(glyphs) - 1)
    m = Image.new("L", (w, 5), 0)
    x = 0
    for g in glyphs:
        m.paste(g, (x, 0))
        x += g.width + spacing
    return m.resize((m.width * scale, 5 * scale), Image.NEAREST)

def shade_word(mask, top, bottom, light, dark):
    """Gradient fill, lit top edges, shaded bottom edges, 1 px outline and a soft drop shadow."""
    w, h = mask.size
    img = Image.new("RGBA", (w + 4, h + 5), (0, 0, 0, 0))
    on = lambda x, y: 0 <= x < w and 0 <= y < h and mask.getpixel((x, y)) > 127
    for y in range(h):
        for x in range(w):
            if not on(x, y):
                continue
            c = lerp(top, bottom, y / max(1, h - 1))
            if not on(x, y - 1):
                c = light
            elif not on(x, y + 1):
                c = dark
            elif not on(x - 1, y):
                c = lerp(c, light, 0.35)
            img.putpixel((x + 2, y + 2), c)
    # outline + shadow
    base = img.copy()
    for y in range(h + 5):
        for x in range(w + 4):
            if base.getpixel((x, y))[3] > 0:
                continue
            near = any(0 <= x + dx < w + 4 and 0 <= y + dy < h + 5 and base.getpixel((x + dx, y + dy))[3] > 0
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)))
            if near:
                img.putpixel((x, y), OUT)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for y in range(img.height):
        for x in range(img.width):
            if img.getpixel((x, y))[3] > 0 and y + 2 < img.height:
                sh.putpixel((x, y + 2), (0, 0, 0, 110))
    out.alpha_composite(sh)
    out.alpha_composite(img)
    return out

def crystal():
    heart = Image.open(os.path.join(ROOT, "art", "ag", "organ.heart.png")).convert("RGBA")
    return heart.crop((5, 1, 28, 22))   # the floating crystal, without its pedestal

def logo():
    top = shade_word(word_mask("ABYSSAL", 3, 2), hexc("c9b0ff"), hexc("8a6ae0"), hexc("eadcff"), hexc("6a4cc0"))
    bot = shade_word(word_mask("GENESIS", 2, 2), hexc("ffe08a"), hexc("c47a22"), hexc("fff3c4"), hexc("a8621c"))
    cr = crystal()
    w = max(top.width, bot.width) + 8
    h = cr.height // 2 + top.height + bot.height + 6
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # small crystal crowning the title, half hidden behind it
    cx = (w - cr.width) // 2
    img.alpha_composite(cr, (cx, 0))
    ty = cr.height // 2 + 1
    img.alpha_composite(top, ((w - top.width) // 2, ty))
    by = ty + top.height + 1
    # gold rules either side of GENESIS
    gx = (w - bot.width) // 2
    ry = by + bot.height // 2
    for x in range(2, gx - 2):
        img.putpixel((x, ry), hexc("c47a22", 200))
        img.putpixel((w - 1 - x, ry), hexc("c47a22", 200))
    for d in ((gx - 3, ry), (w - gx + 2, ry)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            img.putpixel((d[0] + dx, d[1] + dy), hexc("ffe08a"))
    img.alpha_composite(bot, (gx, by))
    return img

def icon32():
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # stone tablet with notched corners (like Kit.box)
    d.rectangle((1, 0, 30, 31), fill=OUT)
    d.rectangle((0, 1, 31, 30), fill=OUT)
    d.rectangle((2, 1, 29, 30), fill=hexc("4a3f5c"))
    d.rectangle((1, 2, 30, 29), fill=hexc("4a3f5c"))
    d.rectangle((2, 2, 29, 29), fill=hexc("2a2238"))
    d.line((2, 1, 29, 1), fill=hexc("6b5e80"))
    d.line((1, 2, 1, 29), fill=hexc("5c5070"))
    d.line((2, 30, 29, 30), fill=hexc("241c30"))
    d.line((30, 2, 30, 29), fill=hexc("241c30"))
    # glow behind the crystal: dithered rings
    for y in range(3, 29):
        for x in range(3, 29):
            r = ((x - 15.5) ** 2 + ((y - 14) * 1.1) ** 2) ** 0.5
            if r < 7.5:
                img.putpixel((x, y), hexc("4b3580"))
            elif r < 10.5 and (x + y) % 2 == 0:
                img.putpixel((x, y), hexc("3a2a62"))
            elif r < 13 and (x + y) % 4 == 0:
                img.putpixel((x, y), hexc("33264f"))
    # rune ring on the floor
    for x in range(8, 24):
        for y in range(24, 29):
            e = ((x - 15.5) / 7.5) ** 2 + ((y - 26) / 2.2) ** 2
            if 0.7 < e <= 1.15:
                img.putpixel((x, y), hexc("e7b85f") if (x % 3) else hexc("ffe9a8"))
    img.alpha_composite(crystal(), (5, 3))
    # sparks
    for p, c in (((6, 6), "fff3c4"), ((25, 9), "c9a8ff"), ((24, 20), "8fe3ff"), ((7, 19), "c9a8ff")):
        img.putpixel(p, hexc(c))
    return img

def main():
    lg = logo()
    lg.save(os.path.join(ROOT, "art", "ag", "ui", "logo.png"))
    ic = icon32()
    big = ic.resize((256, 256), Image.NEAREST)
    big.save(os.path.join(ROOT, "icon.png"))
    big.save(os.path.join(ROOT, "icon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("logo", lg.size, "icon 256")

if __name__ == "__main__":
    main()
