extends "res://tests/ag/unit_case.gd"
## Act V, Dawn's Drill: planned breaches, jamming the drill, allies at the siege, the Great Drill and decision VA.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _campaign():
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.flags["drill_arrive"] = true
	return c


func _run(seed_value: int, c = null):
	if c == null:
		c = _campaign()
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.drill", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.state.wave = 1   # the drills arrive from the second wave on
	sp.drill.plan()
	return sp


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func test_the_drills_plan_a_breach_in_preparation() -> void:
	var sp0 = SproutRoot.new()
	sp0.start_run(2, "biome.drill", _campaign())
	for i in 3:
		sp0.story.poll()
		sp0.story.skip()
	sp0.invasions.choose(-1)
	check(sp0.drill.breach().x < 0, "the first wave comes the old way")
	sp0.free()
	var sp = _run(3)
	eq(str(sp.state.phase), "prep", "preparation")
	check(sp.drill.breach().x >= 0, "a breach is planned")
	var cells: Array = sp.state.drill_plan["cells"]
	check(cells.size() >= 2, "a tunnel through rock")
	for p in cells:
		check(not sp.state.grid.is_floor(Vector2i(int(p[0]), int(p[1]))), "still rock before the wave")
	check(sp.state.grid.is_floor(sp.drill.breach()), "the breach is a hall")
	sp.free()


func test_an_open_breach_becomes_an_entrance_for_half_the_wave() -> void:
	var sp = _run(4)
	var n0: int = sp.state.grid.entrances.size()
	var first: Array = sp.state.drill_plan["cells"][0]
	var e := Vector2i(int(first[0]), int(first[1]))
	sp.invasions.start_wave()
	check(sp.state.grid.is_floor(e), "the tunnel is open")
	eq(sp.state.grid.entrances.size(), n0 + 1, "a new entrance")
	eq(sp.state.grid.tissue_at(e), Grid.T_BORE, "scorched by the drill")
	var via := 0
	for item in sp.state.spawn_queue:
		if int(item["cell"][0]) == e.x and int(item["cell"][1]) == e.y:
			via += 1
	check(via >= 1, "invaders come down the new tunnel")
	check(sp.creatures.paths.path(e, _near_core(sp)).size() > 0, "it leads to the Core")
	sp.free()


func test_a_structure_at_the_breach_jams_the_drill() -> void:
	var sp = _run(5)
	var b: Vector2i = sp.drill.breach()
	var o := -1
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if o < 0 and sp.organs.can_place("organ.nerve_node", b + Vector2i(dx, dy))["ok"]:
				o = sp.organs.place("organ.nerve_node", b + Vector2i(dx, dy))
	check(o >= 0, "a structure by the breach")
	eq(sp.drill.pluggers(), [o], "it would jam the drill")
	var n0: int = sp.state.grid.entrances.size()
	var hp0 := float(sp.state.organs[o]["hp"])
	sp.invasions.start_wave()
	eq(sp.state.grid.entrances.size(), n0, "no new entrance")
	check(float(sp.state.organs[o]["hp"]) < hp0, "the plug takes a heavy blow")
	eq(int(sp.state.stats.get("drill_jams", 0)), 1, "counted")
	sp.free()


func test_allies_come_by_earlier_decisions() -> void:
	var c = _campaign()
	c.decide("IV", "ally")
	c.decide("E1", "spare")
	c.decide("CH", "voice")
	var sp = _run(6, c)
	eq(sp.story.allies_count(), 3, "Ivara, Brann and the Chorus")
	var m: int = sp.creatures.spawn_creature("species.blood_tick", _near_core(sp))
	var u: Dictionary = sp.state.units[m]
	u["hp"] = float(u["max_hp"]) * 0.5
	var h0 := float(u["hp"])
	sp.creatures.tick(1.0)
	check(float(u["hp"]) > h0, "Ivara's spores mend our creatures")
	var e0: float = sp.economy.amount("resource.biomass")
	sp.invasions.start_wave()
	check(sp.economy.amount("resource.biomass") >= e0 + float(Defs.DRILL["brann_essence"]) - 0.01, "Brann brings essence")
	var p: int = sp.creatures.spawn_enemy("enemy.knight", sp.state.grid.entrances[0])
	for i in int(float(Defs.DRILL["chorus_period"]) * 10.0) + 2:
		sp.drill.tick(0.1)
	check(float(sp.state.units[p].get("stun_t", 0.0)) > 0.0, "the Chorus holds the strongest invader")
	sp.free()
	var sp2 = _run(7)
	eq(sp2.story.allies_count(), 0, "no allies without those choices")
	sp2.free()


func test_vael_deal_weakens_the_great_drill() -> void:
	var c = _campaign()
	var sp = _run(8, c)
	sp.state.wave = int(Defs.STORY["vael_after_wave"])
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.tick(0.1)
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 20:
		sp.story.advance()
		guard += 1
	eq(str(sp.story.current_scene().get("decision", "")), "VA", "Vael offers her deal")
	sp.story.choose("deal")
	sp.story.skip()
	sp.state.phase = "wave"
	var b: int = sp.bosses.spawn("boss.drill", _near_core(sp))
	var full := float(Defs.BOSSES["boss.drill"]["stats"]["hp"])
	check(float(sp.state.units[b]["max_hp"]) < full, "sabotaged from the inside")
	sp.free()


func test_the_great_drill_bores_towards_the_core() -> void:
	var sp = _run(9)
	sp.state.phase = "wave"
	var g = sp.state.grid
	var from: Vector2i = g.entrances[0]
	var rock0 := 0
	for i in g.floor.size():
		if g.floor[i] != Grid.FLOOR:
			rock0 += 1
	var b: int = sp.bosses.spawn("boss.drill", from)
	check(b >= 0, "spawned")
	for i in 80:
		sp.bosses.tick(0.1)
	var rock1 := 0
	for i in g.floor.size():
		if g.floor[i] != Grid.FLOOR:
			rock1 += 1
	check(rock1 < rock0, "it cut through rock")
	sp.creatures.hurt(-1, b, 99999.0, "test")
	check((sp.state.story["queue"] as Array).has("scene.drill_fall"), "the Archon comes next")
	sp.free()


func test_abandoned_voss_comes_back_reborn() -> void:
	var c = _campaign()
	c.decide("V2", "abandon")
	var sp = _run(10, c)
	eq(int(sp.state.mods.get("voss_reborn", 0)), 1, "the Archivists grew her a body")
	sp.state.phase = "wave"
	var cc := _near_core(sp)
	var m: int = sp.creatures.spawn_creature("species.blood_tick", cc)
	var b: int = sp.bosses.spawn("boss.voss_reborn", cc)
	for i in 60:
		sp.bosses.tick(0.1)
	check(float(sp.state.units[m]["infect_t"]) > 0.0 or not sp.state.units.has(m), "she rewrites our creature")
	sp.creatures.hurt(-1, b, 99999.0, "test")
	check((sp.state.story["queue"] as Array).has("scene.voss_reborn_fall"), "her last words")
	sp.free()
	var c2 = _campaign()
	c2.decide("V2", "protect")
	var sp2 = _run(11, c2)
	eq(int(sp2.state.mods.get("voss_reborn", 0)), 0, "sheltered, she does not come back against you")
	sp2.free()
