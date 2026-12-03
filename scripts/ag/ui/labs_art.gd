extends RefCounted

const OPEN := Color("a6f1dc")
const PLANNED := Color("ffd481")
const CLOSED := Color("ff9a86")
const COLD := Color("96dceb")
const INK := Color("172837")


static func color(kind: String) -> Color:
	match kind:
		"planned": return PLANNED
		"closed": return CLOSED
		_: return OPEN


static func mark(canvas: CanvasItem, at: Vector2, kind: String, size: float) -> void:
	var col := color(kind)
	var r := Rect2(at - Vector2.ONE * size, Vector2.ONE * size * 2.0)
	canvas.draw_rect(r.grow(0.8), INK)
	match kind:
		"planned":
			canvas.draw_line(r.position, r.end, col, 1.1)
			canvas.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), col, 1.1)
		"closed":
			canvas.draw_rect(r, col)
			canvas.draw_line(Vector2(r.position.x + 0.6, at.y), Vector2(r.end.x - 0.6, at.y), INK)
		_:
			canvas.draw_rect(r, col, false, 1.0)


static func terminal(canvas: CanvasItem, at: Vector2, own: bool) -> void:
	var a := Vector2(3.0, 3.0)
	var contour := PackedVector2Array([at - Vector2(0, 3.5), at + Vector2(3.5, 0), at + Vector2(0, 3.5), at - Vector2(3.5, 0)])
	canvas.draw_rect(Rect2(at - a, 2.0 * a), INK)
	canvas.draw_colored_polygon(contour, OPEN if own else COLD)
	if not own:
		canvas.draw_rect(Rect2(at - Vector2.ONE * 0.8, Vector2.ONE * 1.6), INK)
