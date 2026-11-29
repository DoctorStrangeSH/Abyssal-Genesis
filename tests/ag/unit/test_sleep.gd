extends "res://tests/ag/unit_case.gd"
## Stage 11: memory earned by a sprout, gifts of the Sleep, the summary lines, the campaign save.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const ArchiveText = preload("res://scripts/ag/ui/archive_text.gd")


func test_memory_from_waves_and_rooting() -> void:
	for won in [true, false]:
		var c = Campaign.new()
		c.flags["prologue"] = true
		var sp = SproutRoot.new()
		sp.start_run(3, "biome.catacombs", c)
		sp.invasions.choose(-1)
		sp.state.stats["waves_cleared"] = 5
		sp.state.phase = "won" if won else "lost"
		sp.story.tick(0.0)
		var want := 5 * int(Defs.SLEEP["memory_per_wave"]) + (int(Defs.SLEEP["memory_rooted"]) if won else 0)
		eq(c.memory, want, "memory for %s" % ("rooting" if won else "a burned sprout"))
		eq(int(sp.state.story["memory"]), want, "shown in the summary")
		sp.story.tick(0.0)
		eq(c.memory, want, "counted once")
		sp.free()


func test_buying_gifts() -> void:
	var c = Campaign.new()
	check(not c.buy_gift("sleep.deep_roots"), "no memory, no gift")
	c.memory = 10
	check(c.buy_gift("sleep.deep_roots"), "buy")
	eq(c.memory, 10 - int(Defs.SLEEP["gifts"]["sleep.deep_roots"]["cost"]), "memory spent")
	check(c.buy_gift("sleep.deep_roots"), "second level")
	check(not c.buy_gift("sleep.deep_roots"), "max level")
	eq(str(c.can_buy_gift("sleep.deep_roots")["reason"]), "Already at its fullest.", "reason")
	var back = Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	eq(back.gift_level("sleep.deep_roots"), 2, "gifts saved")
	eq(back.memory, c.memory, "memory saved")


## Every gift visibly changes how the next sprout opens.
func test_gifts_apply_to_the_next_sprout() -> void:
	var base = SproutRoot.new()
	base.start_run(12, "biome.catacombs", Campaign.new())
	var c = Campaign.new()
	for id in Defs.SLEEP["gifts"]:
		c.gifts[id] = int(Defs.SLEEP["gifts"][id]["max"])
	var sp = SproutRoot.new()
	sp.start_run(12, "biome.catacombs", c)
	check(sp.economy.amount("resource.biomass") > base.economy.amount("resource.biomass"), "Deep Roots: more essence")
	eq((sp.state.reward["options"] as Array).size(), (base.state.reward["options"] as Array).size() + 1, "Wider Dreams: one more rune")
	for o in sp.state.reward["options"]:
		eq(int(o["level"]), 2, "Remembered Rune: level II")
	var h: Dictionary = sp.state.organs[sp.organs.heart_uid()]
	var hb: Dictionary = base.state.organs[base.organs.heart_uid()]
	check(float(h["max_hp"]) > float(hb["max_hp"]) * 1.4, "Thick Crystal: stronger Core")
	sp.genetics.recompute_organ(sp.organs.heart_uid())
	check(float(sp.state.organs[sp.organs.heart_uid()]["max_hp"]) > float(hb["max_hp"]) * 1.4, "survives a recompute")
	check(sp.creatures.zero_uid() >= 0, "Ren Wakes Early: Zero is here")
	check(base.creatures.zero_uid() < 0, "not without the gift")
	var text: String = sp.state.pack()
	var loaded = load("res://scripts/ag/run/sprout_state.gd").unpack(text)
	eq(int(loaded.mods.get("reward_extra", 0)), 1, "gifts survive a mid-run save")
	sp.free()
	base.free()


func test_sleep_lines() -> void:
	var c = Campaign.new()
	c.decisions = {"Z1": "silence"}
	var first: Array = ArchiveText.sleep_lines(c, true)
	eq(first.size(), 2, "result line + one decision line")
	var again: Array = ArchiveText.sleep_lines(c, false)
	eq(again.size(), 1, "the decision line is told once")
