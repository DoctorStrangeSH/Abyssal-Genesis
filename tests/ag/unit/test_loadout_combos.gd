extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const Debrief = preload("res://scripts/ag/ui/wave_debrief.gd")


func _target(run, uid: int, enemy: int) -> Dictionary:
	var unit: Dictionary = run.state.units[uid]
	unit["target_kind"] = "unit"
	unit["target"] = enemy
	return unit


func _evolve(run, uid: int, form: String, at: Vector2i) -> void:
	for n in 2:
		var food: int = run.creatures.spawn_enemy("enemy.offshoot", at)
		run.creatures.hurt(uid, food, 1000.0, "test kill")
	check(run.creatures.choose_evolution(uid, form), "form was earned through real kills")


func test_fire_rune_and_swift_charm_change_an_evolved_storm_build() -> void:
	var run = Run.new()
	run.start_run(451, "biome.catacombs")
	var gate := -1
	for id in run.state.organs:
		if str(run.state.organs[id]["def"]) == "organ.incubator":
			gate = int(id)
			break
	check(gate >= 0, "the running dungeon has a Summoning Gate")
	if gate < 0:
		run.free()
		return
	var at: Vector2i = run.creatures.spawn_cell_near(gate)
	var storm: int = run.creatures.spawn_creature("species.blood_tick", at)
	var striker: int = run.creatures.spawn_creature("species.bone_crawler", at)
	var ember: int = run.creatures.spawn_creature("species.blood_tick", at)
	var foes: Array[int] = []
	for n in 5:
		var enemy: int = run.creatures.spawn_enemy("enemy.knight", at)
		run.state.units[enemy]["pos"] = [float(at.x) + 0.3 + n * 0.75, float(at.y)]
		foes.append(enemy)
	var first: int = foes[0]
	var fourth: int = foes[3]
	var fifth: int = foes[4]
	var u := _target(run, storm, first)
	var hp4 := float(run.state.units[fourth]["hp"])
	var hp5 := float(run.state.units[fifth]["hp"])
	_evolve(run, storm, "form.storm_ooze", at)
	_evolve(run, ember, "form.ember_ooze", at)
	run.state.phase = "wave"
	run.state.wave_report = {"wave": run.state.wave}
	var fire: int = run.runes.add_rune("rune.fire", 1)
	check(run.runes.socket(fire, gate), "equip an actual Fire Rune on the Gate")
	run.state.units[striker]["gate"] = gate
	run.runes.refresh_auras()
	run.state.trig_budget = 20
	run.creatures._strike_unit(striker, first)
	check(float(run.state.units[first].get("burn_t", 0.0)) > 0.0, "a rune-powered ally really ignites the selected target")
	run.state.items.append("item.swift_charm")
	check(run.creatures.equip(run.state.items.size() - 1, storm), "one gear slot buys a shorter recharge")
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u), "evolved Storm can capitalize on burning target")
	check(float(run.state.units[fourth]["hp"]) < hp4, "fourth foe is actually hit")
	eq(float(run.state.units[fifth]["hp"]), hp5, "cannot hit a fifth foe even with the combo")
	check(is_equal_approx(float(u["skill_cd"]), 5.625), "equipment changes actual recharge from 7.5 to 5.625 s")
	check(not run.creatures.use_skill(u), "charm does not bypass ability recovery")
	eq(int(run.state.wave_report.get("build_combos", {}).get("storm_fire", 0)), 1, "debrief counts the landed extra jump")
	check(Debrief.lines(run.state.wave_report).has(Loc.t("Fire + Living Arc: %d extra jumps hit.") % 1), "debrief displays the synergy")
	check(run.creatures.unequip(storm, 0), "gear can be moved to another creature")
	run.state.units[first]["burn_t"] = 0.0
	run.state.units[first]["ember_t"] = 0.0
	run.state.units[foes[1]]["burn_t"] = 3.0
	u["skill_cd"] = 0.0
	hp4 = float(run.state.units[fourth]["hp"])
	check(run.creatures.use_skill(u), "regular Arc still works without gear")
	eq(float(u["skill_cd"]), 7.5, "moving the item restores normal recharge")
	eq(float(run.state.units[fourth]["hp"]), hp4, "fire on a later target cannot extend the chain")
	var flame := _target(run, ember, first)
	flame["skill_cd"] = 0.0
	check(run.creatures.use_skill(flame), "an Ember Ooze ignites the first foe without a rune")
	hp4 = float(run.state.units[fourth]["hp"])
	u["skill_cd"] = 0.0
	check(run.creatures.use_skill(u) and float(run.state.units[fourth]["hp"]) < hp4, "two different evolved allies can enable the same effect")
	eq(int(run.state.wave_report.get("build_combos", {}).get("storm_fire", 0)), 2, "independent setup, same bounded payoff")
	run.free()


func test_creature_card_exposes_live_gear_recharge_and_effective_runes() -> void:
	var game := preload("res://scenes/ag/sandbox.tscn").instantiate()
	tree.current_scene.add_child(game)
	var run = game.sp
	var core: int = run.organs.heart_uid()
	var at: Vector2i = run.creatures.spawn_cell_near(core)
	var uid: int = run.creatures.spawn_creature("species.blood_tick", at)
	_evolve(run, uid, "form.storm_ooze", at)
	var fire: int = run.runes.add_rune("rune.fire", 1)
	check(run.runes.socket(fire, core), "real aura from the Core")
	run.runes.refresh_auras()
	game.roster_selected = uid
	game._refresh_creature_card()
	var overview: Node = game.roster_sections["overview"]
	check(_has_label(overview, Loc.t("Ability recharge: %.2f sec") % 7.5), "the overview shows unmodified cooldown")
	check(_has_label(overview, Loc.t("Active runes from Gate or nearby aura: %s") % (Loc.t("Fire") + " 1")), "actual rune is visible on the creature")
	run.state.items.append("item.swift_charm")
	check(run.creatures.equip(run.state.items.size() - 1, uid), "put gear on the selected creature")
	game._refresh_creature_card()
	overview = game.roster_sections["overview"]
	check(_has_label(overview, Loc.t("Ability recharge: %.2f sec") % 5.625), "equipment updates the same card")
	run.runes.unsocket(fire)
	run.runes.refresh_auras()
	game._refresh_creature_card()
	overview = game.roster_sections["overview"]
	check(not _has_label(overview, Loc.t("Active runes from Gate or nearby aura: %s") % (Loc.t("Fire") + " 1")), "removed rune is not shown as active")
	game.free()


func _has_label(parent: Node, expected: String) -> bool:
	for label in parent.find_children("*", "Label", true, false):
		if label.text == expected:
			return true
	return false
