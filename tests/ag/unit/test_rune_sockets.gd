extends "res://tests/ag/unit_case.gd"
## Design 6.6: every machine has one kind of socket; a rune goes only where it works.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(31, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 200.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


func _place(sp, def_id: String) -> int:
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var spots: Array = []
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	for c in spots:
		var n: int = sp.organs.place_joined(def_id, c)
		if n >= 0:
			return n
	return -1


func test_every_rune_fits_somewhere_and_sockets_are_typed() -> void:
	for r in Defs.RUNES:
		var some := false
		for k in Defs.RUNE_SOCKETS:
			some = some or (Defs.RUNE_SOCKETS[k] as Array).has(r)
		check(some, "%s fits a socket" % r)
	var sp = _run()
	eq(sp.runes.socket_kind(sp.organs.heart_uid()), "guard", "the Core guards")
	sp.free()


func test_spread_goes_only_where_creatures_are_called() -> void:
	var sp = _run()
	var gate := -1
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.incubator":
			gate = int(uid)
	var cauldron := _place(sp, "organ.stomach")
	check(gate >= 0 and cauldron >= 0, "a Gate and a Cauldron")
	var spread: int = sp.runes.add_rune("rune.spread", 1)
	check(not sp.runes.can_socket(spread, cauldron)["ok"], "no Spread in the Cauldron")
	check(not sp.runes.can_socket(spread, sp.organs.heart_uid())["ok"], "nor in the Core")
	check(sp.runes.can_socket(spread, gate)["ok"], "but in the Gate")
	var ab: int = sp.runes.add_rune("rune.abundance", 1)
	check(not sp.runes.can_socket(ab, gate)["ok"], "no Abundance in the Gate")
	check(sp.runes.can_socket(ab, cauldron)["ok"], "but in the Cauldron")
	sp.free()


func test_abundance_and_thrift_work_on_the_machine() -> void:
	var sp = _run()
	var cr := _place(sp, "organ.mana_crystal")
	check(cr >= 0, "a Mana Crystal")
	var m0: float = sp.economy.level_mult(cr)
	var ab: int = sp.runes.add_rune("rune.abundance", 2)
	check(sp.runes.socket(ab, cr), "Abundance II")
	sp.runes.refresh_auras()
	check(sp.economy.level_mult(cr) > m0 * 1.3, "the crystal makes more")
	sp.free()
