extends "res://tests/ag/frontline_balance.gd"
## Compare three legal deployments of the same squad against the actual Mines boss.
## This is a fixed day-seven snapshot: no simulated purchases or orders during the wave.

const State = preload("res://scripts/ag/run/sprout_state.gd")

const MINES := "biome.mines"
const KEEPER := "boss.keeper"
const POLICIES := ["core", "boss_road", "split"]
const FIRST_SEED := 9000
const TARGET_SEEDS := 8


func _ready() -> void:
	_check_hold_lifecycle()
	var eligible := 0
	var completed := 0
	for seed_value in range(FIRST_SEED, FIRST_SEED + 40):
		if eligible >= TARGET_SEEDS:
			break
		var first := _fight(seed_value, POLICIES[0])
		if first.get("no_flank", false):
			continue
		eligible += 1
		for policy in POLICIES:
			var r := first if policy == POLICIES[0] else _fight(seed_value, policy)
			if not r.get("valid", false):
				_fail("%d/%s invalid fixture or battle: %s" % [seed_value, policy, r])
			elif r["queue"] != first["queue"] or r["initial"] != first["initial"] or r["stock"] != first["stock"] or r["buildings"] != first["buildings"]:
				_fail("%d/%s changed the paired fixture" % [seed_value, policy])
			else:
				completed += 1
			var compact := r.duplicate()
			for field in ["queue", "initial", "stock", "buildings"]:
				compact.erase(field)
			print("KEEPER " + JSON.stringify(compact))
			await get_tree().process_frame
	if eligible != TARGET_SEEDS or completed != TARGET_SEEDS * POLICIES.size():
		_fail("incomplete paired cohort")
	print("KEEPER BALANCE: %d completed, %d failed" % [completed, failures])
	get_tree().quit(1 if failures else 0)


func _fight(seed_value: int, policy: String) -> Dictionary:
	var sp := Run.new()
	add_child(sp)
	sp.start(seed_value, MINES, null, {"version": 1, "act": 1})
	var s = sp.state
	s.phase = "prep"
	s.wave = sp.invasions.total_waves() - 1
	sp.invasions._prepare_next_day()
	var rear: int = s.grid.heart_room
	var heart: int = sp.organs.heart_uid()
	var boss_entry: Vector2i = sp.invasions.boss_approach()
	var flank_entry: Vector2i = sp.invasions.boss_escort_flank()
	if flank_entry.x < 0:
		sp.queue_free()
		return {"no_flank": true}
	var main_hall := _approach_hall(sp, heart, boss_entry)
	var flank_hall := _approach_hall(sp, heart, flank_entry)
	if main_hall < 0 or flank_hall < 0 or main_hall == flank_hall:
		return _abort(sp, "need two distinct outer halls")

	for grant in [["resource.biomass", 300.0], ["resource.ore", 150.0], ["resource.energy", 100.0]]:
		sp.economy.apply(grant[0], grant[1], "day-seven fixture")
	if not sp.organs.upgrade(heart):
		return _abort(sp, "Core II unavailable")
	var buildings: Array = []
	for hall in [main_hall, flank_hall, rear, rear]:
		sp.economy.apply("resource.biomass", 300.0, "funded day-seven construction")
		sp.economy.apply("resource.ore", 100.0, "funded day-seven construction")
		var site := _place(sp, "organ.bone_turret" if hall == rear else "organ.guard_post", hall)
		if site < 0 or not sp.organs.upgrade(site):
			return _abort(sp, "building in hall %s: uid=%s stock=%s" % [hall, site, s.resources])
		buildings.append([site, sp.organs.cells_of(site).duplicate()])
	for site in [heart, buildings[0][0], buildings[1][0]]:
		if not sp.runes.socket(sp.runes.add_rune("rune.fire", 1), site):
			return _abort(sp, "Fire I at all three sites")

	var lineup: Array = []
	for i in SPECIES.size():
		# Generate all biological stats at the same home first, then move the same unit.
		var uid: int = sp.creatures.spawn_creature(SPECIES[i], sp.creatures._post_cell(rear, i))
		if uid < 0:
			return _abort(sp, "roster spawn failed")
		var u: Dictionary = s.units[uid]
		sp.creatures._gain_xp(u, 22)
		if not sp.creatures.choose_evolution(uid, SQUADS["armour"][i]):
			return _abort(sp, "earned form missing")
		s.items.append(GEAR[i])
		if not sp.creatures.equip(s.items.size() - 1, uid):
			return _abort(sp, "equipment unavailable")
		u["hp"] = u["max_hp"]
		lineup.append([u["def"], u["hp"], u.get("genes", {}), u.get("quirks", [])].duplicate(true))
		var hall := rear
		if policy != "core":
			hall = flank_hall if policy == "split" and i == 2 else main_hall
		if not sp.creatures.assign(uid, hall)["ok"]:
			return _abort(sp, "manual assignment failed")
		# Fixed snapshot begins after the fighters have walked to their assigned locations.
		var cell: Vector2i = sp.creatures.home_of(u)
		u["pos"] = [float(cell.x), float(cell.y)]

	var stock: Dictionary = s.resources.duplicate()
	var predicted: Array = sp.invasions.planned_queue().duplicate(true)
	sp.invasions.start_wave()
	var queue: Array = s.spawn_queue.duplicate(true)
	if queue != predicted or queue.filter(func(e): return e["enemy"] == KEEPER).size() != 1 or not s.wave_report.get("escort_flank", false):
		return _abort(sp, "queue and map forecast disagree")
	var flank_alive_at_rally := -1
	var flank_spawned: Array[int] = []
	var tick_count := 0
	var keeper_tick := -1
	var delay := -1
	for tick in 6500:
		if s.phase != "wave":
			break
		tick_count = tick + 1
		var head: Dictionary = s.spawn_queue[0] if not s.spawn_queue.is_empty() else {}
		var size: int = s.spawn_queue.size()
		var next_uid: int = s.next_uid
		sp.step()
		if s.spawn_queue.size() < size:
			if head.get("cell", []) == [flank_entry.x, flank_entry.y] and s.units.has(next_uid):
				flank_spawned.append(next_uid)
			if head.get("enemy") == KEEPER:
				keeper_tick = int(s.tick)
		if flank_alive_at_rally < 0 and sp.creatures.rallied():
			flank_alive_at_rally = flank_spawned.filter(func(uid): return s.units.has(uid)).size()
			delay = int(s.tick) - keeper_tick
	var result := {
		"valid": s.phase in ["won", "lost"] and flank_spawned.size() == 2 and flank_alive_at_rally >= 0
			and (delay >= 0 and delay <= sp.creatures.KEEPER_FLANK_TICKS)
			and (policy == "split" or delay == 0),
		"seed": seed_value, "policy": policy, "phase": s.phase,
		"main_hall": main_hall, "flank_hall": flank_hall, "ticks": tick_count,
		"escorts_at_rally": flank_alive_at_rally, "delay_ticks": delay,
		"core_hp": snappedf(float(s.organs.get(heart, {}).get("hp", 0.0)), 0.1),
		"losses": int(s.stats.get("creatures_lost", 0)),
		"queue": queue, "initial": lineup, "stock": stock, "buildings": buildings,
	}
	sp.queue_free()
	return result


func _approach_hall(sp, heart: int, from: Vector2i) -> int:
	var goals: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(heart))
	return sp.invasions._first_post(from, sp.creatures.paths.path_to_any(from, goals))


func _check_hold_lifecycle() -> void:
	var sp := Run.new()
	sp.start(9000, MINES, null, {"version": 1, "act": 1})
	var s = sp.state
	s.phase = "prep"
	s.wave = sp.invasions.total_waves() - 1
	sp.invasions._prepare_next_day()
	var hall: int = sp.invasions.keeper_flank_hall()
	if hall < 0:
		_fail("lifecycle fixture needs a flank")
		sp.free()
		return
	var uid: int = sp.creatures.spawn_creature(SPECIES[2], sp.creatures._post_cell(hall, 0))
	if uid < 0 or not sp.creatures.assign(uid, hall)["ok"]:
		_fail("lifecycle fixture could not post a defender")
		sp.free()
		return
	sp.invasions.start_wave()
	while not s.spawn_queue.is_empty():
		sp.invasions.tick(60.0)
	var report: Dictionary = s.wave_report
	var end := int(report.get("keeper_rally_end", -1))
	var enemies: Array = report.get("keeper_escort_units", [])
	if enemies.size() != 2 or end != s.tick + sp.creatures.KEEPER_FLANK_TICKS or sp.creatures.rallied():
		_fail("the actual spawn must open a bounded hold for both escort units")
	var restored := Run.new()
	restored.resume(State.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))))
	if restored.creatures.rallied():
		_fail("saving mid-hold cut the garrison order short")
	restored.state.tick = end
	if not restored.creatures.rallied():
		_fail("loaded hold must expire at the saved tick")
	if enemies.size() == 2:
		restored.state.tick = end - 1
		restored.creatures.unassign(uid)
		if not restored.creatures.rallied():
			_fail("withdrawing the flank defender should end the hold")
		restored.creatures.assign(uid, hall, false)
		if not restored.creatures.rallied():
			_fail("automatic assignment must not delay rally")
		restored.creatures.assign(uid, hall)
		restored.creatures._rally() # still held with the manually assigned defender
		restored.state.units.erase(int(enemies[0]))
		restored.state.units.erase(int(enemies[1]))
		if not restored.creatures.rallied():
			_fail("clearing the flank early should end the hold")
		restored.state.wave_report.erase("keeper_post")
		if not restored.creatures.rallied():
			_fail("legacy mid-combat saves must retain old rally behavior")
	restored.free()
	sp.free()
