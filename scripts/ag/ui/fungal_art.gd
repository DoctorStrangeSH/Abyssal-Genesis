extends RefCounted
## Pure views over the live fungal rule; shared by the world and tactical map.
const Defs = preload("res://scripts/ag/data/defs.gd")
const PAL := {"poison": Color("cda2ed"), "heal": Color("9ce5d2"), "immune": Color("b0c1db")}
const NEXT := Color("f1dcfb")
const DANGER := Color("ffc085")
const INK := Color("221b2c")


static func spore_tint(mods: Dictionary) -> Color:
	if int(mods.get("spore_ally", 0)) > 0:
		return PAL["heal"]
	return PAL["immune"] if int(mods.get("spore_immune", 0)) > 0 else PAL["poison"]


static func spread(sp) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if str(sp.state.phase) != "prep" or not sp.spores.active():
		return out
	for p in sp.state.spores_plan:
		var c := Vector2i(p[0], p[1])
		if sp.state.grid.is_floor(c) and not sp.spores.on_spore(c):
			out.append(c)
	return out


static func cloud(unit: Dictionary) -> Dictionary:
	if str(unit.get("def", "")) != "boss.plague_mother":
		return {}
	var phases: Array = Defs.BOSSES["boss.plague_mother"]["phases"]
	var phase := int(unit.get("phase", 1)) - 1
	var cast: Dictionary = unit.get("cloud", {})
	var left := float(cast.get("t", 0.0))
	if phase < 0 or phase >= phases.size() or left <= 0.0 or not phases[phase]["abilities"].has("spore_cloud"):
		return {}
	var p: Array = cast["cell"]
	return {"at": Vector2i(p[0], p[1]), "left": left, "radius": float(Defs.BOSSES["boss.plague_mother"]["cloud"]["radius"]),
		"progress": clampf(1.0 - left / float(phases[phase]["telegraph"]), 0.0, 1.0)}


static func forecast_mark(canvas: CanvasItem, at: Vector2, width: float, color: Color = NEXT) -> void:
	var a := Vector2(width, width)
	canvas.draw_rect(Rect2(at - a, 2.0 * a), Color(INK, 0.9))
	canvas.draw_line(at + Vector2(-width, 0), at + Vector2(width, 0), color, 1.0)
	canvas.draw_line(at + Vector2(0, -width), at + Vector2(0, width), color, 1.0)
