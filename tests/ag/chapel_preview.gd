extends SceneTree
## godot --headless --fixed-fps 60 --script res://tests/ag/chapel_preview.gd -- --chapel

func _initialize() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	if not OS.get_cmdline_user_args().has("--chapel"):
		quit(2)
		return
	change_scene_to_file("res://scenes/ag/menu.tscn")
	for frame in 35:
		await process_frame
	var run = current_scene
	if run == null or run.scene_file_path != "res://scenes/ag/run.tscn":
		quit(1)
		return
	var s = run.sp.state
	var valid: bool = s.seed_value == 41839 and s.phase == "wave" and s.paused and not run.modal.visible
	valid = valid and not run.save_campaign and root.get_node("Saves").disabled and root.get_node("Saves").dir == "user://chapel-preview/"
	var actors := []
	for unit in s.units.values():
		actors.append(unit.def)
	for id in ["species.zero", "species.bone_crawler", "species.blood_tick", "enemy.knight", "enemy.sapper"]:
		valid = valid and actors.has(id)
	var active := []
	for rune in s.runes.values():
		if rune.active and rune.host >= 0:
			active.append(rune.rune)
	for id in ["rune.fire", "rune.ice", "rune.ward", "rune.lightning"]:
		valid = valid and active.has(id)
	run._press_key(KEY_SPACE)
	run.sp.set_process(false)
	valid = valid and not s.paused
	for step in 500:
		if s.phase != "wave":
			break
		run.sp.step()
	print("CHAPEL ", actors, " · ", active, " · ", s.phase, " · ", s.tick)
	if not valid or s.phase != "reward":
		quit(1)
		return
	for frame in 8:
		await process_frame
	var take := run.modal.find_child("TakeReward0", true, false) as Button
	await _tap(KEY_1)
	if take == null or not take.has_focus() or s.phase != "reward":
		push_error("First reward did not receive focus")
		quit(1)
		return
	var before: int = s.runes.size()
	await _tap(KEY_ENTER)
	print("CHAPEL KEYBOARD ", s.phase, " · rune delta ", s.runes.size() - before)
	quit(0 if s.phase != "reward" and s.runes.size() == before + 1 else 1)


func _tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await process_frame
