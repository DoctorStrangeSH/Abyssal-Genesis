extends "res://tests/ag/unit_case.gd"
## Design 6.3: creatures hold halls; a hall has room for a few; the Core's hall takes no Gates.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(17, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 200.0, "test")
	return sp


func _other_hall(sp) -> int:
	var g = sp.state.grid
	for ri in g.rooms.size():
		if ri != g.heart_room and sp.creatures.capacity(ri) >= 3:
			return ri
	return -1


func test_the_core_hall_takes_no_gates() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var refused := false
	for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var r: Dictionary = sp.organs.can_place("organ.incubator", hc + d)
		if not bool(r["ok"]) and str(r["reason"]).begins_with("Gates and nests"):
			refused = true
	check(refused, "no Gate beside the Core")
	eq(sp.creatures.capacity(sp.state.grid.heart_room), int(Defs.GARRISON["core"]), "few defenders fit by the Core")
	sp.free()


func test_a_hall_holds_only_so_many() -> void:
	var sp = _run()
	var ri := _other_hall(sp)
	check(ri >= 0, "another hall")
	var cap: int = sp.creatures.capacity(ri)
	var at: Vector2i = sp.state.grid.room_center(ri)
	var made: Array = []
	for i in cap + 1:
		made.append(sp.creatures.spawn_creature("species.bone_crawler", at))
	var placed := 0
	for uid in made:
		if bool(sp.creatures.assign(uid, ri)["ok"]):
			placed += 1
	eq(placed, cap, "the hall is full at its capacity")
	eq(sp.creatures.garrison(ri).size(), cap, "garrison counted")
	var last: int = made[made.size() - 1]
	check(int(sp.state.units[last].get("hall", -1)) != ri, "the last one stays out")
	sp.free()


func test_a_garrison_fights_only_in_its_hall() -> void:
	var sp = _run()
	var ri := _other_hall(sp)
	var at: Vector2i = sp.state.grid.room_center(ri)
	var guard: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	sp.creatures.assign(guard, ri)
	var far: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0] + Vector2i(1, 1)
	var foe: int = sp.creatures.spawn_enemy("enemy.pilgrim", sp.creatures.spawn_cell_near(sp.organs.heart_uid()))
	check(not sp.creatures.in_my_hall(sp.state.units[guard], sp.state.units[foe]), "an enemy in another hall is not its business")
	var near: int = sp.creatures.spawn_enemy("enemy.pilgrim", at)
	check(sp.creatures.in_my_hall(sp.state.units[guard], sp.state.units[near]), "an enemy in its hall is")
	sp.free()


func test_a_summoned_creature_joins_the_summoners_hall() -> void:
	var sp = _run()
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var spots: Array = []
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	var gate := -1
	for c in spots:
		gate = sp.organs.place_joined("organ.incubator", c)
		if gate >= 0:
			break
	check(gate >= 0, "a Gate outside the Core's hall")
	sp.economy.apply("resource.energy", 50.0, "test")
	check(sp.creatures.queue_breed(gate, "species.bone_crawler"), "summon")
	for i in 300:
		sp.creatures.tick(0.1)
	var born := -1
	for uid in sp.creatures.team_units("abyss"):
		if str(sp.state.units[uid]["def"]) == "species.bone_crawler":
			born = uid
	check(born >= 0, "born")
	eq(int(sp.state.units[born].get("hall", -1)), sp.creatures.hall_at(sp.organs.cells_of(gate)[0]), "holds the Gate's hall")
	sp.free()
