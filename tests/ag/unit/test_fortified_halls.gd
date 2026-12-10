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
