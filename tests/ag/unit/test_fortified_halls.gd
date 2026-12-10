extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const POST := "organ.guard_post"


func _place(sp, hall: int) -> int:
	var r: Rect2i = sp.state.grid.rooms[hall]
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in range(r.position.x + 1, r.end.x - 1):
			var c := Vector2i(x, y)
			if not sp.organs.can_place(POST, c)["ok"]:
				continue
			var uid: int = sp.organs.place_joined(POST, c)
			if uid >= 0:
				return uid
	return -1


func _strike(sp, enemy: int, ally: int) -> float:
	var u: Dictionary = sp.state.units[ally]
	u["hp"] = u["max_hp"]
	sp.creatures._strike_unit(enemy, ally)
	return float(u["max_hp"]) - float(u["hp"])


func test_linked_upgraded_post_protects_only_its_assigned_defenders() -> void:
	for seed_value in [1271, 41839, 73101]:
		var sp = Run.new()
		sp.start_run(seed_value, "biome.mines")
		var g = sp.state.grid
		var hall: int = (g.heart_room + 1) % g.rooms.size()
		sp.state.phase = "prep"
		sp.economy.apply("resource.biomass", 300.0, "test budget")
		sp.economy.apply("resource.ore", 65.0, "test budget")
		var post := _place(sp, hall)
		check(post >= 0, "a real connected post fits in the front hall")
		if post < 0:
			sp.free()
			continue
		var site: Vector2i = g.room_center(hall)
		var ally: int = sp.creatures.spawn_creature("species.bone_crawler", site)
		var enemy: int = sp.creatures.spawn_enemy("enemy.knight", site)
		check(ally >= 0 and enemy >= 0 and sp.creatures.assign(ally, hall), "defender assigned locally")
		if ally < 0 or enemy < 0:
			sp.free()
			continue
		var base := _strike(sp, enemy, ally)
		check(base > 0.0, "live combat consumes health")
		check(sp.organs.upgrade(post), "ore buys level II")
		eq(sp.halls.fortification_level(hall), 2, "one active level II post")
		check(is_equal_approx(_strike(sp, enemy, ally), base * 0.82), "18% less strike damage at level II")
		check(sp.organs.upgrade(post), "ore buys level III")
		eq(sp.economy.amount("resource.ore"), 0.0, "both upgrades charged 65 ore")
		check(is_equal_approx(_strike(sp, enemy, ally), base * 0.70), "30% less strike damage at level III")
		sp.economy.apply("resource.biomass", 300.0, "test budget")
		sp.economy.apply("resource.ore", 20.0, "test budget")
		var extra := _place(sp, hall)
		check(extra >= 0 and sp.organs.upgrade(extra), "a second post can reach level II")
		check(is_equal_approx(_strike(sp, enemy, ally), base * 0.70), "posts do not stack")
		eq(sp.halls.fortification_level(g.heart_room), 1, "the Core hall cannot gain protection")
		sp.state.organs[post]["lull_t"] = 1.0
		eq(sp.halls.fortification_level(hall), 2, "suppression falls back to remaining active post")
		sp.state.organs[post]["lull_t"] = 0.0
		sp.organs.destroy(extra)
		sp.state.organs[post]["connected"] = false
		check(is_equal_approx(_strike(sp, enemy, ally), base), "no damage reduction when the post is disconnected")
		sp.state.organs[post]["connected"] = true
		sp.creatures.unassign(ally)
		var atk: Dictionary = sp.state.units[enemy]
		var def: Dictionary = sp.state.units[ally]
		eq(sp.creatures._outpost_strike_mult(atk, def), 1.0, "a creature passing through is not a local garrison")
		sp.free()


func test_core_shot_does_not_scale_like_a_turret_in_late_acts() -> void:
	for b in ["biome.catacombs", "biome.mines", "biome.ash", "biome.crystal", "biome.core"]:
		var sp = Run.new()
		sp.start_run(1271, b)
		var core: int = sp.organs.heart_uid()
		var base: float = sp.economy.turret_damage(core)
		var late: bool = int(Defs.BIOMES[b]["act"]) > 1
		var target := base * (1.125 if late else 1.5)
		check(is_equal_approx(sp.economy.turret_damage(core, 2), target), b + " preview uses real damage multiplier")
		sp.economy.apply("resource.biomass", 300.0, "test budget")
		sp.economy.apply("resource.ore", 65.0, "test budget")
		var hp: float = sp.state.organs[core]["max_hp"]
		check(sp.organs.upgrade(core), b + " upgrade works")
		check(is_equal_approx(sp.economy.turret_damage(core), target), b + " applied damage matches preview")
		check(is_equal_approx(float(sp.state.organs[core]["max_hp"]), hp * 1.4), b + " Core still gains full structural health")
		check(sp.organs.upgrade(core), b + " top tier works")
		check(is_equal_approx(sp.economy.turret_damage(core), base * (1.25 if late else 2.0)), b + " top tier damage")
		sp.free()


func _finish_invader(sp, ally: int, cell: Vector2i, boss := false) -> void:
	var enemy: int = sp.creatures.spawn_enemy("enemy.sentinel", cell)
	if enemy < 0:
		check(false, "combat fixture can create an invader")
		return
	sp.state.units[enemy]["boss"] = boss
	sp.creatures.hurt(ally, enemy, 1000.0, "test kill")
	check(not sp.state.units.has(enemy), "real damage resolves an invader death")


func test_salvage_requires_an_active_forward_post_and_a_manual_local_kill() -> void:
	var sp := Run.new()
	sp.start(1271, "biome.mines", null, {"version": 1, "act": 1})
	var s = sp.state
	s.phase = "prep"
	s.wave = 1
	var rear: int = s.grid.heart_room
	var hall: int = (rear + 1) % s.grid.rooms.size()
	sp.economy.apply("resource.biomass", 300.0, "test budget")
	sp.economy.apply("resource.ore", 20.0, "test budget")
	var post := _place(sp, hall)
	check(post >= 0, "paid guard post fits in the forward hall")
	if post < 0:
		sp.free()
		return
	var here: Vector2i = s.grid.room_center(hall)
	var there: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var ally: int = sp.creatures.spawn_creature("species.bone_crawler", here)
	check(ally >= 0 and sp.creatures.assign(ally, hall)["ok"], "real manual assignment")
	if ally < 0:
		sp.free()
		return
	s.phase = "wave"
	s.wave_report = {"wave": 1}
	_finish_invader(sp, ally, here)
	eq(sp.economy.amount("resource.ore"), 20.0, "level I gives no salvage")
	check(sp.organs.upgrade(post), "upgrade through normal resource payment")
	_finish_invader(sp, -1, here)
	_finish_invader(sp, ally, there)
	sp.creatures.unassign(ally)
	check(sp.creatures.assign(ally, hall, false)["ok"], "automatic assignment works")
	_finish_invader(sp, ally, here)
	check(sp.creatures.assign(ally, hall)["ok"], "same-hall confirmation makes it manual again")
	_finish_invader(sp, ally, here, true)
	s.organs[post]["lull_t"] = 1.0
	_finish_invader(sp, ally, here)
	s.organs[post]["lull_t"] = 0.0
	s.organs[post]["connected"] = false
	_finish_invader(sp, ally, here)
	s.organs[post]["connected"] = true
	eq(sp.economy.amount("resource.ore"), 0.0, "no salvage from traps, a different hall, auto-assignment, a boss, or a broken post")
	for i in 4:
		_finish_invader(sp, ally, here)
	eq(sp.economy.amount("resource.ore"), 6.0, "four eligible kills are capped at three awards")
	var debrief := preload("res://scripts/ag/ui/wave_debrief.gd")
	check(debrief.lines(s.wave_report).any(func(line): return line.contains(debrief.outpost_line(s.wave_report))),
		"the reward screen reads actual deposits")
	var state := preload("res://scripts/ag/run/sprout_state.gd")
	var copy := Run.new()
	copy.resume(state.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))))
	_finish_invader(copy, ally, here)
	eq(copy.economy.amount("resource.ore"), 6.0, "save and reload cannot reset the wave limit")
	s.wave += 1
	s.wave_report = {"wave": s.wave}
	_finish_invader(sp, ally, here)
	eq(sp.economy.amount("resource.ore"), 8.0, "next dawn gets a fresh limit")
	s.expedition["act"] = 0
	_finish_invader(sp, ally, here)
	eq(sp.economy.amount("resource.ore"), 8.0, "opening act is unchanged")
	s.expedition["act"] = 1
	var cap: float = sp.economy.cap("resource.ore")
	sp.economy.apply("resource.ore", cap - 1.0 - sp.economy.amount("resource.ore"), "test mining stock")
	_finish_invader(sp, ally, here)
	eq(sp.economy.amount("resource.ore"), cap, "only stock actually deposited is counted")
	eq(float(s.wave_report["spoils"]["outpost_ore"]), 3.0, "one free slot adds one, not two")
	copy.free()
	sp.free()


func test_salvage_hint_is_local_and_names_the_wave_limit() -> void:
	var game := preload("res://scenes/ag/sandbox.tscn").instantiate()
	tree.current_scene.add_child(game)
	var sp = game.sp
	var s = sp.state
	s.phase = "prep"
	s.expedition = {"version": 1, "act": 1}
	var hall: int = (s.grid.heart_room + 1) % s.grid.rooms.size()
	sp.economy.apply("resource.biomass", 300.0, "test budget")
	sp.economy.apply("resource.ore", 20.0, "test budget")
	var post := _place(sp, hall)
	check(post >= 0 and sp.organs.upgrade(post), "connected level II post in a real HUD")
	var manual := Loc.t("Outpost salvage: assign a fighter manually to earn ore here.")
	check(game.view.hall_route_brief(hall).contains(manual), "empty hall names the missing manual order")
	check(not game.view.hall_route_brief(s.grid.heart_room).contains(manual), "the Core does not advertise an outpost bonus")
	var outside: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", outside)
	check(sp.creatures.assign(uid, hall, false)["ok"], "automatic assignment succeeds")
	check(game.view.hall_route_brief(hall).contains(manual), "automatic fighter is not mislabelled as ready")
	check(sp.creatures.assign(uid, hall)["ok"], "manual assignment to the same hall is permitted")
	var walking := Loc.t("Outpost salvage: fighters on their way (%d assigned).") % 1
	check(game.view.hall_route_brief(hall).contains(walking), "assignment is distinct from arriving")
	var site: Vector2i = s.grid.room_center(hall)
	s.units[uid]["pos"] = [float(site.x), float(site.y)]
	var ready := Loc.t("Outpost: %d/%d fighters in place · +%d ore per local finish (max %d per wave).") % [1, 1, 2, 6]
	check(game.view.hall_route_brief(hall).contains(ready), "ready forecast shows actual deployment and limit")
	s.organs[post]["connected"] = false
	check(game.view.hall_route_brief(hall).contains(Loc.t("Outpost idle: reconnect or power the upgraded Guard Post.")), "disconnection invalidates ready immediately")
	game.free()
