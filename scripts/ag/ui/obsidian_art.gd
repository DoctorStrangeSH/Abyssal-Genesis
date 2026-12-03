extends RefCounted
## Original PNGs; unmapped art continues to fall back to the existing game assets.

const ROOT := "res://art/ag/obsidian/"
const CAST := [
	"species.bone_crawler", "species.blood_tick", "species.lymphatic",
	"enemy.knight", "enemy.raider", "enemy.pilgrim",
]
const MACHINES := [
	"organ.heart", "organ.incubator", "organ.stomach",
	"organ.ore_drill", "organ.rune_forge", "organ.bone_cradle",
]
const CLIP := {
	"foot": 25, "cx": 16,
	"states": {
		"idle": {"frames": 6, "fps": 5.0},
		"move": {"frames": 8, "fps": 10.0},
		"attack": {"frames": 6, "fps": 18.0},
		"hurt": {"frames": 4, "fps": 18.0},
		"death": {"frames": 6, "fps": 14.0},
	},
}


static func path(id: String) -> String:
	return ROOT + id + ".png"
