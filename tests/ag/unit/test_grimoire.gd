extends "res://tests/ag/unit_case.gd"
## Design 4.2 / 4.5: gradual opening in a gated campaign and the Grimoire.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_a_new_campaign_opens_step_by_step() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	check(not c.is_open("organ.nerve_node"), "no Tower at first")
	check(c.is_open("organ.incubator"), "the Gate is there")
	c.sprouts = 2
	check(not c.is_open("organ.nerve_node"), "lost runs open nothing (Design 6.1)")
	c.sprouts_rooted = 2
	check(c.is_open("organ.nerve_node"), "two won runs later")
	var old = Campaign.new()
	check(old.is_open("organ.nerve_node"), "an old campaign has everything")


func test_closed_things_are_refused_in_a_sprout() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c)
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var ok := false
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if sp.organs.can_place("organ.nerve_node", hc + Vector2i(dx, dy))["ok"]:
				ok = true
	check(not ok, "the Tower cannot be built yet")
	sp.free()


func test_the_grimoire_opens_early_and_costs_memory() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	c.memory = 22
	eq(c.grimoire_state("grim.nerve_node"), "can", "affordable")
	check(c.buy_grimoire("grim.nerve_node"), "bought")
	eq(c.memory, 22 - int(Defs.GRIMOIRE["grim.nerve_node"]["cost"]), "memory spent")
	check(c.is_open("organ.nerve_node"), "the Tower is open now")
	eq(c.grimoire_state("grim.nerve_node"), "bought", "marked")
	check(not c.buy_grimoire("grim.nerve_node"), "only once")


func test_grimoire_relics_stay_out_of_the_pool_until_bought() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	check(not c.relic_pool().has("relic.vein_compass"), "held back")
	check(c.relic_pool().has("relic.mana_spring"), "a basic relic")
	c.memory = 20
	c.buy_grimoire("grim.relics_halls")
	check(c.relic_pool().has("relic.vein_compass"), "in the pool now")
	var sp = SproutRoot.new()
	sp.start_run(6, "biome.catacombs", c)
	for i in 30:
		var r: String = sp.relics.roll()
		check(c.relic_pool().has(r), "only pool relics turn up")
	sp.free()


func test_the_first_sprout_of_a_new_campaign_is_a_gentle_tutorial() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c)
	eq(int(sp.state.mods.get("tutorial", 0)), 1, "the first sprout teaches")
	eq(sp.invasions.total_waves(), int(Defs.WAVES["tutorial_waves"]) + 1, "fewer waves, then the boss")
	sp.free()
	c.sprouts = 1
	var retry = SproutRoot.new()
	retry.start_run(5, "biome.catacombs", c)
	eq(int(retry.state.mods.get("tutorial", 0)), 1, "a loss does not drop the gentler first-root rules")
	check(retry.state.reward["options"][0].has("recipe"), "the starter pair remains available after a loss")
	retry.free()
	c.sprouts = 2
	c.sprouts_rooted = 1
	var sp2 = SproutRoot.new()
	sp2.start_run(5, "biome.catacombs", c)
	eq(int(sp2.state.mods.get("tutorial", 0)), 0, "the first victory unlocks the regular run")
	sp2.free()


func test_grimoire_purchases_survive_a_profile_reload() -> void:
	var c := Campaign.new()
	c.flags["gated"] = true
	c.memory = 40
	check(c.buy_grimoire("grim.relics_halls"), "purchase hall relics")
	check(c.buy_grimoire("grim.nerve_node"), "purchase the Resonance Tower")
	var data: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict(), "", true, true))
	data["unlocked"].append_array(["grim.removed", "relic.removed", "grim.relics_halls"])
	var loaded = Campaign.from_dict(data)
	eq(loaded.unlocked, c.unlocked, "valid unlocks stay, invented and duplicate IDs are filtered")
	eq(loaded.memory, c.memory, "memory after purchase is unchanged")
	eq(loaded.grimoire_state("grim.relics_halls"), "bought", "the relic purchase remains marked")
	check(not loaded.buy_grimoire("grim.relics_halls"), "the game cannot charge again for this purchase")
	check(loaded.relic_pool().has("relic.vein_compass"), "the purchased relic still drops")
	check(loaded.is_open("organ.nerve_node"), "a purchased machine is still unlocked")
