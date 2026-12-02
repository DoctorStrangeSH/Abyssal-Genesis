extends RefCounted
## Presentation only. Runtime seconds and a bounded list; never advance the simulation.
const BIRTH_LENGTH := 0.76
const HIT_LENGTH := 0.28
const DUST_LIMIT := 28
const IRIS := Color("ac86ef")
const GOLD := Color("ffdca2")
const PALE := Color("f8eaff")
const WATER := Color("91e4da")
var beats: Array[Dictionary] = []


func add(origin: Vector2, clock: float, color: Color, birth := false) -> void:
	beats.append({"p": origin.round(), "t": clock, "color": color, "birth": birth})
	if beats.size() > DUST_LIMIT:
		beats.pop_front()


func advance(clock: float) -> void:
	while not beats.is_empty() and clock - float(beats[0]["t"]) >= BIRTH_LENGTH:
		beats.pop_front()


static func _lozenge(view: Node2D, p: Vector2, radius: float, col: Color) -> void:
	view.draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -radius), p + Vector2(radius * 0.62, 0),
		p + Vector2(0, radius), p - Vector2(radius * 0.62, 0),
	]), col)


## A continuous track, with a discrete runic tick at each fifth of the job.
static func charge(view: Node2D, c: Vector2, progress: float, clock: float, active: bool) -> void:
	var k := clampf(progress, 0.0, 1.0)
	var tone := IRIS if active else Color("887b96")
	var start := -PI / 2.0
	view.draw_arc(c, 10.0, start, start + TAU, 32, Color("11101c", 0.88), 3.0)
	view.draw_arc(c, 10.0, start, start + TAU, 32, Color(tone, 0.35), 1.0)
	if k > 0.002:
		view.draw_arc(c, 10.0, start, start + TAU * k, 32, Color(tone.lightened(0.25), 0.95), 1.2)
	if active:
		var light := (0.4 + 0.1 * sin(clock * 5.0)) * (0.2 + k * 0.8)
		view.draw_circle(c, 6.0, Color(IRIS, light * 0.38))
	for i in 5:
		var step := float(i + 1) / 5.0
		var dot := (c + Vector2.from_angle(start + TAU * step) * 13.0).round()
		_lozenge(view, dot, 1.5, Color(GOLD, 0.9) if k + 0.001 >= step else Color(tone, 0.5))


func draw(view: Node2D, clock: float, bounds: Rect2) -> void:
	for beat in beats:
		var p: Vector2 = beat["p"]
		if not bounds.has_point(p):
			continue
		var age := clock - float(beat["t"])
		var col: Color = beat["color"]
		if bool(beat["birth"]):
			if age < BIRTH_LENGTH:
				_birth(view, p, age / BIRTH_LENGTH, col)
		elif age < HIT_LENGTH:
			_impact(view, p, age / HIT_LENGTH, col)


static func _birth(view: Node2D, p: Vector2, k: float, col: Color) -> void:
	var center := p + Vector2(0, 5)
	var fade := pow(1.0 - k, 1.3)
	var kick := 1.0 - pow(1.0 - k, 3.0)
	var span := 6.0 + 12.0 * kick
	view.draw_arc(center, span, 0, TAU, 32, Color(col, 0.7 * fade), 1.1)
	view.draw_arc(center, span + 2.5, 0, TAU, 32, Color(col, 0.22 * fade), 1.0)
	for i in 6:
		var outer := Vector2.from_angle(float(i) * TAU / 6.0 - PI / 2.0)
		_lozenge(view, (center + outer * (span + 2.5)).round(), 1.5, Color(PALE, fade * 0.86))
	var crest := p + Vector2(0, -11.0 - 14.0 * kick)
	var width := maxf(1.0, 5.5 * fade)
	view.draw_colored_polygon(PackedVector2Array([
		center - Vector2(width, 0), crest, center + Vector2(width, 0), center + Vector2(0, 2),
	]), Color(col, fade * 0.29))
	_lozenge(view, crest.round(), 3.5 * fade + 0.6, Color(PALE, fade))
	for i in 7:
		var x := float((i * 11) % 17 - 8) * (0.6 + kick * 0.8)
		var y := -4.0 - kick * float(8 + i * 3)
		var spark := (p + Vector2(x, y)).round()
		view.draw_rect(Rect2(spark, Vector2.ONE), Color(GOLD if i % 3 == 0 else WATER, fade))


static func _impact(view: Node2D, p: Vector2, k: float, col: Color) -> void:
	var fade := (1.0 - k) * (1.0 - k)
	var step := 1.0 - pow(1.0 - k, 2.0)
	for i in 5:
		var dir := Vector2.from_angle(float(i) * TAU / 5.0 - PI * 0.28)
		var start := (p + dir * (3.0 + 9.0 * step)).round()
		var end := (start + dir * (2.0 + 3.0 * fade)).round()
		view.draw_line(start, end, Color(col.lightened(0.28), 0.92 * fade), 1.0)
