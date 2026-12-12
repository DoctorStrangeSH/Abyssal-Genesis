extends "res://tests/ag/unit_case.gd"

const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Run = preload("res://scripts/ag/run/sprout.gd")


func test_gallery_clearance() -> void:
	var heights := {}
	for map_seed in [1, 2, 3, 4, 5, 6, 7, 41839]:
		var sp := Run.new()
		sp.start_run(map_seed)
		var g = sp.state.grid
		var before: int = sp.state.state_hash()
		var clear := true
		var paired := true
		for y in g.h:
			for x in g.w:
				var c := Vector2i(x, y)
				var h := View.gallery_height(g, c)
				heights[h] = true
				if g.is_floor(c) or not g.is_floor(c + Vector2i.DOWN):
					clear = clear and h == 0
				else:
					clear = clear and (h == 16 or (h == 24 and y > 0 and not g.is_floor(c + Vector2i.UP) and not g.is_floor(c + Vector2i.UP * 2)))
				var half := View.catacomb_relief_cell(g, c)
				if half >= 0:
					var direction := 1 if half % 2 == 0 else -1
					paired = paired and h > 0 and View.catacomb_relief_cell(g, c + Vector2i(direction, 0)) == half + direction
		check(clear, "gallery leaves paths and rims clear on %s" % map_seed)
		check(paired, "relief halves remain paired on %s" % map_seed)
		eq(sp.state.state_hash(), before, "decorating walls preserves the simulation")
		sp.free()
	check(heights.has(16) and heights.has(24), "both wall heights exercised")


func test_stone_repeat() -> void:
	var atlas := Rect2(Vector2.ZERO, View.FLAGSTONES.get_size())
	var seen := {}
	for y in 8:
		for x in 8:
			var c := Vector2i(x, y)
			var r := View.stone_region(c)
			check(atlas.encloses(r) and r.size == Vector2(32, 32), "full stone inside atlas")
			eq(View.stone_region(c + Vector2i(8, -8)), r, "repeat on world grid")
			seen[r.position] = true
	eq(seen.size(), 64, "all stone cells sampled")
