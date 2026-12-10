extends Node
## Exercise the same hotkey, toolbar shortcut and map click as a player.

const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Drill := "organ.ore_drill"

var failures := 0


func _ready() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	Meta.no_save = true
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
		await _click(at)
		var uid: int = g.organ_at(build)
		_check(uid >= 0 and str(game.sp.state.organs[uid]["def"]) == Drill, "clicking a marked tile really places a drill")
		_check(not sites.has(build), "marker disappears on the click that occupies its tile")
		_key(KEY_ESCAPE)
		_check(sites.is_empty(), "cancelling leaves no stale map markers")
	print("DRILL PLACEMENT UI: %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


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
