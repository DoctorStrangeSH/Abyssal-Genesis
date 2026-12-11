extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const SHIELD := Color("acdff9")
const MOMENT := Color("ffdfa9")
const INK := Color("172438")


static func cast(u: Dictionary) -> Dictionary:
	if str(u.get("def", "")) != Art.GUARDIAN:
		return {}
	var phases: Array = Defs.BOSSES[Art.GUARDIAN]["phases"]
	var phase := int(u.get("phase", 1)) - 1
	if phase < 0 or phase >= phases.size():
		return {}
	var ph: Dictionary = phases[phase]
	var kind := "last" if ph["abilities"].has("last_minutes") else "lull"
	var left := float(u.get("last_t" if kind == "last" else "song_t", 0.0))
	if left <= 0.0:
		return {}
	var d: Dictionary = Defs.BOSSES[Art.GUARDIAN]
	var span: Dictionary = d["last_minutes" if kind == "last" else "lullaby"]
	return {"kind": kind, "left": left, "radius": float(span["range"]),
		"progress": clampf(1.0 - left / float(ph["telegraph"]), 0.0, 1.0)}


static func gem(canvas: CanvasItem, at: Vector2, width: float, color: Color = SHIELD) -> void:
	canvas.draw_circle(at, width + 1.1, INK)
	var shape := PackedVector2Array([at + Vector2(0, -width - 0.7), at + Vector2(width, 0), at + Vector2(0, width + 0.7), at + Vector2(-width, 0)])
	canvas.draw_colored_polygon(shape, color)
