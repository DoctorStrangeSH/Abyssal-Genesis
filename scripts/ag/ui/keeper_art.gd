extends RefCounted

const INK := Color("17222e")
const FLOOD := Color("abedff")
const SURGE := Color("ffe098")


static func color(kind: String) -> Color:
	return SURGE if kind == "surge" else FLOOD


static func mark(canvas: CanvasItem, at: Vector2, kind: String, sz: float) -> void:
	canvas.draw_circle(at, sz + 1.0, INK)
	var path: PackedVector2Array
	if kind == "surge":
		path = PackedVector2Array([at + Vector2(0, -sz), at + Vector2(-sz * 0.6, 0), at + Vector2(sz * 0.6, 0), at + Vector2(0, sz)])
	else:
		path = PackedVector2Array([at + Vector2(-sz, -sz * 0.4), at + Vector2(0, sz * 0.7), at + Vector2(sz, -sz * 0.4)])
	canvas.draw_polyline(path, color(kind), 1.25)
