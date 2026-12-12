extends "res://tests/ag/unit_case.gd"

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")

const E := "resource.energy"


func _sprout(seed_value: int = 2):
	var sp = SproutRoot.new()
	sp.start(seed_value)
	sp.economy.apply("resource.biomass", 300.0, "Test")
	sp.economy.apply("resource.genome", 120.0, "Test")
	sp.economy.apply(E, 60.0, "Test")
	return sp


func _place_linked(sp, def_id: String) -> int:
	var g = sp.state.grid
	var r: Rect2i = g.rooms[g.heart_room]
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			var c := Vector2i(x, y)
			if not sp.organs.can_place(def_id, c)["ok"]:
				continue
			for fc in sp.organs.footprint_cells(def_id, c):
				for n in g.neighbors(fc):
					if sp.state.network.has(n):
						return sp.organs.place(def_id, c)
	return -1


func _stand(sp, uid: int) -> Array:
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(uid))


func _run(sp, n: int) -> void:
	for i in n:
		sp.step()


func test_gate_runes_follow_summons_and_burn() -> void:
	var sp = _sprout(3)
	var gate := _place_linked(sp, "organ.incubator")
	check(gate >= 0, "gate")
	var fire: int = sp.runes.add_rune("rune.fire")
	check(sp.runes.socket(fire, gate), "fire set in the Gate")
	sp.state.units.clear()
	var u: int = sp.creatures.spawn_creature("species.devourer", _stand(sp, gate)[0])
	sp.state.units[u]["gate"] = gate
	sp.step()
	eq(sp.state.units[u]["runes"], {"rune.fire": 1}, "the summon carries the Gate's rune")
	# far away it still carries it
	sp.state.units[u]["pos"] = [float(sp.state.grid.entrances[0].x), float(sp.state.grid.entrances[0].y)]
	_run(sp, 5)
	check((sp.state.units[u]["runes"] as Dictionary).has("rune.fire"), "even far from the Gate")
	var e: int = sp.creatures.spawn_enemy("enemy.knight", sp.creatures.cell_of(sp.state.units[u]))
	sp.creatures._strike_unit(u, e)
	check(float(sp.state.units[e]["burn_t"]) > 0.0, "hit sets the knight ablaze")
	var hp0: float = float(sp.state.units[e]["hp"])
	sp.creatures.tick(1.0)
	check(float(sp.state.units[e]["hp"]) < hp0, "burning hurts")
	sp.free()


func test_incompatible_and_warnings() -> void:
	var sp = _sprout(4)
	var tower := _place_linked(sp, "organ.nerve_node")
	var a: int = sp.runes.add_rune("rune.ward")
	var b: int = sp.runes.add_rune("rune.ward")
	var m: int = sp.runes.add_rune("rune.mirror")
	eq(str(sp.runes.can_socket(m, tower).get("warn", "")), "The Mirror has nothing to copy here yet.", "mirror warns")
	check(sp.runes.socket(a, tower), "ward set")
	eq(str(sp.runes.can_socket(b, tower)["reason"]), "Identical runes do not stack in one structure: merge them instead.", "identical refused")
	var c: int = sp.runes.add_rune("rune.haste")
	check(sp.runes.socket(c, tower), "second slot")
	eq(str(sp.runes.can_socket(m, tower)["reason"]), "No free rune socket here.", "no slot")
	sp.free()


func test_aura_dies_with_the_channel() -> void:
	var sp = _sprout(5)
	var g = sp.state.grid
	# a Resonance Tower in another hall, linked by a channel
	var far: Vector2i = g.room_center(1)
	var tower: int = sp.organs.place("organ.nerve_node", far)
	var route: Array = sp.organs.channel_route(far)
	for p in route:
		sp.organs.lay_channel(p)
	_run(sp, 40)
	check(sp.economy.is_working(tower), "tower linked")
	var w: int = sp.runes.add_rune("rune.ward")
	sp.runes.socket(w, tower)
	var u: int = sp.creatures.spawn_creature("species.bone_crawler", _stand(sp, tower)[0])
	_run(sp, 5)
	eq(float(sp.state.units[u]["rune_armor"]), 2.0, "ward from the tower's aura")
	sp.organs.cut_channel(route[route.size() / 2])
	_run(sp, 5)
	eq(float(sp.state.units[u]["rune_armor"]), 0.0, "aura gone when the channel is cut")
	sp.free()


func test_runes_sleep_before_structures() -> void:
	var sp = _sprout(6)
	var tower := _place_linked(sp, "organ.nerve_node")
	var gate := _place_linked(sp, "organ.incubator")
	sp.organs.cycle_priority(gate)   # gate high priority
	for r in ["rune.lightning", "rune.resonance"]:
		sp.runes.socket(sp.runes.add_rune(r, 3), tower)
	for r in ["rune.fire", "rune.summon"]:
		sp.runes.socket(sp.runes.add_rune(r, 3), gate)
	sp.economy.apply(E, -sp.economy.amount(E), "Test")
	_run(sp, 30)
	check(sp.economy.amount(E) >= 0.0, "mana never negative")
	check(not sp.runes.sleeping().is_empty(), "some runes sleep")
	var tower_asleep := false
	for rid in sp.runes.sleeping():
		if int(sp.state.runes[rid]["host"]) == tower:
			tower_asleep = true
	check(tower_asleep, "the lower-priority structure's runes sleep first")
	eq(sp.organs.state_of(tower), "normal", "structures themselves stay awake")
	check(not sp.state.ledger[E].has("Shortage"), "no unexplained mana loss")
	sp.free()


func test_merge_levels_change_effect_and_cost() -> void:
	var sp = _sprout(7)
	var a: int = sp.runes.add_rune("rune.fire")
	var b: int = sp.runes.add_rune("rune.fire")
	var c: int = sp.runes.add_rune("rune.ice")
	check(not sp.runes.can_merge(a, c)["ok"], "different runes do not merge")
	var m: int = sp.runes.merge(a, b)
	eq(int(sp.state.runes[m]["level"]), 2, "level 2")
	check(not sp.state.runes.has(a) and not sp.state.runes.has(b), "the two are consumed")
	eq(sp.runes.lv("rune.fire", 2), 4.0, "burn 4/s at level 2")
	eq(sp.runes.rune_mana("rune.fire", 2), 0.6, "costs more mana")
	sp.free()


func test_recipe_discovered_and_plasma_chains() -> void:
	var sp = _sprout(8)
	var gate := _place_linked(sp, "organ.incubator")
	sp.runes.socket(sp.runes.add_rune("rune.fire"), gate)
	sp.runes.socket(sp.runes.add_rune("rune.lightning"), gate)
	var st: Array = _stand(sp, gate)
	var u: int = sp.creatures.spawn_creature("species.devourer", st[0])
	sp.state.units[u]["gate"] = gate
	sp.step()
	check((sp.state.units[u]["recipes"] as Array).has("recipe.plasma"), "Plasma Storm on the creature")
	check(sp.state.book.has("recipe.plasma"), "written into the Rune Book")
	var e1: int = sp.creatures.spawn_enemy("enemy.knight", st[0])
	var e2: int = sp.creatures.spawn_enemy("enemy.knight", st[0])
	sp.creatures._strike_unit(u, e1)
	check(float(sp.state.units[e2]["hp"]) < 110.0, "lightning leapt to the second knight")
	check(float(sp.state.units[e2]["burn_t"]) > 0.0, "and set it ablaze (plasma)")
	sp.free()


func test_preview_names_recipes_before_setting() -> void:
	var sp = _sprout(9)
	var gate := _place_linked(sp, "organ.incubator")
	sp.runes.socket(sp.runes.add_rune("rune.fire"), gate)
	var ice: int = sp.runes.add_rune("rune.ice")
	var pv: Dictionary = sp.runes.preview(ice, gate)
	check((pv["recipes"] as Array).has("recipe.rift"), "preview shows Thermal Rift")
	sp.free()


func test_resonance_and_mirror() -> void:
	var sp = _sprout(10)
	var tower := _place_linked(sp, "organ.nerve_node")
	sp.runes.socket(sp.runes.add_rune("rune.might"), tower)
	sp.runes.socket(sp.runes.add_rune("rune.resonance"), tower)
	var sr: Dictionary = sp.runes.structure_runes(tower)
	eq(int(sr["rune.might"]), 2, "resonance: +1 level")
	eq(sp.runes.aura_radius(tower), 8.0, "and +2 aura")
	var fount := _place_linked(sp, "organ.regen_tissue")
	sp.runes.socket(sp.runes.add_rune("rune.mirror"), fount)
	var fr: Dictionary = sp.runes.structure_runes(fount)
	check(fr.has("rune.might"), "the mirror copies the tower's strongest rune")
	eq(int(fr.get("rune.might", 0)), 1, "one level lower")
	sp.free()


func test_rebirth_once_and_undying() -> void:
	var sp = _sprout(11)
	var gate := _place_linked(sp, "organ.incubator")
	sp.runes.socket(sp.runes.add_rune("rune.rebirth"), gate)
	var st: Array = _stand(sp, gate)
	var u: int = sp.creatures.spawn_creature("species.devourer", st[0])
	sp.state.units[u]["gate"] = gate
	sp.step()
	var m0: float = sp.economy.amount(E)
	sp.state.units[u]["hp"] = 0.0
	sp.step()
	check(not sp.state.units.has(u), "fell")
	check(sp.economy.amount(E) < m0 - 5.0, "rebirth paid 6 mana")
	_run(sp, 25)
	check(sp.state.units.has(u), "rose again")
	eq(float(sp.state.units[u]["hp"]), float(sp.state.units[u]["max_hp"]) * 0.5, "with half health")
	sp.state.units[u]["hp"] = 0.0
	_run(sp, 30)
	check(not sp.state.units.has(u), "only once")
	sp.free()


func test_summoning_rune_and_bone_legion() -> void:
	var sp = _sprout(12)
	var tower := _place_linked(sp, "organ.nerve_node")
	sp.runes.socket(sp.runes.add_rune("rune.summon", 2), tower)
	sp.runes.socket(sp.runes.add_rune("rune.sacrifice"), tower)
	_run(sp, 300)
	var n := 0
	for u in sp.state.units.values():
		if int(u.get("summoned_by", -1)) == tower:
			n += 1
	eq(n, 2, "level 2 keeps two skeletons")
	check(sp.runes._structure_has_recipe(tower, "recipe.bone_legion"), "Bone Legion")
	var sk: int = -1
	for uid in sp.state.units:
		if int(sp.state.units[uid].get("summoned_by", -1)) == tower:
			sk = int(uid)
	var e: int = sp.creatures.spawn_enemy("enemy.knight", sp.creatures.cell_of(sp.state.units[sk]))
	var hp0: float = float(sp.state.units[e]["hp"])
	sp.state.units[sk]["hp"] = 0.0
	sp.step()
	check(hp0 - float(sp.state.units[e]["hp"]) >= 16.0, "the fallen skeleton bursts twice as hard")
	sp.free()


func test_accumulation_restores_mana() -> void:
	var sp = _sprout(13)
	var gate := _place_linked(sp, "organ.incubator")
	sp.runes.socket(sp.runes.add_rune("rune.accumulation", 2), gate)
	var u: int = sp.creatures.spawn_creature("species.devourer", _stand(sp, gate)[0])
	sp.state.units[u]["gate"] = gate
	sp.step()
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", _stand(sp, gate)[0])
	sp.state.units[e]["hp"] = 1.0
	var before := float(sp.state.ledger[E].get("Accumulation", 0.0))
	sp.creatures._strike_unit(u, e)
	eq(float(sp.state.ledger[E].get("Accumulation", 0.0)) - before, 3.0, "+3 mana for the kill")
	sp.free()


func test_closed_chains_cannot_hang() -> void:
	var sp = _sprout(14)
	var gate := _place_linked(sp, "organ.incubator")
	var tower := _place_linked(sp, "organ.nerve_node")
	for r in ["rune.lightning", "rune.spread"]:
		sp.runes.socket(sp.runes.add_rune(r, 3), gate)
	for r in ["rune.fire", "rune.sacrifice"]:
		sp.runes.socket(sp.runes.add_rune(r, 3), tower)
	var st: Array = _stand(sp, gate)
	for i in 6:
		var u: int = sp.creatures.spawn_creature("species.blood_tick", st[i % st.size()])
		sp.state.units[u]["gate"] = gate
	for i in 40:
		sp.creatures.spawn_enemy("enemy.pilgrim", st[i % st.size()])
	var t0 := Time.get_ticks_msec()
	_run(sp, 200)
	var ms := Time.get_ticks_msec() - t0
	check(ms < 8000, "200 ticks of a dense chain fight in %d ms" % ms)
	check(int(sp.state.stats.get("lightning_jumps", 0)) > 0, "chains happened")
	sp.free()


func test_runes_saved_and_replayed() -> void:
	var a = _sprout(15)
	var gate := _place_linked(a, "organ.incubator")
	a.runes.socket(a.runes.add_rune("rune.fire"), gate)
	a.runes.socket(a.runes.add_rune("rune.lightning", 2), gate)
	a.runes.add_rune("rune.ward")
	var st: Array = _stand(a, gate)
	for i in 3:
		var u: int = a.creatures.spawn_creature("species.devourer", st[i])
		a.state.units[u]["gate"] = gate
	for e in a.state.grid.entrances:
		a.creatures.spawn_enemy("enemy.knight", e)
	_run(a, 100)
	var b = SproutRoot.new()
	b.resume(Sprout.unpack(a.state.pack()))
	eq(b.state.state_hash(), a.state.state_hash(), "same right after load")
	eq((b.state.organs[gate]["runes"] as Array).size(), 2, "sockets restored")
	_run(a, 300)
	_run(b, 300)
	eq(b.state.state_hash(), a.state.state_hash(), "identical 30 s later")
	a.free()
	b.free()


func test_third_socket_only_advertises_new_recipes() -> void:
	var sp = _sprout(9)
	var core: int = sp.organs.heart_uid()
	sp.state.mods.core_socket = 1
	for id in ["rune.fire", "rune.ice"]:
		check(sp.runes.socket(sp.runes.add_rune(id), core), "prime the two sockets")
	var bolt: int = sp.runes.add_rune("rune.lightning")
	var before: int = sp.state.state_hash()
	var forecast: Dictionary = sp.runes.preview(bolt, core)
	eq(forecast.recipes, ["recipe.plasma", "recipe.static_frost"], "exclude existing Thermal Rift")
	eq(sp.state.state_hash(), before, "preview never spends the rune")
	sp.free()


func test_complete_workshop_art() -> void:
	var kit = preload("res://scripts/ag/ui/hud_kit.gd")
	var defs = preload("res://scripts/ag/data/defs.gd")
	var view = preload("res://scripts/ag/ui/anatomy_view.gd")
	var seen := {}
	for id in defs.RUNES:
		check(view.RUNE_COL.has(id), "socket glow for " + id)
		check(id in kit.RUNE_IDS, "assigned rune " + id)
	for id in defs.ORGANS:
		check(id in kit.SEALS or id in kit.HALL_IDS or id in kit.TOWER_IDS, "assigned machine " + id)
	for id in kit.RUNE_IDS + defs.ORGANS.keys() + ["tier.1", "tier.2", "tier.3"]:
		var tile := kit.tex("icon." + id if id in defs.RUNES else id) as AtlasTexture
		check(tile != null and tile.filter_clip, "isolated art for " + id)
		if tile == null:
			continue
		var img := tile.get_image()
		var bounds := img.get_used_rect()
		check(bounds.has_area() and bounds.position.x > 0 and bounds.end.x < img.get_width(), "clear edges " + id)
		var fingerprint := hash(img.get_data())
		check(not seen.has(fingerprint), "distinct art " + id)
		seen[fingerprint] = true
