extends "res://tests/ag/unit_case.gd"
## Act V, Primordial Core: the Root's song and the starlight, the Dawn Archon, the Void King, A5 and the choice at the Heart.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Rules = preload("res://scripts/ag/story/narrative_rules.gd")


func _campaign():
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.flags["core_arrive"] = true
	return c


func _run(seed_value: int, c = null):
	if c == null:
		c = _campaign()
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.core", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func _to_choice(sp) -> void:
	sp.state.alerts.clear()
	sp.story.poll()
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 30:
		sp.story.advance()
		guard += 1


func test_starlight_in_every_hall() -> void:
	var sp = _run(3)
	check(sp.root_song.stars().size() >= sp.state.grid.rooms.size(), "starlit roots in the halls")
	check(not sp.organs.can_place("organ.nerve_node", sp.root_song.stars()[0])["ok"], "nothing is built on them")
	sp.free()


func test_the_song_slows_everyone_outside_the_starlight() -> void:
	var sp = _run(4)
	sp.state.phase = "wave"
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in int(float(Defs.ROOT_SONG["period"]) * 10.0) + 2:
		sp.root_song.tick(0.1)
	check(seen.has("verse_warn") and seen.has("verse"), "warning, then the verse")
	check(sp.root_song.singing(), "singing now")
	var star: Vector2i = sp.root_song.stars()[0]
	var dark := _near_core(sp)
	for q in sp.root_song.stars():
		pass
	var lit: int = -1
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if lit < 0 and sp.state.grid.walkable(star + d):
			lit = sp.creatures.spawn_creature("species.blood_tick", star + d)
	check(lit >= 0, "a creature in the starlight")
	eq(sp.root_song.mult(sp.state.units[lit]), 1.0, "starlight keeps it awake")
	var far := Vector2i(-1, -1)
	for y in sp.state.grid.h:
		for x in sp.state.grid.w:
			var c := Vector2i(x, y)
			if far.x < 0 and sp.state.grid.walkable(c) and not sp.root_song.in_starlight(Vector2(c)):
				far = c
	var e: int = sp.creatures.spawn_enemy("enemy.knight", far)
	check(sp.root_song.mult(sp.state.units[e]) < 1.0, "the dark slows the invader")
	var a: int = sp.bosses.spawn("boss.archon", far)
	eq(sp.root_song.mult(sp.state.units[a]), 1.0, "the Archon's stone keeps him awake")
	for i in int(float(Defs.ROOT_SONG["verse"]) * 10.0) + 2:
		sp.root_song.tick(0.1)
	check(not sp.root_song.singing(), "the verse ends")
	sp.free()


func test_archon_radiance_sunburst_and_old_age() -> void:
	var sp = _run(5)
	sp.state.phase = "wave"
	var c := _near_core(sp)
	var a: int = sp.bosses.spawn("boss.archon", c)
	var m: int = sp.creatures.spawn_creature("species.blood_tick", c)
	var h0 := float(sp.state.units[m]["hp"])
	for i in 10:
		sp.bosses.tick(0.1)
	check(float(sp.state.units[m]["hp"]) < h0, "the stone's radiance burns our creatures")
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var placed := -1
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if placed < 0:
				placed = sp.organs.place("organ.nerve_node", hc + Vector2i(dx, dy))
	check(placed >= 0, "a structure to mark")
	var u: Dictionary = sp.state.units[a]
	u["hp"] = float(u["max_hp"]) * 0.5
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in 120:
		sp.bosses.tick(0.1)
	check(seen.has("sunburst_warn") and seen.has("sunburst"), "a marked sunburst, then the burst")
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	eq(float(u["armor"]), 0.0, "the stone is out: no armour")
	var h1 := float(u["hp"])
	sp.bosses.tick(1.0)
	check(float(u["hp"]) < h1, "he ages before your eyes")
	sp.free()


func test_rival_ren_comes_as_the_void_king_and_copies_creatures() -> void:
	var c = _campaign()
	c.decide("Z1", "silence")
	c.decide("Z3", "recording")
	var sp = _run(6, c)
	eq(int(sp.state.mods.get("void_king", 0)), 1, "a rival Ren comes for the Heart")
	sp.state.phase = "wave"
	var cc := _near_core(sp)
	sp.creatures.spawn_creature("species.blood_tick", cc)
	var vk: int = sp.bosses.spawn("boss.void_king", cc)
	var before: int = sp.creatures.team_units("order").size()
	for i in 100:
		sp.bosses.tick(0.1)
	check(sp.creatures.team_units("order").size() > before, "he copies our creature")
	sp.state.units[vk]["hp"] = float(sp.state.units[vk]["max_hp"]) * 0.1
	sp.bosses.tick(0.1)
	eq(float(sp.state.units[vk]["atk"]), 0.0, "a child again: he no longer fights")
	sp.free()


func test_aurelia_at_his_side_sings_and_leads_to_a5() -> void:
	var c = _campaign()
	c.decide("A3", "hide")
	var sp = _run(7, c)
	eq(int(sp.state.mods.get("aurelia_enemy", 0)), 1, "she stands with the Archon")
	sp.state.phase = "wave"
	var a: int = sp.bosses.spawn("boss.archon", _near_core(sp))
	sp.creatures.hurt(-1, a, 99999.0, "test")
	var q: Array = sp.state.story["queue"]
	check(q.has("scene.archon_fall") and q.has("scene.aurelia_a5") and q.has("scene.finale"), "the fall, Aurelia, the Heart")
	sp.state.phase = "won"
	sp.state.alerts.clear()
	var guard := 0
	while guard < 80 and not c.decisions.has("A5"):
		guard += 1
		if not sp.story.active():
			sp.story.poll()
		elif sp.story.at_choice():
			if str(sp.story.current_scene().get("decision", "")) == "A5":
				sp.story.choose("kill")
			else:
				sp.story.skip()
		else:
			sp.story.advance()
	eq(str(c.decisions["A5"]), "kill", "A5 saved")
	eq(Rules.aurelia_state(Rules.from_campaign(c)), "dead", "she is gone")
	sp.free()


func test_the_choice_at_the_heart_offers_only_open_endings() -> void:
	var c = _campaign()
	c.decide("A3", "hide")
	c.decide("A5", "kill")
	c.flags["lullaby"] = true
	c.flags["find.names"] = true
	c.decide("V3", "erase")
	var sp = _run(8, c)
	sp.state.phase = "won"
	sp.story.queue("scene.finale")
	_to_choice(sp)
	check(sp.story.at_choice(), "at the Heart")
	var open: Array = []
	var shut: Array = []
	for ch in sp.story.choices():
		if bool(ch["locked"]):
			shut.append(str(ch["option"]))
		else:
			open.append(str(ch["option"]))
	check(open.has("perfect_organism") and open.has("last_humanity"), "the two opposite endings are always there")
	check(shut.has("lullaby"), "no lullaby without Aurelia")
	eq(open, sp.story.endings_open(), "the same as the narrative rules")
	check(not sp.story.choose("lullaby"), "a closed ending cannot be chosen")
	check(sp.story.choose("last_humanity"), "chosen")
	eq(str(c.flags["ending"]), "last_humanity", "the campaign remembers its ending")
	check((sp.state.story["queue"] as Array).has("scene.root_epilogue"), "the hidden epilogue: notes, names and Voss-omega")
	check((sp.state.story["queue"] as Array).has("scene.year_later"), "a year later")
	eq(Rules.menu_stage(c), "finale", "the menu shows the epilogue")
	sp.free()
