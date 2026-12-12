extends "res://tests/ag/unit_case.gd"
## Paid summon orders belong to the actual relocated Gate or nest.

const Run = preload("res://scripts/ag/run/sprout.gd")
const Rift = preload("res://scripts/ag/run/expedition.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")


func _expedition():
	var run := Run.new()
	run.start_run(41839, "biome.catacombs", null, 0, Rift.new_state(41839))
	for id in ["resource.biomass", "resource.energy", "resource.ore", "resource.genome"]:
		run.economy.apply(id, 500.0, "test budget")
	return run


func _gate(state) -> int:
	for uid in state.organs:
		if state.organs[uid]["def"] == "organ.incubator":
			return int(uid)
	return -1


func _place_different_hall(run, def_id: String, previous_hall: int) -> int:
	var grid = run.state.grid
	for ri in grid.rooms.size():
		if ri == previous_hall:
			continue
		var hall: Rect2i = grid.rooms[ri]
		# Never rely on a lucky single tile; require the full footprint in the hall.
		for y in range(hall.position.y + 1, hall.end.y - 2):
			for x in range(hall.position.x + 1, hall.end.x - 2):
				var placed: int = run.organs.place_joined(def_id, Vector2i(x, y))
				if placed >= 0:
					return placed
	return -1


func _assert_births_in_order(run, host: int, want: Array) -> void:
	var source = run.state
	var biomass: float = run.economy.amount("resource.biomass")
	var ledger: Dictionary = source.ledger.duplicate(true)
	var before_size: int = source.units.size()
	for line in want:
		var old_units: Array = source.units.keys()
		run.creatures._tick_breeding(60.0)
		var just_born: Array = source.units.keys().filter(func(uid): return not old_units.has(uid))
		check(just_born.size() == 1, "each paid order yields exactly one unit")
		if just_born.size() == 1:
			var baby: Dictionary = source.units[just_born[0]]
			eq(str(baby["def"]), line, "summoning order is FIFO")
			eq(int(baby["gate"]), host, "the newborn belongs to the relocated summoner")
	eq(source.units.size(), before_size + want.size(), "all paid orders hatch after landing")
	check(source.breeding[host]["queue"].is_empty(), "orders cannot hatch twice")
	check(is_equal_approx(run.economy.amount("resource.biomass"), biomass) and source.ledger == ledger,
		"no bill is charged again after landing")


func test_rift_preserves_paid_order_fifo_and_partial_progress_across_reload() -> void:
	var run = _expedition()
	var state = run.state
	var gate := _gate(state)
	if gate < 0:
		check(false, "real starting Gate exists")
		run.free()
		return
	var hall := Rift.room_of(run, gate)
	var queue := ["species.blood_tick", "species.bone_crawler", "species.blood_tick"]
	var abandoned := _place_different_hall(run, "organ.incubator", hall)
	check(abandoned >= 0 and Rift.room_of(run, abandoned) != hall, "a second Gate stands in another hall")
	# Simulate a later campaign with its Alchemy Furnace in an unselected hall.
	(state.mods.get("closed", []) as Array).erase("organ.alchemy_furnace")
	var furnace := _place_different_hall(run, "organ.alchemy_furnace", hall)
	check(furnace >= 0 and run.economy.furnace_mult() > 1.0, "source Furnace speeds up the paid queue")
	var earlier_time: float = run.creatures.breed_time(queue[0])
	for line in queue:
		check(run.creatures.queue_breed(gate, line), "buy a real order at the selected Gate")
	if abandoned >= 0:
		check(run.creatures.queue_breed(abandoned, "species.lymphatic"), "buy an order at the abandoned Gate")
	run.creatures._tick_breeding(run.creatures.summon_seconds(gate, queue[0]) * 0.4)
	check(is_equal_approx(run.creatures.breed_progress(gate), 0.4), "charge the first order to 40%")
	state.phase = "won"
	var source = state.state_hash()
	var carried = Rift.prepare_leg(run, hall, "resource.biomass")
	var left = Rift.prepare_leg(run, -1, "resource.biomass")
	eq(state.state_hash(), source, "preparing either choice leaves the old save intact")
	check(carried != null and left != null, "both rift choices produce a next act")
	if carried == null or left == null:
		run.free()
		return
	check(left.breeding.is_empty() and _gate(left) >= 0, "the replacement Gate never adopts old paid orders")
	var new_gate := _gate(carried)
	check(new_gate >= 0 and new_gate != gate and new_gate != abandoned, "queue is remapped to this building's new UID")
	var arrival := Run.new()
	var reloaded = State.unpack(carried.pack())
	arrival.resume(reloaded, run.campaign)
	var paid: Dictionary = reloaded.breeding.get(new_gate, {})
	eq(paid.get("paid", []), state.breeding[gate].paid, "receipts survive the rift and reload")
	eq(paid.get("queue", []), queue, "all and only the selected Gate's orders survive save and Continue")
	check(arrival.creatures.breed_time(queue[0]) > earlier_time, "the abandoned Furnace no longer speeds summoning")
	check(is_equal_approx(arrival.creatures.breed_progress(new_gate), 0.4), "40% charge survives a duration change and reload")
	if paid.get("queue", []) == queue:
		_assert_births_in_order(arrival, new_gate, queue)
	eq(state.breeding[gate]["queue"], queue, "advance and hatch do not alias the previous act's queue")
	arrival.free()
	run.free()


func test_rift_preserves_ready_nest_brood_in_both_final_acts() -> void:
	var run = _expedition()
	run.state.phase = "won"
	var mines = Rift.prepare_leg(run, -1, "resource.biomass")
	if mines == null:
		check(false, "Flooded Mines can be staged")
		run.free()
		return
	run.resume(mines, run.campaign)
	for id in ["resource.biomass", "resource.energy", "resource.ore", "resource.genome"]:
		run.economy.apply(id, 500.0, "test budget")
	var nest := _place_different_hall(run, "organ.bone_cradle", mines.grid.heart_room)
	check(nest >= 0 and run.creatures.queue_breed(nest, "species.bone_crawler"), "the Bone Cradle accepts a paid order")
	if nest < 0 or not mines.breeding.has(nest):
		run.free()
		return
	# Standing room can be blocked even once a paid creature is ready.
	mines.breeding[nest]["progress"] = run.creatures.breed_time("species.bone_crawler")
	var hall := Rift.room_of(run, nest)
	mines.phase = "won"
	for branch in Rift.ACT_III:
		var stage = Rift.prepare_leg(run, hall, "resource.ore", branch)
		check(stage != null, "the chosen hall travels to " + branch)
		if stage == null:
			continue
		var new_nest := -1
		for uid in stage.organs:
			if stage.organs[uid]["def"] == "organ.bone_cradle":
				new_nest = int(uid)
				break
		var arrival := Run.new()
		arrival.resume(stage, run.campaign)
		check(new_nest >= 0 and arrival.creatures.breed_progress(new_nest) == 1.0,
			"a ready blocked order stays ready on " + branch)
		if stage.breeding.has(new_nest):
			_assert_births_in_order(arrival, new_nest, ["species.bone_crawler"])
		arrival.free()
	run.free()
