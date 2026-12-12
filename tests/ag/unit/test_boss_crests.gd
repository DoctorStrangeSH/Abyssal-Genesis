extends "res://tests/ag/unit_case.gd"

const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_all_bosses_have_distinct_pixel_crests() -> void:
	var used := []
	for id in Defs.BOSSES:
		var rows: Array = View.CRESTS.get(id, [])
		check(rows.size() == 7 and rows.all(func(row): return row >= 0 and row < 128), "7x7 crest for " + id)
		check(not used.has(rows), "distinct crest for " + id)
		check(View.CAST_COLORS.has(id), "cast color for " + id)
		used.append(rows)
		for phase in Defs.BOSSES[id].phases:
			check(not phase.get("hint", "").is_empty(), "phase guidance for " + id)
			check(phase.telegraph <= 2.0, "cast fits the two-second clock for " + id)
