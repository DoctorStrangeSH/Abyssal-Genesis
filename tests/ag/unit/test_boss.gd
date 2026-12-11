extends "res://tests/ag/unit_case.gd"

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

const BOSS := "boss.iron_executioner"


func _sprout(seed_value: int = 2):
	var sp = SproutRoot.new()
	sp.start(seed_value)
	sp.economy.apply("resource.biomass", 300.0, "Test")
	sp.economy.apply("resource.genome", 120.0, "Test")
	return sp


func _near_core(sp) -> Array:
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))


func _place_linked(sp, def_id: String) -> int:
	var g = sp.state.grid
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if sp.organs.can_place(def_id, c)["ok"]:
				for fc in sp.organs.footprint_cells(def_id, c):
					for n in g.neighbors(fc):
						if sp.state.network.has(n):
							return sp.organs.place(def_id, c)
	return -1


func test_phases_follow_health() -> void:
	var sp = _sprout(3)
	var b: int = sp.bosses.spawn(BOSS, _near_core(sp)[0])
	check(b >= 0, "spawned")
	sp.step()
	eq(int(sp.state.units[b]["phase"]), 1, "phase 1")
	sp.state.units[b]["hp"] = 1200.0 * 0.6
	sp.step()
	eq(int(sp.state.units[b]["phase"]), 2, "phase 2 below 66%")
	sp.state.units[b]["hp"] = 1200.0 * 0.3
	sp.step()
	eq(int(sp.state.units[b]["phase"]), 3, "phase 3 below 33%")
	eq(float(sp.state.units[b]["armor"]), 2.0, "the helmet is off: weak armour")
	check(float(sp.state.units[b]["rune_atk"]) > 1.4, "fury")
	sp.free()


func test_brand_is_telegraphed_then_burns() -> void:
	var sp = _sprout(4)
	var b: int = sp.bosses.spawn(BOSS, _near_core(sp)[0])
	sp.state.units[b]["speed"] = 0.0      # keep him in place
	sp.state.units[b]["atk"] = 0.0        # only the brand hurts
	var warned := [-1]
	var hit := [-1]
	sp.state.fx.connect(func(k, t, _a):
		if k == "brand_warn" and warned[0] < 0:
			warned[0] = sp.state.tick
		if k == "brand_hit" and hit[0] < 0:
			hit[0] = sp.state.tick)
	for i in 120:
		sp.step()
	check(warned[0] >= 0, "a structure was marked")
	check(hit[0] >= 0, "and burned")
	eq(hit[0] - warned[0], 20, "exactly 2 s of warning")
	sp.free()


func test_dampening_silences_runes_but_not_rune_ward() -> void:
	var sp = _sprout(5)
	var c: Array = _near_core(sp)
	var hu: int = sp.organs.heart_uid()
	sp.runes.socket(sp.runes.add_rune("rune.might"), hu)
	var plain: int = sp.creatures.spawn_creature("species.devourer", c[0])
	var warded: int = sp.creatures.spawn_creature("species.bone_crawler", c[1])
	sp.genetics.mutate("species.bone_crawler", "mutation.nerve_insulation")
	sp.step()
	check((sp.state.units[plain]["runes"] as Dictionary).has("rune.might"), "runes before")
	var b: int = sp.bosses.spawn(BOSS, c[2])
	sp.state.units[b]["speed"] = 0.0
	sp.state.units[b]["hp"] = 1200.0 * 0.6
	sp.step()
	sp.step()
	check((sp.state.units[plain]["runes"] as Dictionary).is_empty(), "silenced next to him")
	check(bool(sp.state.units[plain]["dampened"]), "marked as dampened")
	check((sp.state.units[warded]["runes"] as Dictionary).has("rune.might"), "Rune Ward keeps the runes")
	sp.free()


func test_unhelmed_swings_hit_neighbours() -> void:
	var sp = _sprout(6)
	var c: Array = _near_core(sp)
	var a1: int = sp.creatures.spawn_creature("species.bone_crawler", c[0])
	var a2: int = sp.creatures.spawn_creature("species.bone_crawler", c[0])
	var b: int = sp.bosses.spawn(BOSS, c[0])
	sp.state.units[b]["hp"] = 200.0
	sp.step()
	var hp2: float = float(sp.state.units[a2]["hp"])
	sp.creatures._strike_unit(b, a1)
	check(float(sp.state.units[a2]["hp"]) < hp2, "the furious swing hits the neighbour too")
	sp.free()


func test_boss_wave_is_last_and_wins_the_run() -> void:
	var sp = SproutRoot.new()
	sp.start_run(7)
	sp.invasions.choose(0)
	eq(sp.invasions.total_waves(), 7, "6 waves + the boss")
	sp.state.wave = 6
	sp.invasions._plan_next()
	eq(str(sp.state.next_wave.get("boss", "")), BOSS, "the 7th wave brings the Executioner")
	var q: Array = sp.state.next_wave["queue"]
	eq(str(q[q.size() - 1]["enemy"]), BOSS, "after his escort")
	sp.state.phase = "prep"
	sp.invasions.start_wave()
	for chunk in 80:
		for i in 10:
			sp.step()
		for uid in sp.creatures.team_units("order"):
			sp.state.units[uid]["hp"] = 0.0
		if sp.state.phase != "wave":
			break
	eq(sp.state.phase, "won", "the sprout takes root when he falls")
	eq(int(sp.state.stats.get("bosses_slain", 0)), 1, "slain")
	sp.free()


func test_boss_fight_saved_and_replayed() -> void:
	var a = _sprout(8)
	var c: Array = _near_core(a)
	for i in 4:
		a.creatures.spawn_creature("species.devourer", c[i])
	a.bosses.spawn(BOSS, a.state.grid.entrances[0])
	for i in 150:
		a.step()
	var b = SproutRoot.new()
	b.resume(Sprout.unpack(a.state.pack()))
	for i in 300:
		a.step()
		b.step()
	eq(b.state.state_hash(), a.state.state_hash(), "identical")
	a.free()
	b.free()
