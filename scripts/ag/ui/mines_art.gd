extends RefCounted
## Pure forecasts based on the same predicates and connected pools as the live rule.
const WATER := Color("5487a5")
const FLOOD := Color("9cdfff")
const DAMMED := Color("efe2ae")
const HOSTILE := Color("ffc085")
const CAPTURED := Color("82f3dc")
const INK := Color("181f2c")


static func spread(sp) -> Dictionary:
	var out := {"flood": [], "dam": []}
	if not sp.water.active() or str(sp.state.phase) != "prep":
		return out
	var g = sp.state.grid
	for p in sp.state.water_plan:
		var c := Vector2i(p[0], p[1])
		if sp.water.can_flood(c):
			out["flood"].append(c)
		elif g.is_floor(c) and not sp.water.in_water(c) and (g.has_channel(c) or g.organ_at(c) >= 0 or g.is_sealed(c)):
			out["dam"].append(c)
	return out


static func charge(sp) -> Dictionary:
	var out := {}
	if not sp.water.active() or str(sp.state.phase) != "wave" or not bool(sp.state.water_warn):
		return out
	for p in sp.water.pumps():
		var hostile: bool = not sp.water.seized(p)
		for c in sp.water.pump_body(p):
			# Shared water is unsafe if even one connected pump is hostile.
			out[c] = hostile or bool(out.get(c, false))
	return out


static func flood_mark(canvas: CanvasItem, at: Vector2, width: float, dammed: bool) -> void:
	var col := DAMMED if dammed else FLOOD
	canvas.draw_circle(at, width + 1.0, INK)
	if dammed:
		for x in [-1, 1]:
			var p := at + Vector2(x, 0)
			canvas.draw_line(p - Vector2(0, width - 0.4), p + Vector2(0, width - 0.4), col)
	else:
		canvas.draw_polyline(PackedVector2Array([at + Vector2(-width, -1), at + Vector2(0, width - 0.4),
			at + Vector2(width, -1)]), col, 1.2)


static func pump_mark(canvas: CanvasItem, at: Vector2, radius: float, hostile: bool) -> void:
	var col := HOSTILE if hostile else CAPTURED
	var a := Vector2(radius, radius)
	var box := Rect2(at - a, 2.0 * a)
	canvas.draw_rect(box.grow(0.7), INK)
	canvas.draw_rect(box, col, false, 1.2)
	canvas.draw_rect(Rect2(at - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), col)
