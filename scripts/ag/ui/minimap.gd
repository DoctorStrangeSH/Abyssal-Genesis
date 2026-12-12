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
const Engraving = preload("res://scripts/ag/ui/minimap_engraving.gd")
const CORE := Color("ffdb91")
const FOE := Color("ff8576")
const ALLY := Color("9aead8")
const ELITE := Color("ffc17f")
const MUTED := Color("a1bbb8")
const ROOM_STAMPS := preload("res://art/ag/obsidian/map.room-stamps.png")
const STAMP_IDS := {"crypt": 0, "shrine": 1, "vault": 2, "vein": 3, "trap": 4}
const ROOM_NAMES := {"core": "Core", "plain": "Ordinary hall", "crypt": "Crypt", "shrine": "Shrine hall",
	"vault": "Vault hall", "vein": "Vein hall", "trap": "Trap hall"}

var sp
var cam: Camera2D
var view
var boss_points: Array[Vector2] = []
var on_jump: Callable
var on_zoom: Callable
var on_post: Callable
var dragging_fighter: Callable
var on_cancel: Callable
var detailed := false
var frame := Kit.hud_frame(0)
var size_button: Button
var home_button: Button
var threat_button: Button
var _last_tick := -1
var drag := false
var _grid: Grid
var _grid_version := -1
var _deposits: Array[Vector3i] = []  # x, y, kind
var _ground: ImageTexture
var _ground_size := Vector2i.ZERO
var _ground_detail := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): drag = false)
	visibility_changed.connect(func(): drag = false)
	home_button = _map_button(Loc.t("Core"), 52, "MapCore")
	home_button.tooltip_text = Loc.t("Centre on the Core")
	home_button.pressed.connect(_go_home)
	threat_button = _map_button("", 78, "MapThreat")
	threat_button.tooltip_text = Loc.t("Find the enemy nearest the Core")
	threat_button.pressed.connect(_go_threat)
	size_button = _map_button("+", 27, "MapSize")
	size_button.pressed.connect(func(): set_detail(not detailed))
	_update_targets()
	set_detail(false)


func _map_button(title: String, width: int, id: String) -> Button:
	var button := Kit.refine_hud_button(Kit.small_button(title, width, 22), false, 1)
	button.name = id
	add_child(button)
	button.reset_size.call_deferred()
	return button


func _go_home() -> void:
	var core: int = sp.organs.heart_uid()
	if core >= 0 and on_jump.is_valid():
		on_jump.call(sp.organs.cells_of(core)[0])


func _go_threat() -> void:
	var uid := _update_targets()
	if uid >= 0 and on_jump.is_valid():
		on_jump.call(sp.creatures.cell_of(sp.state.units[uid]))


func _update_targets() -> int:
	if sp == null or sp.state == null:
		return -1
	_last_tick = sp.state.tick
	var core: int = sp.organs.heart_uid()
	home_button.disabled = core < 0
	var nearest := -1
	var distance := INF
	var count := 0
	if core >= 0:
		var origin := Vector2(sp.organs.cells_of(core)[0])
		for u in sp.state.units.values():
			if u.team != "order" or u.hp <= 0 or u.get("hidden", false):
				continue
			count += 1
			var d := origin.distance_squared_to(sp.creatures.pos_of(u))
			if d < distance:
				distance = d
				nearest = int(u.uid)
	threat_button.disabled = nearest < 0
	threat_button.text = Loc.t("Foes %d") % count
	threat_button.add_theme_color_override("font_color", FOE)
	return nearest


func set_detail(enabled: bool) -> void:
	detailed = enabled
	size = DETAIL if detailed else COMPACT
	position = Vector2(1268.0 - size.x, 150.0 if detailed else 92.0)
	if size_button != null:
		home_button.position = Vector2(size.x - 171, 3)
		threat_button.position = Vector2(size.x - 115, 3)
		size_button.position = Vector2(size.x - 33, 3)
		size_button.text = "−" if detailed else "+"
		size_button.tooltip_text = Loc.t("Shrink map" if detailed else "Expand map")
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		if sp != null and sp.state != null and _last_tick != sp.state.tick:
			_update_targets()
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
	_ground = null
	_deposits.clear()
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if not g.is_floor(c):
				continue
			var tissue := g.tissue_at(c)
			if tissue in [Grid.T_BONE, Grid.T_VEIN, Grid.T_ORE, Grid.T_CAP, Grid.T_BATTERY]:
				_deposits.append(Vector3i(x, y, tissue))


func _engrave_terrain(r: Rect2, g: Grid) -> void:
	var target := Vector2i(r.size.round())
	if _ground == null or _ground_size != target or _ground_detail != detailed:
		_ground = ImageTexture.create_from_image(Engraving.bake(g, target, detailed))
		_ground_size = target
		_ground_detail = detailed
	draw_rect(r.grow(2.0), Color("090e14"))
	draw_rect(r.grow(2.0), Color("414049"), false, 1.0)
	draw_texture_rect(_ground, r, false)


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
		var width := 18.0 if minf(map_room.size.x, map_room.size.y) * cell >= 30.0 else 9.0
		var stamp := Rect2((pos - Vector2.ONE * width * 0.5).floor(), Vector2.ONE * width)
		draw_texture_rect_region(ROOM_STAMPS, stamp, Rect2(frame_index * 9, 0, 9, 9))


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
	var title := Loc.t(str(ROOM_NAMES.get(g.room_kind[room_index], "Ordinary hall")))
	var brief: String = view.hall_route_brief(room_index) if view != null else ""
	return title + ("\n" + brief if not brief.is_empty() else "")


## Pins that land in the same tiny map pocket keep both factions visible.
## Only ordinary units fold together; bosses, clones, cargo and warnings stay exact.
static func pin_groups(pins: Array, area: Rect2, step: float) -> Array:
	var ordered := pins.duplicate()
	ordered.sort_custom(func(a, b):
		var ap: Vector2 = a["at"]
		var bp: Vector2 = b["at"]
		return ap.x < bp.x or (ap.x == bp.x and ap.y < bp.y))
	var groups: Array = []
	var pockets := {}
	for pin in ordered:
		var at: Vector2 = pin["at"]
		var key := Vector2i(((at - area.position) / step).floor())
		var index := -1
		var distance := step * step
		for y in range(-1, 2):
			for x in range(-1, 2):
				for candidate in pockets.get(key + Vector2i(x, y), []):
					var d: float = at.distance_squared_to(groups[candidate]["anchor"])
					if d < distance:
						distance = d
						index = candidate
		if index < 0:
			index = groups.size()
			if not pockets.has(key):
				pockets[key] = []
			pockets[key].append(index)
			groups.append({"anchor": at, "ally": 0, "foe": 0, "last": at})
		var group: Dictionary = groups[index]
		group["last"] = at
		group["foe" if bool(pin["foe"]) else "ally"] += 1
	return groups


func _draw_unit_pin(at: Vector2, foe: bool) -> void:
	var p := at.round()
	var col := FOE if foe else ALLY
	# Stamped silhouettes stay legible on dark stone and on bright hazard tiles.
	draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), INK)
	draw_rect(Rect2(p - Vector2(1, 2), Vector2(3, 5)), INK)
	if foe:
		for sign in [-1, 1]:
			draw_rect(Rect2(p + Vector2(-1, sign), Vector2.ONE), col)
			draw_rect(Rect2(p + Vector2(1, sign), Vector2.ONE), col)
		draw_rect(Rect2(p, Vector2.ONE), col)
	else:
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), col)
		draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), col)
		draw_rect(Rect2(p, Vector2.ONE), Color("cff9e7"))


func _draw_unit_clusters(pins: Array, area: Rect2) -> void:
	var step := 6.0 if detailed else 5.0
	var groups := pin_groups(pins, area, step)
	# Paint mixed skirmishes last so a neighbouring lone mark cannot cover one.
	for group in groups:
		var ally := int(group["ally"])
		var foe := int(group["foe"])
		if ally == 0 or foe == 0:
			_draw_unit_pin(group["anchor"].lerp(group["last"], 0.5), foe > 0)
	for group in groups:
		var ally := int(group["ally"])
		var foe := int(group["foe"])
		var at: Vector2 = group["anchor"].lerp(group["last"], 0.5).round()
		if ally > 0 and foe > 0:
			# One split stamp, not a wider label that might cover a neighbouring pocket.
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), INK)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(1, 3)), ALLY)
			draw_rect(Rect2(at + Vector2(0, 0), Vector2.ONE), Color("cff9e7"))
			draw_rect(Rect2(at + Vector2(1, -1), Vector2.ONE), FOE)
			draw_rect(Rect2(at + Vector2(2, 0), Vector2.ONE), FOE)
			draw_rect(Rect2(at + Vector2(1, 1), Vector2.ONE), FOE)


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
	var heading := Loc.t("Dungeon map" if detailed else "Map").to_upper()
	if not view.squad.is_empty():
		heading = Loc.t("Squad ×%d") % view.squad.size() if detailed else "×%d" % view.squad.size()
	draw_string(ThemeDB.fallback_font, Vector2(9, 17), heading, HORIZONTAL_ALIGNMENT_LEFT, size.x - 182.0, 11, ALLY)
	_engrave_terrain(r, g)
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
		_corners(rr.grow(-1), Color(ALLY, 0.75), 4.0)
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
	var pins: Array = []
	var special: Array = []
	for u in sp.state.units.values():
		var p := _point(sp.creatures.pos_of(u), r, cell)
		var foe: bool = str(u["team"]) == "order"
		var mirrored := SecretArt.mirror(u)
		var child := SecretArt.child(u)
		var boss := bool(u.get("boss", false))
		var rewriting := rewrite_units.has(int(u["uid"]))
		var cargo := SeekerArt.cargo(u) > 0.0
		if mirrored or child or boss or rewriting or cargo:
			special.append({"p": p, "foe": foe, "mirrored": mirrored, "child": child, "boss": boss, "rewrite": rewriting, "cargo": cargo})
		else:
			pins.append({"at": p, "foe": foe})
	_draw_unit_clusters(pins, r)
	for u in special:
		var p: Vector2 = u["p"]
		var radius := 3.0 if bool(u["boss"]) else 2.1
		draw_circle(p, radius + 0.8, Color(INK, 0.95))
		if bool(u["mirrored"]):
			SecretArt.sigil(self, p, 3.0 if detailed else 2.45, SecretArt.COPY)
		elif bool(u["child"]):
			draw_circle(p, 1.65, SecretArt.COPY)
		elif bool(u["boss"]):
			_diamond(p, 3.4, FOE if bool(u["foe"]) else ALLY)
		else:
			_draw_unit_pin(p, bool(u["foe"]))
		if bool(u["cargo"]):
			SeekerArt.bag(self, p + Vector2(0, -3), 2.7 if detailed else 2.2)
		if bool(u["rewrite"]):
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
		var heart_pos := _point(view.organ_rect(heart).get_center() / float(view.CS) - Vector2(0.5, 0.5), r, cell)
		_diamond(heart_pos, 8.0 if detailed else 5.8, INK)
		_diamond(heart_pos, 6.4 if detailed else 4.8, CORE.darkened(0.30))
		_diamond(heart_pos, 4.1 if detailed else 3.1, CORE)
	_draw_view(r, cell)
	_draw_orders(r, cell)
	for i in boss_points.size():
		var center := _point(boss_points[i], r, cell).round()
		var tint := Color("9cdfff") if i else Color("ffd2a2")
		var reach := 6 if i else 9
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var pin: Vector2 = center + d * reach
			draw_rect(Rect2(pin - Vector2(2, 2), Vector2(5, 5)), INK)
			draw_rect(Rect2(pin - Vector2.ONE, Vector2(3, 3)), tint)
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
		_corners(frame, Color("d4ebdf", 0.68), 8.0)


func _corners(bounds: Rect2, color: Color, max_length: float) -> void:
	var length := minf(max_length, minf(bounds.size.x, bounds.size.y) * 0.5)
	if length <= 0.0:
		return
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := (bounds.get_center() + Vector2(x, y) * bounds.size * 0.5).round()
			draw_line(corner, corner - Vector2(x * length, 0), color, 1.0)
			draw_line(corner, corner - Vector2(0, y * length), color, 1.0)


func _draw_deposits(r: Rect2, cell: float) -> void:
	for d in _deposits:
		var col := Color("73a9ca") if d.z in [Grid.T_BONE, Grid.T_BATTERY] else Color("8fc099")
		if d.z == Grid.T_ORE:
			col = Color("bd8c65") if float(sp.state.ore_left.get("%d,%d" % [d.x, d.y], 1.0)) > 0.0 else Color("615a58")
		var at := _point(Vector2(d.x, d.y), r, cell)
		var tile := Vector2i(d.x, d.y)
		if d.z == Grid.T_ORE and view.ghost_def == "organ.ore_drill" and view.drill_sites.has(tile):
			_diamond(at, 3.0, Color("172027"))
			var ready := bool(view.drill_sites[tile])
			_diamond(at, 2.0, Color("a5e5bb") if ready else Color("ebbd74"))
			if not ready:
				_diamond(at, 0.9, Color("172027"))
		else:
			draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), col)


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
			3: _draw_unit_pin(p, false)
			4: _draw_unit_pin(p, true)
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


func _draw_orders(r: Rect2, cell: float) -> void:
	if view.carry_uid < 0:
		return
	if view.carry_room >= 0 and view.carry_room < sp.state.grid.rooms.size():
		var hall: Rect2i = sp.state.grid.rooms[view.carry_room]
		var area := Rect2(r.position + Vector2(hall.position) * cell, Vector2(hall.size) * cell)
		var col := ALLY if view.carry_preview.get("ok", false) else FOE
		draw_rect(area, Color(col, 0.25))
		_corners(area, col, 5)
	for uid in view.squad:
		if not sp.state.units.has(uid):
			continue
		var pos := _point(sp.creatures.pos_of(sp.state.units[uid]), r, cell)
		var col := CORE if uid == view.carry_uid else ALLY
		var post: Dictionary = view.carry_preview.get("orders", {}).get(uid, {})
		if not post.is_empty():
			var points := PackedVector2Array([pos])
			for c in post.route:
				points.append(_point(Vector2(c), r, cell))
			if points.size() > 1:
				draw_polyline(points, Color(col, 0.85), 1.4)
			_diamond(_point(Vector2(post.cell), r, cell), 2.5, col)
		draw_arc(pos, 5, 0, TAU, 16, INK, 3)
		draw_arc(pos, 5, 0, TAU, 16, col, 1.5)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var tile := point_to_cell(e.position)
		if tile.x >= 0 and on_zoom.is_valid():
			on_zoom.call(tile, 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			accept_event()
		return
	if e is InputEventMouseButton and view != null and view.carry_uid >= 0:
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and on_cancel.is_valid():
			drag = false
			on_cancel.call()
			accept_event()
			return
		if e.button_index == MOUSE_BUTTON_LEFT and on_post.is_valid():
			drag = false
			var cell := point_to_cell(e.position)
			if cell.x >= 0 and (e.pressed or (dragging_fighter.is_valid() and dragging_fighter.call())):
				on_post.call(cell)
			accept_event()
			return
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
