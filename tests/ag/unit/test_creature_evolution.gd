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
