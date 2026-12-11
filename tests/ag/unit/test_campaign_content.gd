extends "res://tests/ag/unit_case.gd"
## Catalog check: use production unlocks and story selection; don't conflate fixtures with a full campaign.

const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Menu = preload("res://scripts/ag/ui/ag_menu.gd")
const Rules = preload("res://scripts/ag/story/narrative_rules.gd")
const Sprout = preload("res://scripts/ag/run/sprout.gd")


func test_biome_routes_pass_the_menu_unlocks() -> void:
	var all_opened := {}
	var grouped := {}
	for approach in ["biome.fungal", "biome.mines"]:
		var menu := Menu.new()
		menu.campaign = Campaign.new()
		menu.campaign.flags["gated"] = true
		eq(menu.unlocked_biomes(), ["biome.catacombs"], "only the first biome appears on a new profile")
		# Stand in for a victory between checks: the campaign bot covers combat.
		for id in ["biome.catacombs", "biome.roots", approach, "biome.labs", "biome.crystal", "biome.nerve", "biome.drill", "biome.core"]:
			check(menu.unlocked_biomes().has(id), id + " is selectable after the previous victory")
			all_opened[id] = true
			menu.campaign.rooted.append(id)
			if id == "biome.labs":
				check(menu.unlocked_biomes().has("biome.ash"), "Ash Depths opens after the labs")
				check(menu.unlocked_biomes().has("biome.crystal"), "Ash Depths is not mandatory for the next act")
				all_opened["biome.ash"] = true
		menu.free()
	for id in Defs.BIOMES:
		var b: Dictionary = Defs.BIOMES[id]
		var act := int(b["act"])
		grouped[act] = int(grouped.get(act, 0)) + 1
		check(Defs.BOSSES.has(str(b["boss_id"])) and not str(b["rule"]).is_empty(), id + " has a registered main boss and biome rule")
	eq(grouped, {1: 2, 2: 2, 3: 2, 4: 2, 5: 2}, "five acts with two biome entries each")
	eq(all_opened.size(), Defs.BIOMES.size(), "registered biomes are reachable in the normal menu graph")


func test_all_endings_have_distinct_playable_outcomes_and_persist() -> void:
	var after_texts := {}
	for ending in Rules.ENDINGS:
		# A qualifying fixture deliberately enables all six choices. Real decision
		# routes are tested separately; this covers what happens after choosing.
		var c := Campaign.new()
		c.flags["prologue"] = true
		c.flags["core_arrive"] = true
		for data in [["A3", "gentle"], ["E1", "spare"], ["E2", "archive"], ["Z3", "door"], ["V1", "accept"], ["V3", "body"]]:
			check(c.decide(data[0], data[1]), "apply valid choice " + str(data))
		c.minds_archived = 3
		c.minds_to_zero = 1
		var sp := Sprout.new()
		sp.start_run(51, "biome.core", c)
		sp.state.phase = "won"
		sp.story.queue("scene.finale")
		sp.story.poll()
		for i in 12:
			if sp.story.at_choice():
				break
			sp.story.advance()
		if sp.story.choose(ending):
			var after: Array = sp.story.current_lines()
			check(not after.is_empty(), ending + " has actual aftermath dialogue")
			after_texts[str(after)] = true
			sp.story.skip()
			sp.story.poll()
			eq(str(sp.state.story["current"].get("id", "")), "scene.year_later", ending + " leads into its year-later scene")
			var lines: Array = sp.story.current_lines()
			check(lines.any(func(line): return line.get("if") == "END=" + ending),
				ending + " displays its own epilogue, not just shared lines")
			sp.story.skip()
			check(sp.state.story["played"].has("scene.year_later"), "the epilogue finishes")
			var restored = Campaign.from_dict(c.to_dict())
			eq(restored.canon_ending, ending, "canon ending survives serialization")
			eq(restored.endings_seen, [ending], "Book of Outcomes keeps the result")
		else:
			check(false, ending + " must be selectable for this qualifying profile")
		sp.free()
	eq(after_texts.size(), Rules.ENDINGS.size(), "six distinct aftermaths")
