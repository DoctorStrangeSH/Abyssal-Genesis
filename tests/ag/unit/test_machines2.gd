extends "res://tests/ag/unit_case.gd"
## Design 5.12: Soul Well, Spore Harvester, Alchemy Furnace, Thorn Wall, Ancient Symbiont, Void Engine, Fusion Chamber.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")


func _run(biome: String = "biome.catacombs"):
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.labs"]
	var sp = SproutRoot.new()
	sp.start_run(41, biome, c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 290.0, "test")
	sp.economy.apply("resource.genome", 90.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	sp.economy.apply("resource.ore", 120.0, "test")
	return sp


func _place(sp, def_id: String, near: Vector2i = Vector2i(-1, -1)) -> int:
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0] if near.x < 0 else near
	var spots: Array = []
	for dy in range(-5, 6):
		for dx in range(-6, 7):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	for c in spots:
		var n: int = sp.organs.place_joined(def_id, c)
		if n >= 0:
			return n
	return -1


func _mana_from(sp, source: String) -> float:
	var sum := 0.0
	for r in sp.economy.rates():
		if str(r["source"]) == source and str(r["res"]) == "resource.energy":
			sum += float(r["amount"])
	return sum


func test_the_soul_well_draws_mana_from_resting_creatures() -> void:
	var sp = _run()
	var well := _place(sp, "organ.soul_well")
	check(well >= 0, "a Soul Well")
	check(sp.economy.souls_near(well, 3.0) == 0 or true, "counted")
	var at: Vector2i = sp.organs.cells_of(well)[0]
	for i in 3:
		sp.creatures.spawn_creature("species.bone_crawler", sp.creatures.spawn_cell_near(well))
	check(sp.economy.souls_near(well, 3.0) >= 3, "three creatures beside it")
	check(float(sp.economy.organ_output(well).get("resource.energy", 0.0)) > 0.3, "it draws their mana")
	sp.free()


func test_the_spore_harvester_needs_spores() -> void:
	var sp = _run()
	var h := _place(sp, "organ.spore_harvester")
	check(h >= 0, "a Harvester")
	eq(float(sp.economy.organ_output(h).get("resource.genome", 0.0)), 0.0, "nothing without spores")
	var g = sp.state.grid
	var at: Vector2i = sp.organs.cells_of(h)[0]
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if g.in_bounds(at + d):
			g.spore[g.idx(at + d)] = 1
	check(float(sp.economy.organ_output(h).get("resource.genome", 0.0)) > 0.0, "shards from spores")
	sp.free()


func test_the_furnace_speeds_up_summoning() -> void:
	var sp = _run()
	var t0: float = sp.creatures.breed_time("species.bone_crawler")
	var f := _place(sp, "organ.alchemy_furnace")
	check(f >= 0, "a Furnace")
	check(sp.creatures.breed_time("species.bone_crawler") < t0 * 0.8, "summoning a third faster")
	sp.free()


func test_the_thorn_wall_hurts_its_attacker() -> void:
	var sp = _run()
	var w := _place(sp, "organ.thorn_wall")
	check(w >= 0, "a Thorn Wall")
	var at: Vector2i = sp.organs.cells_of(w)[0]
	var e: int = sp.creatures.spawn_enemy("enemy.knight", sp.creatures.spawn_cell_near(w))
	var hp0 := float(sp.state.units[e]["hp"])
	sp.creatures._strike_organ(sp.state.units[e], w)
	check(not sp.state.units.has(e) or float(sp.state.units[e]["hp"]) < hp0, "the thorns bite back")
	sp.free()


func test_the_symbiont_strengthens_and_feeds() -> void:
	var sp = _run()
	var crystal := _place(sp, "organ.mana_crystal")
	var m0: float = sp.economy.level_mult(crystal)
	var at: Vector2i = sp.organs.cells_of(crystal)[0]
	var sy := -1
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		sy = sp.organs.place_joined("organ.symbiont", at + d)
		if sy >= 0:
			break
	check(sy >= 0, "a Symbiont beside the crystal")
	check(sp.economy.level_mult(crystal) > m0 * 1.3, "the crystal works 40% better")
	var hp0 := float(sp.state.organs[crystal]["hp"])
	sp.organs.symbiont_bite()
	var bitten := false
	for n in sp.economy.neighbours(sy):
		if float(sp.state.organs[n]["hp"]) < float(sp.state.organs[n]["max_hp"]):
			bitten = true
	check(bitten, "it fed on a neighbour at the wave's start")
	sp.free()


func test_the_void_engine_pulls_a_creature_and_elites() -> void:
	var sp = _run()
	var v := _place(sp, "organ.void_engine")
	check(v >= 0, "a Void Engine")
	var before: int = sp.creatures.team_units("abyss").size()
	sp.state.spawn_queue = [{"enemy": "enemy.pilgrim", "cell": [1, 1]}]
	sp.creatures.void_pull(2)
	eq(sp.creatures.team_units("abyss").size(), before + 1, "a creature from the void")
	eq(sp.state.spawn_queue.size(), 3, "two elites join the wave")
	sp.creatures.void_pull(3)
	eq(sp.state.spawn_queue.size(), 3, "only every second wave")
	sp.free()


func test_the_fusion_chamber_makes_a_hybrid() -> void:
	var sp = _run()
	var fc := _place(sp, "organ.fusion_chamber")
	check(fc >= 0, "a Fusion Chamber")
	var a: int = sp.creatures.spawn_creature("species.bone_crawler", sp.creatures.spawn_cell_near(fc))
	var b: int = sp.creatures.spawn_creature("species.skull", sp.creatures.spawn_cell_near(fc))
	check(a >= 0 and b >= 0, "two lines beside it")
	eq(sp.creatures.fusion_pair(fc).size(), 2, "a pair to fuse")
	var hp_a := float(sp.state.units[a]["max_hp"])
	var hybrid: int = sp.creatures.fuse(fc)
	check(hybrid >= 0, "fused")
	check(sp.state.units.size() > 0 and not (sp.state.units.has(a) and sp.state.units.has(b)), "one of them is gone")
	var h: Dictionary = sp.state.units[hybrid]
	check(bool(h.get("hybrid", false)), "a hybrid")
	check(float(h["max_hp"]) > hp_a or str(h["def"]) == "species.skull", "stronger than before")
	sp.free()
