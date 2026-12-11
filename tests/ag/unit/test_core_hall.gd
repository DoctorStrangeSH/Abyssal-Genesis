extends "res://tests/ag/unit_case.gd"
## Design 5.3: the Core's hall holds only a few structures; strengthening also speeds up the Gate and the Altar.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


func _fill_core_hall(sp) -> int:
	var g = sp.state.grid
	var rect: Rect2i = g.rooms[g.heart_room]
	var placed := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if sp.organs.core_hall_count() >= sp.organs.core_hall_cap():
				return placed
			sp.economy.apply("resource.biomass", 40.0, "test")
			sp.economy.apply("resource.genome", 10.0, "test")
			if sp.organs.place("organ.nerve_node", Vector2i(x, y)) >= 0:
				placed += 1
	return placed


func test_the_core_hall_fills_up() -> void:
	var sp = _run()
	var before: int = sp.organs.core_hall_count()
	var placed := _fill_core_hall(sp)
	eq(placed + before, int(Defs.ECONOMY["core_hall_cap"]), "the hall takes its share")
	var g = sp.state.grid
	var rect: Rect2i = g.rooms[g.heart_room]
	var refused := false
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var ok: Dictionary = sp.organs.can_place("organ.nerve_node", Vector2i(x, y))
			if not bool(ok["ok"]) and str(ok["reason"]).begins_with("The Core's hall is full"):
				refused = true
	check(refused, "and then says it is full")
	sp.free()


func test_a_strengthened_gate_summons_faster() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var gate := -1
	var spots: Array = []
	for dy in range(-14, 15):   # Design 6.3: outside the Core's hall
		for dx in range(-14, 15):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	for c in spots:
		gate = sp.organs.place_joined("organ.incubator", c)
		if gate >= 0:
			break
	check(gate >= 0, "a Gate")
	eq(sp.economy.level_mult(gate), 1.0, "level 1")
	sp.economy.apply("resource.ore", 30.0, "test")
	check(sp.organs.upgrade(gate), "strengthened")
	check(sp.economy.level_mult(gate) > 1.0, "the Gate works faster")
	sp.free()


func test_a_structure_cannot_wall_off_a_passage() -> void:
	var sp = _run()
	var g = sp.state.grid
	var found := false
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			# a one-wide corridor cell: walls left and right, floor above and below
			if g.room[g.idx(c)] < 0 and g.walkable(c) and not g.is_entrance(c) and g.walkable(c + Vector2i(0, -1)) and g.walkable(c + Vector2i(0, 1)) \
					and not g.is_floor(c + Vector2i(-1, 0)) and not g.is_floor(c + Vector2i(1, 0)):
				var ok: Dictionary = sp.organs.can_place("organ.nerve_node", c)
				check(not bool(ok["ok"]) and str(ok["reason"]).begins_with("It would wall off"), "a corridor at %s stays open" % str(c))
				found = true
				break
		if found:
			break
	check(found, "this map has a one-wide corridor")
	sp.free()
