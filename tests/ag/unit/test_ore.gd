extends "res://tests/ag/unit_case.gd"
## Design 5.2 (far resources): seams of deep ore lie only in far halls; a Deep Drill mines a seam dry;
## ore strengthens structures and feeds the Rune Forge.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const SproutState = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int = 5, biome: String = "biome.catacombs"):
	var sp = SproutRoot.new()
	sp.start_run(seed_value, biome)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


func _seams(sp) -> Array:
	var out: Array = []
	var g = sp.state.grid
	for y in g.h:
		for x in g.w:
			if g.tissue_at(Vector2i(x, y)) == Grid.T_ORE:
				out.append(Vector2i(x, y))
	return out


## Places a drill on the first seam and joins it to the Core; returns its uid.
func _drill(sp) -> int:
	for c in _seams(sp):
		var uid: int = sp.organs.place_joined("organ.ore_drill", c)
		if uid >= 0:
			return uid
	return -1


func test_seams_lie_only_in_far_halls_in_every_biome() -> void:
	for b in ["biome.catacombs", "biome.roots", "biome.fungal", "biome.labs", "biome.core"]:
		for sd in [3, 11]:
			var sp = _run(sd, b)
			var seams := _seams(sp)
			check(seams.size() >= 2, "%s seed %d has seams" % [b, sd])
			var hc: Vector2 = Rect2(sp.state.grid.rooms[sp.state.grid.heart_room]).get_center()
			var far := true
			for c in seams:
				far = far and Vector2(c).distance_to(hc) >= 12.0
			check(far, "%s seed %d: seams are far from the Core" % [b, sd])
			sp.free()


func test_a_drill_stands_only_on_a_seam() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var ok_near: Dictionary = sp.organs.can_place("organ.ore_drill", hc + Vector2i(-1, 0))
	check(not bool(ok_near["ok"]), "not next to the Core")
	check(_drill(sp) >= 0, "but on a seam it stands")
	sp.free()


func test_a_drill_mines_ore_until_the_seam_runs_dry() -> void:
	var sp = _run()
	var uid := _drill(sp)
	check(uid >= 0 and bool(sp.state.organs[uid]["connected"]), "a joined drill")
	var before: float = sp.economy.amount("resource.ore")
	for i in 100:
		sp.economy.tick(0.1)
	check(sp.economy.amount("resource.ore") > before + 4.0, "ore comes in")
	check(sp.economy.seam_left(uid) < float(Defs.ORE["stock"]), "the seam shrinks")
	sp.state.ore_left[sp.economy.seam_key(uid)] = 0.0
	var dry: float = sp.economy.amount("resource.ore")
	for i in 30:
		sp.economy.tick(0.1)
	check(absf(sp.economy.amount("resource.ore") - dry) < 0.01, "a dry seam gives nothing")
	sp.free()


func test_ore_strengthens_a_structure() -> void:
	var sp = _run()
	var hu: int = sp.organs.heart_uid()
	check(not bool(sp.organs.can_upgrade(hu)["ok"]), "no ore, no strengthening")
	sp.economy.apply("resource.ore", 80.0, "test")
	var mana_before: float = sp.economy.net("resource.energy")
	var hp_before: float = float(sp.state.organs[hu]["max_hp"])
	check(sp.organs.upgrade(hu), "strengthened")
	eq(int(sp.state.organs[hu]["level"]), 2, "level 2")
	check(float(sp.state.organs[hu]["max_hp"]) > hp_before, "tougher")
	check(sp.economy.net("resource.energy") > mana_before, "more mana")
	check(sp.organs.upgrade(hu), "and once more")
	check(not sp.organs.upgrade(hu), "level 3 is the top")
	sp.free()


func test_the_rune_forge_turns_ore_into_runes() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var fu := -1
	for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(0, 2), Vector2i(-2, 1), Vector2i(2, 1)]:
		fu = sp.organs.place_joined("organ.rune_forge", hc + d)
		if fu >= 0:
			break
	check(fu >= 0 and bool(sp.state.organs[fu]["connected"]), "a forge stands by the Core")
	var runes_before: int = sp.state.runes.size()
	for i in int(Defs.ORE["forge_period"] * 10.0) + 5:
		sp.economy.tick(0.1)
	eq(sp.state.runes.size(), runes_before, "no ore: the forge waits")
	sp.economy.apply("resource.ore", 40.0, "test")
	sp.economy.apply("resource.energy", 60.0, "test")
	for i in int(Defs.ORE["forge_period"] * 10.0) + 5:
		sp.economy.tick(0.1)
	eq(sp.state.runes.size(), runes_before + 1, "a new rune")
	sp.free()


func test_seams_and_levels_survive_a_save() -> void:
	var sp = _run()
	var uid := _drill(sp)
	for i in 40:
		sp.economy.tick(0.1)
	sp.economy.apply("resource.ore", 40.0, "test")
	sp.organs.upgrade(uid)
	var back = SproutState.unpack(sp.state.pack())
	eq(back.ore_left, sp.state.ore_left, "seams")
	eq(int(back.organs[uid]["level"]), 2, "level")
	sp.free()


func test_drill_upgrade_preview_matches_mined_ore() -> void:
	var sp = _run()
	var uid := _drill(sp)
	check(uid >= 0, "place and connect drill")
	sp.economy.apply("resource.ore", 20.0, "test")
	var predicted: float = sp.economy.drill_capacity(uid, 2)
	var baseline: float = sp.economy.drill_capacity(uid)
	var reserve: float = sp.economy.seam_left(uid)
	check(predicted > baseline, "upgrade increases rated output")
	check(sp.organs.upgrade(uid), "buy actual upgrade")
	eq(sp.economy.seam_left(uid), reserve, "capacity does not change the remaining ore")
	var before: float = sp.economy.amount("resource.ore")
	sp.economy.tick(1.0)
	check(absf(sp.economy.amount("resource.ore") - before - predicted) < 0.0001, "actual one-second yield matches the preview")
	sp.organs.set_dormant(uid, true)
	check(sp.economy.organ_output(uid).is_empty(), "a paused Drill has no actual output")
	eq(sp.economy.drill_capacity(uid), predicted, "rated capacity is still available for the preview")
	sp.free()


func test_drill_cannot_make_more_ore_than_remains_in_the_seam() -> void:
	var sp = _run()
	var uid := _drill(sp)
	check(uid >= 0, "place and connect drill")
	var key: String = sp.economy.seam_key(uid)
	sp.state.ore_left[key] = 0.125
	var before: float = sp.economy.amount("resource.ore")
	sp.economy.tick(1.0)
	check(absf(sp.economy.amount("resource.ore") - before - 0.125) < 0.0001, "the last tick yields only the remaining ore")
	eq(sp.economy.seam_left(uid), 0.0, "the seam is empty")
	sp.economy.tick(1.0)
	check(absf(sp.economy.amount("resource.ore") - before - 0.125) < 0.0001, "no more ore after depletion")
	sp.free()
