extends "res://tests/ag/unit_case.gd"
## Design 4.3: hall kinds, claiming a hall with a connected structure, and what each kind gives.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const SproutState = preload("res://scripts/ag/run/sprout_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int):
	var sp = SproutRoot.new()
	sp.give_first_gate = false   # Design 6.3: these tests start from an empty dungeon
	sp.start_run(seed_value, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 250.0, "test")
	return sp


func _hall_of(sp, kind: String) -> int:
	for ri in sp.state.grid.rooms.size():
		if sp.halls.kind(ri) == kind:
			return ri
	return -1


## Places a structure in the hall and joins it to the Core with a channel. Returns its uid.
func _claim(sp, ri: int, def_id: String = "organ.mana_crystal") -> int:
	var rect: Rect2i = sp.state.grid.rooms[ri]
	for y in range(rect.position.y + 1, rect.end.y - 1):
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var c := Vector2i(x, y)
			if not sp.organs.can_place(def_id, c)["ok"]:
				continue
			var route: Array = sp.organs.channel_route(c)
			var o: int = sp.organs.place(def_id, c)
			if o < 0:
				continue
			for rc in route:
				if rc != c:
					sp.organs.lay_channel(rc)
			sp.organs.recompute(true)
			return o
	return -1


func test_every_plan_has_hall_kinds() -> void:
	for seed_value in [3, 4, 5, 6]:
		var sp = _run(seed_value)
		var g = sp.state.grid
		eq(g.room_kind.size(), g.rooms.size(), "seed %d: a kind for every hall" % seed_value)
		eq(sp.halls.kind(g.heart_room), "core", "the Core's hall")
		check(_hall_of(sp, "vein") >= 0 and _hall_of(sp, "shrine") >= 0, "seed %d: veins and a shrine" % seed_value)
		var packed = g.to_dict()
		var g2 = load("res://scripts/ag/run/grid_state.gd").from_dict(packed)
		eq(g2.room_kind, g.room_kind, "kinds survive a save")
		sp.free()


func test_a_connected_structure_claims_a_vein_hall() -> void:
	var sp = _run(7)
	var ri := _hall_of(sp, "vein")
	check(not sp.halls.is_claimed(ri), "not yours yet")
	eq(sp.halls.vein_rate(), 0.0, "no essence from it")
	var o := _claim(sp, ri)
	check(o >= 0, "a crystal in the hall")
	sp.state.tick += 1
	check(sp.halls.is_claimed(ri), "yours now")
	check(sp.halls.vein_rate() > 0.0, "the veins give essence")
	var line := false
	for r in sp.economy.rates(1.0):
		if str(r["source"]) == "Halls: veins":
			line = true
	check(line, "a rate line for it")
	sp.free()


func test_a_shrine_gives_one_rune() -> void:
	var sp = _run(8)
	var ri := _hall_of(sp, "shrine")
	var n0: int = sp.state.runes.size()
	_claim(sp, ri)
	sp.state.tick += 1
	sp.halls.tick(0.1)
	sp.halls.tick(0.1)
	eq(sp.state.runes.size(), n0 + 1, "one rune, once")
	sp.free()


func test_traps_hit_invaders_in_a_claimed_hall() -> void:
	var sp = _run(9)
	var ri := _hall_of(sp, "trap")
	if ri < 0:
		sp.free()
		return
	_claim(sp, ri)
	sp.state.tick += 1
	sp.state.phase = "wave"
	var c: Vector2i = sp.state.grid.room_center(ri)
	var e: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var h0 := float(sp.state.units[e]["hp"])
	for i in int(float(Defs.HALLS["trap_period"]) * 10.0) + 2:
		sp.halls.tick(0.1)
	check(float(sp.state.units[e]["hp"]) < h0, "the machinery bites")
	sp.free()


func test_an_altar_in_a_crypt_works_faster() -> void:
	var sp = _run(10)
	var ri := _hall_of(sp, "crypt")
	if ri < 0:
		sp.free()
		return
	var o := _claim(sp, ri, "organ.stomach")
	check(o >= 0, "an Altar in the crypt")
	eq(sp.halls.digest_mult(o), float(Defs.HALLS["crypt_digest"]), "old bones help")
	sp.free()


func test_relics_and_omens() -> void:
	var sp = _run(11)
	# a relic option after wave 2
	sp.state.wave = Defs.RELIC_WAVES[0]
	sp.state.phase = "wave"
	sp.invasions._offer_reward()
	var has_relic := false
	var idx := -1
	for i in (sp.state.reward["options"] as Array).size():
		if (sp.state.reward["options"][i] as Dictionary).has("relic"):
			has_relic = true
			idx = i
	check(has_relic, "a relic among the rewards")
	var rid: String = str(sp.state.reward["options"][idx]["relic"])
	sp.invasions.choose(idx)
	check(sp.relics.has(rid), "taken")
	# effects
	sp.relics.add("relic.mana_spring")
	var line := false
	for r in sp.economy.rates(1.0):
		if str(r["source"]) == "Relic: Mana Spring":
			line = true
	check(line, "Mana Spring flows")
	var hu: int = sp.organs.heart_uid()
	var hp0 := float(sp.state.organs[hu]["max_hp"])
	sp.relics.add("relic.iron_will")
	check(float(sp.state.organs[hu]["max_hp"]) > hp0, "Iron Will")
	sp.relics.add("relic.lantern_eye")
	check(bool(sp.invasions.forecast()["full"]), "Lantern Eye shows the wave")
	sp.free()


func test_a_vault_gives_a_relic_and_wakes_its_guardian() -> void:
	var sp = _run(12)
	var ri := _hall_of(sp, "vault")
	if ri < 0:
		sp.free()
		return
	var n0: int = (sp.state.relics as Array).size()
	var e0: int = sp.creatures.team_units("order").size()
	_claim(sp, ri)
	sp.state.tick += 1
	sp.halls.tick(0.1)
	eq((sp.state.relics as Array).size(), n0 + 1, "a relic")
	eq(sp.creatures.team_units("order").size(), e0 + 1, "the guardian wakes")
	sp.halls.tick(0.1)
	eq((sp.state.relics as Array).size(), n0 + 1, "only once")
	sp.free()


func test_omens_only_after_the_first_sprout() -> void:
	var c = load("res://scripts/ag/core/campaign_state.gd").new()
	var seen := 0
	for sd in range(20, 32):
		var sp = SproutRoot.new()
		sp.start_run(sd, "biome.catacombs", c)
		eq(str(sp.state.omen), "", "the first sprout is calm")
		sp.free()
	c.sprouts = 3
	c.sprouts_rooted = 3
	for sd in range(20, 32):
		var sp2 = SproutRoot.new()
		sp2.start_run(sd, "biome.catacombs", c)
		if str(sp2.state.omen) != "":
			seen += 1
		sp2.free()
	check(seen >= 4, "omens appear later (%d of 12)" % seen)
