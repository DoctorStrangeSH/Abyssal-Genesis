extends Node
## Design 4.4: relics and omens, so no two sprouts play alike.
## Relics (Defs.RELICS) are found during a sprout (a reward option after Defs.RELIC_WAVES, a claimed Vault hall) and
## last until it ends; their effects are read where they apply (has()). An omen (Defs.OMENS) may lie over a sprout
## from the campaign's second sprout on. Randomness: the "relics" stream only.

const Defs = preload("res://scripts/ag/data/defs.gd")

var s
var organs
var creatures


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system


func has(id: String) -> bool:
	return (s.relics as Array).has(id)


## A relic not held yet, picked on the "relics" stream ("" when all are held).
func roll() -> String:
	var pool: Array = []
	var allowed: Array = s.mods.get("relic_pool", Defs.RELICS.keys())
	for id in Defs.RELICS:
		if not has(str(id)) and allowed.has(str(id)):
			pool.append(str(id))
	pool.sort()
	if pool.is_empty():
		return ""
	return str(pool[s.rng.get_rng("relics").randi_range(0, pool.size() - 1)])


func add(id: String) -> void:
	if id == "" or has(id) or not Defs.RELICS.has(id):
		return
	(s.relics as Array).append(id)
	s.count("relics")
	match id:
		"relic.thick_moss":
			for o in s.organs:
				structure_bonus(int(o))
		"relic.iron_will":
			var hu: int = organs.heart_uid()
			if hu >= 0:
				_scale_hp(s.organs[hu], 1.4)
		"relic.old_bones":
			for u in creatures.team_units("abyss"):
				_scale_hp(s.units[u], 1.2)
			s.mods["creature_hp_pct"] = int(s.mods.get("creature_hp_pct", 0)) + 20
		"relic.twin_gate":
			s.mods["breed_time_pct"] = int(s.mods.get("breed_time_pct", 0)) + 33
	s.fx.emit("relic", -1, 0.0)


## Thick Moss for a structure placed now or held when the relic came.
func structure_bonus(uid: int) -> void:
	if not has("relic.thick_moss") or not s.organs.has(uid) or s.organs[uid].has("moss"):
		return
	s.organs[uid]["moss"] = true
	_scale_hp(s.organs[uid], 1.25)


func _scale_hp(d: Dictionary, mult: float) -> void:
	d["max_hp"] = float(d["max_hp"]) * mult
	d["hp"] = float(d["hp"]) * mult


## At the start of a sprout: maybe an omen.
func roll_omen(sprouts_played: int) -> void:
	s.omen = ""
	if sprouts_played < 1:
		return   # the first sprout of a campaign is calm
	var r: RandomNumberGenerator = s.rng.get_rng("relics")
	if r.randf() >= float(Defs.OMEN_CHANCE):
		return
	var ids: Array = Defs.OMENS.keys()
	ids.sort()
	s.omen = str(ids[r.randi_range(0, ids.size() - 1)])
	match s.omen:
		"omen.blood_moon":
			s.mods["reward_extra"] = int(s.mods.get("reward_extra", 0)) + 1
		"omen.dry_veins":
			s.mods["core_socket"] = int(s.mods.get("core_socket", 0)) + 1
		"omen.old_blood":
			s.mods["creature_hp_pct"] = int(s.mods.get("creature_hp_pct", 0)) + 15
			s.mods["breed_time_pct"] = int(s.mods.get("breed_time_pct", 0)) - 25
		"omen.quiet_order":
			s.mods["reward_extra"] = int(s.mods.get("reward_extra", 0)) - 1
		"omen.lost_relic":
			add(roll())


## Read by invasions: the omen's effect on the wave budget.
func budget_mult() -> float:
	match str(s.omen):
		"omen.blood_moon":
			return 1.25
		"omen.quiet_order":
			return 0.85
		"omen.lost_relic":
			return 1.1
	return 1.0
