extends RefCounted
## Matching glyphs in the dungeon and on its tactical map; color is redundant.
const INK := Color("201b23")
const CLOSING := Color("ffc47f")
const OPENING := Color("c4e882")
const HELD := Color("a8efed")


static func color(kind: String) -> Color:
	match kind:
		"open": return OPENING
		"close": return CLOSING
		_: return HELD


static func paint(canvas: CanvasItem, at: Vector2, kind: String, radius: float, width: float = 1.0) -> void:
	var a := Vector2(radius, radius)
	var b := Vector2(-radius, radius)
	var col := color(kind)
	if kind == "open":
		canvas.draw_circle(at, radius + 1.0, INK)
		canvas.draw_circle(at, radius, col, false, width)
		return
	if kind == "held":
		canvas.draw_circle(at, radius + 1.0, INK)
		canvas.draw_polyline(PackedVector2Array([at + Vector2(-radius, 0), at + Vector2(-0.5, radius * 0.6), at + Vector2(radius, -radius)]), col, width)
		return
	canvas.draw_line(at - a, at + a, INK, width + 2.0)
	canvas.draw_line(at - b, at + b, INK, width + 2.0)
	canvas.draw_line(at - a, at + a, col, width)
	canvas.draw_line(at - b, at + b, col, width)
