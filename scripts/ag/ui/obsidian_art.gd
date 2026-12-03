extends RefCounted
## Original PNGs; unmapped art continues to fall back to the existing game assets.

const ROOT := "res://art/ag/obsidian/"
const KASSIAN := "boss.iron_executioner"
const BARE := "boss.iron_executioner.unhelmed"
const KASSIAN_CLIP := {
	"foot": 38, "cx": 24, "size": 48,
	"states": {
		"idle": {"frames": 6, "fps": 5.0},
		"move": {"frames": 8, "fps": 8.0},
		"attack": {"frames": 6, "fps": 16.0},
		"hurt": {"frames": 4, "fps": 16.0},
		"death": {"frames": 6, "fps": 12.0},
		"brand": {"frames": 6, "fps": 3.0},
	},
}
const CAST := [
	"species.bone_crawler", "species.blood_tick", "species.lymphatic",
	"enemy.knight", "enemy.raider", "enemy.pilgrim",
	"enemy.burner", "enemy.sapper", "species.devourer",
	"species.nerve_stalker", "species.zero", "species.skull",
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


static func clip(id: String) -> Dictionary:
	if id in [KASSIAN, BARE]:
		return KASSIAN_CLIP
	if id not in CAST:
		return {}
	# Only these two actors have an extra sprite state.
	if id == "enemy.sapper":
		return SAPPER_CLIP
	if id == "species.nerve_stalker":
		return MIMIC_CLIP
	return CLIP


static var SAPPER_CLIP := _with_clip("work", 6)
static var MIMIC_CLIP := _with_clip("disguise", 1)


static func _with_clip(name: String, frames: int) -> Dictionary:
	var info := CLIP.duplicate(true)
	info["states"][name] = {"frames": frames, "fps": 6.0}
	return info


static func path(id: String) -> String:
	return ROOT + id + ".png"
