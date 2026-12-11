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


func test_equipment_heals_flat_hp_but_renewal_still_scales_with_health() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var u: Dictionary = sp.state.units[uid]
	sp.state.items = ["item.healing_moss", "item.moss_heart", "item.archon_halo"]
	# Every item obeys its own description independently, even when it also raises maximum HP.
	for rate in [0.8, 2.0, 2.0]:
		check(sp.creatures.equip(0, uid), "equip the next healing item")
		u["hp"] = 5.0
		sp.creatures._timers(u, 1.0)
		var restored := float(u["hp"]) - 5.0
		check(is_equal_approx(restored, rate), "restored %.1f HP in one second; expected %.1f" % [restored, rate])
		sp.creatures.unequip(uid, 0)
	u["quirks"] = ["quirk.mending"]
	u["mutations"] = ["mutation.regenerative_tissue"]
	sp.state.branches[str(u["def"])] = "branch.swift"
	sp.genetics.recompute_unit(u)
	u["hp"] = 5.0
	sp.creatures._timers(u, 1.0)
	check(is_equal_approx(float(u["hp"]), 6.0 + float(u["max_hp"]) * 0.02), "quirk's flat HP stacks with both native percentage sources")
	sp.free()


func test_legacy_equipment_regeneration_is_split_when_resuming() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var u: Dictionary = sp.state.units[uid]
	u["items"] = ["item.healing_moss", "item.archon_halo"]
	u["quirks"] = ["quirk.mending"]
	u["mutations"] = ["mutation.regenerative_tissue"]
	sp.genetics.recompute_unit(u)
	u["hp"] = 11.0
	var max_hp := float(u["max_hp"])
	u["regen"] = 3.81
	u.erase("regen_flat")
	var saved = Sprout.unpack(sp.state.pack())
	var restored = SproutRoot.new()
	restored.resume(saved, sp.campaign)
	var veteran: Dictionary = restored.state.units[uid]
	eq(veteran["items"], ["item.healing_moss", "item.archon_halo"], "existing loot stays equipped")
	eq(float(veteran["hp"]), 11.0, "wounds are unchanged when loading")
	eq(float(veteran["max_hp"]), max_hp, "max HP bonus is unchanged")
	check(is_equal_approx(float(veteran.get("regen_flat", -1.0)), 3.8) and is_equal_approx(float(veteran["regen"]), 0.01), "old data separates flat from fraction")
	restored.creatures._timers(veteran, 1.0)
	check(is_equal_approx(float(veteran["hp"]), 14.8 + max_hp * 0.01), "the first real tick after resume uses the corrected rate")
	var restarted = SproutRoot.new()
	restarted.resume(Sprout.unpack(restored.state.pack()), sp.campaign)
	check(is_equal_approx(float(restarted.state.units[uid]["regen"]), 0.01), "loading again does not apply the conversion twice")
	restarted.free()
	restored.free()
	sp.free()


func test_equipment_preview_is_read_only_and_matches_the_real_loadout() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var u: Dictionary = sp.state.units[uid]
	u["rune_atk"] = 1.15
	u["rune_speed"] = 1.2
	sp.state.items = ["item.executioner_axe", "item.swift_charm"]
	var compare: Dictionary = sp.creatures.preview_equipment(uid, "item.executioner_axe")
	check(not compare.is_empty(), "a free slot has a preview")
	var before: Dictionary = compare["before"]
	var after: Dictionary = compare["after"]
	check(after["attack"] > before["attack"] and after["speed"] < before["speed"], "the axe has a meaningful tradeoff")
	eq(sp.state.items, ["item.executioner_axe", "item.swift_charm"], "the bag is untouched")
	eq(u.get("items", []), [], "nothing equipped by looking")
	check(sp.creatures.equip(0, uid), "equip the previewed weapon")
	eq(sp.creatures._equipment_stats(u), after, "weapon preview includes existing rune multipliers")
	check(sp.creatures.choose_evolution(uid, "form.rampart_golem") == false, "an unearned ability is still locked")
	u["xp"] = 20
	check(sp.creatures.choose_evolution(uid, "form.rampart_golem"), "real evolved ability is available")
	compare = sp.creatures.preview_equipment(uid, "item.swift_charm")
	check(is_equal_approx(float(compare["after"]["recharge"]), float(compare["before"]["recharge"]) * 0.75), "shows real cooldown of the evolved skill")
	check(sp.creatures.equip(0, uid), "equip the charm")
	eq(sp.creatures._equipment_stats(u), compare["after"], "cooldown preview matches the equipped result")
	eq(sp.creatures.preview_equipment(uid, "item.healing_moss"), {}, "no silent replacement when both slots are full")
	sp.creatures.unequip(uid, 0)
	compare = sp.creatures.preview_equipment(uid, "item.healing_moss")
	check(is_equal_approx(float(compare["after"]["regen"]) - float(compare["before"]["regen"]), 0.8), "preview uses corrected flat healing")
	sp.free()
