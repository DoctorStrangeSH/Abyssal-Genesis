extends RefCounted

const LENGTH := 0.62
const EMBER_ATLAS := preload("res://art/ag/obsidian/fx.ember_splash.png")
const EMBER_CEL := Vector2(64, 40)
# Impact reads in two quick beats; cooling residue deliberately has longer holds.
const EMBER_CEL_ENDS := [0.09, 0.18, 0.29, 0.43, 0.57, 0.72, 0.87, 1.0]
const FROST_ATLAS := preload("res://art/ag/obsidian/fx.frost_lock.png")
const FROST_CEL := Vector2(48, 32)
# A mounting seam, a readable ice crest, then a short crack and scattered fragments.
const FROST_CEL_ENDS := [0.11, 0.23, 0.39, 0.48, 0.61, 0.75, 0.89, 1.0]
const ACID_ATLAS := preload("res://art/ag/obsidian/fx.corrosive_bite.png")
const STORM_ATLAS := preload("res://art/ag/obsidian/fx.storm_contact.png")
const ACID_CEL_ENDS := [0.09, 0.19, 0.33, 0.45, 0.60, 0.72, 0.87, 1.0]
const STORM_CEL_ENDS := [0.09, 0.20, 0.34, 0.46, 0.58, 0.71, 0.87, 1.0]
const MINERAL_CELL := Vector2(32, 24)
const STORM_HOP_DELAY := 0.10
const STORM_CONTACT_LENGTH := 0.68
# Initial glint, split in the middle, final narrow filament. Native-pixel knots.
const STORM_BENDS := [Vector2(1, -2), Vector2(3, -4), Vector2(4, -5), Vector2(2, -2)]
const MIMIC_LURE_ATLAS := preload("res://art/ag/obsidian/fx.mimic_lure.png")
const MIMIC_SNAP_ATLAS := preload("res://art/ag/obsidian/fx.mimic_snap.png")
const WISP_VIGIL_ATLAS := preload("res://art/ag/obsidian/fx.wisp_vigil.png")
const WISP_CLEAR_ATLAS := preload("res://art/ag/obsidian/fx.wisp_clear.png")
const WISP_VIGIL_ENDS := [0.09, 0.21, 0.37, 0.51, 0.61, 0.73, 0.89, 1.0]
const WISP_CLEAR_ENDS := [0.12, 0.28, 0.39, 0.49, 0.60, 0.74, 0.88, 1.0]
const SKULL_TOLL_ATLAS := preload("res://art/ag/obsidian/fx.skull_far_toll.png")
const SKULL_PRESS_ATLAS := preload("res://art/ag/obsidian/fx.skull_break_press.png")
const SKULL_TOLL_ENDS := [0.07, 0.14, 0.25, 0.39, 0.57, 0.69, 0.84, 1.0]
const SKULL_PRESS_ENDS := [0.12, 0.26, 0.39, 0.53, 0.64, 0.74, 0.90, 1.0]
const REAPER_GATHER_ATLAS := preload("res://art/ag/obsidian/fx.reaper_gather.png")
const REAPER_HOOK_ATLAS := preload("res://art/ag/obsidian/fx.reaper_hook.png")
const REAPER_GATHER_ENDS := [0.09, 0.18, 0.31, 0.45, 0.61, 0.74, 0.88, 1.0]
const REAPER_HOOK_ENDS := [0.07, 0.17, 0.29, 0.46, 0.60, 0.76, 0.91, 1.0]
const THRALL_ANCHOR_ATLAS := preload("res://art/ag/obsidian/fx.thrall_anchor.png")
const THRALL_FLOOD_ATLAS := preload("res://art/ag/obsidian/fx.thrall_flood.png")
const THRALL_ANCHOR_ENDS := [0.09, 0.18, 0.34, 0.52, 0.63, 0.75, 0.89, 1.0]
const THRALL_FLOOD_ENDS := [0.08, 0.18, 0.32, 0.46, 0.58, 0.74, 0.92, 1.0]
const PUFF_CLEAR_ATLAS := preload("res://art/ag/obsidian/fx.puff_clear.png")
const PUFF_BLOOM_ATLAS := preload("res://art/ag/obsidian/fx.puff_bloom.png")
const PUFF_CLEAR_ENDS := [0.11, 0.26, 0.40, 0.51, 0.62, 0.74, 0.90, 1.0]
const PUFF_BLOOM_ENDS := [0.08, 0.18, 0.31, 0.45, 0.58, 0.73, 0.90, 1.0]
const LAMP_SHUTTER_ATLAS := preload("res://art/ag/obsidian/fx.lamp_shutter.png")
const LAMP_CROSSFIRE_ATLAS := preload("res://art/ag/obsidian/fx.lamp_crossfire.png")
const LAMP_SHUTTER_ENDS := [0.09, 0.20, 0.36, 0.49, 0.60, 0.75, 0.89, 1.0]
const LAMP_CROSSFIRE_ENDS := [0.07, 0.16, 0.27, 0.44, 0.59, 0.75, 0.91, 1.0]
const SAL_QUENCH_ATLAS := preload("res://art/ag/obsidian/fx.sal_quench.png")
const SAL_DART_ATLAS := preload("res://art/ag/obsidian/fx.sal_dart.png")
const SAL_QUENCH_ENDS := [0.09, 0.21, 0.34, 0.43, 0.53, 0.69, 0.86, 1.0]
const SAL_DART_ENDS := [0.06, 0.13, 0.24, 0.38, 0.55, 0.69, 0.86, 1.0]
const CRYSTAL_STITCH_ATLAS := preload("res://art/ag/obsidian/fx.crystal_stitch.png")
const CRYSTAL_SHATTER_ATLAS := preload("res://art/ag/obsidian/fx.crystal_shatter.png")
const CRYSTAL_STITCH_ENDS := [0.12, 0.23, 0.35, 0.46, 0.59, 0.72, 0.88, 1.0]
const CRYSTAL_SHATTER_ENDS := [0.07, 0.16, 0.29, 0.40, 0.57, 0.71, 0.88, 1.0]
const ECHO_COURIER := preload("res://art/ag/obsidian/fx.echo_courier.png")
const ECHO_RANK := preload("res://art/ag/obsidian/fx.echo_rank.png")
const ECHO_COURIER_ENDS := [0.07, 0.18, 0.30, 0.42, 0.58, 0.74, 0.90, 1.0]
const ECHO_RANK_ENDS := [0.06, 0.14, 0.24, 0.36, 0.52, 0.70, 0.87, 1.0]
const REN_GUARD := preload("res://art/ag/obsidian/fx.ren_guard.png")
const REN_SENTENCE := preload("res://art/ag/obsidian/fx.ren_sentence.png")
const REN_GUARD_ENDS := [0.09, 0.19, 0.31, 0.46, 0.58, 0.73, 0.88, 1.0]
const REN_SENTENCE_ENDS := [0.05, 0.13, 0.23, 0.34, 0.52, 0.71, 0.87, 1.0]
const POSE := 0.38
const SPIN := Color("f0c399")
const SHOCK := Color("9ce5df")
const FLASH := Color("ffeabe")


static func draw_impact(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float, arc := PackedVector2Array()) -> void:
	if kind == "ren_guard" or kind == "ren_sentence":
		var guard := kind == "ren_guard"
		var ends := REN_GUARD_ENDS if guard else REN_SENTENCE_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		var p := source.lerp(at, clampf(k * 4.2, 0.0, 1.0)) if guard else at
		canvas.draw_texture_rect_region(REN_GUARD if guard else REN_SENTENCE,
			Rect2((p + Vector2(-16, -24)).round(), region.size), region)
		return
	if kind == "echo_courier" or kind == "echo_rank":
		var lance := kind == "echo_rank"
		var ends := ECHO_RANK_ENDS if lance else ECHO_COURIER_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := ECHO_RANK if lance else ECHO_COURIER
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		var p := source.lerp(at, clampf(k * (3.8 if lance else 2.8), 0.0, 1.0))
		var anchor := (p + Vector2(-16, -24)).round()
		if lance and at.x < source.x:
			canvas.draw_set_transform(anchor + Vector2(32, 0), 0.0, Vector2(-1, 1))
			canvas.draw_texture_rect_region(atlas, Rect2(Vector2.ZERO, region.size), region)
			canvas.draw_set_transform(Vector2.ZERO)
		else:
			canvas.draw_texture_rect_region(atlas, Rect2(anchor, region.size), region)
		return
	if kind == "crystal_stitch" or kind == "crystal_shatter":
		var stitch := kind == "crystal_stitch"
		var ends := CRYSTAL_STITCH_ENDS if stitch else CRYSTAL_SHATTER_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := CRYSTAL_STITCH_ATLAS if stitch else CRYSTAL_SHATTER_ATLAS
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		canvas.draw_texture_rect_region(atlas, Rect2((at + Vector2(-16, -24)).round(), region.size), region)
		return
	if kind == "sal_quench" or kind == "sal_dart":
		var dart := kind == "sal_dart"
		var ends := SAL_DART_ENDS if dart else SAL_QUENCH_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := SAL_DART_ATLAS if dart else SAL_QUENCH_ATLAS
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		var p := source.lerp(at, clampf(k * 5.2, 0.0, 1.0)) if dart else at
		var anchor := (p + Vector2(-16, -24)).round()
		if dart and at.x < source.x:
			canvas.draw_set_transform(anchor + Vector2(32, 0), 0.0, Vector2(-1, 1))
			canvas.draw_texture_rect_region(atlas, Rect2(Vector2.ZERO, region.size), region)
			canvas.draw_set_transform(Vector2.ZERO)
		else:
			canvas.draw_texture_rect_region(atlas, Rect2(anchor, region.size), region)
		return
	if kind in ["lamp_shutter", "lamp_shutter_hit", "lamp_crossfire"]:
		var crossfire := kind == "lamp_crossfire"
		var ends := LAMP_CROSSFIRE_ENDS if crossfire else LAMP_SHUTTER_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := LAMP_CROSSFIRE_ATLAS if crossfire else LAMP_SHUTTER_ATLAS
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		if crossfire:
			var p := source.lerp(at, clampf(k * 4.4, 0.0, 1.0))
			canvas.draw_texture_rect_region(atlas, Rect2((p + Vector2(-16, -24)).round(), region.size), region)
		else:
			canvas.draw_texture_rect_region(atlas, Rect2((at + Vector2(-16, -24)).round(), region.size), region)
		return
	if kind == "puff_clear" or kind == "puff_bloom":
		var clear := kind == "puff_clear"
		var ends := PUFF_CLEAR_ENDS if clear else PUFF_BLOOM_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := PUFF_CLEAR_ATLAS if clear else PUFF_BLOOM_ATLAS
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		for p in arc:
			canvas.draw_texture_rect_region(atlas, Rect2((p + Vector2(-16, -24)).round(), region.size), region)
		return
	if kind == "thrall_anchor" or kind == "thrall_flood":
		var wet := kind == "thrall_flood"
		var ends := THRALL_FLOOD_ENDS if wet else THRALL_ANCHOR_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := THRALL_FLOOD_ATLAS if wet else THRALL_ANCHOR_ATLAS
		var points := arc if wet else PackedVector2Array([source])
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		for p in points:
			canvas.draw_texture_rect_region(atlas, Rect2((p + Vector2(-16, -24)).round(), region.size), region)
		return
	if kind == "reaper_gather" or kind == "reaper_hook":
		var hook := kind == "reaper_hook"
		var ends := REAPER_HOOK_ENDS if hook else REAPER_GATHER_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := REAPER_HOOK_ATLAS if hook else REAPER_GATHER_ATLAS
		var anchor := at
		var direction := (at - source).angle()
		if hook and not arc.is_empty():
			var latch := Vector2(arc[0]).lerp(at, clampf(k * 1.9, 0.0, 1.0))
			anchor = source.lerp(latch, 0.63)
			direction = (latch - source).angle()
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		canvas.draw_set_transform((anchor + Vector2(0, -8)).round(), direction)
		canvas.draw_texture_rect_region(atlas, Rect2(Vector2(-16, -16), region.size), region)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	if kind == "skull_far_toll" or kind == "skull_break_press":
		var far := kind == "skull_far_toll"
		var ends := SKULL_TOLL_ENDS if far else SKULL_PRESS_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := SKULL_TOLL_ATLAS if far else SKULL_PRESS_ATLAS
		var points := PackedVector2Array([source.lerp(at, clampf(k * 3.75, 0.0, 1.0))]) if far else arc
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		for p in points:
			var anchor := (p + Vector2(-16, -24)).round()
			if far and at.x < source.x:
				canvas.draw_set_transform(anchor + Vector2(32, 0), 0.0, Vector2(-1, 1))
				canvas.draw_texture_rect_region(atlas, Rect2(Vector2.ZERO, region.size), region)
				canvas.draw_set_transform(Vector2.ZERO)
			else:
				canvas.draw_texture_rect_region(atlas, Rect2(anchor, region.size), region)
		return
	if kind == "wisp_vigil" or kind == "wisp_clear":
		var mend := kind == "wisp_vigil"
		var ends := WISP_VIGIL_ENDS if mend else WISP_CLEAR_ENDS
		var frame := 0
		while frame < 7 and k >= float(ends[frame]):
			frame += 1
		var atlas := WISP_VIGIL_ATLAS if mend else WISP_CLEAR_ATLAS
		var points := PackedVector2Array([source.lerp(at, clampf(k * 3.2, 0.0, 1.0))]) if mend else arc
		var region := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		for p in points:
			canvas.draw_texture_rect_region(atlas, Rect2((p + Vector2(-16, -25)).round(), region.size), region)
		return
	if kind == "mimic_lure" or kind == "mimic_snap":
		_draw_mimic_cast(canvas, at, source, kind, k)
		return
	if kind in ["grave_rally", "crypt_parry", "crypt_counter"]:
		_draw_skeleton_cast(canvas, at, source, radius, kind, k)
		return
	if kind in ["prism_focus", "shade_bite"]:
		_draw_odd_ooze(canvas, at, source, kind, k)
		return
	if kind in ["jelly_guard", "jelly_intercept", "bloom_bite"]:
		_draw_support_ooze(canvas, at, source, radius, kind, k)
		return
	if kind == "storm_arc" or kind == "corrosive_bite":
		_draw_mineral_impact(canvas, at, kind, k, arc)
		return
	if kind == "ember_splash":
		_draw_ember_splash(canvas, at, source, k)
		return
	if kind == "frost_lock":
		_draw_frost_lock(canvas, at, k)
		return
	if kind == "rampart" or kind == "faultline":
		_draw_golem_cast(canvas, at, source, radius, kind, k)
		return
	if kind in ["spore", "breath", "ward"]:
		_draw_last_cast(canvas, at, source, radius, kind, k)
		return
	var col := SPIN if kind == "spin" else (SHOCK if kind == "shock" else FLASH)
	var alpha := 1.0 - k
	if kind == "spin":
		# Two sweeping edges, not a sector of extra damage. The outline uses the exact hit radius.
		canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(col, 0.45 * alpha), 1.1)
		for j in 2:
			var a := TAU * (k + float(j) * 0.5)
			canvas.draw_arc(at, radius - 1.0, a, a + 1.75, 22, Color(col, alpha), 2.6)
		return
	if k < 0.65:
		if kind == "shock":
			var n := (at - source).orthogonal().normalized()
			if source.distance_squared_to(at) <= 1.0:
				n = Vector2.RIGHT
			var path := PackedVector2Array([source, source.lerp(at, 0.35) + n * 4.0,
				source.lerp(at, 0.65) - n * 3.0, at])
			canvas.draw_polyline(path, Color(col, 0.84 * alpha), 1.4)
		else:
			canvas.draw_line(source, at, Color(col, 0.28 * alpha), 1.1)
	canvas.draw_circle(at, radius, Color(col, 0.075 * alpha))
	canvas.draw_arc(at, radius, 0.0, TAU, 38, Color(col, 0.72 * alpha), 1.35)
	for j in 8:
		var v := Vector2.from_angle(TAU * float(j) / 8.0)
		var p := at + v * radius * (0.25 + 0.69 * k)
		var q := p + v * (4.0 if kind == "shock" else 6.0) * alpha
		var knee := p.lerp(q, 0.5) + (v.orthogonal() * 2.0 if kind == "shock" else Vector2.ZERO)
		canvas.draw_polyline(PackedVector2Array([p, knee, q]), Color(col, alpha), 1.2)


static func _draw_mimic_cast(canvas: CanvasItem, at: Vector2, source: Vector2, kind: String, k: float) -> void:
	if k >= 0.82:
		return
	var frame := mini(4, int(k * 6.1))
	var lure := kind == "mimic_lure"
	var fx := MIMIC_LURE_ATLAS if lure else MIMIC_SNAP_ATLAS
	var focus := source.lerp(at, clampf(k * 2.8, 0.0, 1.0)) if lure else at
	var anchor := (focus + Vector2(0, -8.0 if lure else -6.0)).round()
	var row := 24 if at.x < source.x else 0
	canvas.draw_texture_rect_region(fx, Rect2(anchor - Vector2(12, 12), Vector2(24, 24)),
		Rect2(Vector2(frame * 24, row), Vector2(24, 24)))


static func _draw_last_cast(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float) -> void:
	var alpha := 1.0 - k
	if kind == "breath":
		var col := Color("f49b65")
		if k < 0.6:
			var dir := (at - source).normalized()
			var n := dir.orthogonal()
			for i in 3:
				var spread := float(i - 1) * 3.0
				canvas.draw_polyline(PackedVector2Array([source, source.lerp(at, 0.45) + n * spread,
					at + n * spread * 1.5]), Color(col, alpha * 0.8), 1.6)
		canvas.draw_circle(at, radius, Color(col, alpha * 0.12))
		canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(col, alpha * 0.75), 1.25)
		for j in 9:
			var v := Vector2.from_angle(float(j) * TAU / 9.0 + k * 0.5)
			var p := at + v * radius * (0.25 + 0.65 * k)
			canvas.draw_line(p, p + Vector2(1.0, -3.0 - float(j % 3)), Color("ffd084", alpha), 1.6)
		return
	var edge := Color("ace2ba") if kind == "spore" else Color("acd9ee")
	canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(edge, alpha * 0.7), 1.25)
	for j in 10:
		var v := Vector2.from_angle(float(j) * TAU / 10.0)
		if kind == "spore":
			var p := at + v * radius * (0.25 + k * 0.65)
			var speck := edge if j % 2 == 0 else Color("d2a7ea")
			canvas.draw_rect(Rect2(p.floor(), Vector2(2.0, 2.0)), Color(speck, alpha))
		else:
			var p := at + v * (radius - 2.0)
			canvas.draw_polyline(PackedVector2Array([p - v.orthogonal() * 3.0, p + v * 2.0,
				p + v.orthogonal() * 3.0, p - v * 2.0, p - v.orthogonal() * 3.0]), Color(edge, alpha), 1.1)


static func painted_cel(kind: String, k: float) -> int:
	var holds := EMBER_CEL_ENDS
	match kind:
		"frost_lock": holds = FROST_CEL_ENDS
		"corrosive_bite": holds = ACID_CEL_ENDS
		"storm_arc": holds = STORM_CEL_ENDS
	if k < 0.0:
		return -1
	for frame in holds.size():
		if k < holds[frame]:
			return frame
	return -1


static func _draw_ember_splash(canvas: CanvasItem, at: Vector2, source: Vector2, k: float) -> void:
	var frame := painted_cel("ember_splash", k)
	if frame < 0:
		return
	var leftward := at.x < source.x
	# Mirror the hand-drawn spill with the hit direction, without rotating the pixel grid.
	var dest := Rect2(at.round() - Vector2(32, 29), EMBER_CEL)
	canvas.draw_texture_rect_region(EMBER_ATLAS, dest, Rect2(Vector2(float(frame) * EMBER_CEL.x, EMBER_CEL.y if leftward else 0.0), EMBER_CEL))


static func _draw_frost_lock(canvas: CanvasItem, at: Vector2, k: float) -> void:
	var frame := painted_cel("frost_lock", k)
	if frame >= 0:
		var dest := Rect2(at.round() - Vector2(24, 21), FROST_CEL)
		canvas.draw_texture_rect_region(FROST_ATLAS, dest, Rect2(Vector2(float(frame) * FROST_CEL.x, 0), FROST_CEL))


static func _draw_golem_cast(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float) -> void:
	var fade := 1.0 - k
	if kind == "faultline":
		var side := (at - source).normalized().orthogonal()
		var end := mini(8, maxi(1, int(ceil(k * 22.0))))
		var seam := PackedVector2Array([source])
		for i in range(1, end + 1):
			var p := source.lerp(at, float(i) / 8.0)
			seam.append((p + side * float((i * 13) % 7 - 3)).round())
			if i % 2 == 0:
				canvas.draw_line(p.round(), (p + side * (6.0 - 4.0 * k)).round(), Color("bc754b", fade), 1.0)
		canvas.draw_polyline(seam, Color("543737", fade), 4.0)
		canvas.draw_polyline(seam, Color("efd293", fade), 1.5)
	else:
		# Six articulated plates rather than another particle ring.
		var r := radius * minf(1.0, 0.55 + k * 1.9)
		for i in 6:
			var face := Vector2.from_angle((float(i) + 0.25) * TAU / 6.0)
			var tangent := face.orthogonal()
			var p := at + face * r
			var w := radius * 0.3
			var crest := PackedVector2Array([(p - tangent * w - face * 4.0).round(), (p - tangent * w * 0.76).round(),
				(p + tangent * w * 0.76).round(), (p + tangent * w - face * 4.0).round()])
			canvas.draw_colored_polygon(crest, Color("597467", fade * 0.50))
			canvas.draw_polyline(crest, Color("c6e1bb", fade * 0.86), 1.3)


static func mineral_hop_cel(cast_age: float, hop: int) -> int:
	return painted_cel("storm_arc", (cast_age - float(hop) * STORM_HOP_DELAY) / STORM_CONTACT_LENGTH)


static func _draw_mineral_cel(canvas: CanvasItem, atlas: Texture2D, at: Vector2, frame: int) -> void:
	var cell := Rect2(Vector2(float(frame) * MINERAL_CELL.x, 0), MINERAL_CELL)
	canvas.draw_texture_rect_region(atlas, Rect2(at.round() - Vector2(16, 18), MINERAL_CELL), cell)


static func _draw_mineral_impact(canvas: CanvasItem, at: Vector2, kind: String, k: float, arc: PackedVector2Array) -> void:
	if kind == "corrosive_bite":
		var frame := painted_cel(kind, k)
		if frame >= 0:
			_draw_mineral_cel(canvas, ACID_ATLAS, at + Vector2(0, 3), frame)
		return
	for i in range(1, arc.size()):
		var cel := mineral_hop_cel(k, i - 1)
		if cel < 0:
			continue
		var start := arc[i - 1] + Vector2(0, 2)
		var end := arc[i] + Vector2(0, 2)
		# The dynamic connectors use only the recorded hits; neither arms nor feet
		# scale with distance. Fade the connector while contact pixels finish.
		var dist := start.distance_to(end)
		if cel < STORM_BENDS.size() and dist >= 2.0:
			var side := (end - start).normalized().orthogonal()
			var bends: Vector2 = STORM_BENDS[cel] * minf(1.0, dist / 22.0)
			var line := PackedVector2Array([start.round(), (start.lerp(end, 0.36) + side * bends.x).round(),
				(start.lerp(end, 0.68) + side * bends.y).round(), end.round()])
			var alpha := 1.0 if cel < 3 else 0.58
			canvas.draw_polyline(line, Color("795d9b", alpha * 0.78), 2.0)
			canvas.draw_polyline(line, Color("ffe0a2" if cel == 2 else "dac0ea", alpha), 1.0)
		_draw_mineral_cel(canvas, STORM_ATLAS, end, cel)


static func _draw_support_ooze(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float) -> void:
	var alpha := 1.0 - k
	if kind == "jelly_intercept":
		var a := source.round() + Vector2(0, -6)
		var b := at.round() + Vector2(0, -6)
		canvas.draw_line(a, b, Color("b9e2d2", alpha * 0.66), 1.4)
		canvas.draw_circle(a.lerp(b, k), 2.0, Color("eff6d3", alpha))
		return
	if kind == "bloom_bite":
		var seed := source.lerp(at, minf(1.0, k * 3.7)) + Vector2(0, -5 - sin(k * PI) * 5.0)
		canvas.draw_circle(seed.round(), 2.0, Color("eabf9e", alpha))
		for i in 5:
			var v := Vector2.from_angle(float(i) * TAU / 5.0)
			var petal := (at + Vector2(0, -4) + v * (3.0 + 8.0 * k)).round()
			canvas.draw_circle(petal, 1.7, Color("f6c4ac", alpha * 0.85))
		return
	for i in 4:
		var dir := Vector2.from_angle(float(i) * TAU / 4.0 + PI * 0.25)
		var edge := (at + dir * (radius * (0.25 + 0.67 * k))).round()
		var t := dir.orthogonal()
		canvas.draw_polyline(PackedVector2Array([edge - t * 5.0, edge + dir * 2.0, edge + t * 5.0]), Color("a6c1ba", alpha), 1.4)


static func _draw_odd_ooze(canvas: CanvasItem, at: Vector2, source: Vector2, kind: String, k: float) -> void:
	var alpha := 1.0 - k
	if kind == "shade_bite":
		var forward := (at - source).normalized()
		var side := forward.orthogonal()
		for i in 3:
			var blade := source.lerp(at, 0.40 + 0.15 * i) + side * float(i - 1) * 4.0
			var path := PackedVector2Array([blade - forward * 5.0 + side * 3.0, blade + forward * float(5 + i),
				blade - forward * 2.0 - side * 2.0])
			canvas.draw_colored_polygon(path, Color("795caa", alpha * 0.64))
			canvas.draw_polyline(path, Color("d6b7ed", alpha * 0.86), 1.0)
		return
	var end := at + Vector2(0, -6)
	var tip := source.lerp(end, 0.68) + Vector2(0, -8)
	for i in 3:
		var col: Color = [Color("92d6d3"), Color("d7b7ef"), Color("ecce96")][i]
		var offset := Vector2(0, float(i - 1) * 3.0)
		canvas.draw_polyline(PackedVector2Array([source + Vector2(0, -6), tip + offset, end + offset * 1.6]), Color(col, alpha * 0.85), 1.15)
	var r := 4.0 + k * 5.0
	canvas.draw_polyline(PackedVector2Array([end + Vector2(0, -r), end + Vector2(r, 0), end + Vector2(0, r),
		end + Vector2(-r, 0), end + Vector2(0, -r)]), Color("c2eee1", alpha), 1.0)


static func _draw_skeleton_cast(canvas: CanvasItem, at: Vector2, source: Vector2, radius: float, kind: String, k: float) -> void:
	var alpha := 1.0 - k
	if kind == "grave_rally":
		# A broken bronze standard on the floor, followed by four pennants.
		var r := radius * minf(1.0, 0.42 + k * 1.5)
		for j in 4:
			var a := PI * 0.25 + float(j) * PI * 0.5
			var v := Vector2.from_angle(a)
			var p := (at + v * r).round()
			canvas.draw_arc(at, r, a - 0.22, a + 0.22, 8, Color("dbad77", alpha * 0.8), 1.1)
			canvas.draw_line(p, p + Vector2(0, -8), Color("e5c493", alpha), 1.0)
			canvas.draw_polyline(PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, -7),
				p + Vector2(4, -4), p + Vector2(0, -4)]), Color("e5c493", alpha), 1.0)
	elif kind == "crypt_parry":
		var guard_at := at + Vector2(0, -5)
		canvas.draw_arc(guard_at, 10.0, 3.2, 6.05, 18, Color("b9dfdc", alpha * 0.88), 1.0)
		canvas.draw_arc(guard_at, 8.0, 4.25, 5.60, 10, Color("e4f2dc", alpha * 0.9), 1.0)
	else:
		var mid := source.lerp(at, 0.48) + Vector2(0, -6.0)
		var aim := (at - source).normalized()
		var t := aim.orthogonal()
		var pts := PackedVector2Array([mid - t * 9.0, mid + aim * 5.0 - t * 4.0,
			mid + aim * 8.0, mid + aim * 2.0 + t * 7.0])
		canvas.draw_polyline(pts, Color("689fae", alpha * 0.74), 3.0)
		canvas.draw_polyline(pts, Color("d7eee4", alpha * 0.97), 1.0)
