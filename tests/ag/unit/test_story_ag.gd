extends "res://tests/ag/unit_case.gd"
## A1 (Aurelia's expedition), A2 (the refinery), Z2 (the voice of the Abyss) are played in Acts II-III.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Rules = preload("res://scripts/ag/story/narrative_rules.gd")


func _run(biome: String, c = null, seed_value: int = 9):
	if c == null:
		c = Campaign.new()
		for f in ["prologue", "mines_arrive", "fungal_arrive", "labs_arrive", "ash_arrive", "ren_version"]:
			c.flags[f] = true
		var done := {"Z1": "let_speak", "V1": "refuse", "IV": "refuse", "V2": "abandon", "E1": "spare"}
		for d in done:
			c.decisions[d] = done[d]
	var sp = SproutRoot.new()
	sp.start_run(seed_value, biome, c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _scene_after(sp, wave: int) -> String:
	sp.state.wave = wave
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.tick(0.1)
	var n := 0
	while sp.story.active() and not sp.story.at_choice() and n < 30:
		sp.story.advance()
		n += 1
	return str(sp.state.story["current"].get("id", ""))


func test_the_expedition_in_act_two() -> void:
	for option in ["spare", "use"]:
		var sp = _run("biome.mines")
		var c = sp.campaign
		eq(_scene_after(sp, int(Defs.STORY["expedition_after_wave"])), "scene.expedition", "Aurelia's expedition")
		var before: int = (sp.state.next_wave.get("queue", []) as Array).size()
		var mem: int = c.memory
		check(sp.story.choose(option), option)
		eq(str(c.decisions["A1"]), option, "A1 saved")
		if option == "spare":
			eq(c.memory, mem + int(Defs.STORY["a1_spare_memory"]), "+memory")
		else:
			check((sp.state.next_wave.get("queue", []) as Array).size() < before or before < 3, "a third of the wave chases the bait")
		sp.free()


func test_the_refinery_and_the_voice_in_act_three() -> void:
	var sp = _run("biome.ash")
	var c = sp.campaign
	eq(_scene_after(sp, int(Defs.STORY["refinery_after_wave"])), "scene.refinery", "the refinery")
	check(sp.story.choose("hide"), "hide it")
	while sp.story.active():
		sp.story.advance()
	eq(_scene_after(sp, int(Defs.STORY["voice_after_wave"])), "scene.voice", "the Abyss chooses a voice")
	var own: Dictionary = {}
	for ch in sp.story.choices():
		if str(ch["option"]) == "own":
			own = ch
	check(bool(own.get("locked", false)), "a voice of its own needs kept minds")
	check(not sp.story.choose("own"), "refused while locked")
	check(sp.story.choose("ren"), "Ren's voice")
	eq(str(c.decisions["Z2"]), "ren", "Z2 saved")
	check(int(sp.state.mods.get("zero_voice_hp", 0)) > 0, "Zero grows stronger")
	sp.free()
	var sp2 = _run("biome.labs", c)
	check(int(sp2.state.mods.get("zero_voice_hp", 0)) > 0, "and stays so in the next sprout")
	sp2.free()


func test_own_voice_opens_with_kept_minds() -> void:
	var sp = _run("biome.labs")
	var c = sp.campaign
	c.decisions["A2"] = "show"
	c.minds_archived = int(Defs.STORY["z2_own_minds"])
	eq(_scene_after(sp, int(Defs.STORY["voice_after_wave"])), "scene.voice", "the voice scene")
	check(sp.story.choose("own"), "a voice of its own")
	eq(int(sp.state.mods.get("own_voice", 0)), 1, "commands cost less")
	sp.free()
