extends SceneTree
## Shift selection, tactical map, refusal, cancellation and arrival HUD on a real drill.

var failures := 0
var run


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _click(uid: int, shift: bool) -> void:
	var pos: Vector2 = run.view.get_global_transform_with_canvas() * run.view.unit_screen_pos(run.sp.state.units[uid])
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.shift_pressed = shift
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		run._input(event)
		run._unhandled_input(event)


func _map_event(cell: Vector2i, button: MouseButton, pressed := true) -> void:
	var mini = run.minimap
	var rect: Rect2 = mini.map_rect()
	var event := InputEventMouseButton.new()
	event.position = mini._point(Vector2(cell), rect, rect.size.x / run.sp.state.grid.w)
	event.button_index = button
	event.pressed = pressed
	mini._gui_input(event)


func _exercise() -> void:
	root.get_node("Loc").set_language("ru" if OS.get_cmdline_user_args().has("--ru") else "en", false)
	var saves = root.get_node("Saves")
	saves.disabled = true
	saves.next_run = "chapel"
	run = load("res://scenes/ag/run.tscn").instantiate()
	root.add_child(run)
	for i in 15:
		await process_frame
	var sp = run.sp
	sp.set_process(false)
	var grid = sp.state.grid
	var ids: Array = sp.creatures.team_units("abyss")
	ids.erase(sp.creatures.zero_uid())
	if ids.size() != 2:
		print("Missing practice pair")
		quit(1)
		return
	var before: int = sp.state.state_hash()
	_click(ids[0], false)
	_click(ids[1], true)
	_check(run.view.squad == ids, "Shift adds second creature")
	_click(ids[1], true)
	_check(run.view.squad == [ids[0]], "Shift toggles off")
	_click(ids[1], true)
	for i in 4:
		await process_frame
	var bar: Rect2 = run.order_bar.get_global_rect()
	print("Order HUD ", bar, " ", run.order_hint.text)
	_check(run.order_bar.visible and root.get_visible_rect().encloses(bar) and not bar.intersects(run.dock.get_rect()), "order HUD fits")
	_check(run.order_hint.get_theme_font("font").get_string_size(run.order_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= run.order_hint.size.x, "hint fits")
	var hall := -1
	for ri in grid.rooms.size():
		if ri != grid.heart_room and sp.creatures.squad_preview(ids, ri).get("ok", false):
			hall = ri
			break
	if hall < 0:
		quit(1)
		return
	var dest: Vector2i = grid.room_center(hall)
	run._creature_order_tooltip(hall)
	var plan: Dictionary = run.view.carry_preview
	_check(plan.ok and plan.orders.size() == 2, "routes previewed")
	_check(sp.state.state_hash() == before, "selection and preview read only")
	_map_event(Vector2i.ZERO, MOUSE_BUTTON_LEFT)
	_check(run.view.squad == ids and sp.state.state_hash() == before, "invalid target preserves selection")
	run.minimap.set_detail(true)
	_map_event(dest, MOUSE_BUTTON_WHEEL_DOWN)
	_check(run.cam.zoom == Vector2(3, 3) and run.view.squad == ids, "zoom without issuing orders")
	_map_event(dest, MOUSE_BUTTON_WHEEL_UP)
	_check(run.cam.zoom == Vector2(4, 4) and sp.state.state_hash() == before, "zoom leaves simulation untouched")
	var camera: Vector2 = run.cam.position
	_map_event(dest, MOUSE_BUTTON_LEFT)
	_map_event(dest, MOUSE_BUTTON_LEFT, false)
	_check(run.cam.position == camera, "ordering on map does not also pan")
	_check(run.view.squad.is_empty() and run.order_members == ids, "order committed")
	for uid in ids:
		_check(sp.creatures.home_of(sp.state.units[uid]) == plan.orders[uid].cell, "exact post")
	_check(run.view.extra_pings.size() == 1, "both posts marked")
	_check(sp.state.stats.get("garrison_moves", 0) == 2, "one count per member")
	run._refresh_order_bar()
	_check(run.order_bar.visible, "arrival status")
	print("After order ", run.order_hint.text)
	var positions := {}
	for uid in ids:
		_check(is_inf(run.order_until), "order stays while someone is en route")
		positions[uid] = sp.state.units[uid].pos
		var cell: Vector2i = plan.orders[uid].cell
		sp.state.units[uid].pos = [cell.x, cell.y]
		run._refresh_order_bar()
	_check(is_equal_approx(run.order_until, run.view.t + 3.0), "arrival starts dismissal timer")
	for uid in ids:
		sp.state.units[uid].pos = positions[uid]
	_click(ids[0], false)
	_map_event(dest, MOUSE_BUTTON_RIGHT)
	_check(run.view.carry_uid == -1 and run.view.squad.is_empty(), "right click cancels")
	_click(ids[0], false)
	_click(ids[1], true)
	sp.state.units.erase(ids[0])
	for i in 2:
		await process_frame
	_check(run.view.carry_uid == ids[1] and run.view.squad.size() == 1, "survivor becomes lead")
	run._clear_creature_selection()
	_map_event(dest, MOUSE_BUTTON_LEFT)
	_check(run.minimap.drag, "map navigation restored")
	print("SQUAD: %d failed" % failures)
	quit(1 if failures else 0)
