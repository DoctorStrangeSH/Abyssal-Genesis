extends "res://tests/ag/unit_case.gd"
## Design 6.2: the night is the old preparation stretched in real time; meeting the dawn plays the rest at once.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const SproutState = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(8, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func test_meeting_the_dawn_is_the_same_as_waiting() -> void:
	var a = _run()
	var b = _run()
	a.night_scale = float(Defs.WAVES["night_scale"])
	b.night_scale = a.night_scale
	check(a.night_left() > float(a.state.phase_t) * 4.0, "the night is long in real time")
	a.request_dawn()
	a._process(0.0)
	check(a.dawn_requested, "the first batch leaves time for the UI")
	var frames := 1
	while a.dawn_requested and frames < 600:
		a._process(0.0)
		frames += 1
	eq(str(a.state.phase), "wave", "the day has come")
	var n := 0
	while str(b.state.phase) == "prep" and n < 4000:
		b.step()
		n += 1
	eq(a.state.tick, b.state.tick, "the same simulated night")
	eq(a.state.state_hash(), b.state.state_hash(), "frame batching does not alter the run")
	eq(snappedf(float(a.state.resources["resource.biomass"]), 0.01), snappedf(float(b.state.resources["resource.biomass"]), 0.01), "the same essence")
	a.free()
	b.free()


func _run_with_gate():
	var sp = _run()
	sp.state.phase = "prep"
	sp.state.phase_t = 30.0
	sp.economy.apply("resource.biomass", 300.0, "Test")
	sp.step()
	return sp


func _gate(sp) -> int:
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.incubator":
			return uid
	return -1


func _prep_clock_test_pair() -> Array:
	var normal = _run_with_gate()
	var slow = _run_with_gate()
	slow.night_scale = 0.2
	return [normal, slow]


func test_prep_summoning_uses_real_seconds_without_speeding_the_night() -> void:
	var pair := _prep_clock_test_pair()
	var normal = pair[0]
	var slow = pair[1]
	var gate := _gate(normal)
	check(gate >= 0, "run has a working gate")
	if gate < 0:
		normal.free()
		slow.free()
		return
	const SPECIES := "species.bone_crawler"
	check(normal.creatures.queue_breed(gate, SPECIES), "normal gate queued")
	check(slow.creatures.queue_breed(gate, SPECIES), "slow gate queued")
	var phase_before: float = slow.state.phase_t
	normal._process(0.201)
	slow._process(1.001)
	check(is_equal_approx(slow.economy.amount("resource.energy"), normal.economy.amount("resource.energy")), "economy still uses the same two simulation ticks")
	normal._process(0.8)
	check(is_equal_approx(normal.creatures.breed_progress(gate), slow.creatures.breed_progress(gate)), "same summon progress in one real second")
	check(is_equal_approx(slow.creatures.breed_progress(gate), 1.0 / slow.creatures.summon_seconds(gate, SPECIES)), "ETA agrees with real progress")
	check(is_equal_approx(phase_before - float(slow.state.phase_t), 0.2), "planning timer remains five times slower")
	var before: float = slow.creatures.breed_progress(gate)
	slow.organs.set_dormant(gate, true)
	slow._process(1.0)
	check(is_equal_approx(slow.creatures.breed_progress(gate), before), "a dormant gate stays paused")
	normal.free()
	slow.free()


func _moving_defender(sp) -> int:
	var home: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))[0]
	var from: Vector2i = sp.state.grid.entrances[0]
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", from)
	sp.state.units[uid]["home"] = [home.x, home.y]
	sp.state.units[uid]["hall"] = -1
	return uid


func test_peaceful_prep_movement_uses_the_action_clock_but_combat_does_not() -> void:
	var pair := _prep_clock_test_pair()
	var normal = pair[0]
	var slow = pair[1]
	var a := _moving_defender(normal)
	var b := _moving_defender(slow)
	var start: Vector2 = normal.creatures.pos_of(normal.state.units[a])
	normal._process(0.501)
	slow._process(0.501)
	var normal_pos: Vector2 = normal.creatures.pos_of(normal.state.units[a])
	var slow_pos: Vector2 = slow.creatures.pos_of(slow.state.units[b])
	check(start.distance_to(slow_pos) >= 0.5, "prep defender covers real ground")
	check(normal_pos.is_equal_approx(slow_pos), "prep walk matches normal-speed displacement on the first corridor tile")
	normal.free()
	slow.free()
	pair = _prep_clock_test_pair()
	normal = pair[0]
	slow = pair[1]
	a = _moving_defender(normal)
	b = _moving_defender(slow)
	var enemies: Array[int] = []
	for sp in [normal, slow]:
		enemies.append(sp.creatures.spawn_enemy("enemy.pilgrim", sp.state.grid.entrances[1]))
		sp.step()
	check(normal.creatures.pos_of(normal.state.units[a]).is_equal_approx(slow.creatures.pos_of(slow.state.units[b])), "hostile presence keeps allies on the combat movement clock")
	check(normal.creatures.pos_of(normal.state.units[enemies[0]]).is_equal_approx(slow.creatures.pos_of(slow.state.units[enemies[1]])), "enemy displacement never inherits prep pacing")
	normal.free()
	slow.free()


func test_prep_action_progress_survives_save_and_resume() -> void:
	var live = _run_with_gate()
	live.night_scale = 0.2
	var uid := _moving_defender(live)
	var gate := _gate(live)
	const SPECIES := "species.bone_crawler"
	check(live.creatures.queue_breed(gate, SPECIES), "queued before save")
	live.step()
	var state_copy = SproutState.from_dict(JSON.parse_string(JSON.stringify(live.state.to_dict())))
	check(state_copy != null, "the existing save format reloads")
	if state_copy == null:
		live.free()
		return
	var continued = SproutRoot.new()
	continued.night_scale = live.night_scale
	continued.resume(state_copy, live.campaign)
	check(is_equal_approx(live.creatures.breed_progress(gate), continued.creatures.breed_progress(gate)), "queued progress survives reload")
	for i in 4:
		live.step()
		continued.step()
	check(is_equal_approx(live.creatures.breed_progress(gate), continued.creatures.breed_progress(gate)), "summon resumes at the same rate")
	check(live.creatures.pos_of(live.state.units[uid]).is_equal_approx(continued.creatures.pos_of(continued.state.units[uid])), "walk resumes without snapping")
	live.free()
	continued.free()


func test_prep_move_budget_stops_at_new_obstacles() -> void:
	var sp = _run_with_gate()
	var uid := _moving_defender(sp)
	var u: Dictionary = sp.state.units[uid]
	var from: Vector2i = sp.creatures.cell_of(u)
	var goal: Vector2i = sp.creatures.home_of(u)
	var route: Array = sp.creatures.paths.path(from, goal)
	check(not route.is_empty(), "a valid corridor route exists")
	if not route.is_empty():
		var waypoint := Vector2(route[0])
		var start := Vector2(from).lerp(waypoint, 0.75)
		u["pos"] = [start.x, start.y]
		u["path"] = [[int(waypoint.x), int(waypoint.y)], [-1, -1]]
		sp.creatures._follow(u, 0.5, true)
		eq(sp.creatures.pos_of(u), waypoint, "the remaining budget is not spent moving into a blocked waypoint")
		check((u["path"] as Array).is_empty(), "blocked path is reset for replanning")
	sp.free()


func test_live_play_clock_ignores_fast_forward_pause_and_fixed_simulation_ticks() -> void:
	var sp = _run()
	sp.night_scale = 0.2
	sp.speed = 2.0
	sp._process(2.5)
	check(is_equal_approx(sp.state.live_seconds, 2.5), "double simulation speed does not double real time")
	var before := float(sp.state.live_seconds)
	sp.state.paused = true
	sp._process(3.0)
	eq(sp.state.live_seconds, before, "the pause does not count")
	sp.state.paused = false
	for i in 5:
		sp.step()
	eq(sp.state.live_seconds, before, "raw simulation ticks used by tests do not count")
	sp.request_dawn()
	sp._process(0.5)
	eq(sp.state.live_seconds, before, "skipping to dawn does not turn simulated time into real time")
	var restored = SproutState.unpack(sp.state.pack())
	eq(restored.live_seconds, before, "real time survives a save")
	var hash_before: int = sp.state.state_hash()
	sp.state.live_seconds += 1.0
	eq(sp.state.state_hash(), hash_before, "real time cannot change the simulation fingerprint")
	var old: Dictionary = sp.state.to_dict()
	old.erase("live_seconds")
	eq(SproutState.from_dict(old).live_seconds, -1.0, "an older save is honest about unknown duration")
	sp.free()
