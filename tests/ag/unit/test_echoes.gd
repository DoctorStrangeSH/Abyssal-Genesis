extends "res://tests/ag/unit_case.gd"
## Echoes of Genesis: distortions by depth, the next depth opens on rooting, the Book of Outcomes keeps the canon.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _campaign():
	var c = Campaign.new()
	for f in ["prologue", "ren_version", "core_arrive"]:
		c.flags[f] = true
	c.flags["ending"] = "lullaby"
	c.endings_seen = ["lullaby"]
	c.canon_ending = "lullaby"
	c.decisions["END"] = "lullaby"
	return c


func test_distortions_add_up_by_depth() -> void:
	var c = _campaign()
	var plain = SproutRoot.new()
	plain.start_run(5, "biome.catacombs", c)
	var hp_plain := float(plain.state.organs[plain.organs.heart_uid()]["max_hp"])
	plain.free()
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c, 6)
	eq(int(sp.state.mods["echo"]), 6, "depth 6")
	eq(int(sp.state.mods.get("echo_budget_pct", 0)), 20, "the Order remembers")
	eq(int(sp.state.mods.get("echo_elites", 0)), 2, "knights of the echo")
	check(float(sp.state.organs[sp.organs.heart_uid()]["max_hp"]) < hp_plain, "a brittle Core")
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", sp.creatures.spawn_cell_near(sp.organs.heart_uid()))
	check(float(sp.state.units[e]["max_hp"]) > float(Defs.ENEMIES["enemy.pilgrim"]["stats"]["hp"]), "hardened pilgrims")
	var back = Sprout.unpack(sp.state.pack())
	eq(int(back.mods.get("echo", 0)), 6, "a saved echo stays an echo")
	sp.free()


func test_rooting_opens_the_next_depth() -> void:
	var c = _campaign()
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", c, 1)
	var mem: int = c.memory
	sp.story._end_sprout(true)
	eq(c.echo_depth_max, 1, "depth II opens")
	check(c.memory >= mem + int(Defs.ECHO["memory_per_depth"]), "extra memory")
	sp.free()


func test_an_echo_returns_to_the_heart_without_changing_the_canon() -> void:
	var c = _campaign()
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.core", c, 1)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.story.boss_fell("boss.archon")
	sp.state.story["current"] = {}
	check((sp.state.story["queue"] as Array).has("scene.finale"), "the finale again")
	sp.state.story["queue"] = ["scene.finale"]
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.poll()
	eq(str(sp.state.story["current"].get("id", "")), "scene.finale", "plays in the echo")
	var n := 0
	while not sp.story.at_choice() and n < 40:
		sp.story.advance()
		n += 1
	check(sp.story.choose("last_humanity"), "another ending")
	check(c.endings_seen.has("last_humanity"), "the Book of Outcomes marks it")
	eq(c.canon_ending, "lullaby", "the canon stays")
	eq(str(c.flags["ending"]), "lullaby", "the campaign's ending stays")
	sp.free()
