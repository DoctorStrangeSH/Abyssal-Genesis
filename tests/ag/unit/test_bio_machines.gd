extends "res://tests/ag/unit_case.gd"
## Design 5.11: the Fungal Womb (spore folk, poison bursts, faster in the Mushroom Depths) and the Genetic Chamber.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")


func _run(biome: String = "biome.catacombs"):
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.rooted = ["biome.catacombs", "biome.roots", "biome.fungal"]
	var sp = SproutRoot.new()
	sp.start_run(31, biome, c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.genome", 80.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


func _place(sp, def_id: String) -> int:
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


func test_the_womb_calls_the_puffcap_and_the_gate_does_not() -> void:
	var sp = _run()
	var gate := _place(sp, "organ.incubator")
	var womb := _place(sp, "organ.fungal_womb")
	check(gate >= 0 and womb >= 0, "a Gate and a Womb")
	check(not sp.creatures.can_breed(gate, "species.puffcap")["ok"], "the Gate no longer calls the Puffcap")
	check(sp.creatures.can_breed(womb, "species.puffcap")["ok"], "the Womb does")
	sp.free()


func test_a_womb_brood_bursts_on_death() -> void:
	var sp = _run()
	var womb := _place(sp, "organ.fungal_womb")
	check(sp.creatures.queue_breed(womb, "species.blood_tick"), "an Ooze in the Womb")
	for i in 300:
		sp.creatures.tick(0.1)
	var ooze := -1
	for uid in sp.state.units:
		if str(sp.state.units[uid]["def"]) == "species.blood_tick":
			ooze = int(uid)
	check(ooze >= 0 and float(sp.state.units[ooze].get("death_burst", 0.0)) > 0.0, "born to burst")
	var c: Vector2i = sp.creatures.cell_of(sp.state.units[ooze])
	var e: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var hp0: float = float(sp.state.units[e]["hp"])
	sp.creatures._die(ooze, -1)
	check(float(sp.state.units[e]["hp"]) < hp0, "the knight beside it is poisoned")
	sp.free()


func test_the_womb_works_faster_in_the_mushroom_depths() -> void:
	var sp = _run("biome.fungal")
	var womb := _place(sp, "organ.fungal_womb")
	check(womb >= 0, "a Womb in the Depths")
	check(sp.economy.hall_mult(womb) >= 1.5, "half as fast again")
	sp.free()


func test_a_genetic_chamber_strengthens_the_newborn() -> void:
	var sp = _run()
	var gate := _place(sp, "organ.incubator")
	var gc: Vector2i = sp.organs.cells_of(gate)[0]
	var ch := -1
	for d in [Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(2, 0)]:
		ch = sp.organs.place_joined("organ.gene_chamber", gc + d)
		if ch >= 0:
			break
	check(ch >= 0, "a chamber beside the Gate")
	check(sp.creatures.queue_breed(gate, "species.bone_crawler"), "a golem")
	for i in 300:
		sp.creatures.tick(0.1)
	var boosted := false
	for uid in sp.state.units:
		if str(sp.state.units[uid]["def"]) == "species.bone_crawler":
			boosted = bool(sp.state.units[uid].get("gene_boosted", false))
	check(boosted, "born stronger")
	sp.free()
