extends SceneTree

func _initialize() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	if "--ru" in OS.get_cmdline_user_args():
		root.get_node("Loc").set_language("ru", false)
	var saves = root.get_node("Saves")
	var profile: String = saves.dir
	change_scene_to_file("res://scenes/ag/menu.tscn")
	for i in 12:
		await process_frame
	current_scene.find_child("PracticeDuel", true, false).pressed.emit()
	var valid := true
	for mode in ["kassian", "hunger", "mother"]:
		for i in 12:
			await process_frame
		current_scene._toggle_pause_menu()
		for i in 4:
			await process_frame
		var panel = current_scene.pause_panel
		var win = panel.find_child("PauseWindow", true, false)
		print("Panel ", win.get_global_rect())
		valid = valid and root.get_visible_rect().encloses(win.get_global_rect())
		for key in current_scene.DRILLS.keys() + current_scene.BOSS_DUELS.keys():
			var btn = panel.find_child("Drill_" + key, true, false)
			valid = valid and btn.is_visible_in_tree() and win.get_global_rect().encloses(btn.get_global_rect())
		panel.find_child("Drill_" + mode, true, false).pressed.emit()
		for i in 15:
			await process_frame
		var run = current_scene
		var state = run.sp.state
		run.sp.set_process(false)
		valid = valid and run.drill_mode == mode and state.paused and saves.disabled and not run.save_campaign
		var ids = run.sp.bosses.bosses()
		if ids.size() != 1:
			print("Invalid bosses ", ids)
			quit(1)
			return
		var id: int = ids[0]
		var boss: Dictionary = state.units[id]
		valid = valid and boss.def == run.BOSS_DUELS[mode][1] and run.Kit.CHIME_ROWS[run.view.chime_motion[id].row] == boss.def
		var events := {}
		state.fx.connect(func(kind, _target, _value): events[kind] = events.get(kind, 0) + 1)
		var focused := false
		state.paused = false
		for i in 1500:
			if state.phase != "wave":
				break
			run.sp.step()
			if not focused and not run._hud_warnings().is_empty():
				run._refresh_boss_warning()
				run.boss_warning.pressed.emit()
				focused = run.boss_warning.visible and run.boss_warning.text.length() > 5
				print("Warning ", run.boss_warning.text)
			if i % 3 == 0:
				run.sp.creatures.zero_storm()
			if i % 10 == 0:
				await process_frame
		print(mode, " ", state.phase, " ", state.tick, " ", events)
		valid = valid and state.phase == "reward" and events.has("chapel_impact") and focused
	current_scene._save_and_exit()
	for i in 12:
		await process_frame
	valid = valid and saves.dir == profile and not saves.has_meta("practice_profile")
	print("DUELS ", valid)
	quit(0 if valid else 1)
