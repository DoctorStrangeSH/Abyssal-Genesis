extends Control
## Screen-space cinematic. Two smooth color phases, no full-screen flash or camera shake.
signal crossing
signal finished

const DARK := Color("080b14")
const GOLD := Color("dda45e")
const BLUE := Color("6dc9c6")
const LENGTH := 3.5
const CUT := 1.83
var clock := 0.0
var old_board: Texture2D
var fragment: Texture2D
var from_name := ""
var to_name := ""
var caption := ""
var skip_label := ""
var crossed := false
var sparks: Array[Vector4] = []
var running := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	for i in 62:
		sparks.append(Vector4(rng.randf_range(-220, 220), rng.randf_range(-120, 115),
			rng.randf_range(0.7, 1.25), rng.randf()))


func _input(e: InputEvent) -> void:
	if not running:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		skip()
	elif e is InputEventKey or e is InputEventMouse:
		get_viewport().set_input_as_handled()


func skip() -> void:
	_advance(LENGTH)


func _process(delta: float) -> void:
	if running:
		_advance(clock + minf(delta, 0.1))


func _advance(t: float) -> void:
	clock = t
	if not crossed and clock >= CUT:
		crossed = true
		crossing.emit()
	if clock >= LENGTH:
		running = false
		finished.emit()
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var m := size * Vector2(0.5, 0.47)
	var cover := Rect2(Vector2.ZERO, size)
	var pull := smoothstep(0.35, 1.62, clock)
	var seal := 1.0 - smoothstep(1.48, CUT, clock)
	var arrive := smoothstep(CUT, 3.32, clock)
	var closing := 1.0 - smoothstep(2.13, 3.44, clock)
	var energy := lerpf(smoothstep(0.05, 0.95, clock) * seal, closing, float(crossed))
	if not crossed and old_board != null:
		draw_texture_rect(old_board, cover, false, Color.WHITE)
	draw_rect(cover, Color(DARK, lerpf(0.12 + pull * 0.88, 1.0 - arrive, float(crossed))))
	if energy > 0.002:
		_draw_rift(m, energy, pull)
	if not crossed and fragment != null:
		var factor := lerpf(1.0, 0.06, pull)
		var sz := fragment.get_size() * factor
		sz *= minf(1.0, 390.0 / maxf(sz.x, 1.0))
		var rect := Rect2((m - sz * 0.5 + Vector2(0, -pull * 55.0)).floor(), sz)
		var fade := smoothstep(0.02, 0.36, clock) * (1.0 - smoothstep(1.23, 1.74, clock))
		draw_rect(rect.grow(8), Color(DARK, fade * 0.91))
		var src_size := fragment.get_size()
		var lift := smoothstep(0.44, 1.28, clock)
		# Uneven masonry strips peel at different speeds, then converge into the seam.
		for i in 9:
			var width := src_size.x / 9.0
			var src := Rect2(Vector2(float(i) * width, 0), Vector2(width, src_size.y))
			var px := sz.x / 9.0
			var signed := 4.0 - float(i)
			var slip := Vector2(signed * lift * 4.0, -lift * (8.0 + cos(float(i) * 2.8) * 17.0))
			var slab := Rect2((rect.position + Vector2(float(i) * px, 0) + slip).floor(), Vector2(ceilf(px), sz.y))
			draw_texture_rect_region(fragment, slab, src, Color(1.0, 0.96, 0.9, fade))
			draw_line(Vector2(slab.position.x, slab.end.y), Vector2(slab.end.x, slab.end.y),
				Color(GOLD, fade * (0.25 + 0.5 * lift)), 2.0)
		for y in [-1, 1]:
			for x in [-1, 1]:
				var c := rect.get_center() + rect.size * 0.5 * Vector2(x, y)
				draw_line(c, c + Vector2(-x * 19, 0), Color(GOLD, fade * (1.0 - lift)), 2)
				draw_line(c, c + Vector2(0, -y * 19), Color(GOLD, fade * (1.0 - lift)), 2)

	var title_alpha := smoothstep(0.15, 0.55, clock) * (1.0 - smoothstep(3.0, LENGTH, clock))
	_line(caption, size.y * 0.76, 15, Color(GOLD.lerp(BLUE, float(crossed)), title_alpha))
	_line(to_name if crossed else from_name, size.y * 0.76 + 38.0, 31, Color(Color("eee8d8"), title_alpha))
	_line(skip_label, size.y * 0.93, 13, Color(Color("bac7cc"), title_alpha * 0.85))


func _line(value: String, y: float, px: int, ink: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, Vector2((size.x - w) * 0.5, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _draw_rift(m: Vector2, gain: float, pull: float) -> void:
	var accent := BLUE if crossed else GOLD
	var aperture := Vector2(140.0 + 65.0 * gain, 98.0 + 44.0 * gain)
	for band in 8:
		var points := PackedVector2Array()
		var radius := 1.0 + float(band) * 0.1
		for i in range(25):
			var a := TAU * float(i % 24) / 24.0
			var comb := 1.0 + 0.075 * sin(5.0 * a + clock * 1.9) + 0.045 * cos(9.0 * a - clock * 1.5)
			points.append((m + Vector2(cos(a), sin(a)) * aperture * radius * comb).snapped(Vector2(2, 2)))
		draw_polyline(points, Color(accent, gain * (0.25 if band == 0 else 0.04)), 2.0)
	var jag := PackedVector2Array()
	for i in 13:
		var axis := float(i - 6) / 6.0
		jag.append((m + Vector2(sin(float(i) * 9.0) * (8.0 + 19.0 * gain), axis * aperture.y * 1.12)).snapped(Vector2(2, 2)))
	for width in [24.0, 12.0, 5.0, 2.0]:
		draw_polyline(jag, Color(accent.lerp(Color("ebedce"), 0.6 if width == 2.0 else 0.0), gain * (0.6 if width <= 5.0 else 0.11)), width)
	for p in sparks:
		var dist := lerpf(1.15, 0.16, pull) if not crossed else lerpf(0.17, 1.9, smoothstep(CUT, LENGTH, clock))
		var d := Vector2(p.x, p.y) * dist
		d.y -= 36.0 * p.z * (1.0 - dist)
		var a := gain * p.w * 0.83
		var point := (m + d).snapped(Vector2(2, 2))
		var edge := 2.0 if p.z < 1.0 else 4.0
		draw_rect(Rect2(point, Vector2(edge, edge)), Color(accent, a))
