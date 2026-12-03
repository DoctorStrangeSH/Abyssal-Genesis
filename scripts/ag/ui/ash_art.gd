extends RefCounted

const FLAME := Color("f58252")
const WARN := Color("ffe6ae")
const INK := Color("291e28")


static func snapshot(sp) -> Dictionary:
	var out := {"burning": [], "vents": [], "forecast": {}, "left": 0.0}
	if not sp.fire.active():
		return out
	var g = sp.state.grid
	out["vents"] = sp.fire.vents()
	for i in g.fire.size():
		if g.fire[i] > 0.0:
			out["burning"].append(Vector2i(i % g.w, i / g.w))
	if str(sp.state.phase) != "wave" or not bool(sp.state.vent_warn):
		return out
	var radius: int = int(sp.fire.k("vent_radius"))
	for v in out["vents"]:
		for c in sp.fire.ignition_cells(v, radius):
			out["forecast"][c] = true
	out["left"] = maxf(0.0, sp.fire.k("vent_period") - float(sp.state.vent_t))
	return out


static func warn_mark(canvas: CanvasItem, at: Vector2, width: float) -> void:
	canvas.draw_circle(at, width + 1.2, INK)
	var triangle := PackedVector2Array([at + Vector2(0, -width - 0.4), at + Vector2(width, width * 0.65),
		at + Vector2(-width, width * 0.65), at + Vector2(0, -width - 0.4)])
	canvas.draw_polyline(triangle, WARN, 1.2)
