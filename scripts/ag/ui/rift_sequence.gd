extends Control
## The Core moves first, then tows the chosen hall as one stone raft.
## The two live maps remain separate planes; no fake collapse of the abandoned floor.
signal crossing
signal core_docked
signal finished

const DARK := Color("0b0c16")
const GOLD := Color("d6a467")
const BLUE := Color("65c6ca")
const CHALK := Color("f6ead2")
const LENGTH := 6.05
const CUT := 3.58
const LIFT := 1.16
const TRAVEL := 2.45
const IMPACT := 4.68
const CORE_HOME := 5.54
var _uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])

var clock := 0.0
var old_board: Texture2D
var fragment: Texture2D
var core_sprite: Texture2D
var departure_at := Vector2.ZERO
var dock_rect := Rect2()
var home_at := Vector2.ZERO
var home_scale := 2.0
var from_name := ""
var to_name := ""
var caption := ""
var tow_label := ""
var skip_label := ""
var crossed := false
var settled := false
var sparks: Array[Vector4] = []
var running := true
var _halo: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.16, 0.44, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.35),
		Color(1, 1, 1, 0.085), Color(1, 1, 1, 0)])
	_halo = GradientTexture2D.new()
	_halo.width = 128
	_halo.height = 128
	_halo.gradient = gradient
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	for i in 92:
		sparks.append(Vector4(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf(), rng.randf()))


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
	if not settled and clock >= CORE_HOME:
		settled = true
		core_docked.emit()
	if clock >= LENGTH:
		running = false
		finished.emit()
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var center := size * Vector2(0.5, 0.43)
	var cover := Rect2(Vector2.ZERO, size)
	var heart := departure_at if departure_at != Vector2.ZERO else center
	var dock := dock_rect.get_center() if dock_rect.has_area() else center + Vector2(0, 42)
	var home := home_at if home_at != Vector2.ZERO else center
	var raise := smoothstep(LIFT, 2.10, clock)
	var flight := smoothstep(TRAVEL, CUT, clock)
	var descent := smoothstep(CUT + 0.15, IMPACT, clock)
	var after := smoothstep(IMPACT, 5.79, clock)
	var slab_size := _slab_size()
	if not crossed:
		draw_rect(cover, DARK)
		if old_board != null:
			var push := smoothstep(0.04, 1.34, clock) * 0.27
			var dest := Rect2(-heart * push, size * (1.0 + push))
			draw_texture_rect(old_board, dest, false, Color.WHITE)
		var stage := smoothstep(0.26, 1.82, clock)
		draw_rect(cover, Color(DARK, 0.05 + stage * 0.83))
		# The original Core sprite lifts from the dais; the stone itself does not move.
		var hero := heart.lerp(center + Vector2(0, -89), smoothstep(0.19, 1.65, clock))
		hero += Vector2(sin(clock * 2.1) * 4.0, -flight * 40.0)
		var seal := smoothstep(0.08, 0.8, clock) * (1.0 - smoothstep(1.18, 1.86, clock))
		_ground_echo(heart, seal)
		var rift_open := smoothstep(1.66, 2.74, clock)
		var falloff := 1.0 - smoothstep(3.35, CUT, clock) * 0.8
		_rift(center + Vector2(0, -25), rift_open * falloff, GOLD)
		if fragment != null and clock >= LIFT:
			var slab := center + Vector2(0, lerpf(332.0, 113.0, raise) - 78.0 * flight)
			var extent := slab_size * (0.74 + 0.26 * raise) * (1.0 - 0.55 * flight)
			var alpha := raise * (1.0 - smoothstep(3.29, CUT, clock))
			_raft(hero, slab, extent, 25.0 + raise * 28.0, GOLD, alpha, sin(clock * 2.5) * 18.0, 0.8)
		var glow := lerpf(0.78, 1.0, smoothstep(0.03, 0.42, clock))
		var hero_alpha := glow * (1.0 - smoothstep(3.41, CUT, clock))
		_draw_core(hero, lerpf(2.0, 5.2, stage) * (1.0 - 0.58 * flight), BLUE, hero_alpha)
	else:
		var reveal := smoothstep(CUT, IMPACT + 0.46, clock)
		draw_rect(cover, Color(DARK, (1.0 - reveal) * 0.96))
		var travel_on := smoothstep(CUT, CUT + 0.23, clock)
		_rift(center + Vector2(0, -50), travel_on * (1.0 - smoothstep(CUT + 0.10, IMPACT, clock)), BLUE)
		var raft_drop := Vector2(center.x, center.y - 36).lerp(dock, descent)
		var settle_core := smoothstep(IMPACT - 0.07, CORE_HOME, clock)
		var hero := (raft_drop + Vector2(0, -124)).lerp(home, settle_core) if fragment != null else 			(center + Vector2(0, -70)).lerp(home, smoothstep(CUT, CORE_HOME, clock))
		if fragment != null and dock_rect.has_area() and clock < IMPACT + 0.29:
			var room_size := (slab_size * lerpf(0.45, 0.92, travel_on)).lerp(dock_rect.size, descent)
			# Reach exact world cells at IMPACT, THEN dissolve in place into the live map.
			var plate_alpha := travel_on * (1.0 - smoothstep(IMPACT, IMPACT + 0.29, clock))
			_raft(hero, raft_drop, room_size, 45.0 * (1.0 - descent), BLUE,
				plate_alpha, -8.0 * (1.0 - descent), 1.0 - descent)
		var hero_alpha := travel_on * (1.0 - smoothstep(CORE_HOME, CORE_HOME + 0.12, clock))
		_draw_core(hero, lerpf(3.5, home_scale, settle_core), BLUE, hero_alpha)
		if clock >= IMPACT:
			_docking_wave(dock, after)

	var heading_alpha := smoothstep(0.10, 0.44, clock) * (1.0 - smoothstep(1.03, 1.47, clock))
	var dest_alpha := smoothstep(IMPACT - 0.02, IMPACT + 0.42, clock) * (1.0 - smoothstep(5.72, LENGTH, clock))
	var mid_alpha := smoothstep(1.28, 1.72, clock) * (1.0 - smoothstep(2.76, 3.28, clock))
	var text_alpha := maxf(heading_alpha, maxf(dest_alpha, mid_alpha))
	var y := size.y * 0.855
	if text_alpha > 0.01:
		draw_rect(Rect2(0, y - 22, size.x, 79), Color(DARK, text_alpha * 0.49))
		_line(caption, y, 14, Color(GOLD.lerp(BLUE, float(crossed)), text_alpha))
		if maxf(heading_alpha, dest_alpha) > 0.01:
			_line(to_name if crossed else from_name, y + 32.0, 29, Color(CHALK, maxf(heading_alpha, dest_alpha)))
		elif not crossed and not tow_label.is_empty() and mid_alpha > 0.01:
			_line(tow_label, y + 30.0, 21, Color(CHALK, mid_alpha))
	_line(skip_label, size.y * 0.973, 13, Color("c2d0cf", smoothstep(0.36, 0.72, clock) * (1.0 - smoothstep(5.62, LENGTH, clock)) * 0.78))


func _slab_size() -> Vector2:
	if fragment == null:
		return Vector2.ZERO
	var src := fragment.get_size()
	return src * minf(size.x * 0.45 / src.x, size.y * 0.43 / src.y)


func _raft(heart: Vector2, c: Vector2, extent: Vector2, depth: float, tint: Color, alpha: float, skew: float, links: float) -> void:
	if alpha <= 0.015 or fragment == null:
		return
	var back := extent.x * (0.5 - links * 0.075)
	var lip := extent.y * 0.5
	var a := c + Vector2(-back + skew, -lip)
	var b := c + Vector2(back + skew, -lip)
	var d := c + Vector2(-extent.x * 0.5, lip)
	var e := c + Vector2(extent.x * 0.5, lip)
	if links > 0.01:
		for corner in [a, b, d, e]:
			_tether(heart + Vector2(0, 18), corner, tint, alpha * links)
	var dd := Vector2(9, depth)
	draw_colored_polygon(PackedVector2Array([a, d, d + dd, a + dd]), Color("282531", alpha))
	draw_colored_polygon(PackedVector2Array([b, e, e + dd, b + dd]), Color("1e1c26", alpha))
	draw_colored_polygon(PackedVector2Array([d, e, e + dd, d + dd]), Color("332933", alpha))
	var rows := 4
	for j in rows:
		var fy := float(j) / float(rows)
		var base := d + dd * fy
		var seam := Color("14131d", alpha * 0.84 * links)
		draw_line(base, e + dd * fy, seam, 2.0)
		for k in range(1, 8):
			var bx := base + Vector2((extent.x / 8.0) * (k + (0.43 if j % 2 == 0 else 0.0)), 0.0)
			draw_line(bx, bx + dd / rows, seam, 2.0)
	draw_polygon(PackedVector2Array([a, b, e, d]), PackedColorArray([Color(1, 1, 1, alpha)]), _uv, fragment)
	draw_polyline(PackedVector2Array([a, b, e, d, a]), Color(tint, alpha * 0.70), 2.0)
	for corner in [a, b, d, e]:
		draw_rect(Rect2(corner - Vector2.ONE * 3, Vector2(6, 6)), Color(tint, alpha * 0.93))


func _tether(a: Vector2, b: Vector2, tint: Color, alpha: float) -> void:
	var points := PackedVector2Array()
	for i in 13:
		var k := float(i) / 12.0
		var p := a.lerp(b, k)
		p.y += sin(k * PI) * (15.0 + cos(clock * 5.0 + k * TAU) * 4.0)
		points.append(p)
	draw_polyline(points, Color(DARK, alpha * 0.58), 5.0, true)
	draw_polyline(points, Color(tint, alpha * 0.64), 1.8, true)
	var mote := fposmod(clock * 1.4, 1.0)
	draw_rect(Rect2(a.lerp(b, mote) + Vector2(-2, sin(mote * PI) * 15.0 - 2), Vector2(4, 4)), Color(CHALK, alpha * 0.83))


func _draw_core(at: Vector2, scale_px: float, tint: Color, alpha: float) -> void:
	if core_sprite == null or alpha < 0.009:
		return
	_shine(at, Vector2(64, 54) * scale_px, tint, alpha * 0.80)
	var dims := Vector2(32, 23) * scale_px
	draw_texture_rect_region(core_sprite, Rect2((at - dims * 0.5).floor(), dims.ceil()), Rect2(0, 0, 32, 23), Color(1, 1, 1, alpha))
	for i in 7:
		var spin := clock * 1.9 + float(i) * TAU / 7.0
		var pt := at + Vector2(cos(spin) * scale_px * 14.0, sin(spin) * scale_px * 5.2)
		draw_rect(Rect2(pt.floor(), Vector2(2, 2)), Color(CHALK, alpha * (0.43 + 0.40 * absf(cos(spin)))))


func _rift(at: Vector2, shown: float, tint: Color) -> void:
	if shown < 0.005:
		return
	var span := Vector2(size.x * (0.16 + 0.07 * shown), size.y * (0.24 + 0.07 * shown))
	_shine(at, span * 3.2, tint, shown * 0.43)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 64:
		var a := float(i) * TAU / 64.0
		var r := 1.0 + sin(a * 5.0 + clock * 0.72) * 0.045 + cos(a * 9.0 - clock * 1.3) * 0.035
		var normal := Vector2(cos(a), sin(a))
		outer.append(at + normal * span * r)
		inner.append(at + normal * span * r * 0.85)
	draw_colored_polygon(outer, Color("52313b", shown * 0.8))
	draw_colored_polygon(inner, Color("101321", shown * 0.98))
	for i in 64:
		var j := (i + 1) % 64
		var val := 0.22 + 0.46 * absf(sin(clock * 1.4 + i * 0.47))
		var rock := PackedVector2Array([outer[i], outer[j], inner[j], inner[i]])
		draw_colored_polygon(rock, Color(tint.darkened(0.38 + val * 0.45), shown * (0.55 + val * 0.40)))
		draw_line(outer[i].lerp(inner[i], val), outer[j].lerp(inner[j], val), Color(tint, shown * val), 2.0)
		draw_line(inner[i], inner[j], Color(tint.lerp(CHALK, val * 0.72), shown * val), 2.5, true)
	for p in sparks:
		var radius := fposmod(p.z + clock * 0.22, 1.0)
		var pt := at + Vector2(p.x, p.y) * span * (0.38 + radius * 1.19)
		var glow := shown * (1.0 - radius) * p.w
		draw_line(pt.floor(), (pt + (pt - at).normalized() * (3.0 + radius * 10.0)).floor(), Color(tint, glow), 1.8)


func _ground_echo(at: Vector2, gain: float) -> void:
	if gain < 0.02:
		return
	_shine(at, Vector2(238, 144), BLUE, gain * 0.51)
	for i in 3:
		var ring := PackedVector2Array()
		for j in 33:
			var a := float(j) * TAU / 32.0
			ring.append((at + Vector2(cos(a), sin(a) * 0.51) * (25.0 + i * 17.0 + gain * 7.0)).floor())
		draw_polyline(ring, Color(GOLD.lerp(BLUE, float(i) * 0.33), gain * (0.69 - 0.12 * i)), 1.5, true)


func _docking_wave(at: Vector2, gain: float) -> void:
	var fade := (1.0 - gain) * (1.0 - gain) * smoothstep(0.0, 0.12, gain)
	_shine(at, Vector2(340, 170) * (0.8 + gain), BLUE, fade * 0.64)
	for i in 3:
		var radius := maxf(0.0, gain - float(i) * 0.15)
		if radius <= 0.0:
			continue
		var poly := PackedVector2Array()
		for j in 49:
			var a := TAU * float(j) / 48.0
			poly.append(at + Vector2(cos(a), sin(a) * 0.59) * (27.0 + radius * size.x * 0.38))
		draw_polyline(poly, Color(BLUE, fade * (0.86 - i * 0.20)), 2.0, true)


func _shine(at: Vector2, extent: Vector2, color: Color, alpha: float) -> void:
	if alpha > 0.006:
		draw_texture_rect(_halo, Rect2(at - extent * 0.5, extent), false, Color(color, alpha))


func _line(value: String, y: float, px: int, ink: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, Vector2((size.x - w) * 0.5, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
