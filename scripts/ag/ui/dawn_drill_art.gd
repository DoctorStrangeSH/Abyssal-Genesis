extends RefCounted

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const INK := Color("2a1b22")
const PLAN := Color("ffc589")
const JAM := Color("a6e2d5")
const SCAR := Color("a86e5e")
const LIGHT := Color("fff0b0")


## Match apply(): jamming leaves every planned cell except the last one excavated,
## but creates no entrance. The crossed-out tile remains rock.
static func route(sp) -> Dictionary:
	if not sp.drill.active() or str(sp.state.phase) != "prep" or sp.state.drill_plan.is_empty():
		return {}
	var cells: Array[Vector2i] = []
	for p in sp.state.drill_plan["cells"]:
		cells.append(Vector2i(p[0], p[1]))
	if cells.is_empty():
		return {}
	var plugs: Array = sp.drill.pluggers()
	var stop := Vector2i(-1, -1)
	if not plugs.is_empty():
		stop = cells.pop_back()
	return {"cells": cells, "stop": stop, "breach": sp.drill.breach(), "plugs": plugs}


static func pose(u: Dictionary) -> Dictionary:
	if str(u["def"]) != Art.DRILL:
		return {}
	var phase: Dictionary = Defs.BOSSES[Art.DRILL]["phases"][int(u["phase"]) - 1]
	var abilities: Array = phase["abilities"]
	var bore := float(u.get("bore_t", 0.0)) if abilities.has("bore") else 0.0
	var dawn := float(u.get("dawn_t", 0.0)) if abilities.has("dawnlight") else 0.0
	if bore > 0.0 and (dawn <= 0.0 or bore < dawn):
		return {"state": "boring", "progress": 1.0 - bore / float(phase["telegraph"])}
	if dawn > 0.0:
		return {"state": "dawn", "progress": 1.0 - dawn / float(phase["telegraph"])}
	if abilities.has("overheat"):
		return {"state": "overheat"}
	return {}


static func marker(canvas: CanvasItem, at: Vector2, width: float, color: Color, crossed := false) -> void:
	canvas.draw_rect(Rect2(at - Vector2.ONE * (width + 1), Vector2.ONE * (width + 1) * 2.0), INK)
	var a := Vector2.ONE * width
	if crossed:
		canvas.draw_line(at - a, at + a, color, 1.4)
		canvas.draw_line(at + Vector2(-width,width), at + Vector2(width,-width), color, 1.4)
	else:
		canvas.draw_polyline(PackedVector2Array([at + Vector2(0,-width), at + Vector2(width,0),
			at + Vector2(0,width), at + Vector2(-width,0), at + Vector2(0,-width)]), color, 1.3)
