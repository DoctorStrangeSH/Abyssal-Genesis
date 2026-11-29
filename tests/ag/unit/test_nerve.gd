extends "res://tests/ag/unit_case.gd"
## Act IV, Nerve Labyrinth: threads of memory, the Chorus seizing structures, naming the voices, echoes,
## the Chorus of Six Hundred and decisions V3, CH, Z3.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int, c = null):
	if c == null:
		c = Campaign.new()
		c.flags["prologue"] = true
		c.flags["nerve_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.nerve", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


## Builds a structure on a free cell next to a thread; returns its uid or -1.
func _build_by_thread(sp, def_id: String) -> int:
	for t in sp.chorus.threads():
		for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var q: Vector2i = t + d
			if sp.organs.can_place(def_id, q)["ok"]:
				return sp.organs.place(def_id, q)
	return -1


func _scene_to_choice(sp) -> void:
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.poll()
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 20:
		sp.story.advance()
		guard += 1


func test_map_has_threads_and_the_wall_of_names() -> void:
	var sp = _run(3)
	check(sp.chorus.threads().size() >= 10, "living threads")
	var names := 0
	for v in sp.state.grid.tissue:
		if v == Grid.T_NAMES:
			names += 1
	eq(names, 1, "one wall of names")
	var t: Vector2i = sp.chorus.threads()[0]
	check(not sp.organs.can_place("organ.nerve_node", t)["ok"], "nothing grows on a thread")
	check(sp.state.grid.walkable(t), "but it can be walked")
	sp.free()


func test_the_chorus_warns_then_seizes_a_structure_near_a_thread() -> void:
	var sp = _run(4)
	var o := _build_by_thread(sp, "organ.nerve_node")
	check(o >= 0, "a structure by a thread")
	sp.state.organs[o]["state"] = "normal"
	check(sp.chorus.candidates().has(o), "within the Chorus's reach")
	sp.state.phase = "wave"
	var seen := []
	sp.state.fx.connect(func(kind, _t, _a): seen.append(kind))
	for i in int(sp.chorus.period() * 10.0) + 2:
		sp.chorus.tick(0.1)
	check(seen.has("chorus_warn") and seen.has("seized"), "warning, then the seizure")
	check(seen.find("chorus_warn") < seen.find("seized"), "in that order")
	var held := -1
	for uid in sp.state.organs:
		if sp.chorus.is_seized(int(uid)):
			held = int(uid)
	check(held >= 0, "a structure is seized")
	check(not sp.economy.is_working(held), "a seized structure does not work")
	check(held != sp.organs.heart_uid(), "never the Core")
	for i in int(Defs.CHORUS["hold"] * 10.0) + 2:
		sp.chorus.tick(0.1)
	check(not sp.chorus.is_seized(held), "it lets go in time")
	sp.free()


func test_naming_frees_a_structure_for_mana() -> void:
	var sp = _run(5)
	var o := _build_by_thread(sp, "organ.nerve_node")
	sp.chorus.seize(o, 8.0)
	sp.economy.apply("resource.energy", 50.0, "test")
	var m0: float = sp.economy.amount("resource.energy")
	check(sp.chorus.name_voice(o), "named")
	check(not sp.chorus.is_seized(o), "freed")
	check(absf(m0 - sp.economy.amount("resource.energy") - float(Defs.CHORUS["name_cost"])) < 0.01, "naming costs mana")
	check(not sp.chorus.name_voice(o), "nothing to name any more")
	sp.free()


func test_threads_slow_invaders_but_not_our_creatures() -> void:
	var sp = _run(6)
	sp.state.phase = "wave"
	var t: Vector2i = sp.chorus.threads()[0]
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", t)
	var m: int = sp.creatures.spawn_creature("species.blood_tick", t)
	check(sp.chorus.speed_mult(sp.state.units[e]) < 1.0, "invaders are held back")
	eq(sp.chorus.speed_mult(sp.state.units[m]), 1.0, "our creatures walk freely")
	sp.free()


func test_an_echo_haunts_the_nearest_structure_when_it_fades() -> void:
	var sp = _run(7)
	sp.state.phase = "wave"
	var c := _near_core(sp)
	var o := -1
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if o < 0:
				o = sp.organs.place("organ.nerve_node", c + Vector2i(dx, dy))
	check(o >= 0, "a structure near the core")
	var e: int = sp.creatures.spawn_enemy("enemy.echo", sp.creatures.paths.stand_cells(sp.organs.cells_of(o))[0])
	sp.creatures.hurt(-1, e, 9999.0, "test")
	var any := false
	for uid in sp.state.organs:
		if sp.chorus.is_seized(int(uid)):
			any = true
	check(any, "the echo clings to a structure")
	sp.free()


func test_the_chorus_boss_feeds_on_seized_structures_and_leads_to_z3() -> void:
	var sp = _run(8)
	var c = sp.campaign
	sp.state.phase = "wave"
	var o := _build_by_thread(sp, "organ.nerve_node")
	var b: int = sp.bosses.spawn("boss.chorus", _near_core(sp))
	var u: Dictionary = sp.state.units[b]
	eq(float(u["max_hp"]), float(Defs.BOSSES["boss.chorus"]["stats"]["hp"]), "undecided: ordinary strength")
	u["hp"] = float(u["max_hp"]) * 0.2
	sp.bosses.tick(0.1)
	sp.chorus.seize(o, 30.0)
	var h0 := float(u["hp"])
	for i in 20:
		sp.bosses.tick(0.1)
	check(float(u["hp"]) > h0, "it heals while it holds a structure")
	sp.chorus.name_voice(o)
	sp.creatures.hurt(-1, b, 99999.0, "test")
	check((sp.state.story["queue"] as Array).has("scene.ren_truth"), "Ren's truth waits")
	_scene_to_choice(sp)
	var mem: int = c.memory
	sp.story.choose("door")
	eq(str(c.decisions["Z3"]), "door", "Z3 saved")
	check(c.flags.has("ren_knows"), "he knows")
	check(c.memory > mem, "memory for letting go")
	sp.free()


func test_voss_omega_and_the_chorus_decisions() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.flags["nerve_arrive"] = true
	var sp = _run(9, c)
	sp.state.wave = int(Defs.STORY["voss_omega_after_wave"])
	sp.state.phase = "prep"
	sp.story.tick(0.1)
	_scene_to_choice(sp)
	eq(str(sp.story.current_scene().get("decision", "")), "V3", "Voss-omega speaks")
	var g0: float = sp.economy.amount("resource.genome")
	sp.story.choose("erase")
	eq(str(c.decisions["V3"]), "erase", "V3 saved")
	check(sp.economy.amount("resource.genome") > g0, "shards from her interface")
	sp.story.skip()
	sp.state.wave = int(Defs.STORY["nora_after_wave"])
	sp.story.tick(0.1)
	_scene_to_choice(sp)
	eq(str(sp.story.current_scene().get("decision", "")), "CH", "Nora speaks for the Chorus")
	sp.story.choose("voice")
	sp.story.skip()
	check(sp.chorus.voiced(), "the Chorus has a voice")
	eq(sp.chorus.name_cost(), 0.0, "naming is free")
	check(sp.economy.net("resource.energy") < 1000.0, "economy still sane")
	var line := false
	for r in sp.economy.rates(1.0):
		if str(r["source"]) == "Voices of the Chorus":
			line = true
	check(line, "their voices draw mana")
	sp.free()
	# a later sprout of the labyrinth: the voice lasts, the boss is weaker
	var sp2 = _run(10, c)
	check(sp2.chorus.voiced(), "the voice lasts")
	sp2.state.phase = "wave"
	var b: int = sp2.bosses.spawn("boss.chorus", _near_core(sp2))
	check(float(sp2.state.units[b]["max_hp"]) < float(Defs.BOSSES["boss.chorus"]["stats"]["hp"]), "a named Chorus is weaker")
	sp2.free()
