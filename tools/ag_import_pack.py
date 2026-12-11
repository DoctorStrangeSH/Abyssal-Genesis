"""Imports the licensed pixel_poem dungeon packs into the game (art/ag/ext/, ignored by git).

The packs live in the PRIVATE art repository (DoctorStrangeSH/Abyssal-Genesis-Art, folder packs/): their
licence allows commercial use and modification but not redistribution, so the public game repository holds
only this script. Without the packs the game falls back to the hand-made sprites from tools/ag_sprites.py.

  python3 tools/ag_import_pack.py /home/claude/abyssal-genesis-art/packs

Output ids (anatomy_view.gd looks in art/ag/ext/ first):
  tile.<set>.wall_top0..3, wall_topdec0..3, wall_bottom0..3, wall_left0..2, wall_right0..2,
  tile.<set>.corner_tl/tr/bl/br, floor0..3, floor_n0..1, floor_w, floor_nw, void       (set: stone, roots, fungal)
  deco.torch0..5 (16x28), deco.skull, deco.bones, deco.barrel, deco.crate, deco.banner_r, deco.banner_b, deco.lantern
  enemy.pilgrim(.1), enemy.knight(.1), enemy.seeker(.1), enemy.brann(.1), enemy.burner,
  species.devourer(.1), species.lymphatic, species.nerve_stalker
"""
import colorsys
import os, json
import sys

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ag", "ext")


def load(packs, rel):
    return Image.open(os.path.join(packs, rel)).convert("RGBA")


def cell(img, col, row, w=16, h=16, ox=0, oy=0):
    return img.crop((ox + col * w, oy + row * h, ox + col * w + w, oy + row * h + h))


def hue_shift(img, to_hue, min_sat=0.06, keep_light=True, sat_mult=1.0):
    """Recolour: every saturated pixel takes `to_hue` (0..1), lightness and saturation stay."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s < min_sat:
                continue
            nr, ng, nb = colorsys.hls_to_rgb(to_hue, l, min(1.0, s * sat_mult))
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return out


def tint(img, rgb, amount):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r + (rgb[0] - r) * amount), int(g + (rgb[1] - g) * amount), int(b + (rgb[2] - b) * amount), a)
    return out


def cloth(img, rgb):
    """Recolours the dark-to-mid clothing of a pack character, keeping the outline, skin, steel and highlights."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            lum = 0.3 * r + 0.59 * g + 0.11 * b
            sat = max(r, g, b) - min(r, g, b)
            if 34 < lum < 110 and sat < 60:   # dark coats and cloaks, not skin or bright steel
                k = lum / 110.0
                px[x, y] = (int(rgb[0] * k * 1.25), int(rgb[1] * k * 1.25), int(rgb[2] * k * 1.25), a)
    return out


VOID = {"stone": (24, 18, 28, 255), "roots": (28, 18, 22, 255), "fungal": (10, 22, 26, 255), "mines": (10, 14, 24, 255), "labs": (24, 26, 34, 255), "ash": (20, 10, 10, 255), "crystal": (10, 18, 32, 255), "nerve": (22, 12, 30, 255), "drill": (28, 14, 10, 255), "core": (12, 10, 22, 255)}


def overlay(img, keep_sat=0.18):
    """Our special floor tiles (crystal vein, essence vein, spore caps) as overlays: the floor goes transparent,
    only the saturated features stay, so they sit on the pack floor."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s < keep_sat or (abs(r - g) < 30 and abs(g - b) < 40 and l < 0.42):
                px[x, y] = (0, 0, 0, 0)
    return out


def tileset(sheet, name, made):
    """Cuts one 10x10 dungeon tileset (pack layout) into wall/floor pieces."""
    t = lambda c, r: cell(sheet, c, r)
    for i in range(4):
        made[f"tile.{name}.wall_top{i}"] = t(1 + i, 0)
        made[f"tile.{name}.wall_bottom{i}"] = t(1 + i, 4)
    for i in range(3):
        made[f"tile.{name}.wall_left{i}"] = t(0, 1 + i)
        made[f"tile.{name}.wall_right{i}"] = t(5, 1 + i)
    made[f"tile.{name}.corner_tl"] = t(0, 0)
    made[f"tile.{name}.corner_tr"] = t(5, 0)
    made[f"tile.{name}.corner_bl"] = t(0, 4)
    made[f"tile.{name}.corner_br"] = t(5, 4)
    # decorated top walls (moss, banners, a grate) from row 5
    for i, c in enumerate([0, 2, 4, 5]):
        made[f"tile.{name}.wall_topdec{i}"] = t(c, 5)
    # floors: plain interior, and the ones shaded by a wall to the north / west
    made[f"tile.{name}.floor0"] = t(2, 2)
    made[f"tile.{name}.floor1"] = t(3, 3)
    made[f"tile.{name}.floor2"] = t(3, 2)
    made[f"tile.{name}.floor3"] = t(2, 3)
    made[f"tile.{name}.floor_n0"] = t(2, 1)
    made[f"tile.{name}.floor_n1"] = t(3, 1)
    made[f"tile.{name}.floor_w"] = t(1, 2)
    made[f"tile.{name}.floor_nw"] = t(1, 1)
    made[f"tile.{name}.void"] = Image.new("RGBA", (16, 16), VOID[name])
    slabs(made[f"tile.{name}.floor1"], name, made)


def _mix(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3)) + (255,)


def slabs(plain, name, made):
    """Our own flagstone floor in the pack's colours (owner, 30.11: the pack floors tile into stripes).
    Slabs are 2x2 cells (32x32 px) with a lit top-left edge and a soft mortar seam; two slab designs
    (clean / a hairline crack), each cut into four cell quarters: floorslab<v>_<qx><qy>."""
    base = plain.getpixel((8, 6))[:3]
    seam = plain.getpixel((8, 15))[:3]
    if sum(seam) >= sum(base):   # a tileset without the dark line: darken the base for the seam
        seam = tuple(max(0, c - 28) for c in base)
    light = _mix(base, (255, 255, 255), 0.04)
    mortar = _mix(base, seam, 0.38)
    dim = _mix(base, seam, 0.18)
    for v in range(2):
        img = Image.new("RGBA", (32, 32), base + (255,))
        px = img.load()
        for i in range(32):
            px[i, 31] = mortar
            px[31, i] = mortar
            if i < 31:
                px[i, 0] = light
                px[0, i] = light
        px[0, 31] = mortar
        px[31, 0] = mortar
        # a few worn specks, fixed per design so the floor stays calm
        for (x, y) in [(6, 9), (21, 5), (13, 22), (26, 18), (9, 27)] if v == 0 else [(5, 20), (24, 8), (17, 26)]:
            px[x, y] = dim
        if v == 1:   # a hairline crack across one corner
            for (x, y) in [(18, 12), (19, 13), (20, 13), (21, 14), (22, 15), (22, 16), (23, 17)]:
                px[x, y] = mortar
        for qx in range(2):
            for qy in range(2):
                made[f"tile.{name}.floorslab{v}_{qx}{qy}"] = img.crop((qx * 16, qy * 16, qx * 16 + 16, qy * 16 + 16))


ANIMS = {
    "species.devourer": {"idle": ("enemies-skeleton1_idle.png", 6), "move": ("enemies-skeleton1_movement.png", 12),
                         "attack": ("enemies-skeleton1_attack.png", 18), "hurt": ("enemies-skeleton1_take_damage.png", 15),
                         "death": ("enemies-skeleton1_death.png", 14)},
    "species.reaper": {"idle": ("enemies-skeleton2_idle.png", 6), "move": ("enemies-skeleton2_movemen.png", 12),
                       "attack": ("enemies-skeleton2_attack.png", 20), "hurt": ("enemies-skeleton2_take_damage.png", 15),
                       "death": ("enemies-skeleton2_death.png", 14)},
    "enemy.burner": {"idle": ("enemies-vampire_idle.png", 6), "move": ("enemies-vampire_movement.png", 10),
                     "attack": ("enemies-vampire_attack.png", 20), "hurt": ("enemies-vampire_take_damage.png", 15),
                     "death": ("enemies-vampire_death.png", 12)},
}


def main(packs):
    os.makedirs(OUT, exist_ok=True)
    made = {}
    a_tiles = load(packs, "dungeon_v5.2/character and tileset/Dungeon_Tileset_v2.png")
    b_tiles = load(packs, "pixel_dungeon_v2.0/character and tileset/Dungeon_Tileset.png")
    tileset(a_tiles, "stone", made)
    tileset(b_tiles, "roots", made)
    # Mushroom Depths: the stone recoloured to deep teal, caps keep a pale mossy tone
    tileset(hue_shift(a_tiles, 0.50, min_sat=0.05, sat_mult=1.25), "fungal", made)
    # Flooded Mines: cold steel-blue stone (the water and brass bring the colour)
    tileset(tint(hue_shift(a_tiles, 0.60, min_sat=0.03, sat_mult=1.1), (52, 86, 122), 0.32), "mines", made)
    # Crystal Caves: pale icy blue stone
    tileset(tint(hue_shift(a_tiles, 0.56, min_sat=0.05, sat_mult=1.3), (150, 200, 235), 0.35), "crystal", made)
    # Nerve Labyrinth: deep violet stone
    tileset(tint(hue_shift(a_tiles, 0.78, min_sat=0.05, sat_mult=1.3), (120, 80, 170), 0.35), "nerve", made)
    # Dawn's Drill: rusted, heated iron-stone
    tileset(tint(hue_shift(a_tiles, 0.06, min_sat=0.05, sat_mult=1.4), (150, 90, 55), 0.35), "drill", made)
    # Primordial Core: warm dark stone under starlight
    tileset(tint(hue_shift(a_tiles, 0.68, min_sat=0.05, sat_mult=1.2), (96, 84, 140), 0.3), "core", made)
    # Ash Depths: charred stone with a red cast
    tileset(tint(hue_shift(a_tiles, 0.02, min_sat=0.02, sat_mult=1.6), (70, 30, 26), 0.45), "ash", made)
    # White Labs: clinical, bleached stone
    tileset(tint(hue_shift(a_tiles, 0.62, min_sat=0.02, sat_mult=0.2), (214, 218, 228), 0.5), "labs", made)

    # torches (animated, 16x28) and props
    torch = load(packs, "dungeon_v5.2/items_animation/torch.png")
    for i in range(torch.width // 16):
        made[f"deco.torch{i}"] = torch.crop((i * 16, 0, i * 16 + 16, torch.height))
    props = load(packs, "dungeon_v5.2/character and tileset/Dungeon_item_props_v2.png")
    made["deco.skull"] = cell(props, 2, 3)
    made["deco.bones"] = cell(props, 2, 4)
    made["deco.barrel"] = cell(props, 4, 4)
    made["deco.crate"] = cell(props, 4, 2)
    made["deco.banner_r"] = cell(props, 1, 3)
    made["deco.banner_b"] = cell(props, 1, 4)
    made["deco.lantern"] = cell(props, 2, 0)
    made["species.nerve_stalker"] = cell(props, 5, 4)   # Mimic: a chest that bites

    # characters (16x16, two idle frames each: id and id.1)
    ch = load(packs, "pixel_dungeon_v2.0/character and tileset/Dungeon_Character_2.png")
    pairs = {"enemy.pilgrim": (0, 0), "enemy.seeker": (2, 0), "enemy.knight": (4, 0), "species.devourer": (4, 1)}
    for pid, (c, r) in pairs.items():
        made[pid] = cell(ch, c, r)
        made[pid + ".1"] = cell(ch, c + 1, r)
    made["species.lymphatic"] = cell(ch, 0, 1)
    # Brann: the Seeker with a green coat (Free Seekers' captain)
    made["enemy.brann"] = hue_shift(made["enemy.seeker"], 0.36, min_sat=0.25)
    made["enemy.brann.1"] = hue_shift(made["enemy.seeker.1"], 0.36, min_sat=0.25)
    # Design 5.7: the Order's sapper (an amber-coated pilgrim) and raider (a knight in red)
    for fr in ["", ".1"]:
        made["enemy.sapper" + fr] = cloth(made["enemy.pilgrim" + fr], (190, 120, 40))
        made["enemy.raider" + fr] = cloth(made["enemy.knight" + fr], (170, 36, 40))
    en = load(packs, "dungeon_v5.2/character and tileset/Dungeon_Enemy_v2.png")
    made["enemy.burner"] = cell(en, 0, 0)            # hooded priest with burning eyes

    # Wailing Skull: the pack's floating skull, two idle frames
    sk = "pixel_dungeon_v2.0/Character_animation/monsters_idle/skull/v2/skull_v2_%d.png"
    made["species.skull"] = load(packs, sk % 1)
    made["species.skull.1"] = load(packs, sk % 3)

    # Enemy_Animations_Set: 32x32 frame strips (character ~16 px, feet on row 28, centre x 15)
    anims = {}
    for unit, src in ANIMS.items():
        anims[unit] = {"foot": 28, "cx": 15, "states": {}}
        for state, (fname, fps) in src.items():
            strip = load(packs, "enemy_animations/" + fname)
            made[f"anim.{unit}.{state}"] = strip
            anims[unit]["states"][state] = {"frames": strip.width // 32, "fps": fps}
    with open(os.path.join(OUT, "anim.json"), "w") as f:
        json.dump(anims, f, indent=1)

    ours = os.path.join(os.path.dirname(__file__), "..", "art", "ag")
    for k in ["tile.crystal", "tile.vein", "tile.cap"]:
        src = os.path.join(ours, k + ".png")
        if os.path.exists(src):
            made[k + "_ov"] = overlay(Image.open(src).convert("RGBA"))

    for k, img in made.items():
        img.save(os.path.join(OUT, k + ".png"))
    sheet = Image.new("RGBA", (16 * 16, ((len(made) + 15) // 16) * 28), (23, 27, 46, 255))
    for i, (k, img) in enumerate(sorted(made.items())):
        sheet.alpha_composite(img, ((i % 16) * 16, (i // 16) * 28))
    sheet.save(os.path.join(OUT, "_sheet.png"))
    print(f"imported {len(made)} sprites into {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "abyssal-genesis-art", "packs"))
