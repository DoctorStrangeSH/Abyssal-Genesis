extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const GOLD := Color("ffdb9a")
const EMPTY := Color("c3d9e3")
const INK := Color("241f28")


static func carried(unit: Dictionary) -> int:
	if str(unit.get("def", "")) not in [Art.COLLECTOR, Art.ARCHIVIST]:
		return 0
	return (unit.get("stolen", []) as Array).size()


static func sample(sp, unit: Dictionary) -> Dictionary:
	if str(unit.get("def", "")) != Art.COLLECTOR:
		return {}
	var cast: Dictionary = unit.get("sample", {})
	var left := float(cast.get("t", 0.0))
	var uid := int(cast.get("target", -1))
	if left <= 0.0 or not sp.state.organs.has(uid):
		return {}
	var phase := int(unit.get("phase", 1)) - 1
	var phases: Array = Defs.BOSSES[Art.COLLECTOR]["phases"]
	if phase < 0 or phase >= phases.size() or not phases[phase]["abilities"].has("sample"):
		return {}
	var runes: Array = sp.state.organs[uid].get("runes", [])
	return {"target": uid, "left": left, "takes_rune": not runes.is_empty() and sp.state.runes.has(int(runes.back())),
		"progress": clampf(1.0 - left / float(phases[phase]["telegraph"]), 0.0, 1.0)}


static func gem(canvas: CanvasItem, at: Vector2, width: float, col: Color = GOLD, solid: bool = true) -> void:
	var shape := PackedVector2Array([at + Vector2(0, -width - 1.0), at + Vector2(width, 0),
		at + Vector2(0, width + 1.0), at - Vector2(width, 0)])
	canvas.draw_circle(at, width + 1.7, INK)
	if solid:
		canvas.draw_colored_polygon(shape, col)
	else:
		shape.append(shape[0])
		canvas.draw_polyline(shape, col, 1.1)
