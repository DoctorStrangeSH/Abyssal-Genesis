extends "res://tests/ag/unit_case.gd"

const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Screen = preload("res://scripts/ag/ui/sandbox.gd")


func test_health_edges() -> void:
	eq(View.health_pixels(0, 100), 0, "empty at death")
	eq(View.health_pixels(0.01, 100), 1, "last hit point is visible")
	eq(View.health_pixels(50, 100), 6, "half health")
	eq(View.health_pixels(99.9, 100), 11, "wounded never reads as full")
	eq(View.health_pixels(150, 100), 12, "overheal is bounded")


func test_crowd() -> void:
	var taken: Array[Rect2] = []
	for i in 8:
		var pos := View.plate_position(Vector2(50, 100), taken)
		eq(pos, Vector2(50, 100 - 6 * i), "stack without masking another bar")
	eq(View.plate_position(Vector2(64, 100), taken), Vector2(64, 100), "neighbour stays anchored")


func test_pair_priority() -> void:
	var pairs := Screen.reward_pairs("rune.fire", ["rune.spread", "rune.spread"])
	eq(pairs.size(), 4, "every recipe once")
	eq(pairs[0].id, "recipe.wildfire", "loose partner ranks first")
	check(pairs[0].owned and not pairs[1].owned, "unavailable pairs are labelled separately")
	check(Screen.reward_pairs("rune.mirror", []).is_empty(), "no invented combinations")
