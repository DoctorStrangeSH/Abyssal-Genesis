extends "res://tests/ag/unit_case.gd"
## Design 5.8: what each machine makes (network view), the Altar of Sacrifice and the Parasite Heart.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")


func _run():
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.genome", 60.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


func _near_core(sp, def_id: String) -> int:
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	for d in [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 1), Vector2i(2, 1)]:
		var u: int = sp.organs.place(def_id, hc + d)
		if u >= 0:
			return u
	return -1


func test_the_core_reports_what_it_makes() -> void:
	var sp = _run()
	var out: Dictionary = sp.economy.organ_output(sp.organs.heart_uid())
	check(float(out.get("resource.energy", 0.0)) > 0.0, "the Core makes mana")
	sp.free()


func test_a_parasite_heart_copies_the_core() -> void:
	var sp = _run()
	var p := _near_core(sp, "organ.parasite_heart")
	check(p >= 0 and bool(sp.state.organs[p]["connected"]), "a heart beside the Core")
	var copied: Dictionary = sp.economy.parasite_copy(p)
	var core: Dictionary = sp.economy.organ_output(sp.organs.heart_uid())
	check(absf(float(copied.get("resource.energy", 0.0)) - float(core["resource.energy"]) * 0.6) < 0.01, "60% of the Core's mana")
	var eats := false
	for f in sp.economy.rates():
		if str(f["source"]) == "Parasite Heart" and str(f["res"]) == "resource.biomass" and float(f["amount"]) < 0.0:
			eats = true
	check(eats, "and it eats essence")
	sp.free()


func test_the_altar_trades_a_creature_for_resources() -> void:
	var sp = _run()
	var a := _near_core(sp, "organ.sacrifice_altar")
	check(a >= 0, "an altar")
	eq(sp.creatures.sacrifice_target(a), -1, "nobody beside it yet")
	var cells: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(a))
	var c: int = sp.creatures.spawn_creature("species.devourer", cells[0])
	check(sp.creatures.sacrifice_target(a) == c, "the creature beside it")
	sp.economy.apply("resource.biomass", -sp.economy.amount("resource.biomass") + 50.0, "test")   # room under the cap
	var before: float = sp.economy.amount("resource.biomass")
	check(sp.creatures.sacrifice(a), "given up")
	check(not sp.state.units.has(c), "the creature is gone")
	check(sp.economy.amount("resource.biomass") > before + 40.0, "twice its cost comes back")
	sp.free()
