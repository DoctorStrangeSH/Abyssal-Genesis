extends "res://tests/ag/unit_case.gd"
## Design 5.1 (building clarity): a structure far from the Core's network gets its channel carved on placement;
## a structure standing apart can be joined later with one button.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")


func _run():
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 400.0, "test")
	sp.economy.apply("resource.energy", 100.0, "test")
	return sp


## A free floor cell some distance from the network, with a floor path to it.
func _far_cell(sp) -> Vector2i:
	var g = sp.state.grid
	var best := Vector2i(-1, -1)
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if not sp.organs.can_place("organ.mana_crystal", c)["ok"]:
				continue
			var dist: int = absi(c.x - hc.x) + absi(c.y - hc.y)
			if dist >= 8 and dist <= 14:
				var info: Dictionary = sp.organs.join_info("organ.mana_crystal", c)
				if bool(info["reachable"]) and not bool(info["joined"]):
					return c
	return best


func test_a_far_structure_is_joined_by_the_channel_carved_with_it() -> void:
	var sp = _run()
	var c := _far_cell(sp)
	check(c.x >= 0, "there is a far cell")
	var info: Dictionary = sp.organs.join_info("organ.mana_crystal", c)
	check((info["route"] as Array).size() > 0, "it needs a channel")
	var uid: int = sp.organs.place_joined("organ.mana_crystal", c)
	check(uid >= 0, "placed")
	check(bool(sp.state.organs[uid]["connected"]), "and joined to the Core at once")
	sp.free()


func test_a_structure_standing_apart_can_be_joined_later() -> void:
	var sp = _run()
	var c := _far_cell(sp)
	var uid: int = sp.organs.place("organ.mana_crystal", c)
	check(uid >= 0 and not bool(sp.state.organs[uid]["connected"]), "plain placement leaves it apart")
	check(sp.organs.join_structure(uid), "one button carves the channel")
	check(bool(sp.state.organs[uid]["connected"]), "now it works")
	sp.free()


func test_next_to_the_network_needs_no_channel() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var joined := false
	for d in [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, -1), Vector2i(0, 2)]:
		var c: Vector2i = hc + d
		if sp.organs.can_place("organ.mana_crystal", c)["ok"]:
			var info: Dictionary = sp.organs.join_info("organ.mana_crystal", c)
			joined = bool(info["joined"]) and (info["route"] as Array).is_empty()
			break
	check(joined, "a cell beside the Core is already on the network")
	sp.free()
