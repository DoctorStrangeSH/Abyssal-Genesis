extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_xp_belongs_to_the_survivor_who_lands_the_final_blow() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var killer: int = run.creatures.spawn_creature("species.blood_tick", at)
	var other: int = run.creatures.spawn_creature("species.blood_tick", at)
	var target: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
	check(killer >= 0 and other >= 0 and target >= 0, "spawn actual combatants")
	if killer < 0 or other < 0 or target < 0:
		run.free()
		return
	var before := int(run.state.units[killer]["xp"])
	run.creatures.hurt(other, target, 1, "early hit")
	run.creatures.hurt(killer, target, 1000, "finishing hit")
	run.creatures.hurt(killer, target, 1000, "already dead")
	eq(int(run.state.units[killer]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "distinct finishing kill pays once")
	eq(int(run.state.units[killer]["kills"]), 1, "one individual kill counted")
	eq(int(run.state.units[other]["xp"]), 0, "an earlier attacker of the same species receives nothing")
	eq(int(run.state.line_kills.get("species.blood_tick", 0)), 1, "line progress remains independent")
	var stray: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
	run.creatures.hurt(-1, stray, 1000, "ownerless hazard", "fire", "species.blood_tick")
	eq(int(run.state.units[killer]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "definition alone cannot grant XP")
	var copy = State.unpack(run.state.pack())
	eq(int(copy.units[killer]["xp"]), int(run.state.units[killer]["xp"]), "XP survives saving the run")
	eq(int(copy.units[other]["xp"]), 0, "same-species progress stays separate after reload")
	run.free()


func test_ember_and_frost_are_personal_exclusive_and_have_distinct_combat() -> void:
	var run = Run.new()
	run.start(451)
	var at: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var a: int = run.creatures.spawn_creature("species.blood_tick", at)
	var b: int = run.creatures.spawn_creature("species.blood_tick", at)
	var victim: int = run.creatures.spawn_enemy("enemy.knight", at)
	var neighbour: int = run.creatures.spawn_enemy("enemy.knight", at)
	check(a >= 0 and b >= 0 and victim >= 0 and neighbour >= 0, "spawn actual combatants")
	if a < 0 or b < 0 or victim < 0 or neighbour < 0:
		run.free()
		return
	check(not run.creatures.choose_evolution(a, "form.ember_ooze"), "newly summoned Ooze is not eligible")
	for uid in [a, b]:
		for kill in 2:
			var e: int = run.creatures.spawn_enemy("enemy.pilgrim", at)
			run.creatures.hurt(uid, e, 1000, "test kill")
	check(run.creatures.choose_evolution(a, "form.ember_ooze"), "two kills unlock Ember")
	eq(str(run.state.units[b].get("evolution", "")), "", "choosing a form does not evolve the whole line")
	check(not run.creatures.choose_evolution(a, "form.frost_ooze"), "the first choice is permanent")
	check(run.creatures.choose_evolution(b, "form.frost_ooze"), "sibling takes the other form")
	var saved = State.unpack(run.state.pack())
	eq(str(saved.units[a]["evolution"]), "form.ember_ooze", "form saves alongside XP")
	for uid in [a,b]:
		run.state.units[uid]["target"] = victim
		run.state.units[uid]["target_kind"] = "unit"
		run.creatures._timers(run.state.units[uid], 4.1)  # initial cooldown is not reset by evolving
	check(run.creatures.use_skill(run.state.units[a]), "Ember casts on its actual target")
	check(float(run.state.units[neighbour].get("ember_t", 0.0)) > 0.0, "nearby foe burns too")
	check(run.creatures.use_skill(run.state.units[b]), "Frost casts independently")
	check(float(run.state.units[victim]["slow_t"]) > 0.0 and float(run.state.units[victim]["stun_t"]) == 0.0, "Frost slows instead of stunning")
	check(not run.creatures.use_skill(run.state.units[b]), "cooldown prevents a permanent lock")
	var before := int(run.state.units[a]["xp"])
	run.state.units[neighbour]["hp"] = 0.1
	run.creatures._timers(run.state.units[neighbour], 0.5)
	check(not run.state.units.has(neighbour), "a burn tick can deliver a final blow")
	eq(int(run.state.units[a]["xp"]), before + int(Defs.GROWTH["xp_per_kill"]), "burn XP goes to its actual owner")
	run.free()
