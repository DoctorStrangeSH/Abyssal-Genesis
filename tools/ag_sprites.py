#!/usr/bin/env python3
"""Abyssal Genesis prototype pixel sprites (Art Bible, docs/ART_BIBLE.md).
Hand-drawn as character maps in the approved palette; writes art/ag/<id>.png (1 px = 1 art pixel)
and art/ag/_sheet.png (4x preview). Re-run after editing: python3 tools/ag_sprites.py
These are prototype placeholders to judge the style, not final assets."""
import os, random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ag")

# Palette: owner's eight base colours (Art Bible 2) + shades derived from them.
P = {
    ".": None,
    "k": (37, 19, 26),     # outline, darker than Abyss
    "a": (46, 33, 46),     # Abyss  #171B2E
    "s": (57, 51, 74),     # Stone  #303A56
    "S": (80, 71, 100),    # stone light
    "t": (125, 120, 145),  # stone highlight
    "m": (137, 105, 209),  # Magic  #8969D1
    "M": (190, 165, 245),  # magic light
    "d": (80, 52, 130),    # magic dark
    "c": (88, 184, 220),   # Souls  #51C8D6
    "C": (202, 230, 245),  # souls light
    "b": (40, 96, 150),   # souls dark
    "g": (236, 184, 82),   # Treasure #E7B85F
    "G": (255, 226, 140),  # treasure light
    "o": (160, 108, 56),   # treasure dark
    "n": (112, 176, 104),  # Nature #73B98A
    "N": (184, 224, 150),  # nature light
    "v": (56, 104, 72),    # nature dark
    "f": (217, 112, 26),   # Fire #E47B51
    "F": (255, 190, 96),  # fire light
    "r": (155, 38, 30),    # fire dark
    "w": (207, 194, 176),  # Ancient #DDD5C5
    "W": (240, 234, 222),  # ancient light
    "e": (158, 142, 136),  # ancient dark
    "u": (93, 70, 50),     # leather / wood
    "U": (137, 98, 66),   # wood light
}

SPRITES = {
# --- creatures (16x16) -------------------------------------------------------
"species.bone_crawler": [  # Stone Golem — defender
"................",
".....kkkkkk.....",
"....kSttttSk....",
"....ktckkctk....",
"....kSttttSk....",
"..kkkkSSSSKkkk..",
".kSttktmmtkttSk.",
".ktttktMmtktttk.",
".kttSktmmtkSttk.",
".kSSk.kttk.kSSk.",
"..kk.kSttSk.kk..",
"....kSSSSSSk....",
"....kSk..kSk....",
"...kttk..kttk...",
"...kStk..ktSk...",
"...kkkk..kkkk...",
],
"species.blood_tick": [  # Ooze — parasite
"................",
"................",
"................",
"................",
"......kkkk......",
"....kknNNnkk....",
"...knNNNNNNnk...",
"..knNNkNNkNNnk..",
"..knnNkNNkNnnk..",
".knnnnnnnnnnnnk.",
".knnnvnNNnvnnnk.",
".kvnnnnnnnnnnvk.",
".kvvnnnnnnnnvvk.",
"..kvvvvvvvvvvk..",
"...kkkkkkkkkk...",
"................",
],
"species.devourer": [  # Skeleton Warrior — hunter
".....kkkkk......",
"....kwwwwwk.....",
"....kwkwkwk.....",
"....kwwwwwk..k..",
".....kwekk..kWk.",
"......kwk...kWk.",
"....kkwwwkk.kWk.",
"...kwkewekwkkWk.",
"...kek.w.kekgok.",
"...k.kewek.kok..",
"......kek...k...",
".....kwkwk......",
".....kw.wk......",
"....kek.kek.....",
"....kwk.kwk.....",
"....kkk.kkk.....",
],
"species.nerve_stalker": [  # Mimic — ambusher
"................",
"................",
"................",
"................",
"..kkkkkkkkkkkk..",
".kouuuuuuuuuuok.",
".kgUUUUUUUUUUgk.",
".kogggggggggook.",
".kWkWkWkWkWkWkk.",
".kffffffffffffk.",
".kWkWkWkWkWkWkk.",
".kouuuuuguuuuok.",
".kgUUUUgGgUUUgk.",
".kouuuuuguuuuok.",
"..kkkkkkkkkkkk..",
"................",
],
"species.lymphatic": [  # Soul Wisp — support
".......kk.......",
"......kCck......",
".....kCCck......",
"....kcCCCck.....",
"....kcCWCcck....",
"...kcCWWWCcck...",
"...kcCWWWCcck...",
"...kccCkCkCcck..",
"...kbcCCCCccbk..",
"....kbccccccbk..",
".....kbccccbk...",
"......kbccbk....",
".......kbbk.....",
"........kk......",
"................",
"................",
],
"species.zero": [  # Zero — a child in a bone mask (Narrative Bible 6.2)
"................",
".....kkkkk......",
"....kwwWwwk.....",
"....kwkwkwk.....",
"....kwcwcwk.....",
"....kwwwwek.....",
".....kweek......",
"....kdddddk.....",
"...kdmddddmk....",
"...kdkddddkdk...",
"...kw.kddk.wk...",
"......kddk......",
".....kdkkdk.....",
".....kd..dk.....",
".....kk..kk.....",
"................",
],
# --- invaders (16x16) ------------------------------------------------------
"enemy.seeker": [  # Free Seeker: hood, lantern, sack of stolen essence
"................",
"......kkkk......",
".....kvvvvk.....",
"....kvnnnnvk....",
"....kvkWWkvk....",
"....kvwwwwvk..k.",
".....kvvvvk..kgk",
"....kuvnnvukkGFk",
"...kuUuvvuUukgk.",
"..kmkuUUUUuk.k..",
".kmMmkuUUuk.....",
".kmmmkuUUuk.....",
"..kmk.kuuk......",
"......kukuk.....",
"......kk.kk.....",
"................",
],
"enemy.brann": [  # Brann, captain of the Seekers: broad hat, red beard, pick
"................",
".....kkkkkk.....",
"...kkuuUUuukk...",
"..kuuuUUUUuuuk..",
"....kwwwwwwk....",
"....kwkwwkwk....",
"....kfrffrfk..k.",
".....kfffffk.kek",
"....kvvnnvvkkek.",
"...kvnnvvnnvkk..",
"..kvnvkuuknvnk..",
"..kvnkuUUuknvk..",
"...kkvuUUuvkk...",
"....kvvkkvvk....",
"....kuk..kuk....",
"....kk....kk....",
],
"enemy.spore_child": [  # Spore Child: a hooded figure with a glowing mushroom cap
"................",
"......kkkk......",
"....kkcCCckk....",
"...kcCCcCCCck...",
"..kbcccbcccbck..",
"...kkkkkkkkkk...",
".....kNwwNk.....",
".....kwkwkk.....",
"......kwwk......",
".....kvnnvk.....",
"....kvnCnnvk....",
"....kvnnnnvk....",
"....kvnnCnvk....",
".....kvvvvk.....",
".....kk..kk.....",
"................",
],
"enemy.spore_bearer": [  # Spore Bearer: a big walker carrying a mushroom grove on its back
"....k.kk.k......",
"...kCkccbkCk....",
"..kcCckkcCck....",
"..kbcckkcbck....",
"...kkvkkvkk.....",
"..kvnnvvnnvk....",
".kvnnNnnnnnvk...",
".kvnkwwwwknnvk..",
"kvnnkwkwwknnnvk.",
"kvnnkwwwwknnnvk.",
"kvnnnkkkknnnnvk.",
".kvnnnnnnnnnvk..",
"..kvvnnnnnvvk...",
"..kuk.kvk.kuk...",
"..kk...k...kk...",
"................",
],
"enemy.offshoot": [  # Wild Offshoot: a little root sprite with glowing eyes
"................",
"................",
".......kk.......",
"......knnk..k...",
".....knNnk.knk..",
"..k..kvnnvkknk..",
".knk.kuUUukkvk..",
".kvkkuUUUUuvk...",
"..kvuUfUUfUuk...",
"...kuUUUUUUuk...",
"...kuUuUUuUuk...",
"..kuukUuuUkuuk..",
".kuk.kukkuk.kuk.",
".kk..kk..kk..kk.",
"................",
"................",
],
"enemy.pilgrim": [
"................",
"......kkkk......",
".....kUuuUk.....",
".....kwFFwk.....",
".....kwwwwk.....",
"......kkkk...k..",
".....kuUUuk.kgk.",
"....kuUUUUukGFk.",
"....kuUUUUuukgk.",
"....kuUUUUuk.k..",
"...kuUUUUUUuk...",
"...kuUUUUUUuk...",
"...kuuuuuuuuk...",
"....kkkkkkkk....",
"................",
"................",
],
"enemy.knight": [
"......kkkk......",
".....kWtttk.....",
".....ktkkkk.....",
".....kttttk..k..",
"......kkkk..kWk.",
"....kkgtgkk.kWk.",
"...ktWttWttkkWk.",
"...ktWggWttkgok.",
"...kttWWttk.kgk.",
"...kktttttk..k..",
"....kttgttk.....",
"....ktt.ttk.....",
"....kWt.tWk.....",
"....ktk.ktk.....",
"...kkkk.kkkk....",
"................",
],
"enemy.burner": [
"................",
"......kkkk....k.",
".....krrrrk..kFk",
".....kwFFwk.kfFk",
".....kwwwwk..kfk",
"......kkkk...kok",
".....krffrk..kok",
"....krfgffrk.kok",
"....krffffrkkok.",
"....krfgffrk.k..",
"...krffffffrk...",
"...krfgffgfrk...",
"...krrrrrrrrk...",
"....kkkkkkkk....",
"................",
"................",
],
# --- structures --------------------------------------------------------------
"organ.nerve_node": [  # Resonance Tower
".......kk.......",
"......kMMk......",
".....kMmmMk.....",
"..kk..kmmk..kk..",
".kMk..kddk..kMk.",
"..kkk.kssk.kkk..",
".....ksSSsk.....",
".....kSmmSk.....",
".....ksMMsk.....",
".....kSmmSk.....",
".....ksSSsk.....",
"....kssmmssk....",
"...ksSSSSSSsk...",
"..ksSSttttSSsk..",
"..kkkkkkkkkkkk..",
"................",
],
"organ.sensor": [  # Seer's Orb
"................",
"......kkkk......",
".....kcCCck.....",
"....kcCWCCck....",
"....kcCkkCck....",
"....kcckkcck....",
".....kccccbk....",
"......kbbbk.....",
"....kkgggggkk...",
".....kogGgok....",
"......kssk......",
"......kSSk......",
".....ksSSsk.....",
"....ksSttSsk....",
"....kkkkkkkk....",
"................",
],
"organ.mana_crystal": [  # Mana Crystal
"................",
".......kk.......",
"......kCck......",
"...k..kCck..k...",
"..kCk.kCcbk.kk..",
"..kCck.kcbk.kCk.",
".kCccbkkcbk.kcbk",
".kCccbkCccbkkcbk",
".kcccbkCccbkcbbk",
"..kcbk.kccbkkbk.",
"..kkkkkkkkkkkkk.",
".ksSSSSSSSSSSSsk",
".kSttSSttSSttSSk",
".ksssssssssssssk",
"..kkkkkkkkkkkkk.",
"................",
],
"organ.regen_tissue": [  # Fountain of Renewal
"................",
".......kk.......",
"......kNNk......",
".....kNnnNk.....",
"......kNNk......",
".......kk.......",
"..kkkkkkkkkkkk..",
".ksSSSSSSSSSSsk.",
".kSNNnNNnNNnNSk.",
".ksvnnvnnvnnvsk.",
"..ksSSSSSSSSsk..",
"...kssSSSSssk...",
"....ksSttSsk....",
"...ksSSSSSSsk...",
"...kkkkkkkkkk...",
"................",
],
}

# 32x16 structures
# Redraws in the pixel_poem proportions (big head, short sturdy body, full 16 px height), 29.11.2026.
SPRITES.update({
"species.bone_crawler": [  # Stone Golem
"................",
"...kkkkkkkkkk...",
"..kwWWWWWWWWwk..",
"..kWwwwwwwwwek..",
"..kwkkwwwwkkek..",
"..kwkCwwwwCkek..",
"..kewwwwwwwwek..",
".kkkeeeeeeeekkk.",
"kwWWkkkkkkkkWWwk",
"kWwwkwWWWWwkwwek",
"kwwekwwccwwkeeek",
"keeekwwcCwwkkkk.",
".kkkkewwwwekk...",
"...kewekkewek...",
"...kWwekkWwek...",
"...kkkkkkkkkk...",
],
"species.blood_tick": [  # Ooze
"................",
"................",
"......kkkk......",
"....kkNNnnkk....",
"...kNNnnnnnnk...",
"..kNnnnnnnnnnk..",
"..kNkCnnnkCnnk..",
".kNnkknnnkknnnk.",
".knnnnnnnnnnnnk.",
".knnnnnkknnnnnk.",
".knnnnnnnnnnnvk.",
".kvnnnnnnnnnvvk.",
"..kvvvvvvvvvvk..",
"...kkkkkkkkkk...",
"................",
"................",
],
"species.zero": [  # Zero: a child in a bone mask and a violet cloak
"................",
"....kkkkkkk.....",
"...kwwWWWwwk....",
"..kwWWWWWWwek...",
"..kwkkwwwkkek...",
"..kwkcwwwkcek...",
"..kwwwwkwwwek...",
"...kewwwwwek....",
"...kdkeeekdk....",
"..kdmdkkkdmdk...",
"..kdmmdddddmdk..",
".kwkdmmdddmdkwk.",
"...kkdddddddkk..",
"....kddkkddk....",
"...kkkk..kkkk...",
"................",
],
"enemy.spore_child": [
"................",
"....kkkkkkkk....",
"..kkcCCcccCCkk..",
".kcCCCcccCCCcck.",
".kbccbcccbccbbk.",
"..kkkkkkkkkkkk..",
"....kwwwwwwk....",
"....kwkwwkwk....",
"....kwwwwwek....",
".....kkkkkk.....",
"....kvnnnnvk....",
"...kvnnCnnnvk...",
"...knkvnnnvknk..",
"....kvnnCnvk....",
"....kvkkkkvk....",
"....kkk..kkk....",
],
"organ.sensor": [  # Seer's Orb on a carved pedestal
"................",
".....kkkkkk.....",
"....kcCCCcbk....",
"...kcCWCCccbk...",
"...kcCCccccbk...",
"...kbcccccbbk...",
"....kbbbbbbk....",
"..kkkkkkkkkkkk..",
"..kwwwwwwwwwek..",
"...keeeeeeeek...",
"....kwwmmwek....",
"....kweMmeek....",
"....kwwmmwek....",
"...kwwwwwwwek...",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
],
"organ.nerve_node": [  # rune obelisk
"......kkkk......",
".....kMMmdk.....",
"......kmdk......",
".....kkkkkk.....",
".....kwwwek.....",
"....kwwwweek....",
"....kwkMMkek....",
"....kwkmmkek....",
"....kwwMMwek....",
"....kwkmmkek....",
"....kwwwweek....",
"....kweeeeek....",
"...kkkkkkkkkk...",
"..kwwwwwwwwwek..",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
],
"organ.ore_drill": [  # Deep Drill: a stone frame with a copper bit biting into the ore
"......kkkk......",
".....kGggok.....",
"....kkoggokk....",
"...kwwkookwwk...",
"...kwekgokewk...",
"...kwekgokewk...",
"...kwekookewk...",
"...kwek.kkewk...",
"...kwekgkkewk...",
"..kkwekGokewkk..",
"..kwwwkgokwwek..",
".kweeeekokeeeek.",
".kwwwwwwwwwwwek.",
".kfofoofofofofk.",
".keeeeeeeeeeeek.",
"..kkkkkkkkkkkk..",
],
"organ.bone_turret": [  # Bone Turret: a skull on a stone post with a bone ballista arm
"................",
"....kkkkkkk.....",
"...kWwwwwwek....",
"...kwkkwkkek....",
"...kwkGwkGek....",
"...kewwwwwek....",
"kkkkkkewewkkkkk.",
"kWwwwwkkkkwwwwek",
"kkkkkkwwwwkkkkk.",
".....kkSSkk.....",
".....kSttSk.....",
".....kSttSk.....",
"....kSSSSSSk....",
"...kwwwwwwwwk...",
"...keeeeeeeek...",
"...kkkkkkkkkk...",
],
"organ.mana_crystal": [  # crystal cluster in a stone bed
"................",
"................",
"................",
"................",
"......kk........",
".....kCck..kk...",
"..kk.kCcbk.kCk..",
".kCck.kCcbkkCck.",
".kCcbkkCccbkcbk.",
".kccbkCcccbkcbbk",
"..kbbkcccbbkbbk.",
"..kkkkkkkkkkkkk.",
".kwwwwwwwwwwwwek",
".kewwkwwwwkwweek",
".keeeeeeeeeeeeek",
"..kkkkkkkkkkkkk.",
],
"organ.regen_tissue": [  # healing font
"................",
"................",
".......kk.......",
"......kNNk......",
".....kNnnNk.....",
"......kNNk......",
"..kkkkkkkkkkkk..",
".kwwwwwwwwwwwek.",
".kwkNNnNNnNNkek.",
".keknnvnnvnnkek.",
"..kkkkkkkkkkkk..",
"...kwwwwwwwek...",
"....kweeeeek....",
"...kwwwwwwwek...",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
],
"enemy.sentinel": [  # Protocol Sentinel: a brass warden with one cyan eye
"................",
"....kkkkkkkk....",
"...kGggggggok...",
"...kgkkkkkkok...",
"...kgkCccckok...",
"...kgkkkkkkok...",
"...kooooooook...",
"..kkkkuuuukkkk..",
".kGgokgGGgkogGk.",
".kgokgggggokogk.",
".kokkgocCogkkok.",
"..kk.kggggok.kk.",
".....kokkok.....",
".....kgk.kgk....",
"....kGok.kGok...",
"....kkkk.kkkk...",
],
"tile.pump": [  # a Protocol pump: brass drum, pipes, a status lamp (tinted by the view)
"................",
"......kkkk......",
".....kGggok.....",
"..kkkkgCcokkkk..",
".kuuukgccokuuuk.",
".kUuukgggokuuUk.",
"..kkkkgGgokkkk..",
".....kggok......",
"....kGgggok.....",
"...kgggggook....",
"...kgkkkkkok....",
"...kgkCcCkok....",
"...kgkkkkkok....",
"...kooooooook...",
"..kkkkkkkkkkkk..",
"................",
],
"tile.capsule": [  # an EDEN capsule, misted from inside
"................",
".....kkkkkk.....",
"....keWWwwek....",
"...kebCCcccbk...",
"...kbCccbbcbk...",
"...kbccbwwbbk...",
"...kbcbwwwwbk...",
"...kbcbwwwwbk...",
"...kbccbwwbbk...",
"...kbcccbbcbk...",
"...kbCccccbbk...",
"...kebbbbbbek...",
"..kkeeeeeeeekk..",
"..kwwwwwwwwwek..",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
],
"species.skull": [  # Wailing Skull: floats on a wisp of cold light
"................",
"................",
"....kkkkkkkk....",
"...kwWWWWWWwk...",
"..kwWWWWWWWWek..",
"..kwkkWWWWkkek..",
"..kwkCkWWkCkek..",
"..kwkkWWWWkkek..",
"..kewWWkkWWwek..",
"...kewwwwwwek...",
"....kwkwkwek....",
"....kekekeek....",
".....kkkkkk.....",
"......cbbc......",
".......cb.......",
"................",
],
"species.reaper": [  # Bone Reaper: a skeleton with a great scythe
"..........kkkk..",
"....kkkk.kWWwwk.",
"...kwWWwkk.kkkuk",
"...kwkkwek...kuk",
"...kwCkCek...kuk",
"...kewwwek...kuk",
"....kwkwk....kuk",
"...kkkwkkk..kuk.",
"..kwkwwwkwkkuk..",
"..kwkkwkkwkuk...",
"..kek.w.kekk....",
"....kwwwk.......",
"....kwkwk.......",
"...kwk.kwk......",
"...kwk.kwk......",
"..kkkk.kkkk.....",
],
"enemy.zealot": [  # Pure Flame Zealot: white hood, wax-stopped ears, a burning censer
"................",
".....kkkkkk.....",
"....kWWWWWWk....",
"...kWwwwwwwek...",
"...kwkkwwkkek...",
"..kgkkFkkFkkgk..",
"...kwwwwwwwek...",
"...kewwkkwwek...",
"..kkkWWWWWWkkk..",
".kWwkwWggWwkwek.",
".kwwkwggggwkwek.",
".kewkwwggwwkkfk.",
"..kkkwwwwwwkkFk.",
"....kwwwwwwk.k..",
"....kwwkkwwk....",
"....kkkkkkkk....",
],
"enemy.note": [  # a ringing crystal note
"................",
"................",
".......kk.......",
"......kCck......",
".....kCWcbk.....",
".....kCccbk.....",
"....kCcCcbbk....",
"....kCccccbk....",
"....kccCcbbk....",
".....kcccbk.....",
".....kccbbk.....",
"......kcbk......",
"......kbbk......",
".......kk.......",
"................",
"................",
],
"tile.sing": [  # a singing crystal cluster
"................",
"......kk........",
".....kCck...kk..",
"..kk.kCcbk.kCck.",
".kCck.kCcbkkCcbk",
".kCcbkkCccbkcbk.",
".kccbkCWccbkcbk.",
"..kbbkcCccbkbk..",
"..kcbkccccbkk...",
"..kbbkcccbbk....",
"...kkkkkkkkk....",
"................",
"................",
"................",
"................",
"................",
],
"enemy.echo": [  # Memory Echo: a pale violet figure that frays into threads below the waist
"................",
"......kkkk......",
".....kMMMMk.....",
"....kMmmmmMk....",
"....kmkMMkmk....",
"....kmMMMMmk....",
".....kmmmmk.....",
"...kkMMmmMMkk...",
"..kMmkMmmMkmMk..",
"..kmdkmmmmkdmk..",
"..kdk.kmmk.kdk..",
"......kmdk......",
".....kmk.kmk....",
"....kdk...kdk...",
"...kk..kdk..kk..",
"........k.......",
],
"tile.names": [  # the wall of names: a stone slab scratched with hundreds of names
"................",
"..kkkkkkkkkkkk..",
".kSttttttttttSk.",
".ktekeekeekeetk.",
".ktSSSSSSSSSStk.",
".ktekeekekeeetk.",
".ktSSSSSSSSSStk.",
".kteeekekeekeSk.",
".ktSSSSSSSSSStk.",
".ktekekeemMmeSk.",
".kSSSSSSSSSSSSk.",
".kssssssssssssk.",
"..kkkkkkkkkkkk..",
"................",
"................",
"................",
],
"tile.dawn": [  # a shard of dawnstone: warm white-gold light in a cracked crystal
"................",
"................",
"................",
"........kk......",
".......kGGk.....",
"......kGWWgk....",
".....kGWWGgok...",
".....kgWGggok...",
"......kggook....",
".....kkkookkk...",
"....kwwkkkkwek..",
"....keeeeeeeek..",
".....kkkkkkkk...",
"................",
"................",
"................",
],
"tile.star": [  # starlit roots: a root knot with stars of old light caught in it
"................",
"........k.......",
".......kCk......",
"......kCWCk.....",
".......kCk...k..",
"..k.....k...kCk.",
".kCk..kk.....k..",
"..k..kuUk.......",
"....kuUuUkk.....",
"...kuUkkUuUk....",
"..kuUk..kkUuk...",
"..kuk..k...kuk..",
"...k..kCk...k...",
".....kCWCk......",
"......kCk.......",
".......k........",
],
"species.puffcap": [  # Puffcap: a small walking mushroom with a teal spotted cap
"................",
"................",
"....kkkkkkkk....",
"...kNcNccNcck...",
"..kcccNccccNck..",
"..kcNcccNcccck..",
"..kbbbbbbbbbbk..",
"...kkwwwwwwkk...",
".....kwkkwk.....",
".....kwwwwk.....",
"....kwwwwwwk....",
"....kewwwwek....",
".....kwkkwk.....",
".....kek.kek....",
".....kk...kk....",
"................",
],
"species.lantern": [  # Lantern Sprite: a spark in an old brass lamp cage, two tiny eyes
"................",
"......kkkk......",
".....kgook......",
"......kok.......",
".....kkkkk......",
"....kgCCCgk.....",
"....kCWkWCk.....",
"....kCCWCCk.....",
"....kgCCCgk.....",
".....kkkkk......",
"......kok.......",
".......k........",
"................",
"................",
"................",
"................",
],
"species.salamander": [  # Ember Salamander: a red lizard with a glowing back
"................",
"................",
"..........kkk...",
".........kfFfk..",
"........kfkfFk..",
"..kk....kfffk...",
".kFfk..kffrk....",
"..kffkkfFfrk....",
"...kfFFfFfrk....",
"...krfFFfrrk....",
"..kfkrrrrrkfk...",
"..kk.kfk.kfk.kk.",
".....kk...kk.kFk",
"..............k.",
"................",
"................",
],
"species.crystal_guard": [  # Crystal Sentinel: a stocky guardian of pale blue crystal
"................",
"......kkkk......",
".....kCWCck.....",
".....kCkkck.....",
".....kCccbk.....",
"..kkkkkccbkkkk..",
".kCWck.kbk.kCck.",
".kCcckCCcckkccb.",
".kccbkCWccbkcbk.",
"..kbkkccccbkbk..",
"....kccccbbk....",
"....kcbkkcbk....",
"....kCck.kCck...",
"...kCcbk.kcbbk..",
"...kkkkk.kkkkk..",
"................",
],
"species.echo_kin": [  # Kindred Echo: a small friendly violet ghost with teal eyes
"................",
"................",
"......kkkk......",
".....kMMMMk.....",
"....kMmmmmMk....",
"....kmcMMcmk....",
"....kmMMMMmk....",
"....kmmmmmmk....",
"...kMmmmmmmMk...",
"...kmmmmmmmmk...",
"...kmmmmmmmdk...",
"....kmdkmdkdk...",
".....k..k..k....",
"................",
"................",
"................",
],
"tile.note": [  # one note of the lullaby: a tiny glowing shard
"................",
"................",
"................",
"................",
"................",
".......kk.......",
"......kCck......",
"......kWcbk.....",
"......kCcbk.....",
".......kbk......",
"........k.......",
"................",
"................",
"................",
"................",
"................",
],
"organ.voss_shard": [  # Voss-beta: a speaking-stone on a small plinth
"................",
"......kkkk......",
".....kCCcbk.....",
"....kCWCccbk....",
"....kCCcmcbk....",
"....kccmMmbk....",
"....kbcmmcbk....",
".....kbccbk.....",
"......kbbk......",
".....kkkkkk.....",
"....kwwwwwek....",
"...kwkMmmkeek...",
"...kewwwwwwek...",
"..kwwwwwwwwwek..",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
],
"enemy.archivist": [  # Archivist: white robe, round lenses, a sample case
"................",
"....kkkkkkk.....",
"...kWWWWWWwk....",
"..kWwwwwwwwek...",
"..kwkkwwkkwek...",
"..kwkCkkkCkek...",
"..kwkkwwkkwek...",
"...kewwwwwek....",
"..kkkWwwwWkkk...",
".kWwkwWWWwkwek..",
".kwwkwwmwwkwek..",
".kewkwwwwwkkgok.",
"..kkkwwwwwkkook.",
"....kwwkwwk.kk..",
"....kwwkwwk.....",
"....kkkkkkk.....",
],
"tile.battery": [  # an old EDEN battery cell, faint violet charge
"................",
"................",
".....kkkkkk.....",
"....kSttttSk....",
"...kkkkkkkkkk...",
"...kWwwwwwwek...",
"...kwkkkkkkek...",
"...kwkmMmmkek...",
"...kwkmmMmkek...",
"...kwkkkkkkek...",
"...kwkmmmmkek...",
"...kwkkkkkkek...",
"...kewwwwwwek...",
"...kkkkkkkkkk...",
"................",
"................",
],
"tile.terminal": [  # a quarantine terminal: a lectern with a glowing slate
"................",
"..kkkkkkkkkkkk..",
"..kSttttttttSk..",
"..ktkkkkkkkkSk..",
"..ktkfFkkkkkSk..",
"..ktkkkkcckkSk..",
"..ktkccckkkkSk..",
"..ktkkkkkkkkSk..",
"..kSSSSSSSSSsk..",
"..kkkkkkkkkkkk..",
"......kSSk......",
"......kStk......",
"......kSSk......",
".....kSttSk.....",
"....ksSSSSsk....",
"....kkkkkkkk....",
],
"tile.bulkhead": [  # a sealed quarantine bulkhead: white plates with a warning stripe
"kkkkkkkkkkkkkkkk",
"kWWWWWWWWWWWWWWk",
"kWwwwwwwwwwwwwek",
"kwkkkkkkkkkkkkek",
"kwkffkkffkkffkek",
"kwkkffkkffkkffek",
"kwkkkkkkkkkkkkek",
"kwwwwwwwwwwwwwek",
"kwwwwwkkkkwwwwek",
"kwwwwwkrrkwwwwek",
"kwwwwwkkkkwwwwek",
"kwwwwwwwwwwwwwek",
"kwkkkkkkkkkkkkek",
"kwkffkkffkkffkek",
"keeeeeeeeeeeeeek",
"kkkkkkkkkkkkkkkk",
],
"tile.photo": [  # a photograph in a cracked frame, propped on the floor
"................",
"................",
"................",
"....kkkkkkkk....",
"...kUuuuuuuUk...",
"...kuWwwwwWuk...",
"...kuwewewwuk...",
"...kuwwwkwwuk...",
"...kuwewewwuk...",
"...kuWwwwwWuk...",
"...kUuuuuuuUk...",
"....kkkkkkkk....",
"................",
"................",
"................",
"................",
],
"enemy.brood": [  # Ash Brood: a crawling lump of hot ash
"................",
"................",
"................",
"................",
"......kkkk......",
"....kkSSSSkk....",
"...kSttSSSSSk...",
"..kSSSSSSSSSsk..",
"..kSkFkSSkFksk..",
"..kSkkkSSkkksk..",
".kSSSSSrrSSSSsk.",
".ksSSSSSSSSSssk.",
".kfsssfsssfsssk.",
"..kkrkkkkkkrkk..",
"...k..k..k..k...",
"................",
],
"tile.ember": [  # an ember vent: a crack full of glowing coals
"................",
"................",
"................",
"....kk....kk....",
"...ksskkkksSk...",
"..kSkrffffrkSk..",
"..kskfFFFFfksk..",
"...krFFWWFFrk...",
"...krFFWWFFrk...",
"..kskfFFFFfksk..",
"..kSkrffffrkSk..",
"...ksskkkksSk...",
"....kk....kk....",
"................",
"................",
"................",
],
"tile.ashheap": [  # an ash heap on the floor
"................",
"................",
"................",
"................",
"................",
"................",
"................",
"......kkkk......",
"....kkeeeekk....",
"...keWeeeeeek...",
"..keeeeeWeeeek..",
"..keeeeeeeeeek..",
"...kkkkkkkkkk...",
"................",
"................",
"................",
],
"tile.letter": [  # a scorched sheet held down by a stone
"................",
"................",
"................",
"................",
"...kkkkkkkkk....",
"...kWWWWWWWok...",
"...kWeeWeeWok...",
"...kWWWWWkkkk...",
"...kWeeWkSttk...",
"...kWWWWkSSsk...",
"...kooWWkkkkk...",
"....kkkkkk......",
"................",
"................",
"................",
"................",
],
})
SPRITES["enemy.brood"] = [r.translate(str.maketrans({"S": "e", "t": "w", "s": "u"})) for r in SPRITES["enemy.brood"]]
SPRITES["species.thrall"] = [r.translate(str.maketrans({"g": "t", "G": "W", "o": "S", "c": "m", "C": "M"})) for r in SPRITES["enemy.sentinel"]]

def _mirror(half):
    return [row + row[::-1] for row in half]

KEEPER_HALF = [
"............",
".........kkk",
"........kGgg",
".......kgkkk",
".......kgkCC",
".......kgkcC",
".......kgkkk",
"........kooo",
"....kkkkkkuu",
"...kGggokkgG",
"..kGgggokgGg",
"..kgggokkgcC",
"..kgggokkgcc",
"..kgokk.kggg",
"..kgok..koog",
".kGgok..kooo",
".kgnok..kgkk",
".kkvk...kggk",
"..kvk...kgok",
"........kgok",
".......kGgok",
".......kgook",
".......kkkkk",
"............",
]

WIDE = {
"organ.stomach": [  # Soul Cauldron
"................................",
"..............kkkk..............",
".............kMmmMk.............",
"............kMmMMmMk............",
"............kmMWWMmk............",
".............kmMMmk.............",
"..........kkkkddddkkkk..........",
".........kgggggggggggggk........",
"..kkkkkkkkoooooooooooookkkkkkk..",
".kewwwwwwwwwwwwwwwwwwwwwwwwwwek.",
".kwWWwWmmwWwwWwmmWwWwwWwmmWwwwk.",
".kewwwwwwwwwwwwwwwwwwwwwwwwwwek.",
"..keeeeeeeeeeeeeeeeeeeeeeeeeeek.",
"..kewwk...................kwwek.",
"..kewwk...................kwwek.",
"..kkkkk...................kkkkk.",
],
"organ.rune_forge": [  # Rune Forge: an anvil-stone, a fire bowl and a fresh rune
"................................",
"...........kkk..................",
"..........kFfrk.......kkkk......",
".........kFFffrk.....kMmmdk.....",
"..........kfrrk.....kMmMMmdk....",
"...........kkk......kmMWWmdk....",
"..kkkkkkkkkkkkk......kmmmdk.....",
".kwwwwwwwwwwwwwk......kkkk......",
".kewwwkkkkkwwwek.kkkkkkkkkkkkk..",
"..keeekfFfkeeek.kwwwwwwwwwwwwek.",
"...kwwkrffkwwk..keeeeeeeeeeeeek.",
"...kwekkkkkewk...kwwekkkkkewwk..",
"...kwwwwwwwwwk...kweek...keewk..",
"..keeeeeeeeeeek.kwwwek...kewwwk.",
"..kkkkkkkkkkkkk.keeeek...keeeek.",
"................kkkkkk...kkkkkk.",
],
"organ.hunter_nest": [  # Hunter's Nest: a dark stone den with red eyes and bone spikes
"................................",
"....kk...........kk.............",
"...kWwk.........kWwk...kk.......",
"...kwek.kk......kwek..kWwk......",
"..kkwekkWwk..kkkkwekkkkwek......",
"..kssssswekkksssssssssswekk.....",
".ksSSSSSSSSSSSSSSSSSSSSSSSSsk...",
".kSSkkkkkkkkkkkkkkkkkkkkkkSSsk..",
".kSkaaaaaaaaaaaaaaaaaaaaaakSsk..",
".kSkaaafaaaaaaaaaaaafaaaaakSsk..",
".kSkaaarfaaaaaaaaaarfaaaaakSsk..",
".kSkaaaaaaaaaaaaaaaaaaaaaakSsk..",
".kSSkkkkkkkkkkkkkkkkkkkkkkSSsk..",
"kwwwwwwwwwwwwwwwwwwwwwwwwwwwwek.",
"keeeeeeeeeeeeeeeeeeeeeeeeeeeeek.",
"kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk.",
],
"organ.bone_cradle": [  # Bone Cradle: a ribbed stone cradle holding a glowing egg of ore
"................................",
"............kkkkkk..............",
"...........kGgggook.............",
"..........kGGgggoook............",
"..kk......kgggooooook......kk...",
".kWwk...kkkgoooooookkk....kWwk..",
".kwek..kwwkkooooookkwwk...kwek..",
".kwekkkwwekkkkkkkkkkewwkkkkwek..",
".kweWwwwek.kWwk.kWwk.kewwwWwek..",
".kwewwwwek.kwek.kwek.kewwwwwek..",
".kweeeeeekkkwekkkwekkkeeeeeeek..",
"..kkkkkkkkwwwwwwwwwwwwkkkkkkkk..",
".kwwwwwwwwwwwwwwwwwwwwwwwwwwwwk.",
".kweeeeeeeeeeeeeeeeeeeeeeeeeeek.",
".keeeeeeeeeeeeeeeeeeeeeeeeeeeek.",
"..kkkkkkkkkkkkkkkkkkkkkkkkkkkk..",
],
"organ.incubator": [  # Summoning Gate
"..kkkk....................kkkk..",
".kwWWwk..................kwWWwk.",
".kwmmwkkkkkkkkkkkkkkkkkkkkwmmwk.",
".keMMekdmmmmmmmmmmmmmmmmdkeMMek.",
".kwmmwkdmMMMmmmmmmmmMMMmdkwmmwk.",
".kewwekdmMCCCMmmmmMCCCMmdkewwek.",
".kwmmwkdmmMCCCCCCCCCCMmmdkwmmwk.",
".keMMekdmmmMCCWWWWCCMmmmdkeMMek.",
".kwmmwkdmmmmMCCWWCCMmmmmdkwmmwk.",
".kewwekdmMMMmmMCCMmmMMMmdkewwek.",
".kwmmwkdmmmmmmmmmmmmmmmmdkwmmwk.",
".keMMekkkkkkkkkkkkkkkkkkkkeMMek.",
".kwmmwk..................kwmmwk.",
".kewwek..................kewwek.",
"keewweek................keewweek",
"kkkkkkkk................kkkkkkkk",
],
}

# 24x24 bosses
TESSEN_HALF = [
"............",
".........kkk",
"........kWWw",
".......kWwkk",
".......kwkCC",
".......kwkkk",
"........kwww",
"........kkkk",
".....kkkkSSt",
"....kStttkSt",
"...kSttSSkSc",
"...ktSSSkkSC",
"...kSSSk.kSt",
"..kSSSk..kSS",
"..kStk...kSS",
"..kmMk...kSt",
"...kk....kSS",
".........kSS",
"........kStk",
"........kSSk",
".......kStSk",
".......kSSSk",
".......kkkkk",
"............",
]

COLOSSUS_HALF = [
"............",
"..........kk",
".........kSS",
"........kSkF",
"........kSkk",
"........kSSS",
".........kkr",
"....kkkkkkSS",
"...kSSSSSkSr",
"..kSSkSSSkSf",
"..kSkkSSkkSF",
"..kSk.kSSkSf",
".kSSk.kSSkSr",
".kSk..kSSSSS",
".kfk..kSSkSS",
".kFk..kSSkkS",
"..k...kSSk.k",
"......kSSk..",
".....kSSSk..",
".....kSrSk..",
".....kSSSk..",
"....kSSSSk..",
"....kkkkkk..",
"............",
]

GUARDIAN_HALF = [
"..........kk",
".........kCC",
"........kCCW",
"........kCcC",
".......kCccc",
".......kCccc",
"......kCcccc",
"......kCccwW",
".....kCcccwW",
".....kCcccWw",
"....kCcccccw",
"....kCccccWw",
"...kCcccccww",
"...kCccccccw",
"...kCcccccbc",
"..kCccccbbcc",
"..kCcccbbccc",
"..kCccbbcccc",
"...kcbbccccc",
"...kkbbbcccc",
"....kkbbbbbb",
"......kkkkkk",
"............",
"............",
]

ARCHON_HALF = [  # The Dawn Archon: a tall old man in white and gold, a dawnstone glowing in his chest, a halo
"........kkkk",
".......kGGGG",
"......kG....",
".....kG..kkk",
".....kG.kwWW",
"......k.kwkW",
"........kwWW",
"........kewW",
".........kkk",
".......kkWWW",
"......kWWWgg",
".....kWwwgGG",
"....kWwwwgGW",
"....kWwwwwgG",
"...kWwwwwwwg",
"...kwkwwwwww",
"...kwkwwwwww",
"...kk.kwwwww",
"......kwwwew",
"......kwwewe",
"......kweeek",
".....kweeek.",
".....kkkkk..",
"............",
]

VOID_KING_HALF = [  # The Void King: Ren grown up in the dark, a crown of black roots, cold blue eyes
"............",
"......k...kk",
".....kak.kaa",
".....kaakaas",
"......kassss",
".......kssss",
"......ksSSSS",
"......kSkcCk",
"......kSSSSS",
".......kSSSk",
"........kkkk",
"......kkaaaa",
".....kaasaaa",
"....kaassaam",
"....kasaaaad",
"...kaaaaaaaa",
"...kasaaaaaa",
"...kak.kaaaa",
"...kk..kaaas",
".......kasas",
".......kasak",
"......kaask.",
"......kkkk..",
"............",
]

DRILL_HALF = [  # The Great Drill "Morning Star": an iron furnace on treads with a dawnstone drill head
"..........kk",
".........kWG",
".........kGg",
"........kGgo",
"........kggo",
".......kkgoo",
"......kttkok",
".....kStSSkk",
"....kStsssSt",
"...kStsfffsS",
"...ktsfFFFfs",
"...kSsfFrFfs",
"...ktsfffffs",
"...kSssssssS",
"..kttttttttt",
"..kSkSkSkSkS",
"..kssssssssr",
"..kSsrrsSsrr",
"..ksSsssSsss",
"..kkkkkkkkkk",
"..kakakakaka",
"..kkkkkkkkkk",
"............",
"............",
]

CHORUS_HALF = [  # Chorus of Six Hundred: a tall veil of faces, each one a pale mask in violet threads
"............",
"..........kk",
"........kkMM",
".......kMMmm",
"......kMmkMM",
"......kmMMMm",
".....kMmmmmd",
".....kmkMMkm",
"....kMmMMMMm",
"....kmmmmmmd",
"...kMkMMkmMM",
"...kmMMMMmmm",
"...kmmmmmddm",
"..kMMkMMkmkM",
"..kmMMMMmmMM",
"..kdmmmmdmmm",
"..kmkMMkmkMM",
"..kdMMMMmmMM",
"...kdmmdmdmm",
"...kdkdkdkdd",
"....kdkdkkdk",
"....k.k.k.kk",
"......k...k.",
"............",
]

BOSS = {
"boss.chorus": _mirror(CHORUS_HALF),
"boss.drill": _mirror(DRILL_HALF),
"boss.archon": _mirror(ARCHON_HALF),
"boss.void_king": _mirror(VOID_KING_HALF),
"boss.voss_reborn": [r.translate(str.maketrans({"g": "m", "G": "M", "o": "d", "u": "s", "U": "S"})) for r in _mirror(TESSEN_HALF)],
"boss.guardian": _mirror(GUARDIAN_HALF),
"boss.colossus": [r.translate(str.maketrans({"S": "u", "s": "a"})) for r in _mirror(COLOSSUS_HALF)],
"boss.tessen": _mirror(TESSEN_HALF),
"boss.keeper": _mirror(KEEPER_HALF),
"boss.first_hunger": [  # a knot of roots and hunger with amber eyes
"........................",
"..........kkkk..........",
"....kk...kuUUuk...kk....",
"...kuuk.kuUUUUuk.kuuk...",
"...kuUukuUuuuuUukuUuk...",
"....kuUuUuvnnvuUuUuk....",
".....kuUuvnNNnvuUuk.....",
"...kkkuUvnnnnnnvUukkk...",
"..kuuuUvnFFnnFFnvUuuuk..",
".kuUUUuvnfFnnfFnvuUUUuk.",
"kuUuuuuvnnnnnnnnvuuuuUuk",
"kuUk.kuuvnnkkknnvuuk.kUk",
".kk..kuUUvnfffnvUUuk..k.",
".....kuUUUvnnnvUUUuk....",
"....kuUuuUUvvvUUuuUuk...",
"...kuUk.kuUUUUUUuk.kUuk.",
"..kuUk..kuUuuuuUuk..kUuk",
"..kuk..kuUk....kUuk..kuk",
".kuk..kuUk......kUuk..k.",
".kk..kuUk........kUuk...",
".....kuk..........kuk...",
"....kuk............kuk..",
"....kk..............kk..",
"........................",
],
"boss.plague_mother": [  # Mother of Plague: a great glowing bloom with a veiled face
"........................",
"......kkkkkkkkkkkk......",
"....kkcCCccCCccCCckk....",
"...kcCCCcccCCcccCCCck...",
"..kcccbcccbcccbcccbcck..",
"..kbbbbbbbbbbbbbbbbbbk..",
"...kkkkkkkkkkkkkkkkkk...",
"........kkwwwwkk........",
".......kwwwwwwwwk.......",
".......kwkcwwckwk.......",
".......kwwwwwwwwk.......",
"........kwwkkwwk........",
".....kkkvnnnnnnvkkk.....",
"....kvnnnnCnnCnnnnvk....",
"...kvnnnCnnnnnnCnnnvk...",
"...kvnnnnnnCCnnnnnnvk...",
"..kvnnCnnnnnnnnnnCnnvk..",
"..kvnnnnnnCnnCnnnnnnvk..",
"..kvvnnnnnnnnnnnnnnvvk..",
"...kvvvnnnnnnnnnnvvvk...",
"..kcbk.kvvvvvvvvk.kbck..",
".kcCck..kkkkkkkk..kcCck.",
"..kk..............kk....",
"........................",
],
"boss.iron_executioner": [
"...........kkkk.........",
".........kktttStkk......",
"........ktWttttSSsk.....",
"........ktttttttSsk.....",
"........kSkkkkkkkSk.....",
"........kSkFkkFkkSk.....",
"........ksSSSSSSSsk.....",
".........kssSSSssk...kk.",
"......kkkkkkkkkkkkk.kffk",
".....ktttSSSSSSSStttkFfk",
"....ktSSgSSSSSSSgSStkfrk",
"....kSSkSSSSSSSSSkSSkkok",
"....kSk.kSSSggSSk.kSkok.",
"....kSk.ksSSSSSsk.kSok..",
"....ktk.kssSSSssk.kok...",
"....kwk.kSSSSSSSk.ok....",
"........kaaaaaaak.......",
"........kaakkaaak.......",
"........kSSk.kSSk.......",
"........kSSk.kSSk.......",
"........ksSk.ksSk.......",
".......kttSk.kSttk......",
".......kkkkk.kkkkk......",
"........................",
],
"boss.iron_executioner.unhelmed": [
"........................",
"..........kkkk..........",
".........kwwwwk.........",
"........kwwwwwek........",
"........kwkwwkwk........",
"........kwwwwwek.....kk.",
".........kwrrwk.....kffk",
"..........kwwk......kFfk",
"......kkkkkkkkkkkkk.kfrk",
".....ktttSSSSSSSStttkkok",
"....ktSSgSSSSSSSgSStkok.",
"....kSSkSSSSSSSSSkSSkok.",
"....kSk.kSSSggSSk.kSok..",
"....kSk.ksSSSSSsk.kSk...",
"....ktk.kssSSSssk.kok...",
"....kwk.kSSSSSSSk.ok....",
"........kaaaaaaak.......",
"........kaakkaaak.......",
"........kSSk.kSSk.......",
"........kSSk.kSSk.......",
"........ksSk.ksSk.......",
".......kttSk.kSttk......",
".......kkkkk.kkkkk......",
"........................",
],
}

# 32x32 Core of the Abyss
CORE = [
"................................",
"...............kk...............",
"..............kMMk..............",
".............kMWMmk.............",
"............kMWWMmmk............",
"...........kMWWMmmmdk...........",
"..........kMWWMmmmmmdk..........",
".........kMWMMmmmmmmmdk.........",
"........kMWMmmmmmmmmmddk........",
".......kMMMmmmmmmmmmmmddk.......",
"......kMMmmmmmmmMmmmmmmddk......",
".....kmMmmmmmmmMWMmmmmmmddk.....",
"......kmmmmmmmmmMmmmmmmmddk.....",
".......kmmmmmmmmmmmmmmmddk......",
"........kmmmmmmmmmmmmmddk.......",
".........kmmmmmmmmmmmddk........",
"..........kdmmmmmmmmddk.........",
"...........kddmmmmmddk..........",
"............kdddmdddk...........",
".............kddddk.............",
"..............kddk..............",
"...............kk...............",
"................................",
"......kkkkkkkkkkkkkkkkkkkk......",
"....kkgggGGgggggggggGGgggkk.....",
"...kogggggggoooooooggggggggok...",
"...kewwwwwwwwwwwwwwwwwwwwwwek...",
"..kewWWwmmwWWwwWWwwWWwmmwWWwek..",
"..kwwwwwwwwwwwwwwwwwwwwwwwwwwk..",
"..keeeeeeeeeeeeeeeeeeeeeeeeeeek.",
"...kkkkkkkkkkkkkkkkkkkkkkkkkkk..",
"................................",
]


# --- UI icons (12x12), Art Bible 7: readable silhouettes, palette only ----------
ICONS = {
"ui.focus": [  # crosshair
"....kkkk....",
"...kffffk...",
"..kf.kk.fk..",
".kf..ff..fk.",
"kf...ff...fk",
"kfkffFFffkfk",
"kfkffFFffkfk",
"kf...ff...fk",
".kf..ff..fk.",
"..kf.kk.fk..",
"...kffffk...",
"....kkkk....",
],
"ui.protect": [  # shield
".kkkkkkkkkk.",
"kSttttttttSk",
"kStmmmmmmtSk",
"kStmMMMMmtSk",
"kStmMggMmtSk",
"kStmMggMmtSk",
".kStmMMmtSk.",
".kStmmmmtSk.",
"..kStmmtSk..",
"...kSttSk...",
"....kSSk....",
".....kk.....",
],
"ui.seal": [  # rune lock
"...kkkkkk...",
"..kSk..kSk..",
"..kS....Sk..",
"..kS....Sk..",
".kkkkkkkkkk.",
".kmmmmmmmmk.",
".kmMMccMMmk.",
".kmMcCCcMmk.",
".kmMMccMMmk.",
".kmmmccmmmk.",
".kddddddddk.",
".kkkkkkkkkk.",
],
"ui.regen": [  # leaf with sparkle
"........kkk.",
".......knNk.",
"......knNNk.",
".....knnNvk.",
"....knnNvk..",
"...knnNvk...",
"..knnNvk....",
".knnvvk.....",
".kvvkk..kW..",
"kvkk...kWWk.",
"kk......kW..",
"............",
],
"ui.channel": [  # rune line
"............",
"kk........kk",
"kmk......kmk",
".kmk.kk.kmk.",
"..kmkMMkmk..",
"...kmCCmk...",
"...kmCCmk...",
"..kmkMMkmk..",
".kmk.kk.kmk.",
"kmk......kmk",
"kk........kk",
"............",
],
"ui.cut": [  # slash
"..........kk",
".........kWk",
"........kWek",
".......kWek.",
"......kWek..",
".....kWek...",
"..kkkWek....",
".kfkWek.....",
"kffkek......",
"kfrkk.......",
".kfk........",
"..k.........",
],
"ui.zero": [  # Ren's mask
"...kkkkkk...",
"..kWWWWWWk..",
".kWWWWWWWWk.",
".kWkkWWkkWk.",
".kWkckkckWk.",
".kWWkWWkWWk.",
".kWWWWWWWWk.",
"..kWWeeWWk..",
"..kWeWWeWk..",
"...kWWWWk...",
"....kkkk....",
"............",
],
"ui.runes": [  # rune stone
"....kkkk....",
"..kkSttSkk..",
".kSttmmttSk.",
".kStmMMmtSk.",
"kSttmMmttSSk",
"kStttmMttSSk",
"kStmmMtttSSk",
"kSttMmttSSSk",
".kSttmttSSk.",
".kSSSSSSSSk.",
"..kkSSSSkk..",
"....kkkk....",
],
"ui.archive": [  # book
"............",
".kkkkk.kkkk.",
"kwWWWkkWWWwk",
"kwemekkemewk",
"kwWWWkkWWWwk",
"kwemekkemewk",
"kwWWWkkWWWwk",
"kwemekkemewk",
"kwWWWkkWWWwk",
"kkkkkmmkkkkk",
".....kk.....",
"............",
],
"ui.log": [  # scroll
"..kkkkkkkk..",
".kwWWWWWWwk.",
".kkwwwwwwkk.",
"..kWeeeeWk..",
"..kWWWWWWk..",
"..kWeeeWWk..",
"..kWWWWWWk..",
"..kWeeeeWk..",
"..kWWWWWWk..",
".kkwwwwwwkk.",
".kwWWWWWWwk.",
"..kkkkkkkk..",
],
"ui.pause": [
"............",
"..kkk..kkk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kwk..kwk..",
"..kkk..kkk..",
"............",
],
"ui.digest": [  # swirl into essence
"....kkkk....",
"..kkmmmmkk..",
".kmmddddmmk.",
".kmdkkkkdmk.",
"kmdk.mm.kdmk",
"kmdkmMMmkdmk",
"kmdkmMMm.kmk",
"kmdk.mmk.kmk",
".kmdkkk.kmk.",
".kmmddddmmk.",
"..kkmmmmkk..",
"....kkkk....",
],
"ui.keep": [  # soul light in a jar
"...kkkkkk...",
"...kuUUuk...",
"..kkkkkkkk..",
".ktttttttSk.",
".kt..cc..Sk.",
".kt.cCCc.Sk.",
".kt.cCCc.Sk.",
".kt..cc..Sk.",
".kt......Sk.",
".kSSSSSSSSk.",
"..kkkkkkkk..",
"............",
],
"ui.give": [  # to Ren: mask + spark
"...kkkkk....",
"..kWWWWWk...",
".kWkkWkkWk..",
".kWkcWkcWk..",
".kWWWWWWWk..",
"..kWWeWWk.k.",
"...kkkkk.kck",
"........kcCc",
".........kck",
"..........k.",
"............",
"............",
],
}


# --- rune stones (12x12): a stone disc with a 7x7 glyph in the rune's colour --------------
RUNE_COLOURS = {
    "rune.fire": (228, 123, 81), "rune.ice": (159, 232, 255), "rune.lightning": (242, 228, 107), "rune.might": (255, 154, 106),
    "rune.haste": (201, 246, 251), "rune.ward": (143, 162, 216), "rune.mending": (115, 185, 138), "rune.summon": (221, 213, 197),
    "rune.rebirth": (81, 200, 214), "rune.sacrifice": (255, 122, 138), "rune.accumulation": (231, 184, 95), "rune.spread": (215, 155, 255),
    "rune.resonance": (190, 165, 245), "rune.transmute": (255, 210, 242), "rune.mirror": (228, 216, 255),
    "rune.abundance": (127, 209, 139), "rune.thrift": (231, 184, 95), "rune.vigil": (168, 216, 255),
}
GLYPHS = {
    "rune.fire":        ["...#...", "..##...", "..###..", ".#####.", ".##.##.", ".#...#.", "..###.."],
    "rune.ice":         ["...#...", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "...#..."],
    "rune.lightning":   ["....##.", "...##..", "..##...", ".#####.", "...##..", "..##...", ".##...."],
    "rune.might":       ["...#...", "..###..", ".#####.", "...#...", "...#...", "..###..", "......."],
    "rune.haste":       ["#..#...", ".#..#..", "..#..#.", "...#..#", "..#..#.", ".#..#..", "#..#..."],
    "rune.ward":        [".#####.", "#.....#", "#..#..#", "#.###.#", ".#.#.#.", "..#.#..", "...#..."],
    "rune.mending":     ["..###..", "..#.#..", "###.###", "#.....#", "###.###", "..#.#..", "..###.."],
    "rune.summon":      ["..###..", ".#...#.", "#.....#", "#..#..#", "#.###.#", "#.....#", "#######"],
    "rune.rebirth":     ["..###.#", ".#...##", "#...###", "#.....#", "#.....#", ".#...#.", "..###.."],
    "rune.sacrifice":   ["#..#..#", ".#.#.#.", "..###..", "###.###", "..###..", ".#.#.#.", "#..#..#"],
    "rune.accumulation":["......#", ".....##", "....###", "...####", "..#####", ".######", "#######"],
    "rune.spread":      ["#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", ".#...#.", "#.....#"],
    "rune.resonance":   ["..###..", ".#...#.", "#..#..#", "#.#.#.#", "#..#..#", ".#...#.", "..###.."],
    "rune.transmute":   ["...#...", "..#.#..", ".#...#.", "#..#..#", ".#...#.", "..#.#..", "...#..."],
    "rune.mirror":      ["#..|..#", "##.|.##", "###|###", "##.|.##", "#..|..#", "...|...", "...|..."],
    "rune.abundance":   ["...#...", "..#.#..", ".#.#.#.", "#.###.#", ".#.#.#.", "..#.#..", "...#..."],
    "rune.thrift":      ["..###..", ".#...#.", ".#.....", "..###..", ".....#.", ".#...#.", "..###.."],
    "rune.vigil":       ["...#...", "..###..", ".#####.", "##.#.##", ".#####.", "..###..", "...#..."],
}
STONE = [
"...kkkkkk...",
"..kSSSSSSk..",
".kSssssssSk.",
"kSsssssssssk",
"kSsssssssssk",
"kSsssssssssk",
"kSsssssssssk",
"kSsssssssssk",
"kSsssssssssk",
".kSssssssak.",
"..kaaaaaak..",
"...kkkkkk...",
]


def rune_icon(rid):
    img = render(STONE, 12, 12, rid)
    col = RUNE_COLOURS[rid]
    light = tuple(min(255, c + 60) for c in col)
    for y, row in enumerate(GLYPHS[rid]):
        for x, ch in enumerate(row):
            if ch == "#":
                img.putpixel((x + 2, y + 2), col + (255,))
            elif ch == "|":
                img.putpixel((x + 2, y + 2), light + (255,))
    # a soft highlight on the top-left of the glyph
    return img


def render(rows, w, h, name):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        row = rows[y] if y < len(rows) else ""
        if len(row) != w:
            print("warn: %s row %d has %d chars" % (name, y, len(row)))
        row = (row + "." * w)[:w]
        for x, ch in enumerate(row):
            col = P.get(ch, None) if ch != "K" else P["k"]
            if col is not None:
                img.putpixel((x, y), col + (255,))
    return shade(img)


def shade(img):
    """Pack look: the lowest pixel row of every coloured area (just above the outline) is a step darker."""
    out = img.copy()
    k = P["k"]
    px = img.load()
    for y in range(img.height - 1):
        for x in range(img.width):
            c = px[x, y]
            if c[3] == 0 or c[:3] == k:
                continue
            below = px[x, y + 1]
            if below[3] == 0 or below[:3] == k:
                if sum(c[:3]) > 140:
                    out.putpixel((x, y), (int(c[0] * 0.74), int(c[1] * 0.70), int(c[2] * 0.78), 255))
    return out


def tiles():
    """Procedural 16x16 floor/wall tiles in the stone palette, seeded so they never change."""
    out = {}
    r = random.Random(7)
    # floor: one large bevelled slab per tile (light top-left, dark bottom-right), lighter than walls
    for v in range(4):
        base = [(50, 58, 88), (47, 55, 84), (53, 61, 92), (48, 57, 86)][v]
        img = Image.new("RGBA", (16, 16), base + (255,))
        px = img.load()
        for i in range(16):
            px[i, 0] = (64, 75, 110, 255)
            px[0, i] = (60, 70, 104, 255)
            px[i, 15] = (30, 35, 56, 255)
            px[15, i] = (33, 39, 61, 255)
        for i in range(9):
            x, y = r.randrange(2, 14), r.randrange(2, 14)
            px[x, y] = (base[0] - 8, base[1] - 8, base[2] - 10, 255) if r.random() < 0.6 else (base[0] + 7, base[1] + 8, base[2] + 10, 255)
        if v == 1:   # crack
            for (x, y) in [(4, 5), (5, 6), (6, 6), (7, 7), (7, 8), (8, 9), (10, 9)]:
                px[x, y] = (30, 35, 56, 255)
        if v == 2:   # moss
            for (x, y) in [(11, 12), (12, 12), (12, 11), (3, 13), (4, 13), (13, 3)]:
                px[x, y] = (73, 120, 92, 255)
        out["tile.floor%d" % v] = img
    # corridor: worn, narrower slabs, a little darker
    img = Image.new("RGBA", (16, 16), (42, 49, 76, 255))
    px = img.load()
    for i in range(16):
        px[i, 0] = (54, 63, 94, 255)
        px[i, 15] = (28, 33, 52, 255)
        px[7, i] = (34, 40, 63, 255) if i % 5 else (54, 63, 94, 255)
    for i in range(8):
        px[r.randrange(16), r.randrange(1, 15)] = (36, 42, 66, 255)
    out["tile.corridor"] = img
    # rock / wall top
    for v in range(2):
        img = Image.new("RGBA", (16, 16), (17, 20, 36, 255))
        px = img.load()
        for i in range(12):
            x, y = r.randrange(16), r.randrange(16)
            px[x, y] = (24, 28, 48, 255)
        out["tile.rock%d" % v] = img
    # crystal vein (resource deposit, replaces bones)
    img = out["tile.floor1"].copy()
    px = img.load()
    cluster = [
        "..........k.....",
        ".........kMk....",
        "....k...kMmk....",
        "...kCk..kMmdk...",
        "...kCck.kmmdk...",
        "..kCccbkkmddk...",
        "..kCccbkkmddk.k.",
        "...kcbk..kkk.kCk",
        "....kk.......kcb",
    ]
    for yy, row in enumerate(cluster):
        for xx, ch in enumerate(row):
            if ch != ".":
                px[xx, yy + 5] = P[ch] + (255,)
    out["tile.crystal"] = img
    # glowing water
    img = Image.new("RGBA", (16, 16), (22, 44, 70, 255))
    px = img.load()
    for (x, y) in [(2, 3), (3, 3), (9, 6), (10, 6), (11, 6), (5, 11), (6, 11), (12, 13), (13, 13)]:
        px[x, y] = (81, 200, 214, 255)
    for (x, y) in [(1, 9), (2, 9), (13, 2), (14, 2)]:
        px[x, y] = (40, 118, 136, 255)
    out["tile.water"] = img
    # ancient ruin tile with an engraved rune
    img = Image.new("RGBA", (16, 16), (58, 62, 82, 255))
    px = img.load()
    for x in range(16):
        px[x, 0] = (40, 44, 62, 255)
        px[x, 15] = (40, 44, 62, 255)
    for y in range(16):
        px[0, y] = (40, 44, 62, 255)
        px[15, y] = (40, 44, 62, 255)
    for (x, y) in [(7, 4), (8, 4), (6, 5), (9, 5), (7, 6), (8, 6), (7, 7), (8, 7), (5, 8), (10, 8), (7, 9), (8, 9), (7, 10), (8, 10), (6, 11), (9, 11)]:
        px[x, y] = (231, 184, 95, 200)
    out["tile.ruin"] = img

    # --- Root Passages: warm floor with root fibres, living root walls, essence vein, a fresh root ---
    for v in range(4):
        base = [(52, 50, 74), (49, 47, 70), (55, 52, 78), (50, 48, 72)][v]
        img = Image.new("RGBA", (16, 16), base + (255,))
        px = img.load()
        for i in range(16):
            px[i, 0] = (66, 62, 92, 255)
            px[0, i] = (62, 58, 88, 255)
            px[i, 15] = (32, 30, 48, 255)
            px[15, i] = (35, 33, 52, 255)
        for i in range(7):
            x, y = r.randrange(2, 14), r.randrange(2, 14)
            px[x, y] = (base[0] - 8, base[1] - 8, base[2] - 10, 255)
        # a thin root fibre across the slab
        x = r.randrange(3, 12)
        for y in range(2, 14):
            if r.random() < 0.8:
                px[x, y] = (92, 72, 58, 255)
            x = max(2, min(13, x + r.choice([-1, 0, 0, 1])))
        out["tile.roots.floor%d" % v] = img
    img = Image.new("RGBA", (16, 16), (44, 42, 64, 255))
    px = img.load()
    for i in range(16):
        px[i, 0] = (56, 53, 80, 255)
        px[i, 15] = (30, 28, 45, 255)
    for i in range(6):
        px[r.randrange(16), r.randrange(1, 15)] = (92, 72, 58, 255)
    out["tile.roots.corridor"] = img
    for v in range(2):
        # calm dark earth; every other tile has one short, soft root (no stripes when tiled)
        img = Image.new("RGBA", (16, 16), (20, 17, 28, 255))
        px = img.load()
        for i in range(4):
            px[r.randrange(16), r.randrange(16)] = (26, 22, 34, 255)
        if v == 1:
            x, y = r.randrange(3, 8), r.randrange(3, 6)
            for k in range(7):
                px[x, y] = (46, 35, 34, 255)
                px[x + 1, y] = (58, 44, 40, 255)
                x += 1 if k % 2 else 0
                y += 1
            px[x + 2, y - 3] = (52, 96, 72, 255)
        out["tile.roots.rock%d" % v] = img
    img = Image.new("RGBA", (16, 16), (52, 50, 74, 255))
    px = img.load()
    for (x, y) in [(3, 4), (4, 5), (5, 5), (6, 6), (7, 7), (8, 7), (9, 8), (10, 9), (11, 9), (12, 10), (6, 11), (7, 10), (5, 12)]:
        px[x, y] = (231, 184, 95, 255)
        if y + 1 < 16:
            px[x, y + 1] = (160, 112, 44, 255)
    for (x, y) in [(7, 7), (11, 9)]:
        px[x, y] = (250, 226, 165, 255)
    out["tile.vein"] = img
    # Design 5.2: a seam of deep ore — copper chunks and a dark seam line (an overlay for pack floors + a full tile)
    ov = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = ov.load()
    seam = [(1, 2), (2, 2), (3, 3), (4, 3), (5, 3), (6, 4), (7, 4), (8, 4), (9, 3), (10, 3), (11, 4), (12, 4), (13, 5), (14, 5)]
    for (x, y) in seam:
        px[x, y] = (37, 19, 26, 255)
    for (cx, cy) in [(3, 6), (9, 7), (6, 11), (12, 11)]:
        for (dx, dy, col) in [(0, 0, (217, 140, 70)), (1, 0, (240, 180, 100)), (0, 1, (160, 92, 48)), (1, 1, (190, 110, 58)),
                              (-1, 1, (37, 19, 26)), (2, 1, (37, 19, 26)), (0, 2, (37, 19, 26)), (1, 2, (37, 19, 26)),
                              (0, -1, (37, 19, 26)), (1, -1, (37, 19, 26))]:
            if 0 <= cx + dx < 16 and 0 <= cy + dy < 16:
                px[cx + dx, cy + dy] = col + (255,)
    px[4, 6] = (255, 226, 160, 255)
    px[10, 7] = (255, 226, 160, 255)
    out["tile.ore_ov"] = ov
    full = Image.new("RGBA", (16, 16), (52, 50, 74, 255))
    full.alpha_composite(ov)
    out["tile.ore"] = full
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = img.load()
    for k in range(4):
        x = 2 + k * 4
        for y in range(16):
            px[x % 16, y] = (92, 72, 58, 255)
            if y % 5 == 2:
                px[(x + 1) % 16, y] = (115, 185, 138, 255)
            x += r.choice([-1, 0, 1])
    out["tile.root_growth"] = img

    # a find: a little wooden sword lying on the floor (transparent tile overlay)
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = img.load()
    for k in range(8):
        px[4 + k, 11 - k] = (130, 102, 78, 255)
        px[5 + k, 11 - k] = (92, 72, 58, 255)
    for (x, y) in [(3, 10), (4, 9), (5, 12), (6, 11), (2, 12), (3, 13)]:
        px[x, y] = (160, 112, 44, 255)
    px[7, 8] = (231, 184, 95, 255)
    out["tile.relic"] = img

    # --- Mushroom Depths: dark teal floor with glowing specks, mossy rock, spore caps, spore overlay ---
    for v in range(4):
        base = [(34, 52, 66), (32, 49, 62), (36, 55, 70), (33, 50, 64)][v]
        img = Image.new("RGBA", (16, 16), base + (255,))
        px = img.load()
        for i in range(16):
            px[i, 0] = (46, 68, 84, 255)
            px[0, i] = (42, 63, 78, 255)
            px[i, 15] = (20, 32, 42, 255)
            px[15, i] = (22, 35, 46, 255)
        for i in range(6):
            x, y = r.randrange(2, 14), r.randrange(2, 14)
            px[x, y] = (base[0] - 6, base[1] - 8, base[2] - 8, 255)
        if v in (1, 3):
            x, y = r.randrange(3, 12), r.randrange(3, 12)
            px[x, y] = (81, 200, 214, 255)
            px[x + 1, y] = (40, 118, 136, 255)
        out["tile.fungal.floor%d" % v] = img
    img = Image.new("RGBA", (16, 16), (28, 44, 56, 255))
    px = img.load()
    for i in range(16):
        px[i, 0] = (40, 60, 74, 255)
        px[i, 15] = (18, 28, 38, 255)
    out["tile.fungal.corridor"] = img
    for v in range(2):
        img = Image.new("RGBA", (16, 16), (14, 22, 30, 255))
        px = img.load()
        for i in range(4):
            px[r.randrange(16), r.randrange(16)] = (20, 32, 40, 255)
        if v == 1:   # a faint glow in the rock, no shapes (tiles repeat a lot)
            px[7, 9] = (30, 70, 82, 255)
        out["tile.fungal.rock%d" % v] = img
    img = Image.new("RGBA", (16, 16), (34, 52, 66, 255))
    px = img.load()
    for (cx, cy) in [(5, 8), (11, 6)]:
        for dx in range(-2, 3):
            px[cx + dx, cy] = (231, 184, 95, 255)
            if abs(dx) < 2:
                px[cx + dx, cy - 1] = (250, 226, 165, 255)
        px[cx, cy + 1] = (221, 213, 197, 255)
        px[cx, cy + 2] = (150, 142, 128, 255)
    out["tile.cap"] = img
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = img.load()
    for i in range(9):
        x, y = r.randrange(16), r.randrange(16)
        px[x, y] = (159, 232, 200, 200)
    for i in range(5):
        x, y = r.randrange(16), r.randrange(16)
        px[x, y] = (81, 200, 214, 150)
    out["tile.spore"] = img
    return out


def crystal_tiles(made):
    """Crystal Caves fallback tiles: the Catacombs stone in pale icy blue."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                px[x, y] = (int(lum * 0.7), int(lum * 0.95), int(min(255, lum * 1.3 + 12)), a)
        made["tile.crystal." + k[5:]] = img


def nerve_tiles(made):
    """Nerve Labyrinth fallback tiles: the Catacombs stone in deep violet."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                px[x, y] = (int(lum * 1.0), int(lum * 0.72), int(min(255, lum * 1.25 + 8)), a)
        made["tile.nerve." + k[5:]] = img


def drill_tiles(made):
    """Dawn's Drill fallback tiles: the Catacombs stone heated to rust and orange."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                px[x, y] = (int(min(255, lum * 1.35 + 10)), int(lum * 0.85), int(lum * 0.6), a)
        made["tile.drill." + k[5:]] = img


def core_tiles(made):
    """Primordial Core fallback tiles: the Catacombs stone in warm darkness with a deep blue night cast."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                px[x, y] = (int(lum * 0.75), int(lum * 0.65), int(min(255, lum * 0.95 + 6)), a)
        made["tile.core." + k[5:]] = img


def ash_tiles(made):
    """Ash Depths fallback tiles: the Catacombs stone burned dark with a red glow in the cracks."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                px[x, y] = (int(lum * 0.85 + 10), int(lum * 0.55), int(lum * 0.5), a)
        made["tile.ash." + k[5:]] = img


def labs_tiles(made):
    """White Labs fallback tiles: the Catacombs stone bleached to clinical white."""
    for k in list(made):
        if not (k.startswith("tile.floor") or k.startswith("tile.rock") or k == "tile.corridor"):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                lum = (r + g + b) / 3
                v = int(min(255, lum * 2.3 + 40)) if not k.startswith("tile.rock") else int(lum * 0.9)
                px[x, y] = (v, v, min(255, v + 8), a)
        made["tile.labs." + k[5:]] = img


def mines_tiles(made):
    import colorsys
    for k in list(made):
        if not k.startswith("tile.fungal."):
            continue
        img = made[k].copy()
        px = img.load()
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
                nr, ng, nb = colorsys.hls_to_rgb(0.6, l * 0.95, min(1.0, s * 0.8))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
        made[k.replace("tile.fungal.", "tile.mines.")] = img



# Design 5.7: the Order's sapper (a pilgrim in a leather apron with a pick) and raider (a knight in a red cloak)
def _recolor(rows, mapping):
    return ["".join(mapping.get(ch, ch) for ch in r) for r in rows]


if "enemy.pilgrim" in SPRITES:
    SPRITES["enemy.sapper"] = _recolor(SPRITES["enemy.pilgrim"], {"U": "f", "u": "r", "w": "e", "F": "G"})
if "enemy.knight" in SPRITES:
    SPRITES["enemy.raider"] = _recolor(SPRITES["enemy.knight"], {"t": "r", "W": "f", "g": "F"})
SPRITES["organ.guard_post"] = [  # Guard Post: a banner on a stone plinth
"......kk........",
".....kGgk.......",
".....kook.......",
".....kekkkkkk...",
".....kekmmmMdk..",
".....kekmMmmdk..",
".....kekmmMmdk..",
".....kekmmmmdk..",
".....kekkdddkk..",
".....kek..kk....",
".....kek........",
"....kwwwk.......",
"...kwwwwwk......",
"..kwwwwwwwwk....",
"..keeeeeeeek....",
"..kkkkkkkkkk....",
]

SPRITES["organ.sacrifice_altar"] = [  # Altar of Sacrifice: a dark slab with a red rune bowl
"................",
"................",
"......kkkk......",
".....kFffrk.....",
"....kFfrrrrk....",
".....krrrrk.....",
"..kkkkkkkkkkkk..",
".kwwwwwwwwwwwwk.",
".kweekrrrrkeewk.",
".kweeekrrkeeewk.",
".kweeeeeeeeeewk.",
".kwwwwwwwwwwwwk.",
"..keeeeeeeeeek..",
"..kek......kek..",
"..kkk......kkk..",
"................",
]
SPRITES["organ.parasite_heart"] = [  # Parasite Heart: a dark crystal heart with grasping roots
"................",
"....kk....kk....",
"...kmMk..kMmk...",
"..kmMMmkkmMMmk..",
"..kmMMmmmmmMmk..",
"..kdmmmmmmmmdk..",
"...kdmmmmmmdk...",
"....kdmmmmdk....",
".....kdmmdk.....",
"..k...kddk...k..",
"..vk..kvvk..kv..",
"...vkkvnnvkkv...",
"....vvnnnnvv....",
"...kwwwwwwwwk...",
"...keeeeeeeek...",
"...kkkkkkkkkk...",
]

# Design 5.9: hall decor (overlays drawn on the floor of each hall kind)
SPRITES["decor.vein_crystals"] = [
"................",
"................",
"................",
"..........kk....",
".....kk..kCck...",
"....kCck.kCcbk..",
"....kCcbkkCcbk..",
"...kkCcbkCccbk..",
"..kCckcbkccbbk..",
"..kCcbkbkcbbk...",
"..kccbbkbbbbk...",
"...kbbbbbbkk....",
"....kkkkkkk.....",
"................",
"................",
"................",
]
SPRITES["decor.sarcophagus"] = [
"................",
"...kkkkkkkkkk...",
"..kwwwwwwwwwwk..",
"..kwekkkkkkewk..",
"..kwkWwwwwekwk..",
"..kwkwmmmmekwk..",
"..kwkwmMMmekwk..",
"..kwkwmmmmekwk..",
"..kwkwwwwwekwk..",
"..kwkeeeeeekwk..",
"..kwekkkkkkewk..",
"..kwwwwwwwwwwk..",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
"................",
"................",
]
SPRITES["decor.urn"] = [
"................",
"................",
"................",
"................",
"......kkkk......",
".....kwWwek.....",
"......kwek......",
".....kwwwek.....",
"....kwWwwwek....",
"....kwwmmwek....",
"....kwwwwwek....",
".....kweeek.....",
"......kkkk......",
"................",
"................",
"................",
]
SPRITES["decor.candles"] = [
"................",
"................",
"....F.....F.....",
"...kFk...kFk....",
"....k.....k.....",
"...kWk...kWk....",
"...kwk...kwk..F.",
"...kwk...kwk.kFk",
"...kwk...kwk..k.",
"...kwk...kwk.kWk",
"..kkkkk.kkkkkkwk",
"..keeek.keeekkwk",
"..kkkkk.kkkkkkkk",
"................",
"................",
"................",
]
SPRITES["decor.spikes"] = [
"................",
"................",
"..kkkkkkkkkkkk..",
"..kseeeeeeeesk..",
"..kse.k..k.esk..",
"..ksektkktkesk..",
"..kseWkkWkeesk..",
"..kse.k..k.esk..",
"..ksektkktkesk..",
"..kseWkkWkeesk..",
"..kseeeeeeeesk..",
"..kssssssssssk..",
"..kkkkkkkkkkkk..",
"................",
"................",
"................",
]
SPRITES["decor.chest"] = [
"................",
"................",
"................",
"...kkkkkkkkkk...",
"..kUUUUUUUUUUk..",
"..kUuuuuuuuuUk..",
"..kggggggggggk..",
"..kUUUUkGkUUUk..",
"..kUuuukgkuuUk..",
"..kUuuuuuuuuUk..",
"..kggggggggggk..",
"..kuuuuuuuuuuk..",
"..kkkkkkkkkkkk..",
"................",
"................",
"................",
]
SPRITES["decor.gold"] = [
"................",
"................",
"................",
"................",
"................",
"................",
"......kkk.......",
".....kGgok......",
"...kkkgGgkkk....",
"..kGgokgokGgk...",
"..kgGgkkkgoGgk..",
".kGgokGgokgokk..",
".kgookgookgok...",
"..kkkkkkkkkk....",
"................",
"................",
]

SPRITES["organ.gene_chamber"] = [  # Genetic Chamber: a glass vessel of golden light on a stone base
"................",
".....kkkkkk.....",
"....kwWWWWek....",
"....kkkkkkkk....",
"....kCGggGCk....",
"....kCgGGgck....",
"....kcGggGck....",
"....kCgGGgck....",
"....kcGggGck....",
"....kCgGGgCk....",
"....kkkkkkkk....",
"...kwwwwwwwwk...",
"..kwWwwwwwwWwk..",
"..keeeeeeeeeek..",
"..kkkkkkkkkkkk..",
"................",
]
WIDE["organ.fungal_womb"] = [  # Fungal Womb: a ring of glowing mushroom caps around a mossy stone bowl
"................................",
"........kkkk........kkkk........",
".......kNnnvk......kNnnvk.......",
"......kNNnnnvk....kNNnnnvk......",
"......kkkkkkkk....kkkkkkkk......",
"..kkkk...knk........knk...kkkk..",
".kNnnvk..knk..kkkk..knk..kNnnvk.",
".kkkkkk..knk.kNnnvk.knk..kkkkkk.",
"...knk...knk.kkkkkk.knk...knk...",
"..kkkkkkkkkkkkknkkkkkkkkkkkkkk..",
".kwwwwwwwwwwwwwwwwwwwwwwwwwwwwk.",
".kwvnvnvnvnvnvnvnvnvnvnvnvnvnwk.",
".kweeeeeeeeeeeeeeeeeeeeeeeeeewk.",
"..keeeeeeeeeeeeeeeeeeeeeeeeeek..",
"..kkkkkkkkkkkkkkkkkkkkkkkkkkkk..",
"................................",
]

SPRITES["organ.soul_well"] = [  # Soul Well: a round stone well breathing soul light
"................",
"......kccck.....",
".....kcCCck.....",
"......kcck......",
".......cc.......",
"...kkkkkkkkkk...",
"..kSttttttttSk..",
"..kSkcCCCCckSk..",
"..ksCcbbbbcCsk..",
"..kSkcCCCCckSk..",
"..ksttttttttsk..",
"..kSsSsSsSsSsk..",
"..ksSsSsSsSsSk..",
"..kssssssssssk..",
"..kkkkkkkkkkkk..",
"................",
]
SPRITES["organ.spore_harvester"] = [  # Spore Harvester: a wicker basket on a pole, spores drifting in
"................",
"..N.......n.....",
"......kkk...N...",
".....kUuUk......",
"..n..kuuuk..n...",
".....kkkkk......",
"..kkkkknkkkkk...",
".kUuUuUuUuUuUk..",
".kunNnunNnunNk..",
".kUuUuUuUuUuUk..",
"..kuUuUuUuUuk...",
"...kkkkkkkkk....",
"......kuk.......",
"....kkkukkk.....",
"...keeeeeeek....",
"...kkkkkkkkk....",
]
SPRITES["organ.thorn_wall"] = [  # Thorn Wall: a low wall bristling with bone thorns
"................",
"................",
"..kw.....kw.....",
"..kWk...kWk..kw.",
"...kWk.kWk..kWk.",
"kw..kwkWk..kWk..",
"kWk.kkwwkkkWk...",
".kWkkwWwwWwkk...",
"..kkwWkkkWwk..kw",
"kkkwwkSSkwwwkkWk",
"kWwwkSttSkwwWwk.",
"kwwkSttttSkwwwk.",
"kSSSSSSSSSSSSSSk",
"ksSsSsSsSsSsSsSk",
"kkkkkkkkkkkkkkkk",
"................",
]
SPRITES["organ.symbiont"] = [  # Ancient Symbiont: a knotted old root curled around a green heart
"................",
"......kkkk......",
"....kkvnnvkk....",
"...kvnkkkknvk...",
"..kvnkNNNnknvk..",
"..knkNnNNnnknk..",
"..knkNNnnNnknk..",
"..kvnknnnnknvk..",
"...kvnkkkknvk...",
"..kkvvnnnnvvkk..",
".kvk.kvvvvk.kvk.",
"kvk..kuUUuk..kvk",
"kk..kuUuuUuk..kk",
"....keeeeeek....",
"....kkkkkkkk....",
"................",
]
SPRITES["organ.void_engine"] = [  # Void Engine: a stone ring around a slowly turning dark hole
"................",
".....kkkkkk.....",
"...kkSttttSkk...",
"..kSkkddddkkSk..",
"..ktkdmkkmdktk..",
".kSkdmkaakmdkSk.",
".ktkdkaaaakdktk.",
".ktkdkaMaakdktk.",
".kSkdmkaakmdkSk.",
"..ktkdmkkmdktk..",
"..kSkkddddkkSk..",
"...kkSttttSkk...",
"....kksSSskk....",
"...kSsSsSsSsk...",
"...kkkkkkkkkk...",
"................",
]
WIDE["organ.alchemy_furnace"] = [  # Alchemy Furnace: a domed stone furnace with a bubbling flask beside it
"................................",
".......kk...............kkk.....",
"......kSSk.............kWWWk....",
"......kSSk..............kWk.....",
"....kkkSSkkk...........kWwWk....",
"...kSttttttSk.........kWgGgWk...",
"..kSttttttttSk.......kWgGGGgWk..",
"..kSkkkkkkkkSk.......kWgGgGgWk..",
"..kSkFffFffkSk.......kWggggGWk..",
"..ktkfFrrFfktk........kkkkkkk...",
"..kSkkkkkkkkSk.........kuUuk....",
"..ksttttttttsk.........kuuuk....",
"..kSsSsSsSsSsk........kUuUuUk...",
"..kkkkkkkkkkkk........kkkkkkk...",
"................................",
"................................",
]
BIG = {}
BIG["organ.fusion_chamber"] = [  # Fusion Chamber: two glass vats joined by a carved arch, light flowing between them
"................................................",
"................................................",
".................kkkkkkkkkkkkkk.................",
"...............kkSttttttttttttSkk...............",
".............kkSttkkkkkkkkkkkkttSkk.............",
"............kSttkk............kkttSk............",
"...........kStkk................kktSk...........",
"..........kStk....................ktSk..........",
"..kkkkkkkkkStk....................ktSkkkkkkkkk..",
".kSttttttttSkk....................kkSttttttttSk.",
".kkkkkkkkkkkk......................kkkkkkkkkkkk.",
"..kCCCCCCCCk..........mm..........kMMMMMMMMk....",
"..kCcccccCCk.........mMMm.........kMmmmmmMMk....",
"..kCcbbbcCCk........mMWWMm........kMmddmmMMk....",
"..kCcbbbbcCkmmmmmmmmMWWWWMmmmmmmmmkMmdddmMMk....",
"..kCccbbccCkMMMMMMMMWWWWWWMMMMMMMMkMmmddmmMk....",
"..kCcccccCCkmmmmmmmmMWWWWMmmmmmmmmkMmmmmmmMk....",
"..kCCcccCCCk........mMWWMm........kMMmmmMMMk....",
"..kCCCccCCCk.........mMMm.........kMMMmmMMMk....",
"..kCCCCCCCCk..........mm..........kMMMMMMMMk....",
".kkkkkkkkkkkk......................kkkkkkkkkkkk.",
".kSttttttttSk......................kSttttttttSk.",
".ksSsSsSsSssk......................ksSsSsSsSssk.",
".kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk.",
".keeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeek.",
".kwWwwwWwwwWwwwWwwwWwwwWwwwWwwwWwwwWwwwWwwwWwwk.",
".kwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwk.",
".keeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeek.",
".kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk.",
"................................................",
"................................................",
"................................................",
]

def starter_walks():
    """Original walk strips for the first two summons, with a shared baseline."""
    golem = SPRITES["species.bone_crawler"]
    ooze = SPRITES["species.blood_tick"]
    golem_left = golem[:13] + ["...kWwek..kewek.", "..kWwwek..kkkk..", "..kkkkkk........"]
    golem_right = [r[::-1] for r in golem_left]
    ooze_gather = [
        "................", "......kkkk......", "....kkNNnnkk....", "...kNNNnnnnnk...",
        "...kNNnnnnnnk...", "...kNkCnnkCnk...", "...kNkknnkknk...", "...knnnnnnnnk...",
        "...knnnkknnnk...", "...knnnnnnnvk...", "...knnnnnnnvk...", "...kvnnnnnvvk...",
        "....kvvvvvvk....", ".....kkkkkk.....", "................", "................",
    ]
    ooze_lunge = [
        "................", "................", "................", "................",
        "........kkkk....", ".....kkkNNnnkk..", "...kkNNnnnnnnnk.", "..kNNnnkCnnkCnnk",
        ".kNNnnnkknnkknnk", "kNnnnnnnnnnnnnnk", "knnnnnnnnkknnnvk", "kvnnnnnnnnnnnvvk",
        ".kkvvvvvvvvvvkk.", "...kkkkkkkkkk...", "................", "................",
    ]
    for species, frames in {
        "species.bone_crawler": [golem, golem_left, golem, golem_right],
        "species.blood_tick": [ooze, ooze_gather, ooze, ooze_lunge],
    }.items():
        strip = Image.new("RGBA", (16 * len(frames), 16))
        name = "walk." + species
        for i, frame in enumerate(frames):
            strip.paste(render(frame, 16, 16, name), (16 * i, 0))
        yield name, strip


def battlefield_sprites():
    """Original UI marks and four portal frames on the dungeon's 16 px grid."""
    symbols = {
        "field.route": [
            "............", "............", ".....kk.....", ".....kFk....",
            "......kFk...", "kkkkkkkFGk..", "kfoffffFGGk.", "kkkkkkkFGk..",
            "......kFk...", ".....kFk....", ".....kk.....", "............",
        ],
        "field.shield": [
            "............", "............", "..kkkkkkkk..", "..kCCcccCk..",
            "..kCccccck..", "..kcbbccck..", "...kcbbck...", "...kcccbk...",
            "....kcbk....", ".....kk.....", "............", "............",
        ],
        "field.entry": [
            "............", "....kkkk....", "...kwWwek...", "..kwWwwwek..",
            "..kwkkkkek..", "..kekrrkek..", "..kekrFkek..", "..kekfFkek..",
            "..kekfokekk.", ".kwekkkkewk.", ".keeeeeeeek.", "..kkkkkkkk..",
        ],
    }
    for name, rows in symbols.items():
        yield name, render(rows, 12, 12, name)

    stone = Image.new("RGBA", (32, 24))
    draw = ImageDraw.Draw(stone)

    def block(rect, key):
        draw.rectangle(rect, fill=P[key] + (255,))

    block((1, 20, 30, 23), "k")
    block((2, 20, 29, 21), "t")
    block((2, 22, 29, 22), "s")
    for x in (3, 23):
        block((x, 7, x + 5, 20), "k")
        block((x + 1, 9, x + 4, 19), "S")
        block((x + 1, 9, x + 1, 19), "t")
        for y in (11, 15, 19):
            block((x + 1, y, x + 4, y), "s")
        block((x - 1, 7, x + 6, 9), "k")
        block((x, 7, x + 5, 7), "e")
        block((x + 1, 8, x + 4, 8), "t")
        block((x + 2, 12, x + 3, 14), "m")
        block((x + 2, 12, x + 2, 12), "M")
    for rect in ((6, 5, 25, 7), (8, 3, 23, 6), (11, 1, 20, 4)):
        block(rect, "k")
    for rect in ((7, 5, 24, 6), (10, 3, 21, 4), (12, 1, 19, 2)):
        block(rect, "t")
    block((13, 2, 18, 4), "w")
    block((15, 2, 16, 5), "M")
    block((15, 3, 16, 3), "C")

    strip = Image.new("RGBA", (32 * 4, 24))
    for frame in range(4):
        portal = Image.new("RGBA", stone.size)
        floor = ImageDraw.Draw(portal)
        floor.polygon([(10, 8), (13, 6), (18, 6), (21, 8), (22, 19), (9, 19)], fill=P["d"])
        for j, (x, y) in enumerate([(11, 12), (13, 9), (14, 16), (16, 11), (18, 14), (20, 10), (19, 18)]):
            py = 8 + (y - 8 + frame + j % 2) % 11
            floor.point((x, py), fill=P["M" if j % 3 else "C"])
        floor.line([(10, 18), (13, 16 - frame % 2), (16, 18), (20, 16)], fill=P["m"])
        portal.alpha_composite(stone)
        strip.paste(portal, (frame * 32, 0))
    yield "organ.incubator", strip.crop((0, 0, 32, 24))
    yield "field.gate", strip


def main():
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for k, rows in SPRITES.items():
        made[k] = render(rows, 16, 16, k)
    for k, rows in WIDE.items():
        made[k] = render(rows, 32, 16, k)
    for k, rows in BIG.items():
        made[k] = render(rows, 48, 32, k)
    made["organ.heart"] = render(CORE, 32, 32, "core")
    for k, rows in BOSS.items():
        made[k] = render(rows, 24, 24, k)
    for k, rows in ICONS.items():
        made[k] = render(rows, 12, 12, k)
    for k in GLYPHS:
        made["icon." + k] = rune_icon(k)
    made.update(tiles())
    made.update(starter_walks())
    made.update(battlefield_sprites())
    mines_tiles(made)
    labs_tiles(made)
    ash_tiles(made)
    crystal_tiles(made)
    nerve_tiles(made)
    drill_tiles(made)
    core_tiles(made)
    for k, img in made.items():
        img.save(os.path.join(OUT, k + ".png"))
    # preview sheet
    cell = 36
    cols = 8
    rows = (len(made) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell * 4 // 2 * 1, rows * cell * 2), (23, 27, 46, 255))
    sheet = Image.new("RGBA", (cols * 34 * 4, rows * 34 * 4), (23, 27, 46, 255))
    for i, (k, img) in enumerate(made.items()):
        big = img.resize((img.width * 4, img.height * 4), Image.NEAREST)
        sheet.alpha_composite(big, ((i % cols) * 34 * 4 + 4, (i // cols) * 34 * 4 + 4))
    sheet.save(os.path.join(OUT, "_sheet.png"))
    print("sprites:", len(made))


if __name__ == "__main__":
    main()
