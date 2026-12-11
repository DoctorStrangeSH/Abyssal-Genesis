extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const INK := Color("292035")
const REWRITE := Color("b0f0d7")
const INFECT := Color("72cdb8")
const COPY := Color("d1b3f4")


static func pose(u: Dictionary) -> Dictionary:
	var id := str(u["def"])
	if id not in [Art.VOSS, Art.VOID_KING]:
		return {}
	var phase: Dictionary = Defs.BOSSES[id]["phases"][int(u["phase"]) - 1]
	var abilities: Array = phase["abilities"]
	if abilities.has("child"):
		return {"state": "child"}
	if abilities.has("unstable"):
		return {"state": "unstable"}
	var left := float(u.get("rewrite_t", 0.0))
	if left > 0.0 and abilities.has("rewrite"):
		return {"state": "rewrite", "progress": 1.0 - left / float(phase["telegraph"])}
	return {}


static func child(u: Dictionary) -> bool:
	return str(u.get("def", "")) == Art.VOID_KING and int(u.get("phase", 1)) == 2


## Mirror creates a real hostile member of a player species. The other route by
## which a player species can change teams, enthrallment, keeps its original team.
## These fields already survive old saves; no separate replay/event cache is needed.
static func mirror(u: Dictionary) -> bool:
	return str(u.get("team", "")) == "order" and str(u.get("def", "")).begins_with("species.") and not u.has("orig_team")


static func rewritten(u: Dictionary) -> bool:
	return float(u.get("infect_t", 0.0)) > 0.0 and str(u.get("infect_by", "")) == Art.VOSS


static func sigil(canvas: CanvasItem, at: Vector2, width: float, color: Color, filled := false) -> void:
	canvas.draw_circle(at, width + 1.1, INK)
	var shape := PackedVector2Array([at + Vector2(0,-width), at + Vector2(width,0),
		at + Vector2(0,width), at + Vector2(-width,0), at + Vector2(0,-width)])
	if filled:
		canvas.draw_colored_polygon(shape, color)
	else:
		canvas.draw_polyline(shape, color, 1.25)
