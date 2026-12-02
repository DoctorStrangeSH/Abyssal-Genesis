extends Node
## Stage 11 flow: menu -> new sprout (prologue) -> autosave -> continue (ironman) -> end -> the Sleep.
## xvfb-run godot --rendering-driver opengl3 res://tests/ag/flow_test.tscn   (prints FLOW TEST: N failed)

var driver := false
var fails := 0


func _ready() -> void:
	if not driver:
		var d = load("res://tests/ag/flow_test.gd").new()
		d.driver = true
		get_tree().root.add_child.call_deferred(d)
		return
	Saves.dir = "user://ag_flowtest/"
	for f in ["campaign.json", "campaign.json.bak", "sprout.json", "sprout.json.bak"]:
		DirAccess.remove_absolute(Saves.dir + f)
	await _frames(2)
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")
	await _frames(5)
	_check(get_tree().current_scene.name == "Menu", "menu opens")
	get_tree().current_scene._start("new")
	await _frames(10)
	var run = get_tree().current_scene
	_check(run.run_mode, "run scene")
	_check(run.sp.story.active() and str(run.sp.state.story["current"]["id"]) == "scene.prologue", "prologue at the first sprout")
	run.sp.story.skip()
	run.sp.invasions.choose(0)
	run._refresh_run()
	_check(run.dawn_trial_btn.visible and not run.dawn_trial_btn.button_pressed, "the first dawn offers an optional trial")
	run.dawn_trial_btn.button_pressed = true
	_check(run.sp.invasions.dawn_trial_selected(), "the HUD arms the trial")
	for i in 300:
		run.sp.step()
	var tick: int = run.sp.state.tick
	var h: int = run.sp.state.state_hash()
	run._save_and_exit()
	await _frames(5)
	_check(Saves.has_sprout(), "sprout saved")
	_check(get_tree().current_scene.name == "Menu", "back in the menu")
	get_tree().current_scene._start("continue")
	await _frames(10)
	run = get_tree().current_scene
	_check(run.sp.state.tick >= tick and run.sp.state.tick - tick < 20, "continued where it stopped (%d -> %d)" % [tick, run.sp.state.tick])
	_check(h != 0, "state hash")
	_check(run.sp.invasions.dawn_trial_selected(), "first dawn trial survives continue")
	run._refresh_run()
	_check(run.dawn_trial_btn.button_pressed, "the HUD restores the selected trial")
	run.dawn_trial_btn.button_pressed = false
	_check(not run.sp.invasions.dawn_trial_selected(), "the HUD can cancel the trial before dawn")
	_check(not Saves.has_sprout(), "ironman: the file is consumed")
	_check(run.sp.campaign.act == 1, "campaign loaded (Act I)")
	await _garrison_controls(run)
	await _creature_card(run)
	run._update_map_tip("Gate", Vector2(1270, 695))
	run._update_map_tip("Summoning Gate\n" + "This structure gives the garrison the power of the equipped runes. ".repeat(3), Vector2(1270, 695))
	var bounds: Rect2 = run.get_viewport().get_visible_rect()
	var tooltip: Rect2 = run.tip.get_rect()
	_check(tooltip.size.y < 160 and bounds.encloses(tooltip), "a wrapped tooltip stays compact and on the map")
	run.sp.state.phase = "lost"
	run.sp.state.lost = true
	await _frames(3)
	run.sp.story.skip()
	await _frames(3)
	run._fall_asleep()
	await _frames(5)
	var menu = get_tree().current_scene
	_check(menu.name == "Menu", "the Sleep is in the menu")
	_check(menu.campaign.sprouts == 1, "the sprout is counted")
	_check(not menu.sleep_lines.is_empty(), "while you slept")
	print("FLOW TEST: %d failed" % fails)
	get_tree().quit()


func _garrison_controls(run) -> void:
	run.sp.story.skip()
	run.sp.state.paused = true
	run.howto.hide()
	run.modal.hide()
	var g = run.sp.state.grid
	var ri: int = g.heart_room
	var at: Vector2i = run.sp.creatures.spawn_cell_near(run.sp.organs.heart_uid())
	var uid: int = run.sp.creatures.spawn_creature("species.bone_crawler", at)
	if uid < 0:
		_check(false, "a creature is available to select")
		return
	run.sp.creatures.assign(uid, ri)
	var target := 0 if ri != 0 else 1
	var to: Vector2i = g.room_center(target)
	var transform: Transform2D = run.view.get_global_transform_with_canvas()
	var unit_pos: Vector2 = transform * run.view.unit_screen_pos(run.sp.state.units[uid])
	var hall_pos: Vector2 = transform * run.view.cell_center(to)
	_mouse(run, unit_pos, true)
	_mouse(run, unit_pos, false)
	_check(run.view.carry_uid == uid, "click selects a creature")
	_mouse(run, hall_pos, true)
	_mouse(run, hall_pos, false)
	_check(int(run.sp.state.units[uid]["hall"]) == target, "a second click assigns it to another hall")
	run.sp.creatures.assign(uid, ri)
	_mouse(run, unit_pos, true)
	_mouse(run, hall_pos, false)
	_check(int(run.sp.state.units[uid]["hall"]) == target, "dragging assigns it too")
	_mouse(run, unit_pos, true)
	_mouse(run, hall_pos, false, true)
	await _frames(1)
	_check(run.view.carry_uid == -1, "release captured by the HUD clears the drag")


func _creature_card(run) -> void:
	var allies: Array = run.sp.creatures.team_units("abyss")
	_check(not allies.is_empty(), "there is an allied creature for the creature card")
	if allies.is_empty():
		return
	var uid := int(allies[0])
	var unit: Dictionary = run.sp.state.units[uid]
	var defs = load("res://scripts/ag/data/defs.gd")
	var item: String = defs.ITEMS.keys()[0]
	run.sp.state.items.append(item)
	run._toggle_creature_roster()
	await _frames(3)
	_check(run.roster_open() and run.roster_selected == uid, "roster selects an ally and opens its card")
	_check(run.get_viewport().get_visible_rect().encloses(run.roster_panel.get_rect()), "roster stays inside the 1280x720 layout")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--roster-screenshot=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--roster-screenshot=")) == OK, "rendered roster screenshot")
	var chooser := _find_card_control(run.roster_card, "OptionButton") as OptionButton
	_check(chooser != null, "loot selector appears for a creature with room")
	if chooser != null:
		chooser.select(1)
		chooser.item_selected.emit(1)
		var gear_row: Node = chooser.get_parent()
		var equip := gear_row.get_child(1) as Button
		_check(not equip.disabled, "selecting gear enables the equip action")
		equip.pressed.emit()
		_check((unit.get("items", []) as Array).has(item), "selected creature receives the gear")
	run.sp.state.line_kills[str(unit["def"])] = int(defs.BRANCHES["kills"])
	run._refresh_roster()
	var branch_controls: VBoxContainer = run.roster_card.get_child(-2).get_child(0)
	var branch := branch_controls.get_child(1).get_child(0) as Button
	branch.pressed.emit()
	_check(run.sp.state.branches.has(str(unit["def"])), "the creature card can activate a real unlocked evolution")
	run._toggle_creature_roster()
	_check(not run.roster_open(), "closing the roster returns to the map")


func _find_card_control(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_card_control(child, type_name)
		if found != null:
			return found
	return null


func _mouse(run, pos: Vector2, pressed: bool, over_hud := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = pos
	run._input(event)
	if not over_hud:
		run._unhandled_input(event)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		fails += 1
