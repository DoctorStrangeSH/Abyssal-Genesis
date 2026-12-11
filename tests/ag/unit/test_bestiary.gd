extends "res://tests/ag/unit_case.gd"
## Design 6.9: Bestiary ranks bought with memory after a line's kills; the memory a run leaves behind.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_a_rank_needs_kills_and_memory() -> void:
	var c = Campaign.new()
	c.memory = 100
	check(not c.can_rank("species.devourer")["ok"], "no kills yet")
	c.line_kills["species.devourer"] = 4
	check(c.buy_rank("species.devourer"), "rank I")
	eq(c.rank_of("species.devourer"), 1, "rank kept")
	eq(c.memory, 100 - int(Defs.BESTIARY["ranks"][0]["cost"]), "paid")
	check(not c.can_rank("species.devourer")["ok"], "rank II needs more kills")
	var back = Campaign.from_dict(c.to_dict())
	eq(back.rank_of("species.devourer"), 1, "saved")
	eq(int(back.line_kills["species.devourer"]), 4, "kills saved")


func test_ranks_make_the_line_stronger() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var plain = SproutRoot.new()
	plain.start_run(9, "biome.catacombs", c)
	c.bestiary["species.devourer"] = 3
	var ranked = SproutRoot.new()
	ranked.start_run(9, "biome.catacombs", c)
	eq(int(ranked.state.mods.get("best.species.devourer", 0)), 3, "rank reaches the run")
	var u := {"def": "species.devourer", "team": "abyss", "hp": 1.0, "max_hp": 1.0, "uid": 1}
	var v := u.duplicate(true)
	plain.genetics.recompute_unit(u)
	ranked.genetics.recompute_unit(v)
	check(float(v["max_hp"]) > float(u["max_hp"]) * 1.1, "more health")
	check(float(v["atk"]) > float(u["atk"]) * 1.1, "more attack")
	check(ranked.creatures.awakened(v), "awakened")
	check(ranked.creatures.skill_cd_mult(v) < plain.creatures.skill_cd_mult(u), "ability recharges faster")
	plain.free()
	ranked.free()


func test_tasks_and_bosses_add_memory() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(9, "biome.catacombs", c)
	sp.state.stats["waves_cleared"] = 2
	sp.state.stats["tasks_done"] = 3
	sp.state.stats["bosses_slain"] = 1
	sp.state.line_kills["species.devourer"] = 5
	sp.story._end_sprout(true)
	var parts: Array = sp.state.story["memory_parts"]
	eq(int(parts[2]), 3, "tasks remembered")
	eq(int(parts[3]), 2, "boss remembered")
	eq(int(c.line_kills["species.devourer"]), 5, "kills go to the Bestiary")
	sp.free()


func test_bestiary_keeps_counting_after_a_line_evolves() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(9, "biome.catacombs", c)
	var line := "species.blood_tick"
	for _i in int(Defs.BRANCHES["kills"]):
		sp.creatures._count_line_kill(line)
	check(sp.creatures.branch_ready().has(line), "the six kills unlock the branch")
	var form: String = Defs.BRANCHES["options"].keys()[0]
	check(sp.creatures.choose_branch(line, form), "the player chooses the line branch")
	for _i in 11:
		sp.creatures._count_line_kill(line)
	check(not sp.creatures.branch_ready().has(line), "counting remains active without offering another branch")
	sp.story._end_sprout(false)
	eq(int(c.line_kills[line]), int(Defs.BRANCHES["kills"]) + 11, "later kills count for the Bestiary")
	sp.free()
