extends "res://tests/ag/unit_case.gd"
## Design 5.5: a sprout takes a set of machines; the rest wait as blueprints among the rewards.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _campaign():
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.flags["gated"] = true
	c.sprouts = 5
	c.sprouts_rooted = 5
	c.rooted = ["biome.catacombs", "biome.roots"]
	return c


func test_the_set_leaves_the_rest_on_the_bench() -> void:
	var c = _campaign()
	check(c.loadout_choices().size() > c.loadout_slots(), "more machines than slots")
	c.loadout = ["organ.ore_drill", "organ.bone_turret"]
	var kit: Array = c.active_loadout()
	eq(kit.size(), c.loadout_slots(), "the set is filled up to the slots")
	check(kit.has("organ.ore_drill") and kit.has("organ.bone_turret"), "the chosen ones come first")
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c)
	var bench: Array = sp.state.mods["benched"]
	eq(bench.size(), c.loadout_choices().size() - c.loadout_slots(), "the rest is benched")
	for id in bench:
		check(not kit.has(id), "%s is not in the set" % id)
		check(not bool(sp.organs.can_place(id, sp.organs.cells_of(sp.organs.heart_uid())[0] + Vector2i(-1, 0))["ok"]), "%s cannot be built" % id)
	for id in Defs.LOADOUT["base"]:
		check(not bench.has(id), "the base kit is always at hand")
	sp.free()


func test_a_blueprint_brings_a_machine_back() -> void:
	var c = _campaign()
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	var bench: Array = (sp.state.mods["benched"] as Array).duplicate()
	check(not bench.is_empty(), "something on the bench")
	sp.state.wave = int(Defs.LOADOUT["blueprint_waves"][0])
	sp.state.phase = "wave"
	sp.invasions._offer_reward()
	var idx := -1
	var opts: Array = sp.state.reward["options"]
	for i in opts.size():
		if (opts[i] as Dictionary).has("blueprint"):
			idx = i
	check(idx >= 0, "a blueprint among the rewards")
	var id := str(opts[idx]["blueprint"])
	check(sp.invasions.choose(idx), "taken")
	check(not (sp.state.mods["benched"] as Array).has(id), "off the bench")
	check(not (sp.state.mods["closed"] as Array).has(id), "and open in this sprout")
	sp.free()


func test_old_campaigns_keep_everything() -> void:
	var c = Campaign.new()
	eq(c.loadout_choices().size(), 0, "no set for a campaign without gated progression")
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c)
	eq((sp.state.mods.get("benched", []) as Array).size(), 0, "nothing benched")
	sp.free()


func test_the_set_is_saved_with_the_campaign() -> void:
	var c = _campaign()
	c.loadout = ["organ.hunter_nest", "organ.ore_drill"]
	var back = Campaign.from_dict(c.to_dict())
	eq(back.loadout, c.loadout, "loadout saved")
