extends RefCounted
## Original PNGs; unmapped art continues to fall back to the existing game assets.

const ROOT := "res://art/ag/obsidian/"
const KASSIAN := "boss.iron_executioner"
const BARE := "boss.iron_executioner.unhelmed"
const HUNGER := "boss.first_hunger"
const OFFSHOOT := "enemy.offshoot"
const ATLAS_ROWS := {"idle": 0, "move": 1, "attack": 2, "hurt": 3, "death": 4, "swell": 5}
const HUNGER_CLIP := {
	"foot": 38, "cx": 24, "size": 48, "atlas": HUNGER + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 5.0},
		"move": {"frames": 8, "fps": 7.0},
		"attack": {"frames": 6, "fps": 13.0},
		"hurt": {"frames": 4, "fps": 16.0},
		"death": {"frames": 6, "fps": 10.0},
		"swell": {"frames": 6, "fps": 4.0},
	},
}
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
	"species.nerve_stalker", "species.zero", "species.skull", OFFSHOOT,
]
const MACHINES := [
	"organ.heart", "organ.incubator", "organ.stomach", "organ.ore_drill",
	"organ.rune_forge", "organ.bone_cradle", "organ.mana_crystal", "organ.nerve_node",
	"organ.sensor", "organ.bone_turret", "organ.guard_post", "organ.regen_tissue",
	"organ.soul_well", "organ.gene_chamber", "organ.sacrifice_altar", "organ.parasite_heart",
	"organ.spore_harvester", "organ.thorn_wall", "organ.symbiont", "organ.void_engine",
	"organ.voss_shard", "organ.hunter_nest", "organ.fungal_womb", "organ.alchemy_furnace",
	"organ.fusion_chamber",
]
const MOTION_MACHINES := [
	"organ.mana_crystal", "organ.nerve_node", "organ.sensor", "organ.bone_turret",
	"organ.guard_post", "organ.regen_tissue", "organ.soul_well", "organ.gene_chamber",
	"organ.parasite_heart", "organ.spore_harvester", "organ.symbiont", "organ.void_engine",
	"organ.voss_shard", "organ.hunter_nest", "organ.fungal_womb", "organ.alchemy_furnace",
	"organ.stomach", "organ.rune_forge", "organ.bone_cradle",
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
	if id == HUNGER:
		return HUNGER_CLIP
	if id == OFFSHOOT:
		return OFFSHOOT_CLIP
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


static var OFFSHOOT_CLIP := _offshoot_clip()
static var SAPPER_CLIP := _with_clip("work", 6)
static var MIMIC_CLIP := _with_clip("disguise", 1)


static func _offshoot_clip() -> Dictionary:
	var info := CLIP.duplicate(true)
	info["atlas"] = OFFSHOOT + ".atlas"
	info["states"]["move"]["fps"] = 14.0
	return info


static func _with_clip(name: String, frames: int) -> Dictionary:
	var info := CLIP.duplicate(true)
	info["states"][name] = {"frames": frames, "fps": 6.0}
	return info


static func path(id: String) -> String:
	return ROOT + id + ".png"
