extends "res://tests/ag/unit_case.gd"
## Act III, Ash Depths: fire on the floor, vents, quenching, Ice auras, Brood, the Ash Colossus.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int):
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.flags["ash_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.ash", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func test_map_and_save() -> void:
	var sp = _run(3)
	check(sp.fire.vents().size() >= 2, "ember vents")
	var ash := 0
	for v in sp.state.grid.tissue:
		if v == Grid.T_ASH:
			ash += 1
	check(ash > 3, "ash heaps")
	var c := _near_core(sp)
	check(sp.fire.ignite(c) == 1, "a cell lit")
	var loaded = Sprout.unpack(sp.state.pack())
	check(loaded.grid.on_fire(c), "fire saved")
	sp.free()


func test_fire_burns_all_but_the_fireproof() -> void:
	var sp = _run(4)
	sp.state.phase = "wave"
	var c := _near_core(sp)
	sp.fire.ignite(c)
	var k: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var z: int = sp.creatures.spawn_creature("species.blood_tick", c)
	var b: int = sp.creatures.spawn_enemy("enemy.brood", c)
	var hk := float(sp.state.units[k]["hp"])
	var hz := float(sp.state.units[z]["hp"])
	var hb := float(sp.state.units[b]["hp"])
	sp.fire.tick(0.5)
	check(float(sp.state.units[k]["hp"]) < hk, "the knight burns")
	check(float(sp.state.units[z]["hp"]) < hz, "your creature too")
	eq(float(sp.state.units[b]["hp"]), hb, "Brood are fireproof")
	sp.creatures.hurt(-1, b, 999.0, "test")
	check(sp.state.grid.on_fire(c), "a falling Brood bursts into flame")
	sp.free()


func test_quench_costs_mana_and_ice_quenches() -> void:
	var sp = _run(5)
	var c := _near_core(sp)
	sp.fire.ignite(c, 1)
	var m: float = sp.economy.amount("resource.energy")
	eq(sp.fire.player_quench(c), "", "quenched")
	check(not sp.state.grid.on_fire(c), "out")
	check(sp.economy.amount("resource.energy") < m, "mana paid")
	# an Ice rune in the Core puts out fire in its aura
	var hu: int = sp.organs.heart_uid()
	var rid: int = sp.runes.add_rune("rune.ice", 1)
	sp.runes.socket(rid, hu)
	sp.fire.ignite(c)
	sp.fire.tick(1.0)
	check(not sp.state.grid.on_fire(c), "the Ice aura quenched it")
	sp.free()


func test_vents_flare_after_a_warning() -> void:
	var sp = _run(6)
	sp.state.phase = "wave"
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in int(float(Defs.FIRE["vent_period"]) * 10.0) + 2:
		sp.fire.tick(0.1)
	check(seen.has("vent_warn"), "glow first")
	check(seen.has("vent_flare"), "then fire")
	check(sp.state.grid.on_fire(sp.fire.vents()[0]), "the vent burns")
	sp.free()


func test_colossus_sheds_brood_and_erupts() -> void:
	var sp = _run(7)
	sp.state.phase = "wave"
	var b: int = sp.bosses.spawn("boss.colossus", _near_core(sp))
	var u: Dictionary = sp.state.units[b]
	var n0: int = sp.creatures.team_units("order").size()
	sp.creatures.hurt(-1, b, 30.0, "test")
	sp.bosses.tick(0.1)
	check(sp.creatures.team_units("order").size() > n0, "a blow shook off Brood")
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	u["erupt_cd"] = 0.0
	sp.bosses.tick(0.1)
	for i in 25:
		sp.bosses.tick(0.1)
	check(sp.state.grid.on_fire(sp.creatures.cell_of(u)), "it erupted")
	sp.free()
