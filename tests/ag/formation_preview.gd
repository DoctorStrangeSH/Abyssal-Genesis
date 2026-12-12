extends SceneTree
## Exercise both squads through real pause buttons and compare their starting opposition.

func _initialize() -> void:
	call_deferred("_exercise")


func _exercise() -> void:
	var saves = root.get_node("Saves")
	var profile: String = saves.dir
	change_scene_to_file("res://scenes/ag/menu.tscn")
	for i in 12:
		await process_frame
	current_scene.find_child("PracticeDuel", true, false).pressed.emit()
	var valid := true
	var opposition := []
	for mode in ["bastion", "onslaught"]:
		for i in 12:
			await process_frame
		current_scene._toggle_pause_menu()
		for i in 4:
			await process_frame
		var swap := current_scene.pause_panel.find_child("Drill_" + mode, true, false) as Button
		if swap == null or not swap.is_visible_in_tree() or not root.get_visible_rect().encloses(swap.get_global_rect()):
			quit(1)
			return
		swap.pressed.emit()
		for i in 15:
			await process_frame
		var run = current_scene
		var state = run.sp.state
		valid = valid and run.drill_mode == mode and state.paused and saves.disabled and not run.save_campaign
		var opponents := []
		var forms := []
		for unit in state.units.values():
			var cell: Vector2i = run.sp.creatures.cell_of(unit)
			if not state.grid.is_floor(cell):
				print("Invalid spawn ", unit.def, cell)
				valid = false
			if unit.team == "order":
				opponents.append([unit.def, cell])
			elif not str(unit.get("evolution", "")).is_empty():
				forms.append(unit.evolution)
			var art: String = str(unit.get("evolution", ""))
			if art.is_empty():
				art = unit.def
			var motion: Dictionary = run.view.chime_motion.get(unit.uid, {})
			valid = valid and not motion.is_empty() and run.Kit.CHIME_ROWS[motion.row] == art
		if opposition.is_empty():
			opposition = opponents
		valid = valid and opponents == opposition and opponents.size() == 4 and forms == run.DRILLS[mode].slice(1)
		run.sp.set_process(false)
		var cast := false
		valid = valid and run.zero_btn.disabled
		state.paused = false
		for i in 900:
			if state.phase != "wave":
				break
			run.sp.step()
			if not cast:
				run._refresh_commands()
				if not run.zero_btn.disabled:
					run.zero_btn.pressed.emit()
					var ren: int = run.sp.creatures.zero_uid()
					cast = ren >= 0 and run.sp.state.units[ren].storm_cd > 0
					print("Ren action ", mode, " ", state.tick)
		valid = valid and cast
		print(mode, " ", forms, " ", opponents, " ", state.phase, " ", state.tick)
		valid = valid and state.phase == "reward"
	current_scene._save_and_exit()
	for i in 12:
		await process_frame
	valid = valid and saves.dir == profile and not saves.has_meta("practice_profile")
	print("FORMATIONS ", valid)
	quit(0 if valid else 1)
