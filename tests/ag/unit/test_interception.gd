extends "res://tests/ag/unit_case.gd"

const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Run = preload("res://scripts/ag/run/sprout.gd")


func test_first_hall_per_route_and_no_post_in_core() -> void:
	var halls := {Vector2i(0, 0): -1, Vector2i(1, 0): 1, Vector2i(2, 0): 2, Vector2i(3, 0): 0, Vector2i(4, 0): 3}
	var hall_at := func(c): return halls.get(c, -1)
	var posts := View.interception_posts([
		[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
		[Vector2i(0, 0), Vector2i(1, 0)],
		[Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 0)],
		[Vector2i(0, 0), Vector2i(3, 0), Vector2i(4, 0)],
		[],
	], 0, hall_at)
	eq(posts, {1: true, 2: true}, "deduplicates posts and stops looking at the Core")


func test_route_preview_reacts_to_queue_changes_and_skips_boss_posts() -> void:
	var sp = Run.new()
	sp.start_run(71, "biome.catacombs")
	sp.state.phase = "prep"
	var view = View.new()
	view.sp = sp
	view._refresh_routes()
	check(not view._routes.is_empty(), "first wave has a preview")
	var gate: Vector2i = sp.state.grid.entrances[0]
	sp.state.next_wave["queue"] = [{"enemy": "enemy.scout", "cell": [gate.x, gate.y]}]
	view._refresh_routes()
	eq(view._routes.size(), 1, "one preview per distinct entrance")
	eq(view._routes[0][0], gate, "route begins at the queued entrance")
	var key: String = view._route_key
	var alternate := Vector2i(gate.x - 1 if gate.x > 0 else 1, gate.y)
	sp.state.next_wave["queue"][0]["cell"] = [alternate.x, alternate.y]
	view._refresh_routes()
	check(view._route_key != key, "same-day entrance change invalidates cache")
	eq(view._routes[0][0], alternate, "route is rebuilt even within the same wave")
	sp.state.next_wave["boss"] = "boss.test"
	view._route_posts[1] = true
	check(not view.is_interception_post(1), "no garrison suggestion before a boss rally")
	sp.state.next_wave["queue"] = []
	view._refresh_routes()
	check(view._routes.is_empty() and view._route_posts.is_empty(), "empty queue clears old recommendations")
	view.free()
	sp.free()


func test_route_coverage_counts_unique_halls_and_weights_each_entry() -> void:
	var a := Vector2i(1, 0)
	var b := Vector2i(2, 0)
	var junction := Vector2i(3, 0)
	var loop := Vector2i(4, 0)
	var core := Vector2i(5, 0)
	var halls := {a: 1, b: 2, junction: 3, loop: 1, core: 0}
	var counts := View.route_coverage([[a, junction, loop, core], [b, junction, core]], {a: 17, b: 6},
		func(c): return halls.get(c, -1))
	eq(counts[1], Vector2i(1, 17), "a path revisiting the same hall is counted once")
	eq(counts[2], Vector2i(1, 6), "secondary approach keeps its own count")
	eq(counts[3], Vector2i(2, 23), "a shared hall covers both approaches")
	eq(counts[0], Vector2i(2, 23), "both paths reach the Core")


func test_planning_brief_is_live_and_does_not_spoil_counts_without_scouting() -> void:
	var sp = Run.new()
	sp.start_run(71, "biome.catacombs")
	sp.state.phase = "prep"
	var g = sp.state.grid
	var heart := int(g.heart_room)
	var entry: Vector2i = g.entrances[0]
	var row := {"enemy": "enemy.scout", "cell": [entry.x, entry.y]}
	sp.state.next_wave = {"number": 6, "queue": [row]}
	var view := View.new()
	view.sp = sp
	var text := view.hall_route_brief(heart)
	eq(text, Loc.t("Projected approaches through this hall: %d / %d") % [1, 1], "normal map shows approaches, not exact headcount")
	var before: int = sp.state.state_hash()
	view.hall_route_brief(heart)
	eq(sp.state.state_hash(), before, "preview never writes to saved run")
	sp.relics.add("relic.lantern_eye")
	eq(view.hall_route_brief(heart), Loc.t("Expected here: %d / %d invaders") % [1, 1], "scouting reveals the exact count without refreshing geometry")
	var old_key := view._route_key
	sp.state.next_wave["queue"] = [row, row, row]
	eq(view.hall_route_brief(heart), Loc.t("Expected here: %d / %d invaders") % [3, 3], "same entrance with a larger party updates live")
	check(view._route_key != old_key, "the route cache incorporates weights")
	sp.state.phase = "wave"
	eq(view.hall_route_brief(heart), "", "the planning overlay disappears during a wave")
	view.free()
	sp.free()


func test_world_order_and_minimap_show_the_same_live_brief() -> void:
	var old_dir := Saves.dir
	var old_run := Saves.next_run
	var saves_disabled := Meta.no_save
	Saves.dir = scratch_dir("route-brief")
	Saves.next_run = ""
	Meta.no_save = true
	var game := preload("res://scenes/ag/run.tscn").instantiate()
	game.save_campaign = false
	tree.current_scene.add_child(game)
	var sp = game.sp
	var g = sp.state.grid
	var ri := int(g.heart_room)
	var at: Vector2i = g.room_center(ri)
	var entry: Vector2i = g.entrances[0]
	sp.state.phase = "prep"
	sp.state.next_wave = {"number": 6, "queue": [{"enemy": "enemy.scout", "cell": [entry.x, entry.y]}]}
	var uid: int = sp.creatures.spawn_creature("species.bone_crawler", sp.creatures.spawn_cell_near(sp.organs.heart_uid()))
	game.view.carry_uid = uid
	var line := Loc.t("Projected approaches through this hall: %d / %d") % [1, 1]
	check(game._creature_order_tooltip(ri).contains(line), "the real order prompt shows the estimate before assignment")
	check(game._hall_tip(at).contains(line), "world hover shows the same estimate")
	var r: Rect2 = game.minimap.map_rect()
	var local := r.position + (Vector2(at) + Vector2.ONE * 0.5) * r.size / Vector2(g.w, g.h)
	check(game.minimap._get_tooltip(local).contains(line), "map hover reads the same live coverage")
	game.free()
	Meta.no_save = saves_disabled
	Saves.dir = old_dir
	Saves.next_run = old_run


func test_biome_hazards_use_the_live_footprint() -> void:
	var sp = Run.new()
	sp.start_run(41839, "biome.ash")
	sp.state.phase = "prep"
	var view := View.new()
	view.sp = sp
	var vent: Vector2i = sp.fire.vents()[0]
	var hall: int = sp.creatures.hall_at(vent)
	var found := {}
	for v in sp.fire.vents():
		for c in sp.fire.ignition_cells(v, int(sp.fire.k("vent_radius"))):
			if sp.creatures.hall_at(c) == hall:
				found[c] = true
	check(hall >= 0 and not found.is_empty() and view.hall_route_brief(hall).contains(Loc.t("Vent danger: %d tiles in this hall") % found.size()), "actual vent tiles warn the selected hall without double-counting")
	view.free()
	sp.free()


func test_water_brief_shrinks_when_a_tile_is_protected_before_dawn() -> void:
	var sp = Run.new()
	sp.start_run(41839, "biome.mines")
	sp.state.phase = "prep"
	var g = sp.state.grid
	var tile := Vector2i(-1, -1)
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if sp.creatures.hall_at(c) >= 0 and sp.water.can_flood(c):
				tile = c
				break
		if tile.x >= 0:
			break
	check(tile.x >= 0, "test mine has a legal flood tile")
	if tile.x < 0:
		sp.free()
		return
	var hall: int = sp.creatures.hall_at(tile)
	sp.state.water_plan = [[tile.x, tile.y]]
	var view := View.new()
	view.sp = sp
	var line := Loc.t("Flooding at dawn: %d tiles in this hall") % 1
	check(view.hall_route_brief(hall).contains(line), "the actual pending flood is shown")
	g.channel[g.idx(tile)] = 1
	check(not view.hall_route_brief(hall).contains(line), "new protection removes the pending flood count")
	view.free()
	sp.free()
