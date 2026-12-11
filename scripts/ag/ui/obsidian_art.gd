extends RefCounted
## Original PNGs; unmapped art continues to fall back to the existing game assets.

const ROOT := "res://art/ag/obsidian/"
const KASSIAN := "boss.iron_executioner"
const BARE := "boss.iron_executioner.unhelmed"
const HUNGER := "boss.first_hunger"
const OFFSHOOT := "enemy.offshoot"
const MOTHER := "boss.plague_mother"
const SPORE_CHILD := "enemy.spore_child"
const SPORE_BEARER := "enemy.spore_bearer"
const KEEPER := "boss.keeper"
const SENTINEL := "enemy.sentinel"
const KEEPER_CLIP := {
	"foot": 38, "cx": 24, "size": 48, "atlas": KEEPER + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 7.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 14.0},
		"death": {"frames": 6, "fps": 10.0},
		"quarantine": {"frames": 6, "fps": 3.0},
		"surge": {"frames": 6, "fps": 4.0},
	},
}
const COLLECTOR := "boss.tessen"
const ARCHIVIST := "enemy.archivist"
const COLLECTOR_CLIP := {
	"foot": 38, "cx": 24, "size": 48, "atlas": COLLECTOR + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 8.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 14.0},
		"death": {"frames": 6, "fps": 10.0},
		"sample": {"frames": 6, "fps": 3.0},
		"shard": {"frames": 6, "fps": 5.0},
	},
}
const COLOSSUS := "boss.colossus"
const BROOD := "enemy.brood"
const COLOSSUS_CLIP := {
	"foot": 45, "cx": 28, "size": 56, "atlas": COLOSSUS + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 6.0},
		"attack": {"frames": 6, "fps": 13.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 10.0},
		"erupt": {"frames": 6, "fps": 3.0},
	},
}
const GUARDIAN := "boss.guardian"
const SHIELD_NOTE := "enemy.note"
const GUARDIAN_CLIP := {
	"foot": 45, "cx": 28, "size": 56, "atlas": GUARDIAN + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 6.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 10.0},
		"lull": {"frames": 6, "fps": 3.0},
		"last": {"frames": 6, "fps": 4.0},
	},
}
const CHORUS := "boss.chorus"
const ECHO := "enemy.echo"
const CHORUS_CLIP := {
	"foot": 45, "cx": 28, "size": 56, "atlas": CHORUS + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 7.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 16.0},
		"death": {"frames": 6, "fps": 11.0},
		"grasp": {"frames": 6, "fps": 4.0},
		"drain": {"frames": 6, "fps": 5.0},
	},
}
const DRILL := "boss.drill"
const DRILL_CLIP := {
	"foot": 45, "cx": 27, "size": 56, "atlas": DRILL + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 3.0},
		"move": {"frames": 8, "fps": 6.0},
		"attack": {"frames": 6, "fps": 15.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 10.0},
		"boring": {"frames": 6, "fps": 3.0},
		"dawn": {"frames": 6, "fps": 3.0},
		"overheat": {"frames": 8, "fps": 9.0},
	},
}
const ARCHON := "boss.archon"
const ARCHON_CLIP := {
	"foot": 45, "cx": 27, "size": 56, "atlas": ARCHON + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 7.0},
		"attack": {"frames": 6, "fps": 15.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 10.0},
		"flare": {"frames": 6, "fps": 3.0},
		"weathered": {"frames": 8, "fps": 5.0},
		"oldflare": {"frames": 6, "fps": 4.0},
	},
}
const VOSS := "boss.voss_reborn"
const VOID_KING := "boss.void_king"
const VOSS_CLIP := {
	"foot": 45, "cx": 27, "size": 56, "atlas": VOSS + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 8.0},
		"attack": {"frames": 6, "fps": 15.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 10.0},
		"rewrite": {"frames": 6, "fps": 4.0},
		"unstable": {"frames": 8, "fps": 10.0},
	},
}
const VOID_KING_CLIP := {
	"foot": 45, "cx": 27, "size": 56, "atlas": VOID_KING + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 3.0},
		"move": {"frames": 8, "fps": 7.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 9.0},
		"child": {"frames": 8, "fps": 5.0},
	},
}
const SEEKER := "enemy.seeker"
const BRANN := "enemy.brann"
const ZEALOT := "enemy.zealot"
const REAPER := "species.reaper"
const THRALL := "species.thrall"
const LANTERN := "species.lantern"
const PUFFCAP := "species.puffcap"
const SALAMANDER := "species.salamander"
const CRYSTAL_GUARD := "species.crystal_guard"
const ECHO_KIN := "species.echo_kin"
const ATLAS_ROWS := {"idle": 0, "move": 1, "attack": 2, "hurt": 3, "death": 4, "swell": 5, "cloud": 5, "bloom": 6, "quarantine": 5, "surge": 6, "sample": 5, "shard": 6, "carry": 5, "erupt": 5, "lull": 5, "last": 6, "grasp": 5, "drain": 6, "boring": 5, "dawn": 6, "overheat": 7, "flare": 5, "weathered": 6, "oldflare": 7, "rewrite": 5, "unstable": 6, "child": 5, "loot_run": 5, "yield_pose": 6, "role_skill": 5, "disguise": 6, "closed_lamp": 6}
const MOTHER_CLIP := {
	"foot": 38, "cx": 24, "size": 48, "atlas": MOTHER + ".atlas",
	"states": {
		"idle": {"frames": 6, "fps": 4.0},
		"move": {"frames": 8, "fps": 6.0},
		"attack": {"frames": 6, "fps": 14.0},
		"hurt": {"frames": 4, "fps": 15.0},
		"death": {"frames": 6, "fps": 11.0},
		"cloud": {"frames": 6, "fps": 3.0},
		"bloom": {"frames": 6, "fps": 4.0},
	},
}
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
const FORM_ART := ["form.ember_ooze", "form.frost_ooze", "form.corrosive_ooze", "form.storm_ooze",
	"form.rampart_golem", "form.faultline_golem", "form.bastion_ooze", "form.spore_ooze",
	"form.prism_ooze", "form.shade_ooze", "form.grave_captain", "form.crypt_duelist", "form.gilt_decoy", "form.iron_snapper",
	"form.vigil_wisp", "form.wayfinder_wisp", "form.ivory_lookout", "form.ossuary_bell",
	"form.cairn_harvester", "form.chain_scythe", "form.drydock_sentinel", "form.flood_coil", "form.dew_shelf", "form.ink_spore", "form.shutter_lamp", "form.arc_cage", "form.kiln_crest", "form.ash_needle", "form.vault_buttress", "form.fracture_prism", "form.veil_courier", "form.mirror_lancer", "form.threshold_keeper", "form.broken_vigil"]


static func form_art(u: Dictionary) -> String:
	var id := str(u.get("evolution", ""))
	return id if id in FORM_ART else str(u.get("def", ""))


const CAST := [
	"species.bone_crawler", "species.blood_tick", "species.lymphatic",
	"enemy.knight", "enemy.raider", "enemy.pilgrim",
	"enemy.burner", "enemy.sapper", "species.devourer",
	"species.nerve_stalker", "species.zero", "species.skull", OFFSHOOT, SPORE_CHILD, SPORE_BEARER, SENTINEL, ARCHIVIST, BROOD, SHIELD_NOTE, ECHO, SEEKER, BRANN, ZEALOT, REAPER, THRALL, LANTERN, PUFFCAP, SALAMANDER, CRYSTAL_GUARD, ECHO_KIN,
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
	if FORM_CLIPS.has(id):
		return FORM_CLIPS[id]
	if id in ALLIED_CLIPS:
		return ALLIED_CLIPS[id]
	if id == SEEKER:
		return SEEKER_CLIP
	if id == BRANN:
		return BRANN_CLIP
	if id == ZEALOT:
		return ZEALOT_CLIP
	if id == VOSS:
		return VOSS_CLIP
	if id == VOID_KING:
		return VOID_KING_CLIP
	if id == ARCHON:
		return ARCHON_CLIP
	if id == DRILL:
		return DRILL_CLIP
	if id == CHORUS:
		return CHORUS_CLIP
	if id == ECHO:
		return ECHO_CLIP
	if id == GUARDIAN:
		return GUARDIAN_CLIP
	if id == SHIELD_NOTE:
		return NOTE_CLIP
	if id == COLOSSUS:
		return COLOSSUS_CLIP
	if id == BROOD:
		return BROOD_CLIP
	if id == COLLECTOR:
		return COLLECTOR_CLIP
	if id == ARCHIVIST:
		return ARCHIVIST_CLIP
	if id == KEEPER:
		return KEEPER_CLIP
	if id == SENTINEL:
		return SENTINEL_CLIP
	if id == MOTHER:
		return MOTHER_CLIP
	if id in [SPORE_CHILD, SPORE_BEARER]:
		return FUNGAL_CLIPS[id]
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


static var FORM_CLIPS := {
	"form.drydock_sentinel": _form_clip("form.drydock_sentinel", 6.0),
	"form.flood_coil": _form_clip("form.flood_coil", 9.0),
	"form.dew_shelf": _form_clip("form.dew_shelf", 6.0),
	"form.ink_spore": _form_clip("form.ink_spore", 8.0),
	"form.shutter_lamp": _shutter_clip(),
	"form.arc_cage": _form_clip("form.arc_cage", 9.0),
	"form.kiln_crest": _form_clip("form.kiln_crest", 7.0),
	"form.ash_needle": _form_clip("form.ash_needle", 11.0),
	"form.threshold_keeper": _form_clip("form.threshold_keeper", 7.0),
	"form.broken_vigil": _form_clip("form.broken_vigil", 8.0),
	"form.veil_courier": _form_clip("form.veil_courier", 9.0),
	"form.mirror_lancer": _form_clip("form.mirror_lancer", 8.0),
	"form.vault_buttress": _form_clip("form.vault_buttress", 5.0),
	"form.fracture_prism": _form_clip("form.fracture_prism", 7.0),
	"form.cairn_harvester": _form_clip("form.cairn_harvester", 7.0),
	"form.chain_scythe": _form_clip("form.chain_scythe", 9.0),
	"form.ivory_lookout": _form_clip("form.ivory_lookout", 10.0),
	"form.ossuary_bell": _form_clip("form.ossuary_bell", 6.0),
	"form.vigil_wisp": _form_clip("form.vigil_wisp", 7.0),
	"form.wayfinder_wisp": _form_clip("form.wayfinder_wisp", 11.0),
	"form.gilt_decoy": _mimic_form_clip("form.gilt_decoy", 8.0),
	"form.iron_snapper": _mimic_form_clip("form.iron_snapper", 11.0),
	"form.ember_ooze": _form_clip("form.ember_ooze", 10.0),
	"form.frost_ooze": _form_clip("form.frost_ooze", 8.0),
	"form.corrosive_ooze": _form_clip("form.corrosive_ooze", 8.0),
	"form.storm_ooze": _form_clip("form.storm_ooze", 12.0),
	"form.bastion_ooze": _form_clip("form.bastion_ooze", 6.0),
	"form.spore_ooze": _form_clip("form.spore_ooze", 8.0),
	"form.prism_ooze": _form_clip("form.prism_ooze", 8.0),
	"form.shade_ooze": _form_clip("form.shade_ooze", 13.0),
	"form.grave_captain": _form_clip("form.grave_captain", 8.0),
	"form.crypt_duelist": _form_clip("form.crypt_duelist", 12.0),
	"form.rampart_golem": _form_clip("form.rampart_golem", 6.0),
	"form.faultline_golem": _form_clip("form.faultline_golem", 7.0),
}


static func _mimic_form_clip(id: String, speed: float) -> Dictionary:
	var info := _form_clip(id, speed)
	info["states"]["disguise"] = {"frames": 1, "fps": 6.0}
	return info


static func _shutter_clip() -> Dictionary:
	var info := _form_clip("form.shutter_lamp", 7.0)
	info["states"]["closed_lamp"] = {"frames": 1, "fps": 6.0}
	return info


static func _form_clip(id: String, speed: float) -> Dictionary:
	var info := _small_atlas(id, speed)
	info["states"]["role_skill"] = {"frames": 6, "fps": 16.0}
	return info


static var FUNGAL_CLIPS := {
	SPORE_CHILD: _small_atlas(SPORE_CHILD, 12.0),
	SPORE_BEARER: _small_atlas(SPORE_BEARER, 6.0),
}
static var ECHO_CLIP := _small_atlas(ECHO, 14.0)
static var SEEKER_CLIP := _seeker_clip(SEEKER, 13.0)
static var BRANN_CLIP := _seeker_clip(BRANN, 8.0)
static var ZEALOT_CLIP := _small_atlas(ZEALOT, 13.0)
static var ALLIED_CLIPS := {
	REAPER: _allied_clip(REAPER, 7.0),
	THRALL: _allied_clip(THRALL, 6.0),
	LANTERN: _allied_clip(LANTERN, 9.0),
	PUFFCAP: _allied_clip(PUFFCAP, 7.0),
	SALAMANDER: _allied_clip(SALAMANDER, 12.0),
	CRYSTAL_GUARD: _allied_clip(CRYSTAL_GUARD, 5.0),
	ECHO_KIN: _small_atlas(ECHO_KIN, 11.0),
}
static var NOTE_CLIP := _small_atlas(SHIELD_NOTE, 8.0)
static var BROOD_CLIP := _small_atlas(BROOD, 15.0)
static var ARCHIVIST_CLIP := _archivist_clip()
static var SENTINEL_CLIP := _small_atlas(SENTINEL, 9.0)
static var OFFSHOOT_CLIP := _small_atlas(OFFSHOOT, 14.0)
static var SAPPER_CLIP := _with_clip("work", 6)
static var MIMIC_CLIP := _with_clip("disguise", 1)


static func _archivist_clip() -> Dictionary:
	var info := _small_atlas(ARCHIVIST, 11.0)
	info["states"]["carry"] = {"frames": 8, "fps": 15.0}
	return info


static func _allied_clip(id: String, speed: float) -> Dictionary:
	var info := _small_atlas(id, speed)
	info["states"]["role_skill"] = {"frames": 6, "fps": 16.0}
	if id == REAPER:
		info["size"] = 40
		info["foot"] = 33
		info["cx"] = 19
	return info


static func _seeker_clip(id: String, speed: float) -> Dictionary:
	var info := _small_atlas(id, speed)
	info["states"]["loot_run"] = {"frames": 8, "fps": speed + 1.0}
	if id == BRANN:
		info["size"] = 40
		info["foot"] = 33
		info["cx"] = 20
		info["states"]["yield_pose"] = {"frames": 6, "fps": 12.0}
	return info


static func _small_atlas(id: String, speed: float) -> Dictionary:
	var info := CLIP.duplicate(true)
	info["atlas"] = id + ".atlas"
	info["states"]["move"]["fps"] = speed
	return info


static func _with_clip(name: String, frames: int) -> Dictionary:
	var info := CLIP.duplicate(true)
	info["states"][name] = {"frames": frames, "fps": 6.0}
	return info


static func path(id: String) -> String:
	return ROOT + id + ".png"
