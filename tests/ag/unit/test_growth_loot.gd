extends "res://tests/ag/unit_case.gd"
## Design 6.5: creatures grow with kills; invaders drop things to wear.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(29, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.state.mods["no_quirks"] = 1
	return sp


func test_kills_level_a_creature_up() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var g: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var hp0 := float(sp.state.units[g]["max_hp"])
	for i in 12:
		var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", at)
		sp.creatures._die(e, g)
	check(int(sp.state.units[g]["level"]) >= 3, "a veteran after a dozen kills")
	check(float(sp.state.units[g]["max_hp"]) > hp0 * 1.15, "and tougher")
	sp.state.units[g]["level"] = 5
	check(sp.creatures.skill_cd_mult(sp.state.units[g]) < 1.0, "an elder recharges faster")
	sp.free()


func test_invaders_drop_things_to_wear() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var g: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	for i in 80:
		var e: int = sp.creatures.spawn_enemy("enemy.knight", at)
		sp.creatures._die(e, g)
	check(sp.state.items.size() >= 4, "knights drop loot (%d)" % sp.state.items.size())
	var hp0 := float(sp.state.units[g]["max_hp"])
	var atk0 := float(sp.state.units[g]["atk"])
	sp.state.items = ["item.iron_ring", "item.rusty_blade", "item.knight_sword"]
	check(sp.creatures.equip(0, g), "wear the ring")
	check(float(sp.state.units[g]["max_hp"]) > hp0, "tougher")
	check(sp.creatures.equip(0, g), "and the blade")
	check(float(sp.state.units[g]["atk"]) > atk0, "stronger")
	check(sp.creatures.equip(0, g), "a third thing replaces the oldest")
	eq((sp.state.units[g]["items"] as Array).size(), 2, "two slots")
	eq(sp.state.items, ["item.iron_ring"], "the ring went back to the bag")
	var back = Sprout.unpack(sp.state.pack())
	eq(back.items, ["item.iron_ring"], "the bag is saved")
	sp.creatures._die(g, -1)
	eq(sp.state.items.size(), 3, "a fallen creature leaves its things")
	sp.free()


func test_wave_report_separates_cauldron_bodies_from_equipment() -> void:
	var sp = _run()
	sp.invasions.start_wave()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var ally: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var pilgrim: int = sp.creatures.spawn_enemy("enemy.pilgrim", at)
	sp.creatures._die(pilgrim, ally)
	eq(int(sp.state.wave_report.get("spoils", {}).get("bodies", 0)), 1, "a dead invader leaves a body")
	var boss: int = sp.bosses.spawn("boss.iron_executioner", at)
	sp.creatures._die(boss, ally)
	check(not sp.state.wave_report.get("loot_items", {}).is_empty(), "equipment has a separate tally")
	var Debrief = preload("res://scripts/ag/ui/wave_debrief.gd")
	var lines: Array = Debrief.lines(sp.state.wave_report)
	check(str(lines.back()).contains(Loc.t("Bodies for the Soul Cauldron: %d").get_slice(":", 0)), "report explains where bodies go")
	check(str(lines.back()).contains("[U]"), "report names the equipment menu")
	sp.free()
