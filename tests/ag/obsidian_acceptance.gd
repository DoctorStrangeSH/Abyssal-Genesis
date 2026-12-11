extends Node
## Graphical smoke matrix: the ten actual biome scenes without licensed optional art.

const Run = preload("res://scenes/ag/run.tscn")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Bar = preload("res://scripts/ag/ui/resource_bar.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Mini = preload("res://scripts/ag/ui/minimap.gd")
const Atmosphere = preload("res://scripts/ag/ui/dungeon_atmosphere.gd")

const PALETTE := {
	"biome.catacombs": "obsidian", "biome.roots": "roots", "biome.fungal": "fungal",
	"biome.mines": "mines", "biome.labs": "labs", "biome.ash": "ash",
	"biome.crystal": "crystal", "biome.nerve": "nerve", "biome.drill": "dawn_drill",
	"biome.core": "primordial",
}

var failures := 0
var capture := ""


func _ready() -> void:
	exercise.call_deferred()


func exercise() -> void:
	Saves.dir = "user://ag_obsidian_accept_%d/" % OS.get_process_id()
	Achievements.disabled = true
	Loc.set_language("ru", false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	if capture != "" and DirAccess.make_dir_recursive_absolute(capture) != OK:
		get_tree().quit(1)
		return
	_check(Defs.BIOMES.size() == PALETTE.size(), "every campaign biome is in the matrix")
	_check_catacomb_reliefs()
	_check_themed_joinery()
	_check_cartography()
	_check_map_pins()
	_check_lamp_occlusion()
	_check_inlay_placement()
	var campaign := Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 9
	campaign.sprouts_rooted = 9
	for flag in ["gated", "first_steps", "prologue", "roots_arrive", "fungal_arrive", "mines_arrive",
		"labs_arrive", "ash_arrive", "crystal_arrive", "nerve_arrive", "drill_arrive", "core_arrive"]:
		campaign.flags[flag] = true
	_check(Saves.save_campaign(campaign), "isolated run profile")
	for id in Defs.BIOMES:
		await _biome(id, 9009 if id == "biome.drill" else 9010)
	print("OBSIDIAN ACCEPTANCE: %d biomes, %d failed" % [Defs.BIOMES.size(), failures])
	get_tree().quit(1 if failures else 0)


func _check_catacomb_reliefs() -> void:
	_check(View.CATACOMB_WALLS.get_size() == Vector2(256, 256), "masonry atlas covers all eight-neighbor combinations")
	_check(View.CATACOMB_RELIEFS.get_size() == Vector2(128, 16), "four complete two-tile room reliefs")
	var g := Grid.new(12, 10)
	var r := Rect2i(2, 3, 8, 5)
	g.rooms.append(r)
	g.room_kind.append("core")
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			g.floor[g.idx(p)] = Grid.FLOOR
			g.room[g.idx(p)] = 0
	_check(View.CATACOMB_SIGNS.get_size() == Vector2(80, 16) and View.CATACOMB_SHRINE.get_size() == Vector2(40, 40),
		"five original floor plaques and the inset shrine")
	_check(View.catacomb_wall_mask(g, Vector2i(1, 2)) == 1 << 5, "outer southeast corner completes the joint")
	_check(View.catacomb_wall_mask(g, Vector2i(1, 3)) == (1 << 1) | (1 << 5),
		"side aligns with the diagonal corner")
	_check(View.catacomb_wall_mask(g, Vector2i(5, 4)) == 0 and View.catacomb_wall_mask(g, Vector2i(0, 0)) == 0,
		"neither floor nor deep shadow draws masonry")
	_check(View.catacomb_inlay_spot(g, Vector2i(5, 5), 0, 1)
		and not View.catacomb_inlay_spot(g, Vector2i(2, 3), 0, 1), "shrine inset cannot straddle the wall")
	var wall := View.CATACOMB_WALLS.get_image()
	var dark := wall.get_pixel(4, 4)
	_check(dark.is_equal_approx(View.CATACOMB_VOID), "unadorned rock matches the world background")
	var corner := View.catacomb_wall_frame(1 << 5).position
	var side := View.catacomb_wall_frame((1 << 1) | (1 << 5)).position
	_check(wall.get_pixelv(Vector2i(corner) + Vector2i(10, 15)).is_equal_approx(wall.get_pixelv(Vector2i(side) + Vector2i(10, 0))),
		"corner and vertical face meet on the same cut edge")

	var left := Vector2i(5, 2)
	for kind in View.RELIEF_ROOM:
		g.room_kind[0] = kind
		var frame: int = View.RELIEF_ROOM[kind]
		_check(View.catacomb_relief_cell(g, left) == 2 * frame
			and View.catacomb_relief_cell(g, left + Vector2i.RIGHT) == 2 * frame + 1,
			"north wall relief matches the room: " + kind)
	_check(View.catacomb_relief_cell(g, left + Vector2i.DOWN) == -1
		and View.catacomb_relief_cell(g, Vector2i(5, 8)) == -1
		and View.catacomb_relief_cell(g, Vector2i(-1, 2)) == -1,
		"reliefs never replace a floor, a south wall or an out-of-bounds cell")
	g.floor[g.idx(left)] = Grid.FLOOR
	_check(View.catacomb_relief_cell(g, left) == -1,
		"an opening is never painted over")
	_check(View.catacomb_relief_cell(g, left + Vector2i.RIGHT) == 6
		and View.catacomb_relief_cell(g, left + Vector2i(2, 0)) == 7,
		"the relief shifts to the nearest intact pair beside a passage")
	g.floor[g.idx(left)] = Grid.ROCK
	g.room_kind[0] = "plain"
	_check(View.catacomb_relief_cell(g, left) == -1, "ordinary room keeps plain stone")


func _check_themed_joinery() -> void:
	var atlas: Image = View.BIOME_WALLS.get_image()
	_check(atlas.get_size() == Vector2i(256, 256 * (PALETTE.size() - 1)), "each themed biome has an eight-way atlas row")
	for set_name in View.BIOME_WALL_SETS:
		var bare := Vector2i(View.themed_wall_frame(set_name, 0).position)
		var north_corner := Vector2i(View.themed_wall_frame(set_name, 1 << 5).position)
		var side := Vector2i(View.themed_wall_frame(set_name, (1 << 1) | (1 << 5)).position)
		_check(atlas.get_pixelv(bare + Vector2i(7, 7)).is_equal_approx(View.biome_void(set_name)), "deep rocks match the background: " + set_name)
		_check(atlas.get_pixelv(north_corner + Vector2i(10, 15)).is_equal_approx(
			atlas.get_pixelv(side + Vector2i(10, 0))), "outer corner joins the vertical rim: " + set_name)
		_check(not atlas.get_pixelv(north_corner + Vector2i(10, 15)).is_equal_approx(View.biome_void(set_name)), "turn has real masonry: " + set_name)


func _check_cartography() -> void:
	_check(Mini.ROOM_STAMPS.get_size() == Vector2(45, 9), "all five map stamps fit their source frame")
	var g := Grid.new(3, 3)
	g.floor[g.idx(Vector2i(0, 1))] = Grid.FLOOR
	g.floor[g.idx(Vector2i(1, 1))] = Grid.FLOOR
	var size := Vector2i(30, 30)
	var connected := Mini.Engraving.bake(g, size, true)
	_check(connected.get_size() == size
		and connected.get_pixel(9, 15).v > 0.17
		and connected.get_pixel(10, 15).v < 0.34
		and connected.get_pixel(10, 15).v > 0.17, "two connected floor cells have no bright wall across their connection")
	_check(connected.get_pixel(10, 10).v > connected.get_pixel(10, 15).v, "rock edge has a carved top bevel")
	g.floor[g.idx(Vector2i(1, 1))] = Grid.ROCK
	var closed := Mini.Engraving.bake(g, size, true)
	_check(closed.get_pixel(15, 15).v < 0.16
		and closed.get_pixel(9, 15).v < connected.get_pixel(9, 15).v,
		"changed terrain cuts the passage and casts a border")


func _check_map_pins() -> void:
	var area := Rect2(7.5, 10.0, 100, 100)
	var pins := [{"at": Vector2(13, 16), "foe": false}, {"at": Vector2(14, 17), "foe": false},
		{"at": Vector2(16, 19), "foe": true}, {"at": Vector2(23, 17), "foe": true}]
	var compact := Mini.pin_groups(pins, area, 5.0)
	var contact: Dictionary = compact[0]
	_check(contact["ally"] == 2 and contact["foe"] == 1, "crowded map pocket retains both factions")
	_check(compact.size() == 2 and compact[1]["foe"] == 1, "neighbouring enemy pocket stays separate")
	pins.reverse()
	_check(Mini.pin_groups(pins, area, 5.0) == compact, "pin grouping cannot hide the previous team based on draw order")


func _check_inlay_placement() -> void:
	var g := Grid.new(8, 8)
	var room := Rect2i(1, 1, 5, 5)
	g.rooms.append(room)
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var cell := Vector2i(x, y)
			g.floor[g.idx(cell)] = Grid.FLOOR
			g.room[g.idx(cell)] = 0
	var corner := room.position
	_check(View.hall_sign_cell(g, 0) == corner, "plaque sits entirely inside the north-west flagstone")
	g.organ[g.idx(corner)] = 8
	g.channel[g.idx(corner + Vector2i.RIGHT)] = 1
	_check(View.hall_sign_cell(g, 0) == corner + Vector2i.DOWN, "sign moves away from buildings and channels")
	g.bulkhead[g.idx(corner + Vector2i.DOWN)] = 1
	g.tissue[g.idx(corner + Vector2i.ONE)] = Grid.T_ORE
	var sign := View.hall_sign_cell(g, 0)
	_check(sign == corner + Vector2i(2, 0), "doors and ore deposits stay free of decoration")
	var center := room.get_center()
	var inlay := View.shrine_inlay_layout(g, center, 0)
	_check(inlay.has_area() and not inlay.has_point(sign), "central shrine and margin plaque cannot overlap")
	g.floor.fill(Grid.ROCK)
	_check(View.hall_sign_cell(g, 0).x < 0 and not View.shrine_inlay_layout(g, center, 0).has_area(),
		"no floating plaques or mosaics when no hall floor is valid")


func _check_lamp_occlusion() -> void:
	var g := Grid.new(5, 5)
	var lamp := Vector2i(2, 1)
	for offset in [Vector2i.DOWN, Vector2i(0, 2), Vector2i.RIGHT + Vector2i.DOWN, Vector2i(1, 2)]:
		g.floor[g.idx(lamp + offset)] = Grid.FLOOR
	_check(Atmosphere.lamp_reaches(g, lamp, Vector2i.DOWN), "lamplight reaches the facing flagstone")
	_check(Atmosphere.lamp_reaches(g, lamp, Vector2i(1, 2)), "light spreads along connected stone")
	_check(not Atmosphere.lamp_reaches(g, lamp, Vector2i(-1, 1)), "solid rock receives no floor light")
	g.bulkhead[g.idx(lamp + Vector2i(1, 1))] = 1
	_check(Atmosphere.lamp_reaches(g, lamp, Vector2i(1, 2)), "open center allows light into the second row")
	g.sealed[g.idx(lamp + Vector2i(0, 2))] = 1
	_check(not Atmosphere.lamp_reaches(g, lamp, Vector2i(1, 2)), "closed corner prevents diagonal light leak")
	g.sealed[g.idx(lamp + Vector2i.DOWN)] = 1
	_check(not Atmosphere.lamp_reaches(g, lamp, Vector2i.DOWN), "sealed doorway cuts the pool of light")
	_check(not Atmosphere.lamp_reaches(g, Vector2i(2, 4), Vector2i.DOWN), "map boundary is dark")


func _biome(id: String, seed_value: int) -> void:
	var run = Run.instantiate()
	run.biome_arg = id
	run.seed_value = seed_value
	run.seed_given = true
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	sp.set_process(false)
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	_check(str(sp.state.biome_id) == id and run.view._pack_set() == PALETTE[id], "original palette selected: " + id)
	if id == "biome.catacombs":
		_check(run.view.tex(View.DECOR_CORE) != null and run.view.tex(View.DECOR_CORE).get_size() == View.CORE_INLAY_SIZE, "the Core inlay uses one centered, native-size sprite")
		var placed := 0
		for ri in sp.state.grid.rooms.size():
			var room: Rect2i = sp.state.grid.rooms[ri]
			for x in range(room.position.x, room.end.x):
				var left := Vector2i(x, room.position.y - 1)
				var relief := View.catacomb_relief_cell(sp.state.grid, left)
				if relief >= 0 and relief % 2 == 0:
					placed += 1
					_check(not run.view._torch_at(sp.state.grid, left, 6), "real relief does not compete with a torch")
		_check(placed > 0, "the actual seeded Catacombs have carved rooms")
		_check(Bar.RESOURCE_ART.get_size() == Vector2(Bar.ICON_SIDE * Bar.SLOTS.size(), Bar.ICON_SIDE), "five complete resource icons")
		_check(run.bar.labels.size() == Bar.SLOTS.size(), "five economy values remain in the top strip")
		_check(run.bar.get_global_rect().end.x < run.relic_row.get_global_rect().position.x
			and not run.bar.get_global_rect().intersects(run.hud_actions.get_global_rect()),
			"resources clear relic and utility HUD controls")
		_check(run.minimap.frame.texture == Kit.COMMAND_FRAME
			and run.dock.get_theme_stylebox("panel").texture == Kit.COMMAND_FRAME
			and run.hud_actions.get_theme_stylebox("panel").texture == Kit.COMMAND_FRAME,
			"map, dock and actions share the same pixel frame")
		_check(run.view.tex("wall.0") != null and run.view.tex("slab.0_00") != null, "original Catacomb wall and floor textures")
		for boss in Defs.BOSSES:
			var clip := Art.clip(boss)
			var atlas: Texture2D = run.view.tex(str(clip.get("atlas", boss + ".atlas")))
			# Kassian uses named strips instead of a packed atlas.
			_check(not clip.is_empty() and Kit.tex(boss) == run.view.tex(boss)
				and Kit.tex(boss) != null and (atlas != null or boss == Art.KASSIAN), "mapped original portrait and animation for " + boss)
		for organ in Defs.ORGANS:
			_check(organ in Art.MACHINES and Kit.tex(organ) == run.view.tex(organ)
				and Kit.tex(organ) != null, "original portrait and world PNG for " + organ)
		var fallback: Array[String] = []
		for unit_id in Defs.SPECIES.keys() + ["species.zero"] + Defs.ENEMIES.keys():
			_check(Kit.tex(unit_id) != null and Kit.tex(unit_id) == run.view.tex(unit_id), "consistent world and card portrait for " + unit_id)
			if Art.clip(unit_id).is_empty():
				fallback.append(unit_id)
		_check(fallback.is_empty(), "every species (including Zero) and enemy uses Obsidian: " + ", ".join(fallback))
	else:
		var atlas: Texture2D = run.view._biome_atlas(PALETTE[id])
		_check(atlas != null and atlas.get_size().x == 128.0, "original tilesheet loads: " + id)

	sp.state.phase = "prep"
	sp.state.wave = 1
	var mid: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var focus := mid
	if id == "biome.drill":
		sp.drill.plan()
		if sp.drill.breach().x >= 0:
			focus = sp.drill.breach()
	elif id == "biome.core" and not sp.root_song.stars().is_empty():
		var stars: Array = sp.root_song.stars()
		stars.sort_custom(func(a, b): return a.distance_squared_to(mid) < b.distance_squared_to(mid))
		focus = stars[0]
		sp.state.phase = "wave"
		sp.state.root_t = sp.root_song.k("period") - 0.02
		sp.root_song.tick(0.04)
		_check(sp.root_song.singing(), "active star range in the graphical matrix")

	run.cam.zoom = Vector2(2.5, 2.5)
	run.cam.position = run.view.cell_center(focus) + Vector2(25, -12)
	run.minimap.set_detail(true)
	run._refresh_run()
	await get_tree().process_frame
	_check(get_viewport().get_visible_rect().encloses(run.minimap.get_global_rect())
		and not run.minimap.get_global_rect().intersects(run.rule_chip.get_global_rect()), "tactical map fits below the rule chip: " + id)
	var map: Rect2 = run.minimap.map_rect()
	var scale: float = map.size.x / sp.state.grid.w
	var core_center: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var core_cursor: Vector2 = run.minimap._point(Vector2(core_center), map, scale)
	var brief: String = run.view.hall_route_brief(sp.state.grid.heart_room)
	var tooltip: String = run.minimap._get_tooltip(core_cursor)
	var expected := Loc.t("Core") + ("\n" + brief if not brief.is_empty() else "")
	_check(run.minimap.point_to_cell(core_cursor) == core_center
		and tooltip == expected, "Core tooltip and map click agree: " + id)
	var has_legend: bool = run.minimap._legend_kind() != ""
	var required_end: float = run.minimap.size.y - (45.0 if has_legend else 28.0)
	_check(map.end.y <= required_end and map.has_area(), "map clears subtitle and legend rows: " + id)
	var footer := Vector2(map.get_center().x, run.minimap.size.y - 29.0)
	if has_legend:
		_check(run.minimap.point_to_cell(footer) == Vector2i(-1, -1), "legend cannot be mistaken for a clickable cell: " + id)
	run.banner_t = 0.0
	run.banner.hide()
	run.whisper_label.hide()
	await _shot(id.trim_prefix("biome."))
	if not capture.is_empty() and id in ["biome.catacombs", "biome.mines", "biome.labs"]:
		await _lamp_shot(run, id, mid)
	if id in ["biome.catacombs", "biome.mines", "biome.labs"]:
		await _engraving_shot(run, id)
	run.minimap.set_detail(false)
	if id == "biome.catacombs":
		await _shot("catacombs-compact")
		if capture != "":
			for ri in sp.state.grid.room_kind.size():
				if sp.halls.kind(ri) == "shrine":
					run.cam.position = run.view.cell_center(sp.state.grid.room_center(ri))
					run.cam.reset_smoothing()
					await get_tree().process_frame
					await _shot("catacombs-shrine")
					break
	_check(run.minimap.map_rect().get_area() > 0.0 and run.minimap.map_rect().end.y <= run.minimap.size.y - 6.0,
		"compact map keeps clickable area within its frame: " + id)
	if id == "biome.catacombs":
		await _live_catacomb_battle(run, core_center)
	run.queue_free()
	await get_tree().process_frame


## Use the full run scene and the live combat system, not a composited art preview.
## Fixed starting positions keep the readability comparison repeatable.
func _live_catacomb_battle(run, middle: Vector2i) -> void:
	var sp = run.sp
	var g: Grid = sp.state.grid
	var lane := Vector2i(-1, -1)
	for dy in [-3, 3, -2, 2, -4, 4]:
		var left := middle + Vector2i(-2, dy)
		var clear := true
		for dx in 5:
			var c := left + Vector2i(dx, 0)
			clear = clear and g.walkable(c) and g.room[g.idx(c)] == g.heart_room
		if clear:
			lane = left
			break
	if not _check_ready(lane.x >= 0, "battle capture has room for a real melee"):
		return
	sp.invasions.start_wave()
	var golem: int = sp.creatures.spawn_creature("species.bone_crawler", lane)
	var slime: int = sp.creatures.spawn_creature("species.blood_tick", lane + Vector2i(1, 0))
	var knight: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(2, 0))
	var entrance: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	if not _check_ready(golem >= 0 and slime >= 0 and knight >= 0 and not entrance.is_empty(), "battle fields allies and an invader"):
		return
	var boss: int = sp.bosses.spawn(Art.KASSIAN, entrance.back())
	if not _check_ready(boss >= 0, "battle fields Kassian beside the Core"):
		return
	# Preload the cooldown only in this fixture; wind-up, hit and damage all use normal ticks.
	sp.state.units[boss]["brand_cd"] = 0.8
	var log := {"hit": false, "warn": false, "brand_hit": false}
	sp.state.fx.connect(func(kind, _target, _amount):
		if kind == "unit_hit":
			log["hit"] = true
		elif kind == "brand_warn":
			log["warn"] = true
		elif kind == "brand_hit":
			log["brand_hit"] = true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = run.view.cell_center(middle)
	run.cam.reset_smoothing()
	run._refresh_run()
	run.banner.hide()
	run.whisper_label.hide()
	await get_tree().process_frame
	await _shot("catacombs-battle-lines")
	var seen_contact := false
	var struck := false
	var warned := false
	for i in 145:
		sp.step()
		if log["hit"] and not struck:
			struck = true
			await _shot("catacombs-battle-impact")
		if log["warn"] and not warned:
			warned = true
			await _shot("catacombs-battle-warning")
		if not seen_contact and log["hit"]:
			var map: Rect2 = run.minimap.map_rect()
			var scale: float = map.size.x / g.w
			var pins: Array = []
			for u in sp.state.units.values():
				if not bool(u.get("boss", false)):
					pins.append({"at": run.minimap._point(sp.creatures.pos_of(u), map, scale), "foe": u["team"] == "order"})
			for group in Mini.pin_groups(pins, map, 5.0):
				if int(group["ally"]) > 0 and int(group["foe"]) > 0:
					seen_contact = true
					await _shot("catacombs-minimap-contact")
					break
		if struck and warned and log["brand_hit"] and seen_contact:
			break
	_check(struck and warned and log["brand_hit"], "live melee impact and Kassian warning both resolve")
	_check(seen_contact, "live melee gives the map a mixed contact stamp")


func _check_ready(ok: bool, label: String) -> bool:
	_check(ok, label)
	return ok


func _lamp_shot(run, biome: String, reference: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var grid: Grid = run.sp.state.grid
	var best := Vector2i(-1, -1)
	var distance := INF
	for y in range(1, grid.h - 2):
		for x in range(1, grid.w - 1):
			var cell := Vector2i(x, y)
			if grid.is_floor(cell) or not grid.is_floor(cell + Vector2i.DOWN):
				continue
			var shade := View._shade(cell)
			var has_lamp: bool = run.view._torch_at(grid, cell, shade) if biome == "biome.catacombs" else shade % (8 if biome == "biome.mines" else 6) == 0
			if has_lamp and cell.distance_squared_to(reference) < distance:
				best = cell
				distance = cell.distance_squared_to(reference)
	_check(best.x >= 0, "real fixture in " + biome)
	if best.x < 0:
		return
	await _native_crop(run, run.view.cell_center(best) + Vector2(0, 12), biome.trim_prefix("biome.") + "-lamplight-1x")


func _engraving_shot(run, biome: String) -> void:
	var grid: Grid = run.sp.state.grid
	var mark := Vector2i(-1, -1)
	for kind in ["shrine", "crypt", "vault", "vein", "trap"]:
		for ri in grid.rooms.size():
			if run.sp.halls.kind(ri) != kind:
				continue
			mark = View.hall_sign_cell(grid, ri, grid.room_center(ri) if kind in ["shrine", "vault"] else Vector2i(-1, -1))
			if mark.x >= 0:
				break
		if mark.x >= 0:
			break
	_check(mark.x >= 0, "real marked hall in " + biome)
	if mark.x >= 0 and not capture.is_empty() and DisplayServer.get_name() != "headless":
		await _native_crop(run, run.view.cell_center(mark) + Vector2(24, 21), biome.trim_prefix("biome.") + "-engraving-1x")


func _native_crop(run, focus: Vector2, filename: String) -> void:
	var prior_position: Vector2 = run.cam.position
	var prior_zoom: Vector2 = run.cam.zoom
	run.cam.zoom = Vector2.ONE
	run.cam.position = focus
	run.cam.reset_smoothing()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var pos: Vector2 = run.view.get_global_transform_with_canvas() * focus
	var region := Rect2i(Vector2i(pos.round()) - Vector2i(72, 48), Vector2i(144, 96))
	_check(Rect2i(Vector2i.ZERO, image.get_size()).encloses(region)
		and image.get_region(region).save_png(capture.path_join(filename + ".png")) == OK,
		"native environment crop: " + filename)
	run.cam.zoom = prior_zoom
	run.cam.position = prior_position
	run.cam.reset_smoothing()
	await get_tree().process_frame


func _shot(id: String) -> void:
	if capture.is_empty() or DisplayServer.get_name() == "headless":
		return
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image() as Image
	_check(image != null and image.save_png(capture.path_join(id + ".png")) == OK, "actual Godot frame: " + id)


func _check(ok: bool, label: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + label)
	failures += int(not ok)
