"""Bake joined pixel masonry around the nine themed biomes' existing hall art."""
from pathlib import Path
from PIL import Image, ImageColor

ART = Path(__file__).resolve().parents[1] / 'art/ag/obsidian'
# Existing ornamental tiles are sampled for straight north faces. The shoulders,
# sill and corner pieces are new, carrying a distinct matte palette per biome.
SETS = [
    ('roots',         '#181c1d', '#474537', '#685c43'),
    ('fungal',        '#151825', '#36304a', '#595170'),
    ('mines',         '#141c2b', '#394352', '#667583'),
    ('white_labs',    '#182633', '#3d5261', '#6c8b96'),
    ('ash',           '#1d1922', '#4a3339', '#805a54'),
    ('crystal_caves', '#1b2034', '#434c64', '#7484a5'),
    ('nerve',         '#1e192c', '#45374f', '#735772'),
    ('dawn_drill',    '#231e29', '#4b3b40', '#85654f'),
    ('primordial',    '#211a2b', '#48334c', '#795b78'),
]
CAPS = (6, 6, 12, 6)
CORNERS = ((0, 1), (1, 2), (2, 3), (3, 0))

def mix(a, b, weight):
    return tuple(round(x+(y-x)*weight) for x,y in zip(a,b))

def depth(mask, x, y):
    edges = [cap-d for cap,d in zip(CAPS,(y+1,16-x,16-y,x+1))]
    faces = [edges[i] for i in range(4) if mask & 1 << i]
    faces += [min(edges[a],edges[b]) for i,(a,b) in enumerate(CORNERS) if mask & 1 << (i+4)]
    return max(faces, default=-2)

def bake():
    atlas = Image.new('RGB',(256,len(SETS)*256))
    for row,(tag,fog,face,rim) in enumerate(SETS):
        fog,face,rim = [ImageColor.getrgb(c) for c in (fog,face,rim)]
        old = Image.open(ART/f'{tag}.atlas.png').convert('RGB')
        for mask in range(256):
            ox,oy = mask%16*16,row*256+(mask//16)*16
            for y in range(16):
                for x in range(16):
                    d=depth(mask,x,y)
                    c=fog
                    if mask and d == -1:
                        c=mix(fog,(8,10,15),0.40)
                    elif d == 0:
                        c=rim
                    elif d == 1:
                        c=mix(rim,face,0.43)
                    elif d > 1:
                        even_course = y % 5 == 0
                        c=mix(face,fog,0.30) if even_course else face
                    # Keep carved roots, crystal glints, brass, panels and other
                    # north-wall motifs, but tuck them inside the same bevel.
                    if mask & 4 and d >= 2 and 2 <= x <= 13 and 6 <= y <= 13:
                        sample=old.getpixel((80+x,y))
                        if max(sample) > max(fog)+9:
                            c=mix(c,sample,0.82)
                    atlas.putpixel((ox+x,oy+y),c)
    atlas.save(ART/'biomes.joined-walls.png',optimize=True)

if __name__ == '__main__':
    bake()
