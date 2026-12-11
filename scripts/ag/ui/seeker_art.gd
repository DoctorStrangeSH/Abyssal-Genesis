extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const ESSENCE := Color("d3acef")
const GLINT := Color("76dfd0")
const INK := Color("251c31")
const YIELD_TIME := 1.65


static func cargo(u: Dictionary) -> float:
	if str(u["def"]) in [Art.SEEKER, Art.BRANN]:
		return maxf(0.0, float(u.get("loot", 0.0)))
	return 0.0


static func bag(canvas: CanvasItem, at: Vector2, width: float) -> void:
	var shape := PackedVector2Array([at + Vector2(-width, -1), at + Vector2(-1, -width),
		at + Vector2(1, -width), at + Vector2(width, -1), at + Vector2(width, width - 0.5),
		at + Vector2(-width, width - 0.5), at + Vector2(-width,-1)])
	canvas.draw_circle(at, width + 1.2, INK)
	canvas.draw_polyline(shape, ESSENCE, 1.3)
	canvas.draw_rect(Rect2(at, Vector2.ONE), ESSENCE)


static func yield_mark(canvas: CanvasItem, at: Vector2, alpha: float) -> void:
	canvas.draw_circle(at, 4.5, Color(INK, alpha))
	var points := PackedVector2Array([at + Vector2(-3, -1), at + Vector2(-1, 1.5), at + Vector2(3, -2.5)])
	canvas.draw_polyline(points, Color(GLINT, alpha), 1.4)
