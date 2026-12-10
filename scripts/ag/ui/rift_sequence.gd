extends Control
## Three-shot cinematic: unmooring, crossing and touchdown. No full-screen flash or shake.
signal crossing
signal finished

const DARK := Color("080b14")
const GOLD := Color("dda45e")
const BLUE := Color("6dc9c6")
const LENGTH := 5.12
const CUT := 3.05
const LEAP := 1.52
const IMPACT := 3.85
var clock := 0.0
var old_board: Texture2D
var fragment: Texture2D
var departure_at := Vector2.ZERO
var landing_at := Vector2.ZERO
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
	var center := size * Vector2(0.5, 0.47)
	var cover := Rect2(Vector2.ZERO, size)
	var focus := departure_at if departure_at != Vector2.ZERO else center
	var dock := landing_at if landing_at != Vector2.ZERO else center
	var lift := smoothstep(0.18, LEAP, clock)
	var drift := smoothstep(LEAP, CUT, clock)
	var touchdown := smoothstep(CUT, IMPACT, clock)
	var settle := smoothstep(IMPACT, LENGTH, clock)

	if not crossed:
		if old_board != null:
			draw_rect(cover, DARK)
			# Pull back from the hall, then let the Catacombs fall away into darkness.
			var wide := 1.0 - lift * 0.11
			var shift := focus * (1.0 - wide)
			draw_texture_rect(old_board, Rect2(shift, size * wide), false, Color.WHITE)
			focus = focus * wide + shift
		draw_rect(cover, Color(DARK, 0.10 + lift * 0.22 + drift * 0.68))
		if clock < LEAP:
			_draw_unmooring(focus, lift)
		else:
			var entry := smoothstep(LEAP, LEAP + 0.44, clock)
			_draw_rift(center, entry * (1.0 - smoothstep(CUT - 0.27, CUT, clock)), drift)
		if fragment != null:
			var framing := Vector2(size.x * 0.21, size.y * 0.25)
			focus = focus.lerp(focus.clamp(framing, size - framing), smoothstep(0.0, 0.30, clock))
			_draw_masonry(focus.lerp(center, drift), lift, drift, 1.0 - smoothstep(CUT - 0.16, CUT, clock))
	else:
		# Reveal the real new board at the landing point, rather than dissolving to a still.
		draw_rect(cover, Color(DARK, 1.0 - smoothstep(CUT, IMPACT + 0.42, clock)))
		if clock < IMPACT:
			_draw_rift(dock, 1.0 - touchdown, 1.0 - touchdown)
			if fragment != null:
				_draw_masonry(center.lerp(dock, touchdown), 1.0 - touchdown,
					1.0 - touchdown, sin(PI * touchdown) * 0.87)
		else:
			_draw_touchdown(dock, settle)

	var from_alpha := smoothstep(0.14, 0.55, clock) * (1.0 - smoothstep(LEAP - 0.32, LEAP + 0.12, clock))
	var dest_alpha := smoothstep(IMPACT - 0.15, IMPACT + 0.26, clock) * (1.0 - smoothstep(LENGTH - 0.38, LENGTH, clock))
	var mid_alpha := smoothstep(LEAP, LEAP + 0.33, clock) * (1.0 - smoothstep(CUT - 0.32, CUT, clock))
	var title := from_name if not crossed else to_name
	var title_alpha := from_alpha if not crossed else dest_alpha
	var hint_alpha := smoothstep(0.4, 0.66, clock) * (1.0 - smoothstep(LENGTH - 0.45, LENGTH, clock))
	var y := size.y * 0.79
	_line(caption, y, 14, Color(GOLD.lerp(BLUE, float(crossed)), maxf(title_alpha, mid_alpha)))
	if title_alpha > 0.01:
		_line(title, y + 34.0, 29, Color(Color("eee8d8"), title_alpha))
	_line(skip_label, size.y * 0.94, 13, Color("bac7cc", hint_alpha * 0.85))


func _draw_unmooring(center: Vector2, gain: float) -> void:
	var glow := sin(gain * PI * 0.94)
	var bounds := fragment.get_size() * 0.5 if fragment != null else Vector2(132, 90)
	bounds = bounds.limit_length(176.0) * (0.87 + gain * 0.27)
	for j in 4:
		var angle := TAU * float(j) / 4.0 + PI * 0.25
		var n := Vector2(signf(cos(angle)), signf(sin(angle)))
		var edge := center + bounds * n
		var outer := edge + n * (42.0 + 29.0 * gain)
		draw_line(edge, outer, Color(GOLD, glow * 0.52), 1.5)
		draw_rect(Rect2(outer - Vector2.ONE * 2.0, Vector2.ONE * 4.0), Color(GOLD, glow * 0.8))
	for p in sparks:
		var d := Vector2(p.x, p.y) * lerpf(1.0, 0.61, gain)
		draw_rect(Rect2((center + d).floor(), Vector2(2.0, 2.0)), Color(GOLD, glow * p.w * 0.66))


func _draw_masonry(center: Vector2, rise: float, drift: float, opacity: float) -> void:
	if opacity <= 0.01:
		return
	var src_size := fragment.get_size()
	var dimensions := src_size * minf(1.0, size.x * 0.36 / src_size.x)
	dimensions *= lerpf(1.0, 0.16, drift)
	var unit := dimensions / Vector2(5, 4)
	var sample := src_size / Vector2(5, 4)
	for row in 4:
		for col in 5:
			var coord := Vector2(col, row)
			var radial := coord - Vector2(2, 1.5)
			var i := row * 5 + col
			var slip := radial * (rise * (7.5 + cos(i * 2.8) * 2.4)) * (1.0 - drift)
			slip.y -= rise * (29.0 + cos(i * 3.9) * 9.0)
			var at := (center + coord * unit - dimensions * 0.5 + slip).floor()
			var slab := Rect2(at, unit.ceil())
			draw_rect(Rect2(at + Vector2(3.0, 6.0), slab.size), Color("171421", opacity * rise * 0.8))
			draw_texture_rect_region(fragment, slab, Rect2(coord * sample, sample), Color(1.0, 0.96, 0.91, opacity))
			draw_line(Vector2(at.x, slab.end.y), slab.end,
				Color(GOLD.lerp(BLUE, float(crossed)), opacity * rise * 0.55), 1.5)


func _draw_touchdown(center: Vector2, gain: float) -> void:
	var remaining := 1.0 - gain
	for i in 3:
		var ripple := maxf(0.0, gain - float(i) * 0.14)
		if ripple <= 0.0:
			continue
		var radius := 44.0 + 328.0 * ripple
		var ring := PackedVector2Array()
		for j in 33:
			var angle := TAU * float(j) / 32.0
			ring.append((center + Vector2(cos(angle), sin(angle) * 0.60) * radius).floor())
		draw_polyline(ring, Color(BLUE, remaining * remaining * (0.65 - float(i) * 0.15)), 2.0)
	for p in sparks:
		var d := Vector2(p.x, p.y * 0.58) * (0.3 + gain * 1.35)
		d.y -= sin(PI * gain) * p.z * 36.0
		draw_rect(Rect2((center + d).floor(), Vector2(2, 2)), Color(BLUE, remaining * p.w * 0.82))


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
