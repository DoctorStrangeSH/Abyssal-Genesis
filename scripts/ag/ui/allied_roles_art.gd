extends RefCounted

const LENGTH := 0.62
const POSE := 0.38
const SPIN := Color("f0c399")
const SHOCK := Color("9ce5df")
const FLASH := Color("ffeabe")


static func draw_impact(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float) -> void:
	var col := SPIN if kind == "spin" else (SHOCK if kind == "shock" else FLASH)
	var alpha := 1.0 - k
	if kind == "spin":
		# Two sweeping edges, not a sector of extra damage. The outline uses the exact hit radius.
		canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(col, 0.45 * alpha), 1.1)
		for j in 2:
			var a := TAU * (k + float(j) * 0.5)
			canvas.draw_arc(at, radius - 1.0, a, a + 1.75, 22, Color(col, alpha), 2.6)
		return
	if k < 0.65:
		if kind == "shock":
			var n := (at - source).orthogonal().normalized()
			if source.distance_squared_to(at) <= 1.0:
				n = Vector2.RIGHT
			var path := PackedVector2Array([source, source.lerp(at, 0.35) + n * 4.0,
				source.lerp(at, 0.65) - n * 3.0, at])
			canvas.draw_polyline(path, Color(col, 0.84 * alpha), 1.4)
		else:
			canvas.draw_line(source, at, Color(col, 0.28 * alpha), 1.1)
	canvas.draw_circle(at, radius, Color(col, 0.075 * alpha))
	canvas.draw_arc(at, radius, 0.0, TAU, 38, Color(col, 0.72 * alpha), 1.35)
	for j in 8:
		var v := Vector2.from_angle(TAU * float(j) / 8.0)
		var p := at + v * radius * (0.25 + 0.69 * k)
		var q := p + v * (4.0 if kind == "shock" else 6.0) * alpha
		var knee := p.lerp(q, 0.5) + (v.orthogonal() * 2.0 if kind == "shock" else Vector2.ZERO)
		canvas.draw_polyline(PackedVector2Array([p, knee, q]), Color(col, alpha), 1.2)
