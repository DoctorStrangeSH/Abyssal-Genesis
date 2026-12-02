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
