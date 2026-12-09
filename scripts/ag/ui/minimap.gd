extends Control
## Tactical overview. The terrain is cached; forecasts, troops and camera stay live.

const ChorusArt = preload("res://scripts/ag/ui/chorus_art.gd")
const SeekerArt = preload("res://scripts/ag/ui/seeker_art.gd")
const SecretArt = preload("res://scripts/ag/ui/secret_boss_art.gd")
const PrimordialArt = preload("res://scripts/ag/ui/primordial_art.gd")
const DawnDrillArt = preload("res://scripts/ag/ui/dawn_drill_art.gd")
const NerveArt = preload("res://scripts/ag/ui/nerve_art.gd")
const GuardianArt = preload("res://scripts/ag/ui/guardian_art.gd")
const CrystalArt = preload("res://scripts/ag/ui/crystal_art.gd")
const AshArt = preload("res://scripts/ag/ui/ash_art.gd")
const CollectorArt = preload("res://scripts/ag/ui/collector_art.gd")
const LabsArt = preload("res://scripts/ag/ui/labs_art.gd")
const KeeperArt = preload("res://scripts/ag/ui/keeper_art.gd")
const MinesArt = preload("res://scripts/ag/ui/mines_art.gd")
const FungalArt = preload("res://scripts/ag/ui/fungal_art.gd")
const RootSigns = preload("res://scripts/ag/ui/root_signs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const COMPACT := Vector2(230, 146)
const DETAIL := Vector2(410, 267)
const INK := Color("0e171e")
const LINE := Color("514043")
const CORRIDOR := Color("3b494f")
const CORE := Color("ffdb91")
const FOE := Color("ff8576")
const ALLY := Color("9aead8")
const ELITE := Color("ffc17f")
const MUTED := Color("a1bbb8")
const ROOM_STAMPS := preload("res://art/ag/obsidian/map.room-stamps.png")
const STAMP_IDS := {"crypt": 0, "shrine": 1, "vault": 2, "vein": 3, "trap": 4}
const ROOM_NAMES := {"core": "Core", "plain": "Ordinary hall", "crypt": "Crypt", "shrine": "Shrine hall",
	"vault": "Vault hall", "vein": "Vein hall", "trap": "Trap hall"}
const HALL_COL := {"core": Color("665846"), "plain": Color("48535e"), "vein": Color("38696d"),
	"crypt": Color("655968"), "shrine": Color("554975"), "trap": Color("695245"), "vault": Color("665b45")}

var sp
var cam: Camera2D
var view
var on_jump: Callable
var detailed := false
var frame := Kit.hud_frame(0)
var size_button: Button
var drag := false
var _grid: Grid
var _grid_version := -1
var _strips: Array[Vector4i] = []  # horizontal spans: x, y, cells, hall
var _deposits: Array[Vector3i] = []  # x, y, kind
var _coast := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): drag = false)
	visibility_changed.connect(func(): drag = false)
	size_button = Kit.refine_hud_button(Kit.small_button("+", 23, 20))
	size_button.pressed.connect(func(): set_detail(not detailed))
	add_child(size_button)
	set_detail(false)


func set_detail(enabled: bool) -> void:
	detailed = enabled
	size = DETAIL if detailed else COMPACT
	position = Vector2(1268.0 - size.x, 150.0 if detailed else 92.0)
	if size_button != null:
		size_button.position = Vector2(size.x - 29.0, 4.0)
		size_button.text = "−" if detailed else "+"
		size_button.tooltip_text = Loc.t("Shrink map" if detailed else "Expand map")
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Fit the real dungeon dimensions, including taller or larger maps, without stretching.
static func fit_map(grid_size: Vector2i, area: Rect2) -> Rect2:
	if grid_size.x <= 0 or grid_size.y <= 0:
		return Rect2()
	var scale := minf(area.size.x / grid_size.x, area.size.y / grid_size.y)
	var fitted := Vector2(grid_size) * scale
	return Rect2(area.get_center() - fitted * 0.5, fitted)


func map_rect() -> Rect2:
	if sp == null or sp.state == null or sp.state.grid == null:
		return Rect2()
	var g: Grid = sp.state.grid
	# Map points and circular warning glyphs need room above both rows of labels.
	var footer := 35.0
	if detailed:
		footer = 57.0 if _legend_kind() == "" else 74.0
	return fit_map(Vector2i(g.w, g.h), Rect2(8, 29, size.x - 16.0, size.y - footer))


func _legend_kind() -> String:
	match str(sp.state.biome_id):
		"biome.drill": return "drill"
		"biome.core": return "primordial"
		"biome.nerve": return "nerve"
		"biome.crystal": return "crystal"
		"biome.ash": return "ash"
		"biome.labs": return "labs"
		"biome.mines": return "mines"
		"biome.fungal": return "spore"
		"biome.roots":
			return "roots" if _root_legend(sp.roots.terrain_preview()) else ""
	return ""


func point_to_cell(local: Vector2) -> Vector2i:
	var r := map_rect()
	if not r.has_point(local) or not r.has_area():
		return Vector2i(-1, -1)
	var g: Grid = sp.state.grid
	return Vector2i(((local - r.position) / r.size * Vector2(g.w, g.h)).floor())


func _point(tile: Vector2, r: Rect2, cell: float) -> Vector2:
	return r.position + (tile + Vector2(0.5, 0.5)) * cell


func _bake(g: Grid, version: int) -> void:
	if _grid == g and _grid_version == version:
		return
	_grid = g
	_grid_version = version
	_strips.clear()
	_deposits.clear()
	_coast.clear()
	for y in g.h:
		var start := 0
		var kind := -2
		for x in range(g.w + 1):
			var next := -2
			if x < g.w:
				var c := Vector2i(x, y)
				if g.is_floor(c):
					next = g.room[g.idx(c)]
					_append_shore(g, c, _coast)
					var tissue := g.tissue_at(c)
					if tissue in [Grid.T_BONE, Grid.T_VEIN, Grid.T_ORE, Grid.T_CAP, Grid.T_BATTERY]:
						_deposits.append(Vector3i(x, y, tissue))
			if next != kind:
				if kind >= -1:
					_strips.append(Vector4i(start, y, x - start, kind))
				start = x
				kind = next


## Edges only between walkable stone and rock, never across doorways or corridors.
static func _append_shore(g: Grid, c: Vector2i, out: PackedVector2Array) -> void:
	if not g.is_floor(c):
		return
	var a := Vector2(c)
	if not g.is_floor(c + Vector2i.UP):
		out.append(a)
		out.append(a + Vector2.RIGHT)
	if not g.is_floor(c + Vector2i.LEFT):
		out.append(a)
		out.append(a + Vector2.DOWN)
	if not g.is_floor(c + Vector2i.DOWN):
		out.append(a + Vector2.DOWN)
		out.append(a + Vector2.ONE)
	if not g.is_floor(c + Vector2i.RIGHT):
		out.append(a + Vector2.RIGHT)
		out.append(a + Vector2.ONE)


func _engrave_terrain(r: Rect2, cell: float, g: Grid) -> void:
	draw_rect(r.grow(2.0), Color("131822"))
	draw_rect(r.grow(2.0), Color("352e34"), false, 1.0)
	if detailed:
		for x in range(0, g.w, 8):
			var px := r.position.x + float(x) * cell
			draw_line(Vector2(px, r.position.y), Vector2(px, r.end.y), Color("252733"))
		for y in range(0, g.h, 8):
			var py := r.position.y + float(y) * cell
			draw_line(Vector2(r.position.x, py), Vector2(r.end.x, py), Color("252733"))


func _stamp_rooms(r: Rect2, cell: float, g: Grid, posts: Dictionary) -> void:
	if not detailed:
		return
	for ri in g.rooms.size():
		var kind := str(g.room_kind[ri]) if ri < g.room_kind.size() else "plain"
		var frame_index: int = STAMP_IDS.get(kind, -1)
		if frame_index < 0 or posts.has(ri):
			continue
		var map_room: Rect2i = g.rooms[ri]
		if minf(map_room.size.x, map_room.size.y) * cell < 12.0:
			continue
		var pos := _point(Vector2(g.room_center(ri)), r, cell).round()
		var stamp := Rect2(pos - Vector2(4, 4), Vector2(9, 9))
		draw_texture_rect_region(ROOM_STAMPS, stamp, Rect2(frame_index * 9, 0, 9, 9), Color(1, 1, 1, 0.82))


func _get_tooltip(at: Vector2) -> String:
	if sp == null or sp.state == null or sp.state.grid == null:
		return ""
	var g: Grid = sp.state.grid
	var tile := point_to_cell(at)
	if not g.is_floor(tile):
		return ""
	var room_index: int = g.room[g.idx(tile)]
	if room_index < 0 or room_index >= g.room_kind.size():
		return ""
	return Loc.t(str(ROOM_NAMES.get(g.room_kind[room_index], "Ordinary hall")))


func _draw() -> void:
	if sp == null or sp.state == null or sp.state.grid == null:
		return
	var g: Grid = sp.state.grid
	var r := map_rect()
	if not r.has_area():
		return
	_bake(g, int(sp.state.grid_version))
	var cell := r.size.x / g.w
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	draw_line(Vector2(8, 25), Vector2(size.x - 8, 25), LINE)
	draw_string(ThemeDB.fallback_font, Vector2(9, 17), Loc.t("Dungeon map").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44.0, 11, MUTED)
	_engrave_terrain(r, cell, g)
	# The outlines and deposits are subordinate to entrances and moving units.
	for span in _strips:
		var shade: Color = CORRIDOR if span.w < 0 else HALL_COL.get(str(g.room_kind[span.w]) if span.w < g.room_kind.size() else "plain", HALL_COL["plain"])
		draw_rect(Rect2(r.position + Vector2(span.x, span.y) * cell, Vector2(span.z, 1) * cell), shade.darkened(0.30))
		draw_rect(Rect2(r.position + Vector2(span.x, span.y) * cell, Vector2(span.z, 1) * cell), Color(shade, 0.26))
	if _coast.size() >= 2:
		draw_set_transform(r.position, 0.0, Vector2.ONE * cell)
		draw_multiline(_coast, Color("6a7580", 0.61 if detailed else 0.39), -1.0)
		draw_set_transform(Vector2.ZERO)
	if detailed and sp.spores.active():
		var tint := FungalArt.spore_tint(sp.state.mods)
		for i in g.spore.size():
			if g.spore[i] != 0:
				var pos := r.position + Vector2(i % g.w, floori(float(i) / g.w)) * cell
				draw_rect(Rect2(pos, Vector2.ONE * cell), Color(tint, 0.53))
	if sp.water.active():
		for i in g.tissue.size():
			if g.tissue[i] == Grid.T_WATER and g.floor[i] == Grid.FLOOR:
				var pos := r.position + Vector2(i % g.w, floori(float(i) / g.w)) * cell
				draw_rect(Rect2(pos, Vector2.ONE * cell), Color(MinesArt.WATER, 0.63))
		var current: Dictionary = view.mine_current()
		for c in current:
			var p := _point(Vector2(c), r, cell)
			var col := MinesArt.HOSTILE if bool(current[c]) else MinesArt.CAPTURED
			draw_rect(Rect2(p - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(col, 0.88))
	for ri in g.rooms.size():
		if not sp.halls.is_claimed(ri):
			continue
		var room: Rect2i = g.rooms[ri]
		var rr := Rect2(r.position + Vector2(room.position) * cell, Vector2(room.size) * cell)
		draw_rect(rr, Color(ALLY, 0.49), false, 1.0)
	if detailed:
		for i in g.floor.size():
			if g.sealed[i] != 0 or (g.bulkhead[i] != 0 and not sp.quarantine.active()):
				var closed := _point(Vector2(i % g.w, i / g.w), r, cell)
				draw_line(closed - Vector2(2, 2), closed + Vector2(2, 2), Color("e4af78"), 1.4)
				draw_line(closed + Vector2(-2, 2), closed + Vector2(2, -2), Color("e4af78"), 1.4)
	if view.show_network:
		for c in sp.state.network:
			draw_circle(_point(Vector2(c), r, cell), 1.3, Color(ALLY, 0.56))
	if sp.drill.active():
		_draw_drill_route(r, cell)
	if sp.root_song.active():
		var singing: bool = sp.root_song.singing()
		for c in sp.root_song.stars():
			var at := _point(Vector2(c), r, cell)
			if detailed or singing:
				var radius: float = sp.root_song.k("light") * cell
				draw_arc(at, radius, 0.0, TAU, 22, Color(PrimordialArt.LIGHT, 0.72 if singing else 0.46), 1.0)
			PrimordialArt.star(self, at, 2.4 if detailed else 1.65)
	var forecast: Dictionary = view.minimap_forecast()
	_stamp_rooms(r, cell, g, forecast.get("posts", {}))
	if detailed:
		_draw_deposits(r, cell)
	var elite: Vector2i = forecast.get("elite", Vector2i(-1, -1))
	var new_entries: Array = forecast.get("new_entries", [])
	var boss_entry: Vector2i = forecast.get("boss_entry", Vector2i(-1, -1))
	for route in forecast.get("routes", []):
		if route.size() < 2:
			continue
		var points := PackedVector2Array()
		for c in route:
			points.append(_point(Vector2(c), r, cell))
		var color := ELITE if route[0] == elite else FOE
		draw_polyline(points, Color(INK, 0.8), 3.0)
		draw_polyline(points, Color(color, 0.82), 1.4)
	var terrain: Dictionary = forecast.get("root_terrain", {})
	for kind in ["open", "close", "held"]:
		for c in terrain.get(kind, []):
			var p := _point(Vector2(c), r, cell)
			RootSigns.paint(self, p, kind, 2.6 if detailed else 1.8, 1.3)
	for c in FungalArt.spread(sp):
		FungalArt.forecast_mark(self, _point(Vector2(c), r, cell), 2.4 if detailed else 1.6)
	for uid in sp.bosses.bosses():
		var cloud := FungalArt.cloud(sp.state.units[uid])
		if not cloud.is_empty():
			var pos := _point(Vector2(cloud["at"]), r, cell)
			var radius := float(cloud["radius"]) * cell
			draw_arc(pos, radius, 0.0, TAU, 22, FungalArt.INK, 3.0)
			draw_arc(pos, radius, 0.0, TAU, 22, FungalArt.DANGER, 1.6)
	if sp.water.active():
		var changes := MinesArt.spread(sp)
		for kind in ["flood", "dam"]:
			for c in changes[kind]:
				MinesArt.flood_mark(self, _point(Vector2(c), r, cell), 2.4 if detailed else 1.7, kind == "dam")
		for c in sp.water.pumps():
			MinesArt.pump_mark(self, _point(Vector2(c), r, cell), 3.2 if detailed else 2.2, not sp.water.seized(c))
	for warning in view.keeper_casts().values():
		for kind in ["flood", "surge"]:
			if not warning.has(kind):
				continue
			var cast: Dictionary = warning[kind]
			for c in cast["cells"]:
				var pt := _point(Vector2(c), r, cell)
				draw_rect(Rect2(pt - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(KeeperArt.color(kind), 0.89))
			KeeperArt.mark(self, _point(Vector2(cast["at"]), r, cell), kind, 3.0 if detailed else 2.5)
	if sp.quarantine.active():
		var status: Dictionary = view.lab_map()
		for c in status["doors"]:
			var kind := str(status["doors"][c]["kind"])
			if detailed or kind != "open":
				LabsArt.mark(self, _point(Vector2(c), r, cell), kind, 2.0 if detailed else 1.6)
		for c in status["terminals"]:
			LabsArt.terminal(self, _point(Vector2(c), r, cell), bool(status["terminals"][c]))
	var ash: Dictionary = view.ash_map()
	for c in ash.get("burning", []):
		var p := _point(Vector2(c), r, cell)
		draw_rect(Rect2(p - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(AshArt.FLAME, 0.85))
	for c in ash.get("forecast", {}):
		var p := _point(Vector2(c), r, cell)
		draw_rect(Rect2(p - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(AshArt.WARN, 0.82), false, 1.0)
	for c in ash.get("vents", []):
		var p := _point(Vector2(c), r, cell)
		if float(ash["left"]) > 0.0:
			AshArt.warn_mark(self, p, 2.4 if detailed else 1.9)
		elif detailed:
			draw_circle(p, 1.8, AshArt.FLAME, false, 1.0)
	for eruption in view.eruptions().values():
		for c in eruption["cells"]:
			var p := _point(Vector2(c), r, cell)
			draw_rect(Rect2(p - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(AshArt.ERUPTION, 0.82), false, 1.0)
		AshArt.eruption_mark(self, _point(Vector2(eruption["at"]), r, cell), 2.8 if detailed else 2.0)
	var crystal: Dictionary = view.crystal_map()
	for c in crystal.get("crystals", []):
		var p := _point(Vector2(c), r, cell)
		if float(crystal["left"]) > 0.0:
			var radius := float(crystal["radius"]) * cell
			draw_circle(p, radius, Color(CrystalArt.LIGHT, 0.12))
			draw_arc(p, radius, 0.0, TAU, 22, CrystalArt.LIGHT, 1.2)
		if detailed or float(crystal["left"]) > 0.0:
			CrystalArt.mark(self, p, 2.7, "crystal")
	for c in crystal.get("notes", []):
		if detailed:
			CrystalArt.mark(self, _point(Vector2(c), r, cell), 2.7, "note")
	for uid in crystal.get("effects", {}):
		if sp.state.organs.has(uid):
			var cells: Array = sp.organs.cells_of(int(uid))
			if not cells.is_empty():
				CrystalArt.mark(self, _point(Vector2(cells[0]), r, cell), 2.4, crystal["effects"][uid])
	for uid in view.guardian_map():
		if not sp.state.units.has(uid):
			continue
		var status: Dictionary = view.guardian_map()[uid]
		var p := _point(sp.creatures.pos_of(sp.state.units[uid]), r, cell)
		var cast: Dictionary = status["cast"]
		if not cast.is_empty():
			var col := GuardianArt.MOMENT if cast["kind"] == "last" else GuardianArt.SHIELD
			draw_arc(p, float(cast["radius"]) * cell, 0.0, TAU, 26, col, 1.2)
		for n in status["notes"]:
			if sp.state.units.has(n):
				var q := _point(sp.creatures.pos_of(sp.state.units[n]), r, cell)
				draw_line(p, q, Color(GuardianArt.SHIELD, 0.8), 1.2)
	var nerve: Dictionary = view.nerve_map()
	if detailed:
		for c in nerve.get("threads", []):
			var p := _point(Vector2(c), r, cell)
			draw_rect(Rect2(p - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), Color(NerveArt.THREAD, 0.58))
	var risk: Dictionary = nerve.get("warning", {})
	if not risk.is_empty() and sp.state.organs.has(risk["target"]):
		var tiles: Array = sp.organs.cells_of(int(risk["target"]))
		if not tiles.is_empty():
			var p := _point(Vector2(tiles[0]), r, cell)
			if risk["from"].x >= 0:
				draw_line(_point(Vector2(risk["from"]), r, cell), p, NerveArt.WARN, 1.0)
			NerveArt.mark(self, p, 3.4 if detailed else 2.8, false)
	for uid in nerve.get("seized", {}):
		if sp.state.organs.has(uid):
			var tiles: Array = sp.organs.cells_of(int(uid))
			if not tiles.is_empty():
				var p := _point(Vector2(tiles[0]), r, cell)
				NerveArt.mark(self, p, 3.4 if detailed else 2.8, true)
	for uid in view.chorus_map():
		if not sp.state.units.has(uid):
			continue
		var status: Dictionary = view.chorus_map()[uid]
		var at := _point(sp.creatures.pos_of(sp.state.units[uid]), r, cell)
		for target in status["targets"] + status["drain"]:
			if not sp.state.organs.has(target):
				continue
			var tiles: Array = sp.organs.cells_of(int(target))
			if tiles.is_empty():
				continue
			var to := _point(Vector2(tiles[0]), r, cell)
			var drain: bool = target in status["drain"]
			draw_line(at, to, Color(NerveArt.INK, 0.9), 2.8)
			draw_line(at, to, ChorusArt.DRAIN if drain else NerveArt.WARN, 1.15)
			NerveArt.mark(self, to, 3.4 if detailed else 2.8, drain)
	var trial: Dictionary = sp.roots.ore_trial()
	if not trial.is_empty():
		var ore: Array = trial["ore"]
		var marker := _point(Vector2(ore[0], ore[1]), r, cell)
		_diamond(marker, 3.8, CORE)
		draw_arc(marker, 6.0, 0, TAU, 20, CORE, 1.2)
	var rewrite_units := {}
	for warn in sp.bosses.warnings():
		if warn["kind"] == "bore":
			for p in warn["cells"]:
				var c := _point(Vector2(p[0], p[1]), r, cell)
				draw_rect(Rect2(c - Vector2.ONE * cell * 0.5, Vector2.ONE * cell), DawnDrillArt.PLAN)
		elif warn["kind"] == "rewrite":
			var p := _point(warn["at"], r, cell)
			var radius := float(warn["radius"]) * cell
			draw_arc(p, radius, 0, TAU, 26, INK, 3.2)
			draw_arc(p, radius, 0, TAU, 26, SecretArt.REWRITE, 1.5)
			for uid in warn["units"]:
				rewrite_units[int(uid)] = true
		else:
			var p := _point(warn["at"], r, cell)
			var radius := maxf(float(warn["radius"]) * cell, 4.0)
			draw_arc(p, radius, 0, TAU, 24, INK, 3.2)
			var sunburst: bool = warn["kind"] == "sunburst"
			draw_arc(p, radius, 0, TAU, 24, PrimordialArt.WARN if sunburst else CORE, 1.5)
			if sunburst:
				for uid in warn["organs"]:
					var tiles: Array = sp.organs.cells_of(int(uid))
					if not tiles.is_empty():
						var anchor := Vector2(tiles[0])
						for c in tiles:
							if Vector2(c).distance_squared_to(warn["at"]) < anchor.distance_squared_to(warn["at"]):
								anchor = Vector2(c)
						PrimordialArt.target(self, _point(anchor, r, cell), 2.2)
				PrimordialArt.target(self, p, 3.4 if detailed else 2.6)
	for e in g.entrances:
		var entry := _point(Vector2(e), r, cell)
		_triangle(entry, 3.6 if detailed else 2.7, ELITE if e == elite else FOE)
		if e == boss_entry:
			_diamond(entry, 4.7, CORE)
			draw_arc(entry, 7.0, 0, TAU, 20, CORE, 1.6)
		elif e == elite:
			draw_arc(entry, 6.0, 0, TAU, 16, ELITE, 1.0)
		if e != boss_entry and new_entries.has(e):
			draw_arc(entry, 5.3 if detailed else 4.7, 0, TAU, 20, Color("9aeee0"), 1.4)
	for ri in forecast.get("posts", {}):
		var p := _point(Vector2(g.room_center(int(ri))), r, cell)
		var staffed: bool = not sp.creatures.garrison(int(ri)).is_empty()
		_post(p, ALLY if staffed else CORE, staffed)
	for u in sp.state.units.values():
		var p := _point(sp.creatures.pos_of(u), r, cell)
		var foe: bool = str(u["team"]) == "order"
		var radius := 3.0 if bool(u.get("boss", false)) else (2.1 if detailed else 1.6)
		draw_circle(p, radius + 0.8, Color(INK, 0.95))
		if SecretArt.mirror(u):
			SecretArt.sigil(self, p, 3.0 if detailed else 2.45, SecretArt.COPY)
		elif SecretArt.child(u):
			draw_circle(p, 1.65, SecretArt.COPY)
		else:
			draw_circle(p, radius, FOE if foe else ALLY)
		if SeekerArt.cargo(u) > 0.0:
			SeekerArt.bag(self, p + Vector2(0, -3), 2.7 if detailed else 2.2)
		if rewrite_units.has(int(u["uid"])):
			draw_arc(p, radius + 1.1, 0.0, TAU, 12, SecretArt.REWRITE, 1.1)
	# Carriers are marked afresh after any successful theft, including saved encounters.
	for u in sp.state.units.values():
		if CollectorArt.carried(u) > 0:
			var p := _point(sp.creatures.pos_of(u), r, cell)
			CollectorArt.gem(self, p + Vector2(0, -4), 2.2 if detailed else 1.8)
		var sample := CollectorArt.sample(sp, u)
		if not sample.is_empty():
			var tiles: Array = sp.organs.cells_of(sample["target"])
			if not tiles.is_empty():
				var p := _point(Vector2(tiles[0]), r, cell)
				var solid := bool(sample["takes_rune"])
				CollectorArt.gem(self, p + Vector2(5, 0), 2.5, CollectorArt.GOLD if solid else CollectorArt.EMPTY, false)
	for status in view.guardian_map().values():
		for n in status["notes"]:
			if sp.state.units.has(n):
				var q := _point(sp.creatures.pos_of(sp.state.units[n]), r, cell)
				GuardianArt.gem(self, q, 2.8 if detailed else 2.1)
	var heart: int = sp.organs.heart_uid()
	if heart >= 0:
		var heart_pos := _point(Vector2(sp.organs.cells_of(heart)[0]), r, cell)
		_diamond(heart_pos, 5.1 if detailed else 4.3, CORE)
	_draw_view(r, cell)
	if detailed:
		_draw_legend()
		match _legend_kind():
			"drill": _draw_drill_legend()
			"primordial": _draw_primordial_legend()
			"nerve": _draw_nerve_legend()
			"crystal": _draw_crystal_legend()
			"ash": _draw_ash_legend()
			"labs": _draw_labs_legend()
			"mines": _draw_mines_legend()
			"spore": _draw_spore_legend()
			"roots": _draw_root_legend(terrain)


func _draw_drill_route(r: Rect2, cell: float) -> void:
	var g = sp.state.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_BORE and g.floor[i] == Grid.FLOOR:
			var pos := r.position + Vector2(i % g.w, floori(float(i) / g.w)) * cell
			draw_rect(Rect2(pos, Vector2.ONE * cell), DawnDrillArt.SCAR)
	var plan := DawnDrillArt.route(sp)
	if plan.is_empty():
		return
	var jammed: bool = not plan["plugs"].is_empty()
	var color := DawnDrillArt.JAM if jammed else DawnDrillArt.PLAN
	var points := PackedVector2Array()
	for c in plan["cells"]:
		points.append(_point(Vector2(c), r, cell))
	var stop: Vector2i = plan["stop"] if jammed else plan["breach"]
	var at := _point(Vector2(stop), r, cell)
	points.append(at)
	if points.size() > 1:
		draw_polyline(points, DawnDrillArt.INK, 3.2)
		draw_polyline(points, color, 1.4)
	DawnDrillArt.marker(self, at, 3.2 if detailed else 2.6, color, jammed)


func _draw_primordial_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 2:
		var at := Vector2(x, y)
		if i == 0:
			PrimordialArt.star(self, at, 2.7)
		else:
			PrimordialArt.target(self, at, 2.7)
		var label := Loc.t(["Shelter in starlight", "Sunburst target"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _draw_drill_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 3:
		var at := Vector2(x, y)
		if i == 2:
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), DawnDrillArt.SCAR, 2.0)
		else:
			DawnDrillArt.marker(self, at, 2.7, DawnDrillArt.PLAN if i == 0 else DawnDrillArt.JAM, i == 1)
		var label := Loc.t(["Planned tunnel", "Drill jam", "Bored rock"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _draw_view(r: Rect2, cell: float) -> void:
	if cam == null or view == null:
		return
	var inverse: Transform2D = view.get_global_transform_with_canvas().affine_inverse()
	var world := inverse * get_viewport_rect()
	var ratio := cell / float(view.CS)
	var frame := Rect2(r.position + world.position * ratio, world.size * ratio).intersection(r)
	if frame.has_area():
		draw_rect(frame, Color(0.92, 1.0, 1.0, 0.025))
		var length := minf(9.0, minf(frame.size.x, frame.size.y) * 0.5)
		for x in [-1, 1]:
			for y in [-1, 1]:
				var corner := frame.get_center() + Vector2(x, y) * frame.size * 0.5
				var color := Color("d4ebdf", 0.82)
				draw_line(corner, corner - Vector2(x * length, 0), color, 1.0)
				draw_line(corner, corner - Vector2(0, y * length), color, 1.0)


func _draw_deposits(r: Rect2, cell: float) -> void:
	for d in _deposits:
		var col := Color("73a9ca") if d.z in [Grid.T_BONE, Grid.T_BATTERY] else Color("8fc099")
		if d.z == Grid.T_ORE:
			col = Color("bd8c65") if float(sp.state.ore_left.get("%d,%d" % [d.x, d.y], 1.0)) > 0.0 else Color("615a58")
		draw_rect(Rect2(_point(Vector2(d.x, d.y), r, cell) - Vector2.ONE, Vector2(2, 2)), col)


func _triangle(p: Vector2, radius: float, color: Color) -> void:
	var vertices := PackedVector2Array([p + Vector2(0, -radius), p + Vector2(-radius, radius), p + Vector2(radius, radius)])
	draw_colored_polygon(vertices, color)


func _post(p: Vector2, color: Color, staffed: bool) -> void:
	var r := Rect2(p - Vector2(3, 3), Vector2(6, 6))
	draw_rect(r, INK)
	draw_rect(r, color, false, 1.0)
	if staffed:
		draw_rect(r.grow(-1), color)


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -radius), p + Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(radius, 0)]), color)


func _draw_legend() -> void:
	var y := size.y - 13.0
	draw_line(Vector2(8, y - 11), Vector2(size.x - 8, y - 11), LINE)
	var x := 12.0
	for i in 5:
		var p := Vector2(x + 4, y)
		match i:
			0: _diamond(p, 4, CORE)
			1: _triangle(p, 3, FOE)
			2: _post(p, CORE, false)
			3: draw_circle(p, 2, ALLY)
			4: draw_circle(p, 2, FOE)
		var text := Loc.t(["Core", "Entrance", "Post", "Allies", "Invaders"][i])
		var font := ThemeDB.fallback_font
		draw_string(font, p + Vector2(9, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 29.0


func _root_legend(terrain: Dictionary) -> bool:
	return not terrain.get("open", []).is_empty() or not terrain.get("close", []).is_empty() or not terrain.get("held", []).is_empty()


func _draw_root_legend(terrain: Dictionary) -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 12.0
	var dawn := Loc.t("At dawn:")
	draw_string(font, Vector2(x, y + 4), dawn, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	x += font.get_string_size(dawn, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 17.0
	var labels := {"open": "Opens", "close": "Grows shut", "held": "Held by a channel"}
	for kind in labels:
		if terrain.get(kind, []).is_empty():
			continue
		var text := Loc.t(labels[kind])
		RootSigns.paint(self, Vector2(x, y), kind, 3.0, 1.3)
		draw_string(font, Vector2(x + 9.0, y + 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 25.0


func _draw_spore_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 3:
		var at := Vector2(x, y)
		match i:
			0: draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), FungalArt.spore_tint(sp.state.mods))
			1: FungalArt.forecast_mark(self, at, 3.0)
			2: draw_arc(at, 3.4, 0.0, TAU, 12, FungalArt.DANGER, 1.5)
		var label := Loc.t(["Spore patches", "Spreads at dawn", "Spore impact"][i])
		draw_string(font, at + Vector2(9, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 25.0


func _draw_mines_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 5:
		var at := Vector2(x, y)
		match i:
			0: draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), MinesArt.WATER)
			1, 2: MinesArt.flood_mark(self, at, 2.5, i == 2)
			3, 4: MinesArt.pump_mark(self, at, 3.0, i == 3)
		var label := Loc.t(["Water", "Will flood", "Dam", "Hostile pump", "Your pump"][i])
		draw_string(font, at + Vector2(7, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 22.0


func _draw_labs_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 4:
		var at := Vector2(x, y)
		if i == 3:
			LabsArt.terminal(self, at, false)
		else:
			LabsArt.mark(self, at, ["open", "planned", "closed"][i], 2.7)
		var label := Loc.t(["Open passage", "Closes at dawn", "Bulkhead sealed", "Terminal"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _draw_ash_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 4:
		var at := Vector2(x, y)
		match i:
			0: draw_circle(at, 2.4, AshArt.FLAME, false, 1.0)
			1: draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), AshArt.FLAME)
			2: AshArt.warn_mark(self, at, 3.0)
			3: AshArt.eruption_mark(self, at, 3.0)
		var label := Loc.t(["Ember vent", "Burning now", "About to flare", "Eruption"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _draw_crystal_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 4:
		var at := Vector2(x, y)
		CrystalArt.mark(self, at, 2.6, ["crystal", "tuned", "asleep", "note"][i])
		var label := Loc.t(["Singing crystal", "Rune boost", "Asleep", "Lullaby note"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _draw_nerve_legend() -> void:
	var y := size.y - 29.0
	draw_line(Vector2(8, y - 10), Vector2(size.x - 8, y - 10), LINE)
	var font := ThemeDB.fallback_font
	var x := 14.0
	for i in 3:
		var at := Vector2(x, y)
		if i == 0:
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), NerveArt.THREAD, 2.0)
		else:
			NerveArt.mark(self, at, 2.6, i == 2)
		var label := Loc.t(["Memory thread", "Chorus target", "Seized structure"][i])
		draw_string(font, at + Vector2(8, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 23.0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drag = e.pressed and point_to_cell(e.position).x >= 0
		if drag:
			_jump(e.position)
		accept_event()
	elif e is InputEventMouseMotion and drag and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_jump(e.position)
		accept_event()


func _jump(local: Vector2) -> void:
	var cell := point_to_cell(local)
	if cell.x >= 0 and on_jump.is_valid():
		on_jump.call(cell)
