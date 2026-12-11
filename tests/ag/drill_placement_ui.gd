extends Node
## Exercise the same hotkey, toolbar shortcut and map click as a player.

const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Drill := "organ.ore_drill"

var failures := 0


func _ready() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	Meta.no_save = true
	Loc.set_language("ru" if OS.get_cmdline_user_args().has("--drill-ru") else "en", false)
	var scene := preload("res://scenes/ag/sandbox.tscn")
	var game := scene.instantiate()
	add_child(game)
	await get_tree().process_frame
	game.sp.set_process(false)
	var g = game.sp.state.grid
	_key(KEY_7)
	_check(game.tool == Drill and game.view.ghost_def == Drill, "7 selects Deep Drill")
	var sites: Dictionary = game.view.drill_sites
	_check(sites.size() >= 2, "selecting the drill marks available ore veins")
	if sites.size() >= 2:
		var dry: Vector2i = sites.keys()[0]
		var build: Vector2i = sites.keys()[1]
		for tile in sites:
			_check(g.tissue_at(tile) == Grid.T_ORE and game.sp.organs.can_place(Drill, tile)["ok"],
				"each highlight is a legal ore tile")
		game.sp.state.ore_left["%d,%d" % [dry.x, dry.y]] = 0.0
		_key(KEY_ESCAPE)
		_check(sites.is_empty(), "escape removes drill markers")
		for i in 4:
			await get_tree().process_frame
		var button: Button = game.buttons[Drill]
		await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))
		_check(game.tool == Drill, "toolbar click selects the same placement mode")
		_check(not sites.has(dry) and sites.has(build), "a depleted vein is not highlighted; a live one still is")
		if not Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--drill-placement-shot=")).is_empty():
			var arg: String = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--drill-placement-shot="))[0]
			game.cam.position = game.view.cell_center(build)
			game.cam.force_update_scroll()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_check(get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--drill-placement-shot=")) == OK,
				"captured legal drill placement")
		game.cam.position = game.view.cell_center(build)
		game.cam.force_update_scroll()
		var at: Vector2 = game.view.get_global_transform_with_canvas() * game.view.cell_center(build)
		var route: Array = game.sp.organs.join_info(Drill, build)["route"]
		var essence := "resource.biomass"
		var total := float(Defs.ORGANS[Drill]["cost"][essence]) + float(game.sp.organs.route_cost(route).get(essence, 0.0))
		_check(route.size() > 0, "drill fixture requires a new channel")
		if route.size() > 0:
			game.sp.economy.apply(essence, total - 2.0 - game.sp.economy.amount(essence), "test")
			var hash_before: int = game.sp.state.state_hash()
			await _click(at)
			_check(g.organ_at(build) < 0 and game.sp.state.state_hash() == hash_before,
				"an underfunded real build click spends nothing and lays no partial channel")
			game.sp.economy.apply(essence, total - game.sp.economy.amount(essence), "test")
		await _click(at)
		var uid: int = g.organ_at(build)
		_check(uid >= 0 and bool(game.sp.state.organs[uid]["connected"]),
			"an exactly funded click places and powers the drill together")
		_check(is_zero_approx(game.sp.economy.amount(essence)), "only the quoted total was spent")
		_check(uid >= 0 and str(game.sp.state.organs[uid]["def"]) == Drill, "clicking a marked tile really places a drill")
		_check(not sites.has(build), "marker disappears on the click that occupies its tile")
		_key(KEY_ESCAPE)
		_check(sites.is_empty(), "cancelling leaves no stale map markers")
		game.cam.position = game.view.cell_center(build)
		game.cam.force_update_scroll()
		at = game.view.get_global_transform_with_canvas() * game.view.cell_center(build)
		await _click(at)
		_check(game.view.selected_uid == uid and is_instance_valid(game.drill_details), "a map click opens the Drill production panel")
		if is_instance_valid(game.drill_details):
			await _production_panel(game, uid)

	print("DRILL PLACEMENT UI: %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _production_panel(game, uid: int) -> void:
	var sp = game.sp
	var ore := "resource.ore"
	var key: String = sp.economy.seam_key(uid)
	_check(sp.economy.is_working(uid), "the connected Drill works")
	var before: float = sp.economy.drill_capacity(uid)
	var next: float = sp.economy.drill_capacity(uid, 2)
	var expected: String = "%s%s → %s%s" % [game._drill_rate_string(before), Loc.t("/s"), game._drill_rate_string(next), Loc.t("/s")]
	_check(game.drill_details.text.contains(Loc.t("Ore production: %s") % expected), "actual and next-level ore production appear together")
	var original_phase: String = sp.state.phase
	sp.state.phase = "prep"
	sp.state.phase_t = 20.0
	game._refresh_drill_details()
	var dawn: String = Loc.t("This drill by dawn, if powered: %s → %s ore")
	_check(game.drill_details.text.contains(dawn % ["10", "15"]), "20 simulation seconds forecast 10 ore now or 15 with the upgrade")
	var original_stock: float = sp.economy.seam_left(uid)
	sp.state.ore_left[key] = 4.0
	game._refresh_drill_details()
	_check(game.drill_details.text.contains(dawn % ["4", "4"]), "forecast caps both outputs at the ore left in the seam")
	sp.state.ore_left[key] = original_stock
	sp.state.phase = original_phase
	sp.organs.set_dormant(uid, true)
	for i in 2:
		await get_tree().process_frame
	_check(game.drill_details.text.contains(Loc.t("No ore · Drill paused")), "paused drill does not claim to mine")
	sp.organs.set_dormant(uid, false)
	sp.economy.apply(ore, sp.economy.cap(ore), "test")
	for i in 2:
		await get_tree().process_frame
	_check(game.drill_details.text.contains(Loc.t("Stockpile full · mined ore is lost")), "full stockpile explains why ore is lost")
	sp.economy.apply(ore, -sp.economy.cap(ore) + 35.0, "test")
	sp.economy.apply("resource.biomass", 90.0, "test")
	for i in 3:
		await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--drill-panel-shot="):
			var hover := InputEventMouseMotion.new()
			hover.position = Vector2(32, 170)
			hover.global_position = hover.position
			get_viewport().push_input(hover, true)
			while game.banner_t > 0.0:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_check(get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--drill-panel-shot=")) == OK,
				"captured production panel")
	var upgrade: Button
	for control in game.breed_box.get_children():
		if control is Button and control.text.begins_with((Loc.t("Strengthen to level %d · %s") % [2, ""]).strip_edges()):
			upgrade = control
			break
	_check(is_instance_valid(upgrade) and not upgrade.disabled, "upgrade is available")
	if is_instance_valid(upgrade) and not upgrade.disabled:
		await _click(upgrade.get_global_transform_with_canvas() * (upgrade.size * 0.5))
		for i in 2:
			await get_tree().process_frame
		_check(int(sp.state.organs[uid]["level"]) == 2, "a real click buys level II")
		_check(game.drill_details.text.contains(game._drill_rate_string(next) + Loc.t("/s") + " →"), "paid upgrade matches the previous estimate")
	sp.state.ore_left[key] = 0.0
	for i in 2:
		await get_tree().process_frame
	_check(game.drill_details.text.contains(Loc.t("Vein depleted · no ore")) and not game.drill_details.text.contains("→"), "depletion removes the rate preview")
	_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(game.breed_panel.get_global_rect()), "detail panel fits the logical viewport")


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	for pressed in [true, false]:
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _click(at: Vector2) -> void:
	var hover := InputEventMouseMotion.new()
	hover.position = at
	hover.global_position = at
	get_viewport().push_input(hover, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	for pressed in [true, false]:
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
