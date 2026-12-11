extends Control
## Screen-space alerts (UI pass, playtest prep):
## - arrows on the screen edge toward invaders out of view (one per direction cluster, with a count);
## - a red pulse on the screen border while the Core is under attack.
## Click an arrow to move the camera there.

const FIRE := Color("e47b51")
const PAPER := Color("ddd5c5")

var sp
var view
var cam: Camera2D
var t := 0.0
var arrows: Array = []   # [screen pos, world pos, count]


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _to_screen(w: Vector2) -> Vector2:
	return (w - cam.get_screen_center_position()) * cam.zoom.x + Vector2(640, 360)


func core_attacked() -> bool:
	if sp == null or sp.state == null:
		return false
	var hu: int = sp.organs.heart_uid()
	return hu >= 0 and sp.state.alerts.has(hu)


func _draw() -> void:
	arrows = []
	if sp == null or sp.state == null or cam == null:
		return
	if core_attacked():
		var a := 0.25 + 0.2 * sin(t * 8.0)
		for i in 6:
			var w := float(i) * 3.0
			var c := Color(FIRE, a * (1.0 - float(i) / 6.0))
			draw_rect(Rect2(Vector2(w, w), Vector2(1280 - 2 * w, 720 - 2 * w)), c, false, 3.0)
	var safe := Rect2(Vector2(30, 70), Vector2(1220, 560))
	var groups := {}
	for uid in sp.creatures.team_units("order"):
		var wp: Vector2 = view.unit_screen_pos(sp.state.units[uid])
		var p := _to_screen(wp)
		if Rect2(Vector2(0, 40), Vector2(1280, 615)).has_point(p):   # between the top strip and the dock
			continue
		var dir := (p - Vector2(640, 360)).normalized()
		var key := int(round(atan2(dir.y, dir.x) / (PI / 8.0)))   # 16 sectors
		if not groups.has(key):
			groups[key] = [dir, wp, 0]
		groups[key][2] = int(groups[key][2]) + 1
	for key in groups:
		var g: Array = groups[key]
		var dir: Vector2 = g[0]
		# where the ray from the centre leaves the safe rectangle
		var k := INF
		if absf(dir.x) > 0.001:
			k = minf(k, ((safe.end.x if dir.x > 0.0 else safe.position.x) - 640.0) / dir.x)
		if absf(dir.y) > 0.001:
			k = minf(k, ((safe.end.y if dir.y > 0.0 else safe.position.y) - 360.0) / dir.y)
		var pos := Vector2(640, 360) + dir * k
		var bob := sin(t * 5.0) * 3.0
		var tip := pos + dir * (12.0 + bob)
		var side := Vector2(-dir.y, dir.x)
		var back := pos - dir * (10.0 - bob)
		# a long notched arrowhead: reads as a direction at a glance
		var pts := PackedVector2Array([tip, back + side * 8.0, back + dir * 6.0, back - side * 8.0])
		draw_colored_polygon(pts, Color(FIRE, 0.95))
		pts.append(tip)
		draw_polyline(pts, Color(0.08, 0.04, 0.04), 1.5)
		var n := int(g[2])
		if n > 1:
			draw_circle(back - dir * 9.0, 8.0, Color(0.08, 0.05, 0.08, 0.9))
			draw_string(get_theme_default_font(), back - dir * 9.0 + Vector2(-8, 5), str(n), HORIZONTAL_ALIGNMENT_CENTER, 16, 12, PAPER)
		arrows.append([pos, g[1], n])


## Called by the HUD on a left click; true if an arrow took it.
func click(at: Vector2) -> bool:
	for a in arrows:
		if (a[0] as Vector2).distance_to(at) < 22.0:
			cam.position = a[1]
			return true
	return false
