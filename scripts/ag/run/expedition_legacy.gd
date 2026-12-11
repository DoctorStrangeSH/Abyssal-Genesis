extends RefCounted
## Between expeditions: three milestone unlocks in one slot. No farming currency and no permanent power multiplier.

const PACKS := {
	"standard": {"name": "Standard provisions", "detail": "Normal resources and the usual opening rune draft.", "goal": "", "texture": "organ.heart"},
	"ore": {"name": "Miners’ Charter", "detail": "+20 ore and −35 essence at the start. Build fewer things, strengthen one sooner.", "goal": "Defeat the Catacombs boss.", "texture": "organ.ore_drill"},
	"ward": {"name": "Warden’s Glyph", "detail": "Ward I replaces one opening offer; one other option remains.", "goal": "Clear the Catacombs with an evolved creature still alive.", "texture": "icon.rune.ward"},
	"guard": {"name": "Golem’s Pact", "detail": "Start with a Bone Golem and −45 essence. A defence now, less to build with.", "goal": "Defeat the boss of the Flooded Mines.", "texture": "species.bone_crawler"},
}

static func valid_pack(id: String, unlocked: Array) -> String:
	return id if PACKS.has(id) and (id == "standard" or unlocked.has(id)) else "standard"


static func earned(s) -> Array:
	if s.expedition.is_empty() or s.phase != "won" or s.lost or int(s.stats.get("bosses_slain", 0)) <= 0:
		return []
	var act := int(s.expedition.get("act", -1))
	if act == 0 and s.biome_id == "biome.catacombs":
		var out := ["ore"]
		for u in s.units.values():
			if str(u.get("orig_team", u.get("team", ""))) == "abyss" 					and float(u.get("hp", 0.0)) > 0.0 and str(u.get("evolution", "")) != "":
				out.append("ward")
				break
		return out
	if act == 1 and s.biome_id == "biome.mines":
		return ["guard"]
	return []


## Called exactly once at expedition construction; never at the Rift or on resume.
static func apply_opening(sp) -> void:
	var s = sp.state
	if s.expedition.is_empty() or int(s.expedition.get("act", -1)) != 0:
		return
	match str(s.expedition.get("pack", "standard")):
		"ore":
			if sp.economy.pay({"resource.biomass": 35.0}, "Miners’ Charter"):
				sp.economy.apply("resource.ore", 20.0, "Miners’ Charter")
		"ward":
			var choices: Array = s.reward.get("options", [])
			var ward := {"rune": "rune.ward", "level": 1}
			var limited := [ward]
			for option in choices:
				if option.has("rune") and str(option["rune"]) != "rune.ward":
					limited.append(option)
					break
			s.reward["options"] = limited
		"guard":
			var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
			if s.grid.walkable(at) and sp.economy.pay({"resource.biomass": 45.0}, "Golem’s Pact"):
				if sp.creatures.spawn_creature("species.bone_crawler", at) < 0:
					sp.economy.apply("resource.biomass", 45.0, "Golem’s Pact")
