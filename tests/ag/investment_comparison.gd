extends Node
## Compares only the first tier-II investment in the same simulated Act II state.
const Run = preload("res://scripts/ag/run/sprout.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const SEEDS := [1271, 5000, 41839]
const ESS := "resource.biomass"
const ORE := "resource.ore"
const ENERGY := "resource.energy"
var failures := 0
var keep_reserve := false


func _ready() -> void:
	Meta.no_save = true
	Achievements.disabled = true
	keep_reserve = "--reserve" in OS.get_cmdline_user_args()
	for value in SEEDS:
		var baseline := {}
		for choice in ["core", "drill", "post"]:
			var row := _sample(value, choice)
			if not row.has("queue"):
				failures += 1
			elif baseline.is_empty():
				baseline = row.duplicate()
			elif row["queue"] != baseline["queue"] or row["pre_purchase"] != baseline["pre_purchase"] or row["after_purchase"] != baseline["after_purchase"]:
				print("FAIL mismatched wave or budget on ", value)
				failures += 1
			row.erase("queue")
			print("INVESTMENT ", JSON.stringify(row))
			await get_tree().process_frame
	print("INVESTMENT COMPARISON: %d failed" % failures)
	get_tree().quit(int(failures > 0))


func _sample(seed_value: int, choice: String) -> Dictionary:
	var sp := Run.new()
	add_child(sp)
	sp.start(seed_value, "biome.mines", null, {"version": 1, "act": 1})
	sp.set_process(false)
	var s = sp.state
	s.phase = "prep"
	var heart: int = sp.organs.heart_uid()
	sp.economy.apply(ESS, 300.0, "investment fixture")
	sp.economy.apply(ENERGY, 100.0, "investment fixture")
	var hall := -1
	var post := -1
	for r in sp.creatures.route_halls():
		post = _post(sp, int(r))
		if post >= 0:
			hall = int(r)
			break
	var drill := _drill(sp)
	if post < 0 or drill < 0:
		return _abort(sp, seed_value, choice, "starting structures do not fit")
	var golem := -1
	for species in ["species.bone_crawler", "species.blood_tick", "species.lymphatic"]:
		var tile: Vector2i = sp.creatures._post_cell(hall, sp.creatures.team_units("abyss").size())
		var uid: int = sp.creatures.spawn_creature(species, tile)
		if uid < 0 or not sp.creatures.assign(uid, hall)["ok"]:
			return _abort(sp, seed_value, choice, "starting squad does not fit")
		if species == "species.bone_crawler":
			golem = uid
	if keep_reserve and not sp.creatures.assign(golem, int(s.grid.heart_room))["ok"]:
		return _abort(sp, seed_value, choice, "could not reassign the one reserve")
	s.wave = 2
	sp.invasions._prepare_next_day()
	s.phase_t = 9999.0
	for key in [ESS, ORE, ENERGY]:
		var budget := {ESS: 70.0, ORE: 20.0, ENERGY: 50.0}
		sp.economy.apply(key, float(budget[key]) - sp.economy.amount(key), "matched budget")
	var before: Dictionary = s.resources.duplicate()
	if not sp.organs.upgrade(int({"core": heart, "drill": drill, "post": post}[choice])):
		return _abort(sp, seed_value, choice, "purchase failed")
	var spent: Dictionary = s.resources.duplicate()
	var reserves := -1.0
	var ticks := 200
	for i in ticks:
		sp.step()
		if reserves < 0.0 and sp.economy.amount(ORE) >= 20.0 and sp.economy.amount(ESS) >= 30.0:
			reserves = (i + 1) * float(Run.TICK)
	var at_dawn: float = sp.economy.amount(ORE)
	sp.invasions.start_wave()
	var queue: Array = s.spawn_queue.duplicate(true)
	if queue.is_empty():
		return _abort(sp, seed_value, choice, "no invasion queue")
	for i in 6500:
		if s.phase != "wave":
			break
		sp.step()
		if reserves < 0.0 and sp.economy.amount(ORE) >= 20.0 and sp.economy.amount(ESS) >= 30.0:
			reserves = (ticks + i + 1) * float(Run.TICK)
	if s.phase == "wave":
		return _abort(sp, seed_value, choice, "wave did not resolve")
	var row := {
		"seed": seed_value, "choice": choice, "wave": s.wave, "queue": queue, "core_reserve": keep_reserve,
		"pre_purchase": before, "after_purchase": spent, "phase": s.phase,
		"ore_at_dawn": snappedf(at_dawn, 0.1), "ore_after_wave": snappedf(sp.economy.amount(ORE), 0.1),
		"essence_after_wave": snappedf(sp.economy.amount(ESS), 0.1),
		"next_purchase_ready_sim_seconds": snappedf(reserves, 0.1),
		"core_hp": snappedf(float(s.organs.get(heart, {}).get("hp", 0.0)), 0.1),
		"losses": int(s.stats.get("creatures_lost", 0)),
		"outpost_ore": int(s.wave_report.get("spoils", {}).get("outpost_ore", 0)),
	}
	sp.queue_free()
	return row


func _post(sp, hall: int) -> int:
	var r: Rect2i = sp.state.grid.rooms[hall]
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in range(r.position.x + 1, r.end.x - 1):
			var uid: int = sp.organs.place_joined("organ.guard_post", Vector2i(x, y))
			if uid >= 0:
				return uid
	return -1


func _drill(sp) -> int:
	var grid = sp.state.grid
	var seams: Array[Vector2i] = []
	for y in grid.h:
		for x in grid.w:
			var c := Vector2i(x, y)
			if grid.tissue_at(c) == Grid.T_ORE and sp.organs.can_place("organ.ore_drill", c)["ok"]:
				seams.append(c)
	seams.sort_custom(func(a, b): return sp.organs.join_info("organ.ore_drill", a)["route"].size() < sp.organs.join_info("organ.ore_drill", b)["route"].size())
	for c in seams:
		var join: Dictionary = sp.organs.join_info("organ.ore_drill", c)
		if join["reachable"] or join["joined"]:
			var uid: int = sp.organs.place_joined("organ.ore_drill", c)
			if uid >= 0 and sp.economy.is_working(uid):
				return uid
	return -1


func _abort(sp, seed_value: int, choice: String, reason: String) -> Dictionary:
	sp.queue_free()
	return {"seed": seed_value, "choice": choice, "error": reason}
