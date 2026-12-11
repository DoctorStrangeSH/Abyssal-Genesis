extends "res://tests/ag/unit_case.gd"
## Act IV, Crystal Caves: the song of the crystals, notes of the lullaby, the Resonance Guardian, decision A3.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int, c = null):
	if c == null:
		c = Campaign.new()
		c.flags["prologue"] = true
		c.flags["crystal_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.crystal", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func test_map_has_crystals_and_a_note() -> void:
	var sp = _run(3)
	check(sp.resonance.crystals().size() >= 4, "singing crystals")
	var notes := 0
	for v in sp.state.grid.tissue:
		if v == Grid.T_NOTE:
			notes += 1
	eq(notes, 1, "one note of the lullaby")
	sp.free()


func test_song_lulls_invaders_tunes_runed_and_sleeps_bare() -> void:
	var sp = _run(4)
	sp.state.phase = "wave"
	var c := _near_core(sp)
	var p: int = sp.creatures.spawn_enemy("enemy.pilgrim", c)
	var z: int = sp.creatures.spawn_enemy("enemy.zealot", c)
	var mine: int = sp.creatures.spawn_creature("species.blood_tick", c)
	var bare := -1
	var runed := -1
	var hu: int = sp.organs.heart_uid()
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if runed >= 0:
				break
			var q: Vector2i = sp.organs.cells_of(hu)[0] + Vector2i(dx, dy)
			var u: int = sp.organs.place("organ.nerve_node", q)
			if u >= 0:
				if bare < 0:
					bare = u
				else:
					runed = u
	check(bare >= 0 and runed >= 0, "two structures")
	var rid: int = sp.runes.add_rune("rune.fire", 1)
	sp.runes.socket(rid, runed)
	var r0: float = sp.runes.aura_radius(runed)
	var res: Dictionary = sp.resonance.sing([c], 8.0)
	check(float(sp.state.units[p]["stun_t"]) > 0.0, "the pilgrim falls asleep")
	eq(float(sp.state.units[z].get("stun_t", 0.0)), 0.0, "the zealot is deaf")
	eq(float(sp.state.units[mine].get("stun_t", 0.0)), 0.0, "our creatures only listen")
	check(not sp.economy.is_working(bare), "a bare structure dozes off")
	check(sp.runes.aura_radius(runed) > r0, "a runed structure is tuned")
	check(int(res["asleep"]) >= 1 and int(res["tuned"]) >= 1, "counted")
	for i in 60:
		sp.resonance.tick(0.1)
	eq(float(sp.state.organs[bare].get("lull_t", 0.0)), 0.0, "it wakes up")
	sp.free()


func test_the_song_comes_with_a_warning() -> void:
	var sp = _run(5)
	sp.state.phase = "wave"
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in int(float(Defs.RESONANCE["period"]) * 10.0) + 2:
		sp.resonance.tick(0.1)
	check(seen.has("song_warn") and seen.has("song"), "warning, then the song")
	check(seen.find("song_warn") < seen.find("song"), "in that order")
	sp.free()


func test_seven_notes_make_the_lullaby() -> void:
	var sp = _run(6)
	var c = sp.campaign
	for i in 7:
		check(sp.story.take_note(), "note %d" % (i + 1))
	check(not sp.story.take_note(), "no eighth note")
	check(c.flags.has("lullaby"), "the lullaby is whole")
	sp.free()


func test_guardian_shields_with_notes_and_leads_to_a3() -> void:
	var sp = _run(7)
	var c = sp.campaign
	sp.state.phase = "wave"
	var b: int = sp.bosses.spawn("boss.guardian", _near_core(sp))
	var u: Dictionary = sp.state.units[b]
	u["hp"] = float(u["max_hp"]) * 0.6
	sp.bosses.tick(0.1)
	var notes := 0
	for uid in sp.state.units:
		if str(sp.state.units[uid]["def"]) == "enemy.note":
			notes += 1
	check(notes > 0, "notes ring around it")
	sp.bosses.tick(0.1)
	var h0 := float(u["hp"])
	sp.creatures.hurt(-1, b, 100.0, "test")
	check(h0 - float(u["hp"]) < 50.0, "shielded while the notes stand")
	sp.creatures.hurt(-1, b, 99999.0, "test")
	sp.bosses.tick(0.1)
	var left := 0
	for uid in sp.state.units:
		if str(sp.state.units[uid]["def"]) == "enemy.note":
			left += 1
	eq(left, 0, "the notes shatter with it")
	check((sp.state.story["queue"] as Array).has("scene.guardian"), "the truth scene waits")
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.poll()
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 20:
		sp.story.advance()
		guard += 1
	var mem: int = c.memory
	sp.story.choose("gentle")
	eq(str(c.decisions["A3"]), "gentle", "A3 saved")
	check(c.memory > mem, "memory for the gentle way")
	check(c.flags.has("aurelia_knows"), "she knows")
	sp.free()
