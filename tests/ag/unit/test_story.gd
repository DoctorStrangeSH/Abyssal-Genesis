extends "res://tests/ag/unit_case.gd"
## Stage 10: narrative rules parity with tools/narrative_check.py, SceneScheduler limits, decisions saved.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Rules = preload("res://scripts/ag/story/narrative_rules.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Story = preload("res://scripts/ag/data/story.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int = 4, c = null):
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.catacombs", c)
	return sp


## Every combination of decisions gives the same totals as the Python script (NARR-02, NARR-04).
func test_rules_match_narrative_check() -> void:
	var f := FileAccess.open("res://tests/ag/data/narrative_counts.json", FileAccess.READ)
	check(f != null, "counts file (python3 tools/narrative_check.py --json tests/ag/data/narrative_counts.json)")
	if f == null:
		return
	var want: Dictionary = JSON.parse_string(f.get_as_text())
	var keys: Array = Rules.KEYS.keys()
	var sizes: Array = []
	for k in keys:
		sizes.append((Rules.KEYS[k] as Array).size())
	var idx: Array = []
	idx.resize(keys.size())
	idx.fill(0)
	var total := 0
	var reach := {}
	var options := {}
	var states := {"aurelia": {}, "zero": {}, "form": {}, "voss": {}, "archon_exposed": {}}
	var min_opts := 99
	var bad := 0
	while true:
		var d := {}
		for i in keys.size():
			d[keys[i]] = Rules.KEYS[keys[i]][idx[i]]
		if not (d["A5"] == "kill" and not (d["A3"] == "hide" or (d["A1"] == "use" and d["A2"] == "hide"))):
			total += 1
			var e: Array = Rules.available_endings(d)
			for x in e:
				reach[x] = int(reach.get(x, 0)) + 1
			options[str(e.size())] = int(options.get(str(e.size()), 0)) + 1
			min_opts = mini(min_opts, e.size())
			var z := Rules.zero_state(d)
			var a := Rules.aurelia_state(d)
			for pair in [["aurelia", a], ["zero", z], ["form", Rules.zero_form(d)], ["voss", Rules.voss_state(d)],
					["archon_exposed", "True" if Rules.archon_exposed(d) else "False"]]:
				states[pair[0]][pair[1]] = int(states[pair[0]].get(pair[1], 0)) + 1
			if (e.has("second_heart") and z == "rival") or (e.has("lullaby") and a == "dead"):
				bad += 1
		var j := keys.size() - 1
		while j >= 0:
			idx[j] += 1
			if idx[j] < sizes[j]:
				break
			idx[j] = 0
			j -= 1
		if j < 0:
			break
	eq(total, int(want["total"]), "number of playthroughs")
	for x in Rules.ENDINGS:
		eq(int(reach.get(x, 0)), int(want["endings"][x]), "ending " + x)
	for n in want["options"]:
		eq(int(options.get(n, 0)), int(want["options"][n]), "%s endings offered" % n)
	for group in want["states"]:
		for st in want["states"][group]:
			eq(int(states[group].get(st, 0)), int(want["states"][group][st]), "%s=%s" % [group, st])
	check(min_opts >= 2, "always at least two endings")
	eq(bad, 0, "invariants")
	for name in want["archetypes"]:
		var a: Dictionary = want["archetypes"][name]
		eq(Rules.available_endings(a["decisions"]), a["endings"], "archetype " + name)


## Prologue plays at the first run, sets Act I, and stops time while it is on screen.
func test_prologue_then_act_one() -> void:
	var c = Campaign.new()
	var sp = _run(4, c)
	eq(Rules.menu_stage(c), "prologue", "stage before the prologue")
	sp.story.poll()
	check(sp.story.active(), "prologue starts in the first reward")
	eq(str(sp.state.story["current"]["id"]), "scene.prologue", "prologue")
	check(sp.state.time_stopped(), "a scene stops time")
	var n := 0
	while sp.story.active() and n < 20:
		sp.story.advance()
		n += 1
	eq(n, (Story.SCENES["scene.prologue"]["lines"] as Array).size(), "every line shown once")
	eq(c.act, 1, "Act I after the prologue")
	eq(Rules.menu_stage(c), "act1", "stage after")
	sp.free()
	var sp2 = _run(5, c)
	sp2.story.poll()
	check(not sp2.story.active(), "no prologue the second time")
	sp2.free()


## No more than two major scenes per sprout; mandatory ones still play (NARR-03).
func test_major_limit_and_mandatory() -> void:
	var c = Campaign.new()
	c.act = 1
	c.flags["prologue"] = true
	var sp = _run(6, c)
	sp.state.phase = "prep"
	sp.state.story["majors"] = 2
	sp.story.queue("scene.ren_version")
	sp.story.poll()
	check(not sp.story.active(), "a third major scene waits")
	sp.story.queue("scene.burned")
	sp.story.poll()
	check(sp.story.active(), "mandatory scene plays over the limit")
	eq(str(sp.state.story["current"]["id"]), "scene.burned", "the mandatory one")
	sp.free()


## Scenes wait while the boss lives or the Core is under attack.
func test_waits_for_calm() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = _run(7, c)
	sp.state.phase = "wave"
	sp.story.queue("scene.ren_version")
	sp.story.poll()
	check(not sp.story.active(), "not during a wave")
	sp.state.phase = "prep"
	sp.state.alerts[sp.organs.heart_uid()] = 3.0
	sp.story.poll()
	check(not sp.story.active(), "not while the Core is attacked")
	sp.state.alerts.erase(sp.organs.heart_uid())
	sp.story.poll()
	check(sp.story.active(), "plays when calm")
	sp.free()


func _to_choice(sp) -> void:
	var n := 0
	while sp.story.active() and not sp.story.at_choice() and n < 30:
		sp.story.advance()
		n += 1


## Z1 at the wall: decision written once, deeds remembered, consequences visible.
func test_aurelia_wall_decisions() -> void:
	for option in ["let_speak", "silence"]:
		var c = Campaign.new()
		c.flags["prologue"] = true
		var sp = _run(8, c)
		sp.invasions.choose(-1)
		# a few structures near the Core so "silence" has something to hurt
		for def_id in ["organ.incubator", "organ.stomach"]:
			for y in sp.state.grid.h:
				var placed := false
				for x in sp.state.grid.w:
					if sp.organs.can_place(def_id, Vector2i(x, y))["ok"] and sp.organs.place(def_id, Vector2i(x, y)) >= 0:
						placed = true
						break
				if placed:
					break
		sp.state.wave = int(Defs.STORY["aurelia_after_wave"])
		sp.state.phase = "prep"
		var before: int = (sp.state.next_wave["queue"] as Array).size()
		var hp_before := 0.0
		for uid in sp.story._nearest_structures(2):
			hp_before += float(sp.state.organs[uid]["hp"])
		sp.story.tick(0.1)
		check(sp.story.active(), "Aurelia comes to the wall")
		eq(str(sp.state.story["current"]["id"]), "scene.aurelia_wall", "the wall scene")
		_to_choice(sp)
		check(sp.story.at_choice(), "waits for the choice")
		sp.story.advance()
		check(sp.story.at_choice(), "cannot skip a choice")
		check(sp.story.choose(option), "choose " + option)
		eq(str(c.decisions["Z1"]), option, "decision saved")
		check(not c.decide("Z1", "silence" if option == "let_speak" else "let_speak"), "written once")
		if option == "let_speak":
			eq((sp.state.next_wave["queue"] as Array).size(), before + 2, "two more pilgrims")
			eq(str(c.last_deeds("ren")[0]["deed"]), "let_me_speak", "Ren remembers")
		else:
			var hp_after := 0.0
			for uid in sp.story._nearest_structures(2):
				hp_after += float(sp.state.organs[uid]["hp"])
			check(hp_after < hp_before, "structures hurt")
			eq(str(c.last_deeds("ren")[0]["deed"]), "silenced_me", "Ren remembers")
		while sp.story.active():
			sp.story.advance()
		var back = Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
		eq(str(back.decisions["Z1"]), option, "survives the campaign save")
		sp.story.tick(0.1)
		check(not sp.story.active(), "never twice")
		sp.free()


## The boss's mind becomes the Kassian scene (E2); the end of the sprout roots the biome.
func test_kassian_and_rooting() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = _run(9, c)
	sp.invasions.choose(-1)
	var cell: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))[0]
	var b: int = sp.bosses.spawn("boss.iron_executioner", cell)
	var minds_before: int = sp.state.minds.size()
	sp.creatures.hurt(-1, b, 99999.0, "test")
	sp.step()
	eq(sp.state.minds.size(), minds_before, "no ordinary mind for the boss")
	check((sp.state.story["queue"] as Array).has("scene.kassian") or sp.story.active(), "Kassian scene queued")
	sp.state.phase = "won"
	var ess: float = sp.economy.amount("resource.biomass")
	sp.story.tick(0.0)
	eq(str(sp.state.story["current"]["id"]), "scene.kassian", "Kassian first")
	_to_choice(sp)
	sp.story.choose("digest")
	check(sp.economy.amount("resource.biomass") > ess, "absorbing gives essence")
	while sp.story.active():
		sp.story.advance()
	sp.story.tick(0.0)
	eq(str(sp.state.story["current"]["id"]), "scene.rooted", "rooting scene")
	eq(c.sprouts_rooted, 1, "rooted")
	check(c.rooted.has("biome.catacombs"), "biome rooted")
	var lines: Array = sp.story.current_lines()
	var ren_lines := 0
	for l in lines:
		if str(l["who"]) == "ren":
			ren_lines += 1
	eq(ren_lines, 1, "one Ren line for the Z1 state")
	sp.free()


## A scene survives a mid-run save.
func test_scene_survives_save() -> void:
	var c = Campaign.new()
	var sp = _run(10, c)
	sp.story.poll()
	sp.story.advance()
	var text: String = sp.state.pack()
	var loaded = Sprout.unpack(text)
	var sp2 = SproutRoot.new()
	sp2.resume(loaded, c)
	check(sp2.story.active(), "scene still open")
	eq(int(sp2.state.story["current"]["i"]), 1, "same line")
	eq(sp2.story.current_line(), sp.story.current_line(), "same text")
	sp.free()
	sp2.free()


## Whispers: once per campaign and not more often than every 20 s.
func test_whispers() -> void:
	var c = Campaign.new()
	var sp = _run(11, c)
	sp.state.fx.emit("wave_started", -1, 1.0)
	eq(str(sp.story.whisper_text().get("id", "")), "whisper.first_wave", "first wave whisper")
	sp.state.fx.emit("rune_socketed", -1, 0.0)
	eq(str(sp.story.whisper_text().get("id", "")), "whisper.first_wave", "too soon for another")
	check(not c.flags.has("whisper.first_rune"), "the rune whisper is still unheard")
	sp.state.tick += 201
	sp.state.fx.emit("rune_socketed", -1, 0.0)
	eq(str(sp.story.whisper_text().get("id", "")), "whisper.first_rune", "after 20 s")
	sp.free()
