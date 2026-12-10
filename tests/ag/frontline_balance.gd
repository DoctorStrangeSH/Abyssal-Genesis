extends Node
## A controlled day-six snapshot, not an entire played campaign.
## godot --headless res://tests/ag/frontline_balance.tscn
const Run = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const SQUADS := {
	"arc": ["form.rampart_golem", "form.ember_ooze", "form.storm_ooze"],
	"armour": ["form.faultline_golem", "form.corrosive_ooze", "form.bastion_ooze"],
}
const SPECIES := ["species.bone_crawler", "species.blood_tick", "species.blood_tick"]
const GEAR := ["item.bone_buckler", "item.rusty_blade", "item.swift_charm"]
const SEEDS := [1271, 5000, 41839]
const BIOMES := ["biome.mines", "biome.ash"]
var failures := 0
var test_salvage := false
var test_investment := false


func _ready() -> void:
	test_salvage = "--salvage" in OS.get_cmdline_user_args()
	test_investment = "--investment" in OS.get_cmdline_user_args()
	var biomes := ["biome.mines"] if test_salvage else BIOMES
	var cohort: Array = []
	for biome in biomes:
		for seed_value in SEEDS:
			var first := {}
			for squad in SQUADS:
				for forward in [false, true]:
					var result := _run(biome, seed_value, squad, forward)
					if not result.get("valid", false):
						_fail("%s/%d setup or simulation failed: %s" % [biome, seed_value, result])
					elif first.is_empty():
						first = result
					elif result["queue"] != first["queue"] or result["starting_hp"] != first["starting_hp"] or result["stock"] != first["stock"] or result["ore_spent_strengthening"] != first["ore_spent_strengthening"] or result["essence_spent_strengthening"] != first["essence_spent_strengthening"]:
						_fail("%s/%d: expected the identical wave, structure budget and base health" % [biome, seed_value])
					cohort.append(result)
					var compact := result.duplicate()
					compact.erase("queue")
					print("FRONTLINE " + JSON.stringify(compact))
					await get_tree().process_frame
	if cohort.size() != biomes.size() * SEEDS.size() * SQUADS.size() * 2:
		_fail("incomplete paired cohort")
	if test_salvage or test_investment:
		var collected := false
		for row in cohort:
			var ore := int(row.get("salvage_ore", 0))
			if not row.get("forward", false) and ore != 0:
				_fail("the Core must never collect outpost salvage")
			if ore < 0 or ore > 6:
				_fail("salvage must respect the global wave cap")
			collected = collected or ore > 0
		if not collected:
			_fail("a real day-six forward battle must collect some salvage")
	print("FRONTLINE BALANCE: %d completed, %d failed" % [cohort.filter(func(r): return r.get("valid", false)).size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


func _run(biome: String, seed_value: int, style: String, forward: bool) -> Dictionary:
	var sp := Run.new()
	add_child(sp)
	var act := 1 if biome == "biome.mines" else 2
	sp.start(seed_value, biome, null, {"version": 1, "act": act} if test_salvage or test_investment else {})
	var s = sp.state
	s.phase = "prep"
	var g = s.grid
	var heart: int = sp.organs.heart_uid()
	sp.economy.apply("resource.biomass", 300.0, "day-six fixture")
	sp.economy.apply("resource.ore", 150.0, "day-six fixture")
	sp.economy.apply("resource.energy", 100.0, "day-six fixture")
	var rear := int(g.heart_room)
	var roads: Array = sp.creatures.route_halls()
	var front := -1
	var post := -1
	for ri in roads:
		post = _place(sp, "organ.guard_post", int(ri))
		if post >= 0:
			front = int(ri)
			break
	if post < 0 or not sp.organs.upgrade(heart):
		return _abort(sp, "connected post and upgraded Core unavailable")
	var rear_turrets: Array[int] = []
	for n in 2:
		var turret := _place(sp, "organ.bone_turret", rear)
		if turret < 0:
			return _abort(sp, "two rear turrets unavailable")
		rear_turrets.append(turret)
	if test_investment:
		var upgrade := post if forward else rear_turrets[1]
		if not sp.organs.upgrade(rear_turrets[0]) or not sp.organs.upgrade(upgrade):
			return _abort(sp, "identical tier-II purchase failed")
	else:
		if not sp.organs.upgrade(post):
			return _abort(sp, "post upgrade unavailable")
		for turret in rear_turrets:
			if not sp.organs.upgrade(turret):
				return _abort(sp, "rear turret upgrade unavailable")
	for site in [heart, post]:
		var fire: int = sp.runes.add_rune("rune.fire", 1)
		if not sp.runes.socket(fire, site):
			return _abort(sp, "same Fire Rune at each defensive site")
	s.wave = 5
	sp.invasions._prepare_next_day()
	s.phase_t = 9999.0
	var hall := front if forward else rear
	var hp: Array = []
	var uids: Array[int] = []
	for i in SPECIES.size():
		var tile: Vector2i = sp.creatures._post_cell(hall, i)
		var uid: int = sp.creatures.spawn_creature(SPECIES[i], tile)
		if uid < 0 or not sp.creatures.assign(uid, hall)["ok"]:
			return _abort(sp, "place an identical roster")
		uids.append(uid)
		var u: Dictionary = s.units[uid]
		sp.creatures._gain_xp(u, 22)
		if not sp.creatures.choose_evolution(uid, SQUADS[style][i]):
			return _abort(sp, "choose earned form")
		s.items.append(GEAR[i])
		if not sp.creatures.equip(s.items.size() - 1, uid):
			return _abort(sp, "equip the same item")
		u["hp"] = u["max_hp"]
		hp.append(float(u["hp"]))
	var stock: Dictionary = s.resources.duplicate()
	var start_hp := float(s.organs[heart]["hp"])
	sp.invasions.start_wave()
	var queue: Array = s.spawn_queue.duplicate(true)
	var remaining := 0
	var deserters := 0
	for tick in 6500:
		if s.phase != "wave":
			break
		sp.step()
		for uid in uids:
			if s.units.has(uid) and int(s.units[uid]["hall"]) != hall:
				deserters += 1
		remaining = sp.creatures.team_units("order").size() + s.spawn_queue.size()
	var valid: bool = s.phase in ["reward", "lost", "won"] and not queue.is_empty() and deserters == 0
	var leader := 0.0
	for source in s.wave_report.get("defence", {}):
		if str(source).begins_with("species."):
			leader += float(s.wave_report["defence"][source])
	var result := {
		"valid": valid, "seed": seed_value, "biome": biome, "style": style,
		"forward": forward, "hall": hall, "phase": s.phase, "invaders": queue.size(), "remaining": remaining,
		"core_hp": snappedf(float(s.organs.get(heart, {}).get("hp", 0.0)), 0.1), "core_start": start_hp,
		"losses": int(s.stats.get("creatures_lost", 0)), "ally_damage": roundi(leader),
		"extra_arcs": int(s.wave_report.get("build_combos", {}).get("storm_fire", 0)),
		"starting_hp": hp, "stock": stock, "queue": queue, "moved_by_automation": deserters,
		"salvage_ore": int(s.wave_report.get("spoils", {}).get("outpost_ore", 0)),
		"ore_spent_strengthening": -int(s.ledger.get("resource.ore", {}).get("Strengthening", 0.0)),
		"essence_spent_strengthening": -int(s.ledger.get("resource.biomass", {}).get("Strengthening", 0.0)),
	}
	sp.queue_free()
	return result


func _place(sp, id: String, hall: int) -> int:
	var r: Rect2i = sp.state.grid.rooms[hall]
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in range(r.position.x + 1, r.end.x - 1):
			var uid: int = sp.organs.place_joined(id, Vector2i(x, y))
			if uid >= 0:
				return uid
	return -1


func _abort(sp, reason: String) -> Dictionary:
	sp.queue_free()
	return {"valid": false, "reason": reason}


func _fail(reason: String) -> void:
	failures += 1
	print("FAIL " + reason)
