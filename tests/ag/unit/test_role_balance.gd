extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Expedition = preload("res://scripts/ag/run/expedition.gd")


func near(actual: float, expected: float, margin: float, label: String) -> void:
	check(absf(actual - expected) <= margin, "%s (got %s, expected %s)" % [label, actual, expected])


func _run_game():
	var run := Run.new()
	run.start(1271, "biome.catacombs", null, Expedition.new_state(1271))
	return run


func _unit(run, id: String) -> int:
	return run.creatures.spawn_creature(id, run.creatures.spawn_cell_near(run.organs.heart_uid()))


func _kill(run, uid: int) -> void:
	var enemy: int = run.creatures.spawn_enemy("enemy.pilgrim", run.state.grid.entrances[0])
	run.creatures._die(enemy, uid)


func test_trophies_plateau_but_finisher_and_experience_remain() -> void:
	var run = _run_game()
	var id := _unit(run, "species.devourer")
	var u: Dictionary = run.state.units[id]
	for i in 12:
		_kill(run, id)
	eq(run.creatures.trophy_hp(u), 30.0, "six credited kills cap permanent growth independently of level")
	eq(int(u["xp"]), 36, "progression still counts all twelve kills")
	u["hp"] = 20.0
	var hp: float = u["max_hp"]
	_kill(run, id)
	near(u["max_hp"], hp, 0.001, "a veteran kill does not expand the health pool")
	near(u["hp"], 25.0, 0.001, "a veteran still heals after a kill")
	var loaded = State.unpack(run.state.pack())
	var restored: Dictionary = loaded.units[id]
	eq(run.creatures.trophy_hp(restored), 30.0, "save keeps the trophy cap")
	run.state.phase = "won"
	var next = Expedition.prepare_leg(run, -1, "resource.biomass")
	check(next != null and next.units.has(id) and is_equal_approx(float(next.units[id]["gorge"]), 30.0), "the Rift keeps the same tally")
	run.free()


func test_old_trophies_keep_existing_stats_without_growing_again() -> void:
	var run = _run_game()
	var id := _unit(run, "species.devourer")
	var u: Dictionary = run.state.units[id]
	u["kills"] = 12
	u["xp"] = 36
	u["level"] = 5
	u["bonus_hp"] = 100.0
	u.erase("gorge")
	run.genetics.recompute_unit(u)
	var h := float(u["max_hp"])
	_kill(run, id)
	near(u["max_hp"], h, 0.001, "an older save retains gear, quirks and legacy trophy HP")
	eq(run.creatures.trophy_hp(u), 30.0, "no new trophy allowance on an older veteran")
	run.free()


func test_wisp_uses_real_healing_to_progress_once_per_wave_and_across_reload() -> void:
	var run = _run_game()
	var wisp := _unit(run, "species.lymphatic")
	var golem := _unit(run, "species.bone_crawler")
	var w: Dictionary = run.state.units[wisp]
	var g: Dictionary = run.state.units[golem]
	g["hp"] = 20.0
	run.state.phase = "prep"
	run.creatures._heal_with_credit(w, g, 30.0)
	eq(int(w["xp"]), 0, "preparation healing does not feed XP")
	run.state.phase = "wave"
	run.state.wave = 1
	run.state.wave_report = {"wave": 1}
	g["hp"] = float(g["max_hp"]) - 4.0
	run.creatures._heal_with_credit(w, g, 80.0)
	near(run.state.wave_report["wisp_practice"][str(wisp)], 4.0, 0.001, "only useful HP earned, never overheal")
	run.creatures._heal_with_credit(w, g, 80.0)
	eq(int(w["xp"]), 0, "healing someone at full HP does not earn XP")
	run.resume(State.unpack(run.state.pack()))
	w = run.state.units[wisp]
	g = run.state.units[golem]
	g["hp"] = 20.0
	run.creatures._heal_with_credit(w, g, 60.0)
	eq(int(w["xp"]), 3, "saved partial healing adds up to the wave reward")
	g["hp"] = 20.0
	run.creatures._heal_with_credit(w, g, 60.0)
	eq(int(w["xp"]), 3, "no farming more XP in the same wave")
	run.state.wave = 2
	run.state.wave_report = {"wave": 2}
	g["hp"] = 20.0
	run.creatures._heal_with_credit(w, g, 60.0)
	eq(int(w["xp"]), 6, "a second wave unlocks the existing evolution without a killing blow")
	check(run.creatures.choose_evolution(wisp, "form.vigil_wisp"), "Wisp support role can reach a real evolution")
	run.free()


func test_wisp_automatic_skill_awards_shared_healing_not_self_heal() -> void:
	var run = _run_game()
	var wisp := _unit(run, "species.lymphatic")
	var golem := _unit(run, "species.bone_crawler")
	var slime := _unit(run, "species.blood_tick")
	var w: Dictionary = run.state.units[wisp]
	var g: Dictionary = run.state.units[golem]
	var s: Dictionary = run.state.units[slime]
	for ally in [g, s]:
		ally["pos"] = w["pos"].duplicate()
		ally["hp"] = float(ally["max_hp"]) - 20.0
	run.state.phase = "wave"
	run.state.wave = 1
	run.state.wave_report = {"wave": 1}
	w["skill_cd"] = 0.0
	check(run.creatures.use_skill(w), "ordinary Soul Mend casts on two injured allies")
	eq(int(w["xp"]), 3, "the caster progresses from group healing")
	run.free()
