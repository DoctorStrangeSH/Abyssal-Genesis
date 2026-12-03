extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const INK := Color("292032")
const LIGHT := Color("b1d4ff")
const WARN := Color("ffe6a5")
const EDGE := Color("dd9e75")


static func pose(u: Dictionary) -> Dictionary:
	if str(u["def"]) != Art.ARCHON:
		return {}
	var phase: Dictionary = Defs.BOSSES[Art.ARCHON]["phases"][int(u["phase"]) - 1]
	var old: bool = phase["abilities"].has("stone_out")
	var left := maxf(0.0, float(u.get("burst", {}).get("t", 0.0)))
	if left > 0.0 and phase["abilities"].has("sunburst"):
		return {"state": "oldflare" if old else "flare", "progress": 1.0 - left / float(phase["telegraph"])}
	return {"state": "weathered"} if old else {}


static func star(canvas: CanvasItem, at: Vector2, width: float, col: Color = LIGHT) -> void:
	canvas.draw_circle(at, width + 0.9, INK)
	canvas.draw_line(at + Vector2(0,-width), at + Vector2(0,width), col, 1.35)
	canvas.draw_line(at + Vector2(-width,0), at + Vector2(width,0), col, 1.35)


static func target(canvas: CanvasItem, at: Vector2, width: float) -> void:
	canvas.draw_circle(at, width + 0.9, INK)
	canvas.draw_polyline(PackedVector2Array([at + Vector2(0,-width), at + Vector2(width,0),
		at + Vector2(0,width), at + Vector2(-width,0), at + Vector2(0,-width)]), WARN, 1.25)
