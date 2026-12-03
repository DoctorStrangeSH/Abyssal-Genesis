extends RefCounted

const THREAD := Color("bd86df")
const WARN := Color("ffd2a3")
const SEIZED := Color("e4b7f4")
const INK := Color("261c32")
const PORTS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]


static func status(sp, threads: Array) -> Dictionary:
	var out := {"warning": {}, "seized": {}}
	if not sp.chorus.active():
		return out
	for uid in sp.state.organs:
		if sp.chorus.is_seized(int(uid)):
			out["seized"][uid] = float(sp.state.organs[uid]["seized_t"])
	var target := int(sp.state.chorus_target)
	if str(sp.state.phase) != "wave" or target < 0 or not sp.state.organs.has(target):
		return out
	var left := maxf(0.0, sp.chorus.period() - float(sp.state.chorus_t))
	var nearest := Vector2i(-1, -1)
	var distance := INF
	for c in sp.organs.cells_of(target):
		for thread in threads:
			var step: float = Vector2(c).distance_squared_to(Vector2(thread))
			if step < distance:
				distance = step
				nearest = thread
	out["warning"] = {"target": target, "left": left, "from": nearest}
	return out


static func mark(canvas: CanvasItem, at: Vector2, width: float, captured: bool) -> void:
	canvas.draw_circle(at, width + 1.0, INK)
	if captured:
		var r := Rect2(at - Vector2.ONE * (width - 0.3), Vector2.ONE * (width - 0.3) * 2.0)
		canvas.draw_rect(r, SEIZED)
		canvas.draw_rect(Rect2(at - Vector2(1.0, 0.6), Vector2(2.0, 1.2)), INK)
	else:
		var points := PackedVector2Array([at + Vector2(0, -width - 0.6), at + Vector2(width, 0), at + Vector2(0, width + 0.6),
			at - Vector2(width, 0), at + Vector2(0, -width - 0.6)])
		canvas.draw_polyline(points, WARN, 1.25)
