extends RefCounted

const Grid = preload("res://scripts/ag/run/grid_state.gd")
const LIGHT := Color("a5e9f4")
const TUNED := Color("a5f0d7")
const SLEEP := Color("e1c4fa")
const INK := Color("152737")


static func snapshot(sp) -> Dictionary:
	var out := {"crystals": [], "notes": [], "effects": {}, "radius": 0.0, "left": 0.0}
	if not sp.resonance.active():
		return out
	out["crystals"] = sp.resonance.crystals()
	var g = sp.state.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_NOTE:
			out["notes"].append(Vector2i(i % g.w, i / g.w))
	out["radius"] = sp.resonance.k("radius")
	for uid in sp.state.organs:
		var obj: Dictionary = sp.state.organs[uid]
		if float(obj.get("lull_t", 0.0)) > 0.0:
			out["effects"][uid] = "asleep"
		elif float(obj.get("tuned_t", 0.0)) > 0.0:
			out["effects"][uid] = "tuned"
	if bool(sp.state.song_warn) and str(sp.state.phase) == "wave":
		out["left"] = maxf(0.0, sp.resonance.k("period") - float(sp.state.song_t))
		out["effects"] = sp.resonance.structure_effects(out["crystals"], out["radius"])
	return out


static func mark(canvas: CanvasItem, at: Vector2, width: float, kind: String) -> void:
	canvas.draw_circle(at, width + 1.2, INK)
	match kind:
		"tuned":
			var pts := PackedVector2Array([at + Vector2(0, -width - 0.5), at + Vector2(width, 0), at + Vector2(0, width + 0.5), at + Vector2(-width, 0)])
			canvas.draw_colored_polygon(pts, TUNED)
		"note":
			canvas.draw_circle(at + Vector2(-0.9, 1.3), 1.3, SLEEP)
			canvas.draw_polyline(PackedVector2Array([at + Vector2(0, 1.1), at + Vector2(0, -2.0), at + Vector2(2.0, -1.0)]), SLEEP, 1.2)
		"asleep":
			for x in [-1, 1]:
				var p := at + Vector2(x, 0)
				canvas.draw_line(p - Vector2(0, width * 0.65), p + Vector2(0, width * 0.65), SLEEP, 1.25)
		_:
			canvas.draw_circle(at, width, LIGHT, false, 1.25)
			canvas.draw_circle(at, 0.8, LIGHT)
