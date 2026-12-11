extends "res://tests/ag/unit_case.gd"
## Act II, second biome: Flooded Mines - water, pumps and current, Voss-alpha (V1), Keeper-7.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int, c = null):
	if c == null:
		c = Campaign.new()
		c.flags["prologue"] = true
		c.flags["mines_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.mines", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	return sp


func _water_cells(sp) -> Array:
	var out: Array = []
	var g = sp.state.grid
	for y in g.h:
		for x in g.w:
			if sp.water.in_water(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


func test_map_has_pools_pumps_capsules_and_spreads() -> void:
	var sp = _run(3)
	var g = sp.state.grid
	var caps := 0
	for v in g.tissue:
		if v == Grid.T_CAPSULE:
			caps += 1
	check(caps >= 1, "EDEN capsules")
	var pumps: Array = sp.water.pumps()
	check(pumps.size() >= 2, "Protocol pumps")
	for p in pumps:
		check(not sp.water.pump_body(p).is_empty(), "every pump touches water")
	var n0: int = _water_cells(sp).size()
	check(n0 > 0, "flooded halls")
	sp.invasions.choose(-1)
	check(not sp.state.water_plan.is_empty(), "the water rise is planned in preparation")
	# a channel dams a planned cell
	var dam: Array = sp.state.water_plan[0]
	var dc := Vector2i(int(dam[0]), int(dam[1]))
	g.channel[g.idx(dc)] = 1
	sp.invasions.start_wave()
	check(_water_cells(sp).size() > n0, "the water rose at the wave start")
	check(not sp.water.in_water(dc), "a channel dams the water")
	var loaded = Sprout.unpack(sp.state.pack())
	eq(loaded.grid.tissue, sp.state.grid.tissue, "water saved")
	var cat = SproutRoot.new()
	cat.start_run(3, "biome.catacombs", Campaign.new())
	cat.invasions.choose(-1)
	check(cat.state.water_plan.is_empty(), "no rising water in the Catacombs")
	cat.free()
	sp.free()


func test_water_slows_and_pumps_shock_everyone_until_seized() -> void:
	var sp = _run(5)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var p: Vector2i = sp.water.pumps()[0]
	var body: Dictionary = sp.water.pump_body(p)
	var wc: Vector2i = body.keys()[0]
	var e: int = sp.creatures.spawn_enemy("enemy.knight", wc)
	var z: int = sp.creatures.spawn_creature("species.blood_tick", wc)
	var s: int = sp.creatures.spawn_enemy("enemy.sentinel", wc)
	check(sp.water.speed_mult(sp.state.units[e]) < 1.0, "water slows a knight")
	eq(sp.water.speed_mult(sp.state.units[s]), 1.0, "a Sentinel wades at full speed")
	var he := float(sp.state.units[e]["hp"])
	var hz := float(sp.state.units[z]["hp"])
	var hs := float(sp.state.units[s]["hp"])
	sp.water.pulse(p)
	check(float(sp.state.units[e]["hp"]) < he, "the current shocks invaders")
	check(float(sp.state.units[z]["hp"]) < hz, "and your creatures")
	check(float(sp.state.units[z]["stun_t"]) > 0.0, "stunned")
	eq(float(sp.state.units[s]["hp"]), hs, "not the Protocol's Wardens")
	# seize it: a structure next to the pump
	var placed := -1
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if placed < 0:
				placed = sp.organs.place("organ.nerve_node", p + Vector2i(dx, dy))
	check(placed >= 0, "room for a structure next to the pump")
	if placed >= 0:
		sp.state.organs[placed]["state"] = "disabled"
		check(not sp.water.seized(p), "a cut-off structure does not seize it")
		sp.state.organs[placed]["state"] = "normal"   # as if a channel reached it
		check(sp.water.seized(p), "seized by a working structure next to it")
		var hz2 := float(sp.state.units[z]["hp"])
		var he2 := float(sp.state.units[e]["hp"])
		sp.water.pulse(p)
		eq(float(sp.state.units[z]["hp"]), hz2, "your pump spares your creatures")
		check(float(sp.state.units[e]["hp"]) < he2, "and strikes invaders")
	sp.free()


func test_pulse_is_telegraphed_on_a_timer() -> void:
	var sp = _run(6)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in int(float(Defs.WATER["pulse_period"]) * 10.0) + 2:
		sp.water.tick(0.1)
	check(seen.has("water_warn"), "a warning first")
	check(seen.has("water_pulse"), "then the current")
	check(seen.find("water_warn") < seen.find("water_pulse"), "in that order")
	sp.free()


func test_lightning_arcs_through_water() -> void:
	var sp = _run(7)
	sp.invasions.choose(-1)
	var wc: Vector2i = _water_cells(sp)[0]
	var a: int = sp.creatures.spawn_enemy("enemy.pilgrim", wc)
	var b: int = sp.creatures.spawn_enemy("enemy.pilgrim", wc)
	var hb := float(sp.state.units[b]["hp"])
	sp.water.arc(-1, a, 10.0, "test")
	check(float(sp.state.units[b]["hp"]) < hb, "the arc reached the other invader in the water")
	sp.free()


func test_voss_decision() -> void:
	for option in ["accept", "refuse"]:
		var sp = _run(9)
		var c = sp.campaign
		sp.invasions.choose(-1)
		sp.state.wave = int(Defs.STORY["voss_after_wave"])
		sp.state.phase = "prep"
		sp.state.alerts.clear()
		sp.story.tick(0.1)
		eq(str(sp.state.story["current"].get("id", "")), "scene.voss_alpha", "Voss-alpha speaks")
		var guard := 0
		while sp.story.active() and not sp.story.at_choice() and guard < 20:
			sp.story.advance()
			guard += 1
		var gen: float = sp.economy.amount("resource.genome")
		sp.story.choose(option)
		eq(str(c.decisions["V1"]), option, "V1 saved")
		if option == "accept":
			eq(int(sp.state.mods.get("voss_recipes", 0)), 1, "her laboratory is open")
			sp.state.wave = 1
			sp.invasions._offer_reward()
			for o in sp.state.reward["options"]:
				check(int(o["level"]) >= 2, "runes come a level higher")
			var sp2 = _run(10, c)
			eq(int(sp2.state.mods.get("voss_recipes", 0)), 1, "and stays open in the next sprout of the Mines")
			sp2.free()
		else:
			check(sp.economy.amount("resource.genome") > gen or sp.economy.amount("resource.genome") >= 119.0, "burnt notes")
			eq(int(sp.state.mods.get("voss_recipes", 0)), 0, "no laboratory")
		sp.free()


func test_keeper_floods_shocks_and_stands_down_for_voss() -> void:
	var sp = _run(11)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var c: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]
	var k: int = sp.bosses.spawn("boss.keeper", c)
	var u: Dictionary = sp.state.units[k]
	var crowd: Array = []
	for i in 3:
		crowd.append(sp.creatures.spawn_creature("species.blood_tick", c))
	var w0: int = _water_cells(sp).size()
	u["flood_cd"] = 0.0
	sp.bosses.tick(0.1)
	check(not (u["flood"] as Dictionary).is_empty(), "flood telegraphed")
	for i in 25:
		sp.bosses.tick(0.1)
	check(_water_cells(sp).size() > w0, "the Keeper flooded the hall")
	# phase 3 false orders: creatures in water stand still
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	var inw: int = -1
	for cu in crowd:
		if sp.state.units.has(cu) and sp.water.in_water(sp.creatures.cell_of(sp.state.units[cu])):
			inw = cu
	if inw >= 0:
		sp.state.units[inw]["stun_t"] = 0.0
		u["order_cd"] = 0.0
		sp.bosses.tick(0.1)
		check(float(sp.state.units[inw]["stun_t"]) > 1.0, "a false order freezes a creature in the water")
	# without Voss it must be broken; with her recipes it stands down
	sp.state.mods["voss_recipes"] = 1
	sp.creatures.hurt(-1, k, float(u["hp"]) - float(u["max_hp"]) * 0.2, "test")
	check(not sp.state.units.has(k), "Keeper-7 stood down")
	check(sp.campaign.flags.has("keeper_released"), "the order is cancelled")
	sp.free()
