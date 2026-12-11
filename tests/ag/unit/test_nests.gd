extends "res://tests/ag/unit_case.gd"
## Design 5.4: nests decide which creatures can be called; nest broods are stronger; turrets shoot;
## machines work better in the hall kind that suits them.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(rooted: Array = []):
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.rooted = rooted.duplicate()
	var sp = SproutRoot.new()
	sp.start_run(31, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.genome", 80.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	sp.economy.apply("resource.ore", 60.0, "test")
	return sp


func _place_near_core(sp, def_id: String) -> int:
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var spots: Array = []
	for dy in range(-14, 15):   # Design 6.3: Gates and nests stand outside the Core's hall
		for dx in range(-14, 15):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	for c in spots:
		var n: int = sp.organs.place_joined(def_id, c)
		if n >= 0:
			return n
	return -1


func test_each_nest_calls_its_own_lines() -> void:
	var sp = _run(["biome.catacombs", "biome.mines"])
	var gate := _place_near_core(sp, "organ.incubator")
	var hunt := _place_near_core(sp, "organ.hunter_nest")
	var cradle := _place_near_core(sp, "organ.bone_cradle")
	check(gate >= 0 and hunt >= 0 and cradle >= 0, "three summoners")
	check(sp.creatures.can_breed(gate, "species.blood_tick")["ok"], "the Gate calls the basic lines")
	check(not sp.creatures.can_breed(hunt, "species.blood_tick")["ok"], "a nest calls only its own")
	check(sp.creatures.can_breed(hunt, "species.skull")["ok"], "the Hunter's Nest calls the Skull")
	check(not sp.creatures.can_breed(gate, "species.skull")["ok"], "the Gate does not")
	check(sp.creatures.can_breed(cradle, "species.thrall")["ok"], "the Bone Cradle calls the Thrall")
	var ore_cost: Dictionary = sp.creatures.summon_cost(cradle, "species.bone_crawler")
	check(float(ore_cost.get("resource.ore", 0.0)) > 0.0, "and asks for ore")
	sp.free()


func test_a_cradle_brood_is_tougher() -> void:
	var sp = _run()
	var gate := _place_near_core(sp, "organ.incubator")
	var cradle := _place_near_core(sp, "organ.bone_cradle")
	check(sp.creatures.queue_breed(gate, "species.bone_crawler"), "a golem at the Gate")
	check(sp.creatures.queue_breed(cradle, "species.bone_crawler"), "a golem at the Cradle")
	for i in 400:
		sp.creatures.tick(0.1)
	var hps: Array = []
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if str(u["def"]) == "species.bone_crawler":
			hps.append([int(u.get("gate", -1)), float(u["max_hp"])])
	eq(hps.size(), 2, "both are born")
	var g_hp := 0.0
	var c_hp := 0.0
	for e in hps:
		if int(e[0]) == gate:
			g_hp = float(e[1])
		elif int(e[0]) == cradle:
			c_hp = float(e[1])
	check(c_hp > g_hp * 1.2, "the Cradle's golem is much tougher (%d vs %d)" % [c_hp, g_hp])
	sp.free()


func test_a_turret_shoots_an_invader_in_range() -> void:
	var sp = _run()
	var tu := _place_near_core(sp, "organ.bone_turret")
	check(tu >= 0, "a turret")
	var tc: Vector2i = sp.organs.cells_of(tu)[0]
	var spot := Vector2i(-1, -1)
	for c in sp.creatures.paths.stand_cells([tc]):
		spot = c
		break
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", spot)
	check(e >= 0, "an invader beside it")
	var hp0: float = float(sp.state.units[e]["hp"])
	for i in 20:
		sp.creatures._turrets(0.1)
	check(not sp.state.units.has(e) or float(sp.state.units[e]["hp"]) < hp0, "the turret hits it")
	sp.free()


func test_a_machine_in_its_hall_works_better() -> void:
	var sp = _run()
	var g = sp.state.grid
	var crypt := -1
	for ri in g.rooms.size():
		if sp.halls.kind(ri) == "crypt":
			crypt = ri
	if crypt < 0:
		check(true, "no crypt on this map")
		sp.free()
		return
	var rect: Rect2i = g.rooms[crypt]
	var alt := -1
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x - 1):
			if alt < 0:
				alt = sp.organs.place_joined("organ.stomach", Vector2i(x, y))
	check(alt >= 0, "an Altar in a crypt")
	check(sp.economy.hall_mult(alt) > 1.0, "works better there")
	sp.free()
