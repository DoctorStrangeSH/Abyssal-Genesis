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
	Saves.dir = "user://ag_flowtest_%d/" % OS.get_process_id()
	Achievements.disabled = true
	Meta.no_save = true
	if "--polish-russian" in OS.get_cmdline_user_args():
		Loc.set_language("ru", false)
	for f in ["campaign.json", "campaign.json.bak", "sprout.json", "sprout.json.bak"]:
		DirAccess.remove_absolute(Saves.dir + f)
	if "--echo-save-guard" in OS.get_cmdline_user_args():
		await _guard_echo_with_checkpoint()
		print("ECHO SAVE GUARD: %d failed" % fails)
		get_tree().quit(1 if fails > 0 else 0)
		return
	await _frames(2)
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")
	await _frames(5)
	_check(get_tree().current_scene.name == "Menu", "menu opens")
	await _title_layout(false)
	await _obsidian_title_shot()
	await _command_menu()
	await _display_settings()
	var start := get_tree().current_scene.find_child("Menu_new", true, false) as Button
	_check(start != null, "the fresh profile offers the New Run button")
	if start == null:
		get_tree().quit(1)
		return
	await _click_control(start)
	await _frames(10)
	var run = get_tree().current_scene
	_check(run.run_mode, "run scene")
	_check(run.sp.story.active() and str(run.sp.state.story["current"]["id"]) == "scene.prologue", "prologue at the first sprout")
	run.sp.story.skip()
	run._refresh_run()
	var benchmark := ""
	var baseline := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--art-benchmark="):
			benchmark = arg.trim_prefix("--art-benchmark=")
		if arg.begins_with("--art-baseline="):
			baseline = arg.trim_prefix("--art-baseline=")
	if benchmark != "":
		await _catacombs_art_benchmark(run, benchmark, baseline)
		print("CATACOMBS ART BENCHMARK: %d failed" % fails)
		get_tree().quit(1 if fails > 0 else 0)
		return
	await _starter_guide(run)
	await _hud_layout(run)
	await _command_shot("planning")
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
	await _title_layout(true)
	await _command_shot("title-saved")
	await _practice_return()
	await _cancel_new_run_with_checkpoint(tick)
	var continue_button := get_tree().current_scene.find_child("Menu_continue", true, false) as Button
	_check(continue_button != null, "Continue remains available after abandoning replacement")
	if continue_button == null:
		get_tree().quit(1)
		return
	await _click_control(continue_button)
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
	await _hud_network_controls(run)
	await _minimap_controls(run)
	await _task_collapse(run)
	await _presentation(run)
	await _creature_card(run)
	await _ooze_evolution_card(run)
	run._update_map_tip("Gate", Vector2(1270, 695))
	run._update_map_tip("Summoning Gate\n" + "This structure gives the garrison the power of the equipped runes. ".repeat(3), Vector2(1270, 695))
	var bounds: Rect2 = run.get_viewport().get_visible_rect()
	var tooltip: Rect2 = run.tip.get_rect()
	_check(tooltip.size.y < 160 and bounds.encloses(tooltip), "a wrapped tooltip stays compact and on the map")
	run._update_map_tip("Gate", Vector2(590, 80))
	_check(run.tip.position.y >= 152.0, "a tooltip near the top leaves the phase and Core HUD clear")
	await _first_dawn_music_and_route(run)
	await _wave_debrief_ui(run)
	await _changed_entrance_ui(run)
	await _crowded_reward_ui(run)
	await _ren_evolution_card(run)
	await _core_meter_readout(run)
	await _gear_feedback_frame(run)
	await _bell_controls(run)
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
	await _accept_new_run_with_checkpoint()
	await _guard_echo_with_checkpoint()
	print("FLOW TEST: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)



func _practice_return() -> void:
	var menu := get_tree().current_scene
	var play := menu.find_child("PracticeDuel", true, false) as Button
	var original_dir := Saves.dir
	var saved := FileAccess.get_sha256(Saves.sprout_path())
	var was_disabled := Achievements.disabled
	await _click_control(play)
	await _frames(10)
	var duel = get_tree().current_scene
	if duel == menu or duel == null:
		_check(false, "menu launches training")
		return
	_check(duel.practice and Saves.disabled and Achievements.disabled and duel.sp.state.paused, "practice is isolated and waits for Space")
	duel._toggle_creature_roster()
	await _frames(5)
	var first: int = duel.roster_selected
	var compare := duel.roster_card.find_child("CompareUnit", true, false) as Button
	await _click_control(compare)
	await _frames(4)
	_check(duel.roster_pin == first, "can pin the current fighter")
	for candidate in duel.roster_box.get_children():
		if candidate is Button and not candidate.button_pressed:
			await _click_control(candidate)
			break
	await _frames(5)
	var changes: Array = duel.roster_card.find_children("Difference", "Label", true, false)
	_check(changes.size() == 4 and duel.roster_selected != first, "comparison shows four differences")
	for label in changes:
		_check(duel.roster_card_scroll.get_global_rect().encloses(label.get_global_rect()) and not label.text.is_empty(), "stat delta fits")
	duel._toggle_creature_roster()
	var mini = duel.minimap
	await _frames(3)
	_check(mini.visible and not mini.threat_button.disabled, "practice exposes a visible threat")
	for expanded in [false, true]:
		mini.set_detail(expanded)
		await _frames(3)
		_check(mini.home_button.get_rect().end.x < mini.threat_button.position.x and mini.threat_button.get_rect().end.x < mini.size_button.position.x and mini.size_button.get_rect().end.y <= 25, "map shortcuts fit header at both scales")
		await _click_control(mini.home_button)
		var home: Vector2 = duel.cam.position
		await _click_control(mini.threat_button)
		_check(duel.cam.position != home and duel.sp.state.paused, "jump to danger preserves pause")
	for i in 3:
		var key := InputEventKey.new()
		key.keycode = KEY_F1 + i
		key.pressed = true
		duel._unhandled_input(key)
		_check(duel.open_family == duel.FAMILIES[i][0], "F%d opens its construction group" % (i + 1))
		duel._unhandled_input(key)
		_check(duel.open_family == "", "same shortcut closes its group")
	duel._toggle_pause_menu()
	await _frames(4)
	var window := duel.pause_panel.find_child("PauseWindow", true, false) as Control
	_check(window.get_global_rect().get_center().distance_to(Vector2(640, 360)) < 2 and window.get_viewport_rect().encloses(window.get_global_rect()), "pause window centred and readable")
	await _click_control(window.find_child("ResumePlay", true, false))
	_check(duel.sp.state.paused and not duel.pause_panel.visible, "dismissing pause preserves the pre-duel pause")
	duel._toggle_pause_menu()
	await _frames(3)
	await _click_control(window.find_child("LeaveRun", true, false))
	await _frames(10)
	_check(Saves.dir == original_dir and not Saves.disabled and Achievements.disabled == was_disabled and not saved.is_empty() and FileAccess.get_sha256(Saves.sprout_path()) == saved, "practice restores exact checkpoint and profile flags")


func _cancel_new_run_with_checkpoint(tick: int) -> void:
	var checkpoint := FileAccess.get_file_as_bytes(Saves.sprout_path())
	_check(not checkpoint.is_empty(), "checkpoint from the real run is present")
	var menu := get_tree().current_scene
	var start := menu.find_child("Menu_new", true, false) as Button
	await _click_control(start)
	var prompt := menu.find_child("ReplaceRunConfirmation", true, false) as Control
	var keep := menu.find_child("ReplaceRunKeep", true, false) as Button
	_check(prompt != null and keep != null, "first New Run click opens confirmation without leaving the menu")
	_check(FileAccess.get_file_as_bytes(Saves.sprout_path()) == checkpoint, "confirmation leaves exact checkpoint bytes intact (%d)" % tick)
	if prompt == null or keep == null:
		return
	_check(keep.has_focus(), "keyboard focus defaults to keeping the run")
	_check(menu.get_viewport_rect().encloses(prompt.get_global_rect()), "replacement confirmation fits the viewport")
	await _click_control(keep)
	_check(menu.find_child("ReplaceRunConfirmation", true, false) == null, "Keep returns to the main menu")
	_check(FileAccess.get_file_as_bytes(Saves.sprout_path()) == checkpoint, "Keep does not change the checkpoint")
	start = menu.find_child("Menu_new", true, false) as Button
	await _click_control(start)
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	menu.get_viewport().push_input(escape, true)
	await _frames(2)
	_check(menu.find_child("ReplaceRunConfirmation", true, false) == null
		and FileAccess.get_file_as_bytes(Saves.sprout_path()) == checkpoint, "Escape also keeps the saved run")


func _accept_new_run_with_checkpoint() -> void:
	var sp := preload("res://scripts/ag/run/sprout.gd").new()
	add_child(sp)
	sp.set_process(false)
	var expedition := preload("res://scripts/ag/run/expedition.gd").new_state(41839)
	sp.start_run(41839, "biome.catacombs", null, 0, expedition)
	sp.step()
	_check(Saves.save_sprout(sp.state), "created a real expedition checkpoint to replace")
	sp.queue_free()
	var menu := get_tree().current_scene
	menu._show_main()
	await _frames(3)
	# Exercise the common transition directly; it also serves the biome and loadout screens.
	menu._go("new", "biome.catacombs")
	await _frames(3)
	var checkpoint := FileAccess.get_file_as_bytes(Saves.sprout_path())
	var keep := menu.find_child("ReplaceRunKeep", true, false) as Button
	_check(keep != null and not checkpoint.is_empty(), "replacement protects the expedition checkpoint too")
	if keep == null:
		return
	await _click_control(keep)
	var restored = Saves.load_sprout()
	_check(restored != null and not restored.expedition.is_empty()
		and FileAccess.get_file_as_bytes(Saves.sprout_path()) == checkpoint,
		"cancelling retains a loadable expedition and its exact bytes")
	menu._go("new", "biome.catacombs")
	await _frames(3)
	var replace := menu.find_child("ReplaceRunErase", true, false) as Button
	_check(replace != null and Saves.has_sprout(), "the common transition cannot discard without opt-in")
	if replace == null:
		return
	await _click_control(replace)
	await _frames(6)
	_check(get_tree().current_scene != menu and get_tree().current_scene.run_mode and not Saves.has_sprout(),
		"explicit erase replaces the old checkpoint with a fresh run")


func _guard_echo_with_checkpoint() -> void:
	var sp := preload("res://scripts/ag/run/sprout.gd").new()
	add_child(sp)
	sp.set_process(false)
	var campaign := preload("res://scripts/ag/core/campaign_state.gd").new()
	campaign.flags["ending"] = "lullaby"
	campaign.rooted = ["biome.catacombs", "biome.roots"]
	campaign.echo_depth_max = 1
	_check(Saves.save_campaign(campaign), "Echoes unlocked in the isolated campaign")
	var expedition := preload("res://scripts/ag/run/expedition.gd").new_state(41839)
	sp.start_run(41839, "biome.catacombs", campaign, 0, expedition)
	_check(Saves.save_sprout(sp.state), "first checkpoint creates the valid backup source")
	for i in 12:
		sp.step()
	var tick := int(sp.state.tick)
	_check(Saves.save_sprout(sp.state), "second checkpoint writes the expedition and its backup")
	sp.queue_free()
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")
	await _frames(5)
	var menu := get_tree().current_scene
	var path := Saves.sprout_path()
	var checkpoint := FileAccess.get_file_as_bytes(path)
	var backup := FileAccess.get_file_as_bytes(path + ".bak")
	_check(not checkpoint.is_empty() and not backup.is_empty() and checkpoint != backup, "both versions start intact")
	if not await _request_echo(menu):
		return
	var still_in_menu := is_instance_valid(menu) and get_tree().current_scene == menu
	_check(still_in_menu, "Echoes cannot bypass the saved-run confirmation")
	_check(FileAccess.get_file_as_bytes(path) == checkpoint and FileAccess.get_file_as_bytes(path + ".bak") == backup,
		"requesting an Echo cannot erase either checkpoint file")
	if not still_in_menu:
		return
	var keep := menu.find_child("ReplaceRunKeep", true, false) as Button
	_check(keep != null and keep.has_focus(), "Echo confirmation defaults to keeping the run")
	if keep == null:
		return
	await _click_control(keep)
	_check(menu.find_child("ReplaceRunKeep", true, false) == null, "Keep cancels the proposed Echo")
	_check(FileAccess.get_file_as_bytes(path) == checkpoint and FileAccess.get_file_as_bytes(path + ".bak") == backup,
		"Keep leaves both checkpoint files byte-identical")
	if not await _request_echo(menu):
		return
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	menu.get_viewport().push_input(escape, true)
	await _frames(2)
	_check(Saves.next_echo == 0 and FileAccess.get_file_as_bytes(path) == checkpoint
		and FileAccess.get_file_as_bytes(path + ".bak") == backup, "Escape keeps both files and does not arm a future Echo")
	var resume := menu.find_child("Menu_continue", true, false) as Button
	if resume == null:
		_check(false, "Continue still exists after cancelling the Echo")
		return
	await _click_control(resume)
	await _frames(6)
	var run = get_tree().current_scene
	_check(run != menu and not run.sp.state.expedition.is_empty() and run.sp.state.tick >= tick
		and run.sp.state.tick - tick < 15 and int(run.sp.state.mods.get("echo", 0)) == 0,
		"Continue resumes the original expedition, not the staged Echo")
	run._save_and_exit()
	await _frames(6)
	menu = get_tree().current_scene
	if not await _request_echo(menu):
		return
	var erase := menu.find_child("ReplaceRunErase", true, false) as Button
	if erase == null:
		_check(false, "confirmed Echo has an explicit erase action")
		return
	await _click_control(erase)
	await _frames(7)
	run = get_tree().current_scene
	_check(run != menu and int(run.sp.state.mods.get("echo", 0)) == 2 and run.sp.state.biome_id == "biome.roots"
		and run.sp.state.expedition.is_empty(), "explicit opt-in starts the selected depth II Echo in the Roots")
	_check(not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"),
		"the replaced expedition and backup are erased only on acceptance")


func _request_echo(menu: Node) -> bool:
	var echoes := _find_button(menu, "", null, Loc.t("Echoes of Genesis"))
	if echoes == null:
		_check(false, "unlocked Echoes appears beside Continue")
		return false
	await _click_control(echoes)
	var depth := _find_button(menu, "", null, "II")
	if depth == null:
		_check(false, "depth II is available")
		return false
	await _click_control(depth)
	var biome := _find_button(menu, "", null, Loc.t("Root Passages"))
	if biome == null:
		_check(false, "a different rooted biome can be selected")
		return false
	await _click_control(biome)
	var launch := _find_button(menu, "", null, Loc.t("Descend into the echo"))
	if launch == null:
		_check(false, "the menu exposes the Echo action")
		return false
	await _click_control(launch)
	await _frames(4)
	return true


func _starter_guide(run) -> void:
	var take := _find_button(run.modal, "", null, Loc.t("Take both runes"))
	_check(is_instance_valid(take) and run.modal.visible, "a clean profile offers a real starter rune pair")
	if take == null:
		run.sp.invasions.choose(0)
		return
	take.pressed.emit()
	await _frames(4)
	var guide = run.first_steps
	_check(guide.help_toggle.is_visible_in_tree() and not guide.box.visible and not guide.guide_active(), "first dawn begins without an open walkthrough")
	_check((run.view.minimap_forecast()["posts"] as Dictionary).is_empty(), "ordinary preview does not recommend an empty garrison")
	await _click_control(guide.help_toggle)
	await _frames(4)
	_check(guide.guide_active() and guide.guide_step == "rune" and guide.rows["rune"].text.ends_with("(0/2)."), "first dawn guide starts with the empty rune pair")
	_check(not run.howto.visible and not run.task_panel.visible, "the current starter action is not covered or contradicted by other help")
	_check(run.get_viewport().get_visible_rect().encloses(guide.get_rect()) and not guide.get_rect().intersects(run.phase_pill.get_rect()), "the starter card fits beside the phase HUD")
	if not guide.guide_active():
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--guide-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.banner.hide()
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(3)
			await RenderingServer.frame_post_draw
			var image := run.get_viewport().get_texture().get_image() as Image
			_check(image != null and image.save_png(arg.trim_prefix("--guide-screenshot=")) == OK, "rendered the clean first-action HUD")
	var gate: int = guide.guide_uid
	_check(gate >= 0 and run.view.lesson_gate == gate, "the guide marks the starter Gate on the map")
	await _press_guide_button(guide.guide_action)
	await _frames(4)
	_check(run.breed_panel.visible and run.view.selected_uid == gate and not guide.guide_action.visible and run.view.lesson_gate < 0, "Open the Gate focuses and opens the correct map structure")
	for i in 2:
		var socket_button := _find_button(run.breed_box, "socket_rune")
		_check(socket_button != null and not socket_button.disabled, "a starter rune can be fitted using the Gate button")
		if socket_button == null or socket_button.disabled:
			return
		socket_button.pressed.emit()
		await _frames(4)
		if i == 0:
			_check(guide.guide_step == "rune" and guide.rows["rune"].text.ends_with("(1/2)."), "one socket updates the count but keeps the same task")
	_check(run.sp.runes.socketed(gate).size() == 2 and guide.guide_step == "summon", "two fitted runes reveal the summon action")
	var summon := _find_button(run.breed_box, "summon_species", "species.bone_crawler")
	_check(summon != null and not summon.disabled, "the Stone Golem has an available summon control")
	if summon == null or summon.disabled:
		return
	summon.pressed.emit()
	await _frames(4)
	var cancel := run.breed_box.find_child("CancelSummon", true, false) as Button
	_check(cancel != null and cancel.is_visible_in_tree() and run.breed_scroll.get_global_rect().encloses(cancel.get_global_rect()), "summon queue cancellation is reachable")
	_check(run.get_viewport().get_visible_rect().encloses(run.breed_panel.get_global_rect()), "gate fits with orders")
	if cancel != null:
		await _click_control(cancel)
		await _frames(3)
		_check(run.sp.state.breeding[gate].queue.is_empty() and not run.summon_row.visible, "cancel removes paid summon and hides empty queue")
		summon = _find_button(run.breed_box, "summon_species", "species.bone_crawler")
		summon.pressed.emit()
		await _frames(3)
	_check(guide.guide_step == "summon" and guide.rows["summon"].text == Loc.t("Summoning underway. The creature will appear beside the Gate."), "a queued summon does not count as a finished summon")
	for i in 260:
		if not run.sp.creatures.team_units("abyss").is_empty():
			break
		run.sp.step()
	await _frames(4)
	_check(guide.guide_step == "garrison" and guide.guide_action.visible, "a born ally reveals the post action")
	if guide.guide_step != "garrison":
		return
	var uid: int = guide.guide_uid
	await _press_guide_button(guide.guide_action)
	await _frames(4)
	_check(run.view.carry_uid == uid and not run.breed_panel.visible, "Find a creature selects the ally and makes the map available")
	var u: Dictionary = run.sp.state.units[uid]
	var g = run.sp.state.grid
	var posts: Dictionary = run.view.lesson_posts(uid)
	var front_button := guide.find_child("Preview_front", true, false) as Button
	var core_button := guide.find_child("Preview_core", true, false) as Button
	_check(front_button != null and front_button.is_visible_in_tree() and posts.has("front"),
		"the first assignment offers a reachable front post on this route")
	_check(core_button != null and core_button.is_visible_in_tree() and posts.get("core") == g.heart_room,
		"the player can instead inspect the Core hall")
	var hall_before := int(u.get("hall", -1))
	if front_button != null and posts.has("front"):
		await _click_control(front_button)
		_check(run.view.lesson_preview_hall == posts["front"] and run.view.carry_uid == uid and int(u.get("hall", -1)) == hall_before and not bool(u.get("hall_manual", false)),
			"previewing an intercept does not issue a movement order")
		_check(run.get_viewport().get_visible_rect().encloses(guide.get_rect()),
			"the two first-post choices fit the first night HUD")
		await _command_shot("roster-first-post")
	if core_button != null and posts.has("core"):
		await _click_control(core_button)
		_check(run.view.lesson_preview_hall == g.heart_room and int(u.get("hall", -1)) == hall_before,
			"inspecting the Core highlights it without moving the fighter")
	var target: int = hall_before if hall_before >= 0 else int(posts.get("front", -1))
	_check(target >= 0, "the current post is a legal option")
	if target >= 0:
		run.cam.position = run.view.cell_center(g.room_center(target))
		run._clamp_cam()
		run.cam.force_update_scroll()
		var pos: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(g.room_center(target))
		_mouse(run, pos, true)
		_mouse(run, pos, false)
		await _frames(4)
		_check(int(u["hall"]) == target and bool(u.get("hall_manual", false)) and not guide.guide_active() and run.task_panel.visible and run.view.lesson_preview_hall < 0,
			"confirming the current good post completes onboarding without forcing a move")
	run.cam.position = run.view.cell_center(g.room_center(g.heart_room))
	run._clamp_cam()


func _press_guide_button(button: Button) -> void:
	var pos := button.get_global_rect().get_center()
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = pos
		click.global_position = pos
		button.get_viewport().push_input(click, true)
		await _frames(2)


func _find_button(node: Node, key: String, value = null, title := "") -> Button:
	if node is Button:
		if (key.is_empty() and node.text == title) or (not key.is_empty() and node.has_meta(key) and (value == null or node.get_meta(key) == value)):
			return node
	for child in node.get_children():
		var b := _find_button(child, key, value, title)
		if b != null:
			return b
	return null


func _first_dawn_music_and_route(run) -> void:
	await _frames(3)
	_check(Music.suite == "ag" and Music.current == "run" and Music.target_intensity < 0.15, "night uses the quiet Abyssal Genesis score")
	var calm := Music.players.get("run_calm") as AudioStreamPlayer
	var combat := Music.players.get("run_combat") as AudioStreamPlayer
	_check(calm != null and combat != null and calm.stream != null and combat.stream != null, "both music layers load in the run")
	if calm != null and combat != null and calm.stream != null and combat.stream != null:
		var a := calm.stream as AudioStreamOggVorbis
		var b := combat.stream as AudioStreamOggVorbis
		_check(a != null and b != null and a.loop and b.loop and absf(a.get_length() - b.get_length()) < 0.025, "the looping layers have matching durations")
	run.dawn_trial_btn.button_pressed = true
	var focus: Button = run.dawn_trial_focus_btn
	_check(focus.visible and run.get_viewport().get_visible_rect().encloses(focus.get_rect()), "the trial exposes a reachable map focus button")
	focus.pressed.emit()
	run.cam.force_update_scroll()
	var landing: Vector2i = run.sp.invasions.dawn_trial_entry()
	var post: int = run.sp.invasions.dawn_trial_post()
	if post >= 0:
		landing = run.sp.state.grid.room_center(post)
	var landing_screen: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(landing)
	_check(run.get_viewport().get_visible_rect().has_point(landing_screen), "the focus button brings the interception point into view")
	var preview: Array = run.sp.invasions.planned_queue()
	_check(not preview.is_empty() and float(preview[0].get("elite", 0.0)) > 1.0, "the trial forecasts its elite leader")
	run.sp.state.phase_t = 0.05
	await _click_control(run.phase_btn)
	await _frames(4)
	_check(run.sp.state.phase == "wave" and Music.current == "run" and Music.target_intensity > 0.9, "actual dawn raises the combat layer without changing the base track")
	_check(Music.players.get("run_calm") == calm and Music.players.get("run_combat") == combat, "the night-to-battle mix keeps the same players")
	_check(not run.sp.state.spawn_queue.is_empty() and not preview.is_empty() and run.sp.state.spawn_queue[0]["cell"] == preview[0]["cell"], "the elite uses the live forecast entrance")
	run.sp.step()
	var born: Array = run.sp.creatures.team_units("order")
	_check(not born.is_empty() and bool(run.sp.state.units[int(born[0])].get("elite", false)), "the first invader arrives as the trial elite")

	if not _want_command_capture():
		return
	# Combat evidence uses the same run and the real incoming formation. No
	# direct enemy spawn, phase assignment or skip-to-combat scene.
	run.banner_t = 0.0
	run.banner.hide()
	run.minimap.set_detail(true)
	run._refresh_run()
	await _frames(5)
	var mini: Control = run.minimap
	var mini_box := mini.get_global_rect()
	var forecast: Control = run.forecast_label
	var screen := get_viewport().get_visible_rect()
	_check(mini.detailed and screen.encloses(mini_box)
		and not mini_box.intersects(run.rule_chip.get_global_rect())
		and (not forecast.visible or not mini_box.intersects(forecast.get_global_rect())),
		"expanded tactical map stays within the actual combat layout")
	await _command_shot("combat")
	run.minimap.set_detail(false)


func _wave_debrief_ui(run) -> void:
	# Battle attribution is checked against live fights by opening_tactics.
	# Here, ensure a known damage source and observed combo fit the real reward screen.
	var core: int = run.sp.organs.heart_uid()
	run.sp.organs.damage(core, 12.0, "holy", "enemy.knight")
	run.sp.state.note_wave("defence", "species.bone_crawler", 20.0)
	run.sp.state.note_wave("recipes", "recipe.plasma", 2.0)
	run.sp.story.skip()
	run.sp.invasions._wave_cleared()
	run._refresh_run()
	await _frames(3)
	var panel := run.modal.find_child("WaveDebrief", true, false) as Control
	_check(panel != null and panel.is_visible_in_tree(), "real reward panel includes a debrief after a wave")
	if panel == null:
		return
	var toggle := panel.find_child("BattleDetailsToggle", true, false) as Button
	var details := panel.find_child("BattleDetails", true, false) as ScrollContainer
	if toggle == null or details == null:
		_check(false, "reward can disclose the detailed report")
		return
	var summary := panel.find_child("BattleSummary", true, false) as Control
	var texts: Array = summary.get_children().map(func(l): return str(l.text))
	var line := " ".join(texts)
	_check(texts.size() == 1 and line.contains(Loc.t("Knight")) and line.contains("15"),
		"collapsed reward shows reported damage without suggesting a purchase")
	_check(not run.first_steps.visible and not run.first_steps.guide_active(), "the guide stays gone after the first dawn")
	_check(not details.is_visible_in_tree() and not line.contains(Loc.t("Plasma Storm")), "optional attribution is folded by default")
	await _click_control(toggle)
	await _frames(3)
	var extended := " ".join(details.get_child(0).get_children().map(func(l): return str(l.text)))
	_check(details.is_visible_in_tree() and not summary.is_visible_in_tree() and extended.contains(Loc.t("Plasma Storm")) and extended.contains("×2"),
		"clicking Details reveals the combo that actually triggered")
	await _click_control(toggle)
	await _frames(3)
	_check(not details.is_visible_in_tree() and summary.is_visible_in_tree() and run.sp.state.phase == "reward", "closing details does not spend the reward")
	_check(run.get_viewport().get_visible_rect().encloses(run.modal.get_rect()), "debrief and reward cards fit inside the viewport")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--debrief-screenshot=") and DisplayServer.get_name() != "headless":
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--debrief-screenshot=")) == OK, "rendered the debrief on the reward screen")


## Wave five can offer four runes, a relic and a blueprint under Blood Moon.
func _crowded_reward_ui(run) -> void:
	var sp = run.sp
	sp.story.skip()
	sp.state.wave = 5
	sp.state.omen = "omen.blood_moon"
	sp.state.mods["reward_extra"] = 1
	# Restrict the fixture's pools to stable, eligible rewards. The real system rolls and grants them.
	sp.state.mods["relic_pool"] = ["relic.iron_will"]
	sp.state.mods["benched"] = ["organ.nerve_node"]
	sp.state.mods["closed"] = ["organ.nerve_node"]
	sp.state.wave_report = {
		"wave": 5, "defence": {"species.bone_crawler": 20.0},
		"core_hits": {"enemy.knight": 20.0, "enemy.pilgrim": 6.0},
		"recipes": {"recipe.plasma": 2.0},
		"build_combos": {"storm_fire": 3, "bulwark_shield": 11.0},
		"spoils": {"bodies": 4, "outpost_ore": 6.0},
	}
	var core: int = sp.organs.heart_uid()
	var hp: float = sp.state.organs[core]["max_hp"]
	sp.invasions._offer_reward()
	await _frames(4)
	_check(sp.state.reward.get("options", []).size() == 6, "Blood Moon offers four runes, a relic and a blueprint")
	var bounds: Rect2 = run.get_viewport().get_visible_rect()
	_check(run.modal.visible and bounds.grow(-12.0).encloses(run.modal.get_rect()), "six real rewards fit with margins in the viewport")
	for i in 6:
		var action := run.modal.find_child("TakeReward%d" % i, true, false) as Button
		var key := InputEventKey.new()
		key.keycode = KEY_1 + i
		key.pressed = true
		run._unhandled_input(key)
		_check(action != null and action.has_focus() and sp.state.phase == "reward",
			"number %d focuses a safe choice without spending the reward" % (i + 1))
	for label in ["Take", "Take the blueprint"]:
		var button := _find_button(run.modal, "", null, Loc.t(label))
		_check(button != null and bounds.encloses(button.get_global_rect()), "reward button stays reachable: " + label)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rare-screenshot=") and DisplayServer.get_name() != "headless":
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--rare-screenshot=")) == OK, "rendered all six reward choices")
	var toggle := run.modal.find_child("BattleDetailsToggle", true, false) as Button
	var details := run.modal.find_child("BattleDetails", true, false) as ScrollContainer
	_check(toggle != null and details != null and not details.visible, "next reward begins with details closed")
	if toggle != null and details != null:
		await _click_control(toggle)
		await _frames(3)
		var bar := details.get_v_scroll_bar()
		_check(details.visible and bounds.grow(-12.0).encloses(run.modal.get_rect()),
			"dense expanded report still leaves all six reward cards onscreen: %s" % str(run.modal.get_rect()))
		_check(bar.max_value > bar.page, "long report scrolls independently of the cards")
		details.scroll_vertical = int(bar.max_value)
		await _frames(2)
		_check(details.scroll_vertical > 0, "the last lines of the report can be reached")
	var relic_btn := _find_button(run.modal, "reward_relic", "relic.iron_will")
	_check(relic_btn != null and bounds.encloses(relic_btn.get_global_rect()), "rare relic has a reachable action")
	if relic_btn != null:
		relic_btn.pressed.emit()
		_check(sp.relics.has("relic.iron_will") and is_equal_approx(float(sp.state.organs[core]["max_hp"]), hp * 1.4),
			"choosing Iron Will from the reward cards grants the full Core bonus")


func _changed_entrance_ui(run) -> void:
	if not run.sp.invasions.choose(-1):
		_check(false, "reward can advance to the next preparation")
		return
	var entries: Array = run.sp.invasions.new_wave_entries()
	if entries.is_empty():
		# Random maps can reuse the previous entrance. Supply an alternate real cell solely for the HUD assertion.
		var old: Array = run.sp.state.wave_report.get("entries", [])
		for c in run.sp.state.grid.entrances:
			if not old.has([c.x, c.y]):
				run.sp.state.next_wave["queue"] = [{"enemy": "enemy.pilgrim", "cell": [c.x, c.y]}]
				break
		entries = run.sp.invasions.new_wave_entries()
	run.minimap.set_detail(true)
	await _frames(3)
	_check(not entries.is_empty() and run.view.minimap_forecast().get("new_entries", []) == entries, "the map receives the newly used entrances")
	_check(run.forecast_label.text.contains(Loc.t("New entrance marked on the map") if entries.size() == 1 else Loc.t("New entrances marked: %d") % entries.size()),
		"the forecast points the player to the changed approach")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--changed-entrance-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--changed-entrance-screenshot=")) == OK, "rendered the new entrance marker")


func _command_menu() -> void:
	var menu := get_tree().current_scene
	var content := menu.find_child("CommandColumn", true, false) as Control
	var button := menu.find_child("Menu_new", true, false) as Button
	var archive := menu.find_child("Menu_archive", true, false) as Button
	var viewport := get_viewport().get_visible_rect()
	_check(content != null and viewport.encloses(content.get_global_rect()), "the translated action column fits the title screen")
	_check(button != null and button.icon != null and not button.text.is_empty()
		and button.focus_mode == Control.FOCUS_ALL, "New Run has a raster emblem, translated text and keyboard focus")
	if archive == null:
		_check(false, "menu exposes Archive action")
		return
	await _command_shot("title")
	archive.pressed.emit()
	await _frames(3)
	var panel := menu.find_child("CommandArchive", true, false) as PanelContainer
	_check(panel != null and viewport.encloses(panel.get_global_rect()), "the Archive and its buttons fit the title screen")
	if panel != null:
		var frame := panel.get_theme_stylebox("panel") as StyleBoxTexture
		_check(frame != null and frame.texture != null, "Archive uses the same cut-corner raster frame as the HUD")
		await _command_shot("archive")
		var back := _find_button(panel, "", null, Loc.t("Back"))
		if back != null:
			back.pressed.emit()
		else:
			_check(false, "Archive has a real Back action")
			menu._show_main()
	else:
		menu._show_main()
	await _frames(3)


func _gear_feedback_frame(run) -> void:
	var sp = run.sp
	sp.state.phase = "sandbox"
	sp.state.paused = true
	sp.set_process(false)
	# Isolate this scene from the previous Ren test (test-only run, not a save).
	sp.state.units.clear()
	run.view._reset_unit_positions()
	var grid = sp.state.grid
	var room: Rect2i = grid.rooms[grid.heart_room]
	var lane := Vector2i(-1, -1)
	for y in range(room.position.y + 1, room.end.y - 1):
		for x in range(room.position.x + 1, room.end.x - 6):
			var start := Vector2i(x, y)
			if [0, 1, 3, 4, 6].all(func(offset): return grid.walkable(start + Vector2i(offset, 0))):
				lane = start
				break
		if lane.x >= 0:
			break
	_check(lane.x >= 0, "a combat lane fits three separate wearers")
	if lane.x < 0:
		return
	var wearer: Array[int] = []
	var gear := ["item.bone_buckler", "item.executioner_axe", "item.healing_moss"]
	for i in 3:
		var uid: int = sp.creatures.spawn_creature("species.bone_crawler", lane + Vector2i(i * 3, 0))
		_check(uid >= 0, "gear wearer spawns")
		if uid < 0:
			return
		wearer.append(uid)
		sp.state.items.append(gear[i])
		_check(sp.creatures.equip(sp.state.items.size() - 1, uid), "combat test equips " + gear[i])
	var a: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(1, 0))
	var b: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(4, 0))
	_check(a >= 0 and b >= 0, "real raiders spawn alongside wearers")
	if a < 0 or b < 0:
		return
	run.view.ritual_motion.beats.clear()
	run.view._gear_beats.clear()
	run.roster_panel.hide()
	run.cam.zoom = Vector2(2, 2)
	run.cam.position = run.view.cell_center(lane + Vector2i(3, 0))
	run.cam.offset = Vector2.ZERO
	run._clamp_cam()
	sp.state.phase = "wave"
	await _frames(3)
	# Keep fixture-only cleanup damage from the preceding Ren scenario out of this shot.
	run.view.floaters.clear()
	sp.state.units[a]["atk"] = 14.0
	sp.creatures._strike_unit(a, wearer[0])
	sp.creatures._strike_unit(wearer[1], b)
	var wounded: Dictionary = sp.state.units[wearer[2]]
	wounded["hp"] = float(wounded["max_hp"]) - 4.0
	sp.creatures._timers(wounded, 0.1)
	for i in 3:
		var beat: Dictionary = run.view._gear_beats.get(wearer[i], {})
		_check(beat.get("item") == gear[i], "real combat event reaches the battlefield badge")
	var t0: float = run.view._gear_beats.get(wearer[2], {}).get("t0", -1.0)
	sp.creatures._timers(wounded, 0.1)
	_check(run.view._gear_beats.get(wearer[2], {}).get("t0", -2.0) == t0, "healing ticks don't restart the badge")
	await _frames(2)
	await _command_shot("combat-gear-feedback")
	var visible: Rect2 = run.view.get_global_transform_with_canvas().affine_inverse() * run.get_viewport().get_visible_rect()
	var light_marks: Array = run.view._gear_layout(visible)
	_check(light_marks.size() == 3, "three ordinary gear marks keep their own lanes")
	await _crowded_gear_frame(run, lane, wearer, a, b, visible)


func _crowded_gear_frame(run, lane: Vector2i, wearer: Array[int], a: int, b: int, visible: Rect2) -> void:
	var sp = run.sp
	var view = run.view
	# A tight melee on the same real floor. Move the fixture actors into reach,
	# then let the saved combat rules fire the strikes, heal and two evolutions.
	sp.state.phase = "sandbox"
	var ooze_a: int = sp.creatures.spawn_creature("species.blood_tick", lane + Vector2i(1, 0))
	var ooze_b: int = sp.creatures.spawn_creature("species.blood_tick", lane + Vector2i(4, 0))
	var rear: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(5, 0))
	_check(mini(mini(ooze_a, ooze_b), rear) >= 0, "two evolutions and the third Knight appear")
	if mini(mini(ooze_a, ooze_b), rear) < 0:
		return
	var uids := [wearer[0], a, ooze_a, wearer[1], b, ooze_b, rear, wearer[2]]
	var offsets := [Vector2(1.0, 0.75), Vector2(1.8, 0.0), Vector2(0.75, -0.5), Vector2(2.95, 0.6),
		Vector2(3.35, -0.5), Vector2(2.6, -0.8), Vector2(4.6, -0.25), Vector2(4.6, 1.25)]
	for i in uids.size():
		var p: Vector2 = Vector2(lane) + offsets[i]
		sp.state.units[uids[i]]["pos"] = [p.x, p.y]
	sp.state.units[b]["hp"] = 100.0
	sp.state.units[b]["max_hp"] = 100.0
	sp.state.units[b]["burn_t"] = 2.0
	for trip in [[ooze_a, "form.corrosive_ooze", a], [ooze_b, "form.storm_ooze", b]]:
		var unit: Dictionary = sp.state.units[trip[0]]
		unit["xp"] = 6
		_check(sp.creatures.choose_evolution(trip[0], trip[1]), "earned the intended test evolution")
		unit["skill_cd"] = 0.0
		sp.creatures._set_target(unit, trip[2], "unit", "engage")
	view.previous_unit_positions.clear()
	view.ritual_motion.beats.clear()
	view._gear_beats.clear()
	view.floaters.clear()
	sp.state.phase = "wave"
	sp.creatures._strike_unit(a, wearer[0])
	sp.creatures._strike_unit(wearer[1], b)
	sp.creatures._timers(sp.state.units[wearer[2]], 0.1)
	_check(sp.creatures.use_skill(sp.state.units[ooze_a]), "corrosion actually lands in the crowded scene")
	_check(sp.creatures.use_skill(sp.state.units[ooze_b]), "storm actually lands in the crowded scene")
	var chain: PackedVector2Array = view._role_beats.get(ooze_b, {}).get("arc_points", PackedVector2Array())
	_check(chain.size() >= 3, "storm includes an actual second target")
	_check(view.floaters.all(func(f): return f.has("damage_uid")), "dense mineral casts keep the damage numbers without overlapping captions")
	await _frames(8)
	var marks: Array = view._gear_layout(visible)
	var obstacles: Array = view._gear_clearance(visible)
	_check(marks.size() >= 2, "at least two equipment cues stay visible in the crowded scene")
	for i in marks.size():
		var rect: Rect2 = marks[i]["rect"]
		_check(not obstacles.any(func(other): return other.intersects(rect)), "equipment leaves bodies, damage and painted impacts unobstructed")
		for j in range(i):
			_check(not rect.intersects(marks[j]["rect"]), "equipment marks never cover one another")
	var lanes: Array = marks.map(func(mark): return mark["rect"])
	_check(lanes == view._gear_layout(visible).map(func(mark): return mark["rect"]), "the same frame keeps the chosen lanes")
	await _command_shot("combat-gear-crowded")



func _want_command_capture() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--command-capture="):
			return true
	return false


func _click_control(control: Control) -> void:
	var viewport := control.get_viewport()
	var point := control.get_global_transform_with_canvas() * (control.size * 0.5)
	var hover := InputEventMouseMotion.new()
	hover.position = point
	hover.global_position = point
	viewport.push_input(hover, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.global_position = point
		click.pressed = down
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		viewport.push_input(click, true)
		await _frames(1)


func _command_shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--command-capture="):
			var dir := arg.trim_prefix("--command-capture=")
			# Queue the capture pointer in the same viewport as the next synthetic click.
			var hover := InputEventMouseMotion.new()
			hover.position = Vector2(804, 21)
			hover.global_position = hover.position
			get_viewport().push_input(hover, true)
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image() as Image
			_check(image != null and image.save_png(dir.path_join("command-" + label + ".png")) == OK, "actual " + label + " frame")
			for size_arg in OS.get_cmdline_user_args():
				if size_arg.begins_with("--expect-window=") and image != null:
					var parts := size_arg.trim_prefix("--expect-window=").split("x")
					var client := DisplayServer.window_get_size()
					var expected := Vector2i(int(parts[0]), int(parts[1]))
					var pixels := image.get_size()
					# 1366x768 is not exactly 16:9; the engine's keep-aspect canvas
					# can have a sub-two-pixel gutter on this odd-width client.
					_check(client == expected and client.x - pixels.x in [0, 1, 2]
						and client.y - pixels.y in [0, 1, 2],
						"%s real client %s renders %s with only aspect gutters" % [label, client, pixels])


func _display_settings() -> void:
	var layout = preload("res://scripts/ui/display_layout.gd")
	_check(layout.window_target(Vector2i(1920, 1080), Vector2i(2560, 1440)) == Vector2i(1920, 1080), "Full HD preset fits a larger monitor unchanged")
	var small: Vector2i = layout.window_target(Vector2i(1920, 1080), Vector2i(1366, 768))
	_check(small.x <= 1342 and small.y <= 720 and absf(float(small.x) / float(small.y) - 16.0 / 9.0) < 0.01, "a large preset fits a small work area without changing its aspect")
	_check(layout.centered_in(Rect2i(1920, 0, 1920, 1080), Vector2i(1280, 720)) == Vector2i(2240, 180), "window centers on the selected monitor")
	var menu := get_tree().current_scene
	menu._open_settings()
	var settings: Control = menu.settings_open
	await _frames(3)
	_check(settings.get_global_rect().is_equal_approx(settings.get_viewport_rect()), "settings shade fills the playable canvas")
	var picker := settings.find_child("WindowSize", true, false) as OptionButton
	_check(picker != null and picker.item_count == 7 and picker.get_item_text(5) == "1920 × 1080", "graphics settings offer Full HD and other desktop presets")
	if picker != null:
		var panel := picker.get_parent().get_parent().get_parent() as Control
		_check(settings.get_viewport().get_visible_rect().encloses(panel.get_global_rect()), "the complete settings dialog fits the logical screen")
		if "--display-preset-probe" in OS.get_cmdline_user_args():
			Meta.no_save = true
			picker.select(5)
			picker.item_selected.emit(5)
			await _frames(5)
			_check(Meta.window_preset == Vector2i(1920, 1080) and DisplayServer.window_get_size() == Vector2i(1920, 1080), "changing resolution in settings resizes the real desktop window")
	await _command_shot("settings")
	settings._close()
	await _frames(2)
	_check(menu.settings_open == null, "closing settings returns to the menu")


func _task_collapse(run) -> void:
	var tasks: Control = run.task_panel
	var toggle: Button = tasks.collapse_button
	var was_compact: bool = Meta.compact_tasks
	Meta.no_save = true
	if was_compact:
		toggle.pressed.emit()
	await _frames(2)
	var expanded_h: float = tasks.size.y
	toggle.pressed.emit()
	await _frames(3)
	_check(Meta.compact_tasks and not tasks.content.visible and tasks.size.y < expanded_h, "collapsing objectives frees map space")
	toggle.pressed.emit()
	await _frames(2)
	_check(not Meta.compact_tasks and tasks.content.visible, "expanding objectives restores their contents")
	Meta.compact_tasks = was_compact
	tasks._sync_compact()


func _hud_layout(run) -> void:
	await _frames(2)
	var screen: Rect2 = run.get_viewport().get_visible_rect()
	if DisplayServer.get_name() != "headless":
		var actual := DisplayServer.window_get_size()
		print("  screen: %dx%d" % [actual.x, actual.y])
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--expect-window="):
				_check("%dx%d" % [actual.x, actual.y] == arg.trim_prefix("--expect-window="), "actual client window matches the requested mode")
	var phase: Rect2 = run.phase_pill.get_rect()
	var core: Rect2 = run.core_bar.get_rect()
	var forecast: Rect2 = run.forecast_label.get_rect()
	_check(screen.encloses(phase) and screen.encloses(core) and screen.encloses(forecast), "phase, Core and forecast fit the map viewport")
	var ledger: Rect2 = run.bar.get_rect()
	_check(core.position.y == ledger.position.y and core.end.y <= phase.position.y and phase.end.y <= forecast.position.y,
		"the health ledger frees vertical space and does not overlap the map phase")
	_check(ledger.end.x < core.position.x and core.end.x < run.relic_row.position.x, "economy, Core and relics have non-overlapping lanes")
	_check(run.phase_metric.text.contains(":") and run.phase_btn.visible, "planning time and the early-dawn action are both present")
	_check(run.bar.get_rect().end.x + 24.0 < run.hud_actions.position.x and not run.bar.get_rect().intersects(run.count_label.get_rect()), "the resource ledger is distinct from the controls group")
	_check(run.hud_actions.get_rect().encloses(run.count_label.get_rect()), "creature roster belongs to the right-hand controls group")
	_check(run.bar.labels.size() == 5 and run.bar.fractions.size() == 5 and run.bar.labels["resource.energy"].text.is_valid_int(), "five grouped gauges show current stock without repeated denominators")
	var cap: String = Loc.t("Stock: %d / %d") % [floori(run.sp.economy.amount("resource.energy")), int(run.sp.economy.cap("resource.energy"))]
	_check(run.bar._tooltip("resource.energy").contains(cap), "resource hover keeps an exact capacity and current count")
	_check(run.count_label.get_rect().encloses(run.roster_keycap.get_global_rect()) and run.roster_keycap.text == "U", "the quick-key badge is inside the roster action")
	_check(run.count_label.get_rect().encloses(run.roster_count.get_global_rect()) and run.roster_count.text.is_valid_int(), "the roster count shares the same action without clipping")
	for family in run.family_buttons:
		var button: Button = run.family_buttons[family]
		_check(not button.text.is_empty() and screen.encloses(button.get_global_rect()), "the " + str(family) + " dock family is labeled and reachable")
	_check(screen.encloses(run.dock.get_rect()), "construction dock fits the 1280x720 layout")
	var economy_button: Button = run.family_buttons["economy"]
	economy_button.pressed.emit()
	_check(run.open_family == "economy" and run.flyouts["economy"].get_parent().visible, "the labeled dock still opens construction groups")
	await _frames(3)
	var shelf: Control = run.flyouts["economy"].get_parent()
	var drill: Button = run.buttons["organ.ore_drill"]
	var title: Label = drill.get_node("MachineTitle")
	var price: Label = drill.get_node("MachinePrice")
	_check(screen.encloses(shelf.get_rect()) and shelf.get_rect().end.y < run.dock.get_rect().position.y, "two-row building shelf fits above the dock")
	_check(drill.get_global_rect().encloses(title.get_global_rect()) and drill.get_global_rect().encloses(price.get_global_rect()),
		"structure name and cost fit on the card")
	_check(title.text == Loc.t("Deep Drill") and price.text == (Loc.t("Unavailable") if drill.disabled else run._cost_text({"resource.biomass": 30})),
		"the drill card shows its base price or explicit locked state without a hover")
	if not drill.disabled:
		await _click_control(drill)
		_check(run.tool == "organ.ore_drill", "clicking the named construction card enters placement")
		run._select("")
	var help_was_open: bool = run.first_steps.expanded
	if help_was_open:
		run.first_steps.help_toggle.button_pressed = false
	run.banner_t = 0.0
	run.banner.visible = false
	run.whisper_label.visible = false
	run.tip.visible = false
	if DisplayServer.get_name() != "headless":
		run.get_viewport().warp_mouse(Vector2(804, 21))
	await _frames(3)
	await _command_shot("construction")
	run.whisper_label.visible = true
	if help_was_open:
		run.first_steps.help_toggle.button_pressed = true
	economy_button.pressed.emit()


func _core_meter_readout(run) -> void:
	var old_phase: String = run.sp.state.phase
	run.sp.state.phase = "prep"
	run._refresh_run()
	var uid: int = run.sp.organs.heart_uid()
	var o: Dictionary = run.sp.state.organs[uid]
	var hp_max := float(o["max_hp"])
	run.sp.organs.heal(uid, hp_max)
	run._refresh_core_bar()
	await _frames(2)
	_check(run.core_name_text == Loc.t("Core") and run.core_hp_text == "%d / %d" % [roundi(hp_max), roundi(hp_max)],
		"Core name and numbers have separate readable positions")
	var font := ThemeDB.fallback_font
	var hp_width := font.get_string_size(run.core_hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var title_width := font.get_string_size(run.core_name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_check(34.0 + title_width + 12.0 < 184.0 - hp_width and run.core_bar.size.y == 36.0,
		"localized Core labels remain separate without enlarging the meter")
	run.sp.organs.damage(uid, hp_max * 0.53)
	run._refresh_core_bar()
	_check(str(o["state"]) == "damaged" and run.core_health_band(float(o["hp"]) / hp_max) == 1, "damaged world crystal and HUD agree")
	run.sp.organs.damage(uid, hp_max * 0.31)
	run._refresh_core_bar()
	_check(str(o["state"]) == "critical" and run.core_health_band(float(o["hp"]) / hp_max) == 2, "critical world crystal and HUD agree")
	_check(run.core_hp_text == "%d / %d" % [roundi(float(o["hp"])), roundi(hp_max)], "the numbers show the exact remaining health")
	await _frames(2)
	_check(run.core_bar.is_visible_in_tree(), "critical meter is visible in the real planning HUD")
	await _command_shot("core-damage")
	run.sp.organs.heal(uid, hp_max)
	run._refresh_core_bar()
	_check(run.core_hp_text == "%d / %d" % [roundi(hp_max), roundi(hp_max)], "repair restores the readable total immediately")
	run.sp.state.phase = old_phase
	run._refresh_run()


func _garrison_controls(run) -> void:
	run.sp.story.skip()
	run.sp.state.paused = true
	run.sp.campaign.flags["howto"] = true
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
	# Hall centres can contain an auto-posted starter unit on some seeds.
	# Click unoccupied floor, not another unit (which legally changes the selection).
	var rect: Rect2i = g.rooms[target]
	for cell in _floor_in_rect(g, rect):
		if run._unit_under(run.view.cell_center(cell), true) < 0:
			to = cell
			break
	var transform: Transform2D = run.view.get_global_transform_with_canvas()
	var unit_pos: Vector2 = transform * run.view.unit_screen_pos(run.sp.state.units[uid])
	var hall_pos: Vector2 = transform * run.view.cell_center(to)
	_mouse(run, unit_pos, true)
	_mouse(run, unit_pos, false)
	_check(run.view.carry_uid == uid, "click selects a creature")
	var text: String = run._creature_order_tooltip(target)
	var preview: Dictionary = run.view.carry_preview
	_check(preview.get("ok", false) and not preview.get("route", []).is_empty() and text.contains("→"), "hover previews the path, destination and order")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--orders-screenshot=") and DisplayServer.get_name() != "headless" and run.get_viewport().get_visible_rect().has_point(hall_pos):
			run.get_viewport().warp_mouse(hall_pos)
			await _frames(2)
			await RenderingServer.frame_post_draw
			var frame := run.get_viewport().get_texture().get_image() as Image
			_check(frame != null and frame.save_png(arg.trim_prefix("--orders-screenshot=")) == OK, "rendered the assignment preview")
	_mouse(run, hall_pos, true)
	_mouse(run, hall_pos, false)
	_check(int(run.sp.state.units[uid]["hall"]) == target, "a second click assigns it to another hall")
	_check(run.view.order_ping == run.view.cell_center(preview.get("cell")), "the issued order marks the exact previewed post")
	run.sp.creatures.assign(uid, ri)
	_mouse(run, unit_pos, true)
	_mouse(run, hall_pos, false)
	_check(int(run.sp.state.units[uid]["hall"]) == target, "dragging assigns it too")
	_mouse(run, unit_pos, true)
	_mouse(run, hall_pos, false, true)
	await _frames(1)
	_check(run.view.carry_uid == -1, "release captured by the HUD clears the drag")
	# Watch a real garrison order on the live map, without simulating extra units or combat.
	run.sp.state.paused = false
	var touched_floor := false
	var walked := false
	# At fixed FPS the render backend can be slower than real time. Wait
	# for simulation progress, not the runner's wall clock.
	for frame in 420:
		await get_tree().process_frame
		walked = walked or run.view._golem_stride.has(uid)
		# A second golem from the opening tutorial may still be walking.
		touched_floor = run.view._golem_dust.any(func(step): return step.uid == uid)
		if touched_floor:
			break
	_check(walked and touched_floor, "a live golem order advances the gait and makes a foot contact")
	run.sp.state.paused = true
	var held: float = run.view._golem_stride.get(uid, -1.0)
	await _frames(4)
	_check(held >= 0.0 and is_equal_approx(held, float(run.view._golem_stride.get(uid, -1.0))), "the gait does not advance on pause")
	var stopped: Dictionary = run.sp.state.units[uid].duplicate()
	stopped["path"] = []
	run.sp.state.paused = false
	var p: Vector2 = run.view.unit_screen_pos(stopped)
	run.view._advance_golem_stride(stopped, p, p)
	run.sp.state.paused = true
	_check(not run.view._golem_stride.has(uid), "the golem returns to its standing pose off the path")


func _floor_in_rect(g, rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y + 1, rect.end.y - 1):
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var cell := Vector2i(x, y)
			if g.is_floor(cell):
				cells.append(cell)
	return cells


func _hud_network_controls(run) -> void:
	var g = run.sp.state.grid
	var at := Vector2i(-1, -1)
	for i in g.channel.size():
		if g.channel[i] == 1:
			at = Vector2i(i % g.w, i / g.w)
			break
	_check(at.x >= 0, "the fixture includes a rune channel")
	if at.x < 0:
		return
	_check(not run.buttons.has("cut") and not run.network_actions.visible and run.network_actions.is_ancestor_of(run.lay_channel_button), "channel actions stay out of the normal build dock")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--grouped-hud-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.banner.hide()
			run.get_viewport().warp_mouse(Vector2(840, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var frame := run.get_viewport().get_texture().get_image() as Image
			_check(frame != null and frame.save_png(arg.trim_prefix("--grouped-hud-screenshot=")) == OK, "rendered the ledger and separate roster")
	run._press_key(KEY_U)
	_check(run.roster_open(), "the in-button U shortcut opens the roster")
	run._press_key(KEY_U)
	await _frames(2)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = run.view.get_global_transform_with_canvas() * run.view.cell_center(at)
	run._unhandled_input(click)
	_check(g.has_channel(at), "right-click on a channel never deletes it")
	run._press_key(KEY_C)
	_check(run.tool == "channel" and run.network_actions.visible, "C opens the network tray and selects channel placement")
	run.lay_channel_button.pressed.emit()
	_check(run.tool == "" and run.network_actions.visible, "the placement tool toggles without hiding the network")
	await _frames(3)
	_check(run.view.show_network and run.network_actions.visible and run.network_actions.get_rect().end.y <= run.minimap.position.y, "network tools open under the utility icons without covering the minimap")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ux-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.banner.hide()
			run.get_viewport().warp_mouse(Vector2(810, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var frame := run.get_viewport().get_texture().get_image() as Image
			_check(frame != null and frame.save_png(arg.trim_prefix("--ux-screenshot=")) == OK, "rendered the unified HUD and contextual network action")
	run.remove_channel_button.pressed.emit()
	_check(run.tool == "cut", "context action deliberately arms channel removal")
	run._unhandled_input(click)
	_check(run.tool == "" and g.has_channel(at), "right-click cancels an armed removal")
	run.remove_channel_button.pressed.emit()
	var cell_pos: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(at)
	_mouse(run, cell_pos, true)
	_mouse(run, cell_pos, false)
	_check(not g.has_channel(at) and run.tool == "", "one explicit left click removes one channel and exits removal mode")
	g.channel[g.idx(at)] = 1
	run.sp.organs.recompute()
	run.network_button.pressed.emit()
	_check(not run.view.show_network and not run.network_actions.visible, "leaving the network hides its commands")
	run.banner_t = 0.0


func _minimap_controls(run) -> void:
	var mini: Control = run.minimap
	var g = run.sp.state.grid
	var small: Rect2 = mini.map_rect()
	var tall := preload("res://scripts/ag/ui/minimap.gd").fit_map(Vector2i(36, 60), Rect2(8, 25, 200, 110))
	_check(absf(tall.size.x / tall.size.y - 0.6) < 0.001, "a tall minimap fits its real aspect instead of clipping")
	_check(mini.point_to_cell(small.position + Vector2(0.1, 0.1)) == Vector2i.ZERO, "the first tile maps to the correct world cell")
	_check(mini.point_to_cell(small.end - Vector2(0.1, 0.1)) == Vector2i(g.w - 1, g.h - 1), "the last tile maps to the correct world cell")
	_check(mini.point_to_cell(Vector2(2, 5)).x < 0, "the title and padding do not move the camera")
	run.dawn_trial_btn.button_pressed = true
	var forecast: Dictionary = run.view.minimap_forecast()
	_check(not forecast.get("routes", []).is_empty() and forecast.get("elite") == run.sp.invasions.dawn_trial_entry(), "minimap shares the dungeon forecast and elite entrance")
	mini.size_button.pressed.emit()
	await _frames(2)
	var expanded: Rect2 = mini.map_rect()
	var screen := mini.get_viewport_rect()
	_check(mini.detailed and expanded.size.x > small.size.x and screen.encloses(mini.get_rect()), "the detail toggle grows the map without cropping")
	_check(run.dawn_trial_focus_btn.position.y >= mini.get_rect().end.y, "the elite focus button stays below the enlarged map")
	_check(not run.forecast_label.get_rect().intersects(run.task_panel.get_rect()) and not run.forecast_label.get_rect().intersects(mini.get_rect()), "the active wave forecast does not overlap objectives or the enlarged map")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = expanded.position + expanded.size * 0.33
	mini._gui_input(click)
	_check(mini.drag, "a click inside the plan starts camera navigation")
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = expanded.position + expanded.size * 0.72
	mini._gui_input(motion)
	click.pressed = false
	mini._gui_input(click)
	_check(not mini.drag, "releasing the drag ends map navigation")
	run._focus_dawn_trial()
	run.cam.force_update_scroll()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--minimap-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.banner.hide()
			run.get_viewport().warp_mouse(Vector2(825, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var frame := run.get_viewport().get_texture().get_image() as Image
			_check(frame != null and frame.save_png(arg.trim_prefix("--minimap-screenshot=")) == OK, "rendered the expanded tactical view")
	mini.size_button.pressed.emit()
	run.dawn_trial_btn.button_pressed = false
	await _frames(2)
	_check(not mini.detailed and mini.map_rect().size.is_equal_approx(small.size), "collapsing restores the compact overview")


func _presentation(run) -> void:
	var motion = run.view.ritual_motion
	var home: Vector2i = run.sp.creatures.spawn_cell_near(run.sp.organs.heart_uid())
	var births: int = motion.beats.size()
	var newborn: int = run.sp.creatures.spawn_creature("species.bone_crawler", home)
	_check(newborn >= 0 and motion.beats.size() == births + 1 and motion.beats.back()["birth"], "a summon creates a presentation beat")
	var before: int = motion.beats.size()
	var allies: Array = run.sp.creatures.team_units("abyss")
	if not allies.is_empty():
		var target := int(allies[0])
		run.view.add_fx("unit_hit", target, 35.0)
		var hits: Array = run.view.floaters.filter(func(f): return f.get("damage_uid") == target)
		_check(hits.size() == 1 and bool(hits[0].get("big", false)) and hits[0].get("text") == "35",
			"heavy hit has one distinct side tag belonging to the struck creature")
		if str(run.sp.state.biome_id) == "biome.catacombs":
			_check(motion.beats.size() == before, "Catacombs does not add a redundant ritual beat")
		else:
			_check(motion.beats.size() == before + 1 and not motion.beats.back()["birth"], "a heavy hit gets a distinct beat")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--polish-screenshot=") and DisplayServer.get_name() != "headless":
			run.banner_t = 0.0
			run.banner.hide()
			run.get_viewport().warp_mouse(Vector2(1258, 47))
			await _frames(2)
			run.view.add_fx("creature_born", home, 0.0)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--polish-screenshot=")) == OK, "rendered the live dungeon and HUD")
			if "--display-preset-probe" in OS.get_cmdline_user_args():
				_check(screen != null and screen.get_size() == Vector2i(1920, 1080), "the rendered game fills the resized Full HD window")
	motion.advance(run.view.t + 1.0)
	_check(motion.beats.is_empty(), "short-lived world effects expire")


func _ooze_evolution_card(run) -> void:
	var home: Vector2i = run.sp.creatures.spawn_cell_near(run.sp.organs.heart_uid())
	var ooze: int = run.sp.creatures.spawn_creature("species.blood_tick", home)
	_check(ooze >= 0, "an Ooze is available for the evolution card")
	if ooze < 0:
		return
	if not run.roster_open():
		run.count_label.pressed.emit()
	run.roster_selected = ooze
	run._refresh_roster()
	await _click_control(run.roster_tabs["evolution"])
	await _frames(3)
	var ember := run.roster_card.find_child("Form_ember_ooze", true, false) as Button
	var frost := run.roster_card.find_child("Form_frost_ooze", true, false) as Button
	_check(ember != null and frost != null and ember.disabled and frost.disabled, "both evolution buttons wait for individual experience")
	for i in 2:
		var invader: int = run.sp.creatures.spawn_enemy("enemy.pilgrim", home)
		run.sp.creatures.hurt(ooze, invader, 1000, "test kill")
	run._refresh_roster()
	await _frames(3)
	ember = run.roster_card.find_child("Form_ember_ooze", true, false) as Button
	frost = run.roster_card.find_child("Form_frost_ooze", true, false) as Button
	_check(ember != null and frost != null and not ember.disabled and not frost.disabled, "kill XP enables two distinct actions in the actual card")
	var choices := run.roster_card.find_children("Form_*", "Button", true, false) as Array[Node]
	_check(choices.size() == 8, "all eight Ooze choices render in the actual roster")
	if choices.size() == 8:
		var last := choices.back() as Button
		run.roster_card_scroll.ensure_control_visible(last)
		await _frames(3)
		_check(not last.disabled and run.roster_card_scroll.get_global_rect().intersects(last.get_global_rect()),
			"the final evolution remains accessible by scrolling")
	if choices.size() == 8:
		var scrolled: int = run.roster_card_scroll.scroll_vertical
		run.sp.state.units[ooze]["hp"] -= 1.0
		run._refresh_roster()
		await _frames(3)
		_check(scrolled > 0 and run.roster_card_scroll.scroll_vertical == scrolled,
			"damage does not reset the evolution scroll position")
		frost = run.roster_card.find_child("Form_frost_ooze", true, false) as Button
	run.roster_card_scroll.scroll_vertical = 0
	await _frames(3)
	await _command_shot("roster-evolution")
	if frost != null and not frost.disabled:
		frost.pressed.emit()
	await _frames(3)
	_check(str(run.sp.state.units[ooze].get("evolution", "")) == "form.frost_ooze", "the Frost card action evolves the individual Ooze")
	_check(run.roster_card.find_child("Form_ember_ooze", true, false) == null, "selection is replaced by the chosen form")
	_check(run.roster_card.find_child("RosterAwaken", true, false) is TextureRect, "committing a personal choice plays a local raster confirmation")
	await _frames(8)
	await _command_shot("roster-awaken")
	run.roster_panel.hide()


func _ren_evolution_card(run) -> void:
	var sp = run.sp
	sp.story.skip()
	sp.state.phase = "sandbox"
	sp.state.paused = true
	var ren: int = sp.creatures.zero_uid()
	if ren < 0:
		ren = sp.creatures.embody_zero()
	_check(ren >= 0, "Ren can be called from the Core")
	if ren < 0:
		return
	if not run.roster_open():
		run._press_key(KEY_U)
	run.roster_selected = ren
	var u: Dictionary = sp.state.units[ren]
	sp.creatures.feed_zero(u, 40, 0.0)
	run._refresh_roster()
	await _click_control(run.roster_tabs["evolution"])
	await _frames(3)
	var before := run.roster_card.find_child("Form_broken_vigil", true, false) as Button
	_check(before != null and before.disabled, "Ren's roster stays locked after receiving Minds")
	var spot: Vector2i = sp.creatures.cell_of(u)
	for i in 2:
		var invader: int = sp.creatures.spawn_enemy("enemy.offshoot", spot)
		sp.creatures.hurt(ren, invader, 1000.0, "fixture kill")
	run._refresh_roster()
	await _frames(3)
	var choice := run.roster_card.find_child("Form_broken_vigil", true, false) as Button
	_check(choice != null and not choice.disabled, "two personal finishes unlock Ren's actual choice")
	if choice != null and not choice.disabled:
		choice.pressed.emit()
	await _frames(3)
	_check(run._zero_tip().contains(Loc.t("Sentence of Bone")), "Ren's tooltip names the chosen Q")
	run.roster_panel.hide()
	# Sentence targets the highest max HP in range. Isolate the intended target
	# from the random surviving invaders in the preceding combat fixture.
	for previous in sp.creatures.team_units("order"):
		sp.state.units.erase(previous)
	spot = sp.creatures.cell_of(u)
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", spot)
	var prior := float(sp.state.units[foe]["hp"])
	run._press_key(KEY_Q)
	_check(float(sp.state.units.get(foe, {}).get("hp", 0.0)) < prior and float(u["storm_cd"]) > 0.0,
		"the Q keyboard path uses the chosen skill in the game")
	sp.creatures.hurt(-1, foe, 1000.0, "fixture cleanup")
	await _frames(3)


func _creature_card(run) -> void:
	var allies: Array = run.sp.creatures.team_units("abyss")
	_check(not allies.is_empty(), "there is an allied creature for the creature card")
	if allies.is_empty():
		return
	var uid := int(allies[0])
	var unit: Dictionary = run.sp.state.units[uid]
	var defs = load("res://scripts/ag/data/defs.gd")
	var item := "item.executioner_axe"
	var fixtures := ["item.bone_buckler", "item.healing_moss", item]
	run.sp.state.items.append_array(fixtures)
	var kit = load("res://scripts/ag/ui/hud_kit.gd")
	for id in fixtures:
		var icon: Texture2D = kit.gear_icon(id)
		_check(icon != null and icon.get_size() == Vector2(16, 16), id + " has native-scale artwork")
		run.view.add_fx("loot", run.sp.creatures.cell_of(unit), float(defs.ITEMS.keys().find(id)))
		_check(icon != null and run.view.floaters.back().get("loot_icon") == icon,
			id + " shows the same artwork when looted")
	run.count_label.pressed.emit()
	await _frames(3)
	_check(run.roster_open() and run.roster_selected == uid, "roster selects an ally and opens its card")
	var roster_ink := run.roster_panel.get_theme_stylebox("panel") as StyleBoxTexture
	_check(is_equal_approx(run.roster_panel.modulate.a, 1.0) and roster_ink != null and
		is_equal_approx(roster_ink.texture.get_image().get_pixel(8, 8).a, 1.0),
		"the opened roster keeps ink and text opaque over the fight from the first frames")
	_check(run.get_viewport().get_visible_rect().encloses(run.roster_panel.get_rect()), "roster stays inside the 1280x720 layout")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--roster-screenshot=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--roster-screenshot=")) == OK, "rendered roster screenshot")
	await _click_control(run.roster_tabs["overview"])
	_check(run.roster_sections["overview"].is_visible_in_tree() and not run.roster_sections["gear"].is_visible_in_tree(),
		"overview shows the stats without gear controls")
	var role_badge := run.roster_card.find_child("RosterRole", true, false) as Control
	var station := run.roster_card.find_child("RosterStation", true, false) as Label
	_check(role_badge != null and not role_badge.tooltip_text.is_empty()
		and station != null and station.get_parent() == role_badge.get_parent(),
		"compact unit header preserves its role explanation and assignment")
	_check(not run.forecast_label.visible, "the wave forecast never peeks from behind the roster")
	await _command_shot("roster-overview")
	await _click_control(run.roster_tabs["gear"])
	_check(run.roster_sections["gear"].is_visible_in_tree() and not run.roster_sections["overview"].is_visible_in_tree(),
		"gear has its own focused tab")
	await _command_shot("roster-gear")
	var chooser := _find_card_control(run.roster_card, "OptionButton") as OptionButton
	_check(chooser != null, "loot selector appears for a creature with room")
	if chooser != null:
		for id in fixtures:
			var idx: int = run.sp.state.items.find(id) + 1
			_check(chooser.get_item_icon(idx) != null, id + " appears with its own icon in the picker")
		var option: int = run.sp.state.items.find(item) + 1
		chooser.select(option)
		chooser.item_selected.emit(option)
		var gear_row: Node = chooser.get_parent()
		var equip := gear_row.get_child(1) as Button
		var preview := run.roster_card.find_child("GearPreview", true, false) as Control
		await _frames(3)
		_check(not equip.disabled, "selecting gear enables the equip action")
		_check(not (unit.get("items", []) as Array).has(item) and run.sp.state.items.has(item),
			"preview does not take the selected item out of inventory")
		_check(preview != null and preview.is_visible_in_tree() and preview.find_child("Change_attack", true, false) != null
			and preview.find_child("Change_speed", true, false) != null,
			"the axe preview shows its attack gain and movement penalty together")
		if preview != null:
			var attack := preview.find_child("Change_attack", true, false)
			var speed := preview.find_child("Change_speed", true, false)
			if attack != null and speed != null:
				var gain := attack.get_node_or_null("GearDelta") as Label
				var loss := speed.get_node_or_null("GearDelta") as Label
				_check(gain != null and loss != null and gain.text.begins_with("+") and loss.text.begins_with("-")
					and gain.tooltip_text.contains("→") and loss.tooltip_text.contains("→"),
					"sheet shows signed changes first and full before-and-after values on hover")
			var preview_icon := preview.find_child("GearIcon", true, false) as TextureRect
			_check(preview_icon != null and preview_icon.texture == kit.gear_icon(item),
				"the equipment preview shows the selected item artwork")
			_check(run.roster_card_scroll.get_global_rect().encloses(preview.get_global_rect()),
				"the comparison is visible immediately in the gear tab")
		await _command_shot("roster-gear-comparison")
		await _click_control(equip)
		_check((unit.get("items", []) as Array).has(item), "selected creature receives the gear")
	run.sp.state.line_kills[str(unit["def"])] = int(defs.BRANCHES["kills"])
	run._refresh_roster()
	await _click_control(run.roster_tabs["evolution"])
	var branch_panel: Node = run.roster_card.find_child("RosterLineBranch", true, false)
	_check(branch_panel != null, "lineage choice stays available in Evolution")
	if branch_panel == null:
		return
	var branch_controls := branch_panel.get_child(0) as VBoxContainer
	var branch := branch_controls.get_child(1).get_child(0) as Button
	branch.pressed.emit()
	_check(run.sp.state.branches.has(str(unit["def"])), "the creature card can activate a real unlocked evolution")
	var assign_post := run.roster_card.find_child("AssignPost", true, false) as Button
	_check(assign_post != null, "the creature card can begin a post assignment")
	if assign_post != null:
		assign_post.pressed.emit()
		_check(not run.roster_open() and run.view.carry_uid == uid, "issuing an order from the roster selects the creature on the map")
		run._clear_creature_selection()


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


## Optional acceptance capture; ordinary flow assertions remain unchanged.
func _title_layout(saved: bool) -> void:
	var menu := get_tree().current_scene
	var column := menu.find_child("CommandColumn", true, false) as VBoxContainer
	var shelf := menu.find_child("CommandShelf", true, false) as GridContainer
	var start := menu.find_child("Menu_new", true, false) as Button
	var resume := menu.find_child("Menu_continue", true, false) as Button
	if column == null or shelf == null or start == null:
		_check(false, "title keeps its clear action groups")
		return
	await _frames(2)
	_check(get_viewport().get_visible_rect().encloses(column.get_global_rect())
		and column.get_global_rect().end.y < 678.0, "title actions fit above the footer")
	_check((resume != null) == saved, "Continue appears only with a saved run")
	var duel := menu.find_child("PracticeCard", true, false) as Control
	_check(duel != null and get_viewport().get_visible_rect().encloses(duel.get_global_rect()) and not duel.get_global_rect().intersects(column.get_global_rect()), "training panel fits beside campaign actions")
	var primary := resume if saved else start
	_check(primary != null and primary.size.x >= 440 and primary.get_global_rect().end.y < shelf.get_global_rect().position.y,
		"the run action is full width and above utility actions")
	_check(shelf.columns == 2 and shelf.get_child_count() == 4, "utility shelf has four actions in two columns")
	var left := shelf.get_child(0) as Button
	var right := shelf.get_child(1) as Button
	_check(is_equal_approx(left.get_global_rect().position.y, right.get_global_rect().position.y)
		and left.get_global_rect().end.x < right.get_global_rect().position.x
		and right.get_global_rect().end.x <= column.get_global_rect().end.x + 0.1, "utility cells stay aligned and inside the left column")
	for b in shelf.get_children():
		_check(b is Button and b.size.x >= 214 and b.focus_mode == Control.FOCUS_ALL, "utility action is full-sized and keyboard reachable")


func _obsidian_title_shot() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--title-screenshot="):
			continue
		var menu = get_tree().current_scene
		_check(menu.title_hall != null and menu.logo_tex != null, "original Obsidian menu background and logo are loaded")
		var rows := menu.screen.get_child(0) as Control
		_check(rows != null and get_viewport().get_visible_rect().encloses(rows.get_rect()), "actual main-menu actions fit the viewport")
		if DisplayServer.get_name() != "headless":
			menu.get_viewport().warp_mouse(Vector2(15, 20))
			await RenderingServer.frame_post_draw
			var screen := get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--title-screenshot=")) == OK, "rendered original title art")


func _catacombs_art_benchmark(run, dir: String, baseline: String) -> void:
	var sp = run.sp
	var g = sp.state.grid
	var heart: Vector2i = g.room_center(g.heart_room)
	var lane := Vector2i(-1, -1)
	for y in [-3, 3, -2, 2, -4, 4]:
		var start := heart + Vector2i(-3, y)
		var clear := true
		for i in 7:
			var spot := start + Vector2i(i, 0)
			if not g.walkable(spot) or int(g.room[g.idx(spot)]) != g.heart_room:
				clear = false
				break
		if clear:
			lane = start
			break
	_check(lane.x >= 0, "a real Catacombs floor fits all test actors")
	if lane.x < 0:
		return
	sp.state.phase = "sandbox"
	var mimic: int = sp.creatures.spawn_creature("species.nerve_stalker", lane + Vector2i(1, 0))
	var lamp: int = sp.creatures.spawn_creature("species.lantern", lane + Vector2i(4, 0))
	var front: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(2, 0))
	var rear: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(5, 0))
	if mini(mini(mimic, lamp), mini(front, rear)) < 0:
		_check(false, "real combat units spawned")
		return
	# QA-only setup of two already-earned forms. The redrawn atlases, not the
	# combat state, are the variable across each pair of screenshots.
	sp.state.units[mimic]["xp"] = 6
	sp.state.units[lamp]["xp"] = 6
	# Ignore the fixture birth flare; these creatures were summoned before combat.
	run.view.ritual_motion.beats.clear()
	_check(sp.creatures.choose_evolution(mimic, "form.iron_snapper"), "Mimic chose physical chest form")
	_check(sp.creatures.choose_evolution(lamp, "form.shutter_lamp"), "Lantern chose the brass form")
	sp.state.phase = "wave"
	sp.state.wave = 1
	sp.state.paused = true
	sp.set_process(false)
	run.cam.zoom = Vector2(2, 2)   # normal gameplay zoom, do not zoom in for the full frame
	run.cam.position = run.view.cell_center(lane + Vector2i(3, 0))
	run.cam.offset = Vector2.ZERO
	run._clamp_cam()
	run.roster_panel.hide()
	run._refresh_run()
	await _frames(3)
	var before := {}
	var after := {}
	for form in ["form.iron_snapper", "form.shutter_lamp"]:
		var id: String = form + ".atlas"
		after[id] = run.view.tex(id)
		if baseline != "":
			var old := Image.load_from_file(baseline.path_join(id + ".png"))
			_check(not old.is_empty(), "found earlier reference " + id)
			if not old.is_empty():
				before[id] = ImageTexture.create_from_image(old)
	_check(run.view.catacomb_pose(sp.state.units[mimic]) == "disguise", "compare the closed strongbox before attacking")
	sp.creatures._set_target(sp.state.units[rear], lamp, "unit", "engage")
	get_viewport().warp_mouse(Vector2(15, 20))
	for pose in ["idle", "impact"]:
		if pose == "impact":
			sp.creatures._strike_unit(mimic, front)
			sp.state.units[lamp]["skill_cd"] = 0.0
			_check(sp.creatures.use_skill(sp.state.units[lamp]), "the Lantern really shutters against its attacker")
			_check(not bool(sp.state.units[mimic]["hidden"]), "a real strike opens the Mimic chest")
			await _frames(8)
		var stamp: int = sp.state.state_hash()
		var t: float = run.view.t
		for state in ["after", "before"]:
			if state == "before" and before.size() != after.size():
				continue
			for id in after:
				run.view._tex[id] = after[id] if state == "after" else before[id]
			run.view.t = t
			run.view.set_process(false)
			run.view.queue_redraw()
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image() as Image
				_check(img != null and img.save_png(dir.path_join("%s-%s.png" % [state, pose])) == OK, "saved full %s %s combat frame" % [state, pose])
			_check(sp.state.state_hash() == stamp, "art comparison leaves combat state identical")
		for id in after:
			run.view._tex[id] = after[id]
		run.view.set_process(true)


func _bell_controls(run) -> void:
	var sp = run.sp
	sp.set_process(false)
	sp.story.skip()
	sp.state.units.clear()
	sp.state.phase = "reward"
	sp.state.wave = sp.invasions.total_waves() - 1
	sp.state.mods["bell_guards"] = ["enemy.knight", "enemy.knight"]
	sp.state.story["fallen"] = {"species": "species.bone_crawler", "name": "Flint", "hunter": "enemy.knight", "kills": 4, "xp": 12}
	sp.state.reward = {"essence": 20, "options": [{"rune": "rune.ice", "level": 1}]}
	run._refresh_run()
	await _frames(4)
	var second := run.modal.find_child("SecondChime", true, false) as Button
	_check(second != null, "fallen ally available alongside the rune draft")
	if second == null:
		return
	await _click_control(second)
	await _frames(4)
	var accept := run.modal.find_child("RecallAlly", true, false) as Button
	_check(accept != null and get_viewport().get_visible_rect().encloses(run.modal.get_rect()), "challenge preview fits and shows the decision")
	if accept == null:
		return
	run._press_key(KEY_ESCAPE)
	await _frames(4)
	_check(not sp.state.story.has("chime") and not run.chime_details, "preview can close without spending the oath")
	sp.state.story.fallen["rank"] = 2
	second = run.modal.find_child("SecondChime", true, false) as Button
	if second == null:
		_check(false, "second chime reopens")
		return
	await _click_control(second)
	await _frames(4)
	accept = run.modal.find_child("RecallAlly", true, false) as Button
	if accept == null:
		_check(false, "confirm remains available")
		return
	var offer := run.modal.find_child("OfferPact", true, false) as Button
	if not _check_rival_ui(offer, run):
		return
	await _click_control(offer)
	await _frames(4)
	var seal := run.modal.find_child("SealPact", true, false) as Button
	if not _check_rival_ui(seal, run):
		return
	run._press_key(KEY_ESCAPE)
	await _frames(4)
	_check(not sp.state.story.has("chime") and run.chime_details and not run.wolf_confirm, "cancel leaves both paths open")
	accept = run.modal.find_child("RecallAlly", true, false) as Button
	if OS.get_cmdline_user_args().has("--polish-russian"):
		await _click_control(run.modal.find_child("OfferPact", true, false))
		await _frames(4)
		accept = run.modal.find_child("SealPact", true, false) as Button
	if not _check_rival_ui(accept, run):
		return
	await _click_control(accept)
	await _frames(5)
	_check(sp.state.story.has("chime") and sp.state.phase == "reward", "recall leaves the rune choice intact")
	var ring := run.modal.find_child("RingBell0", true, false) as Button
	_check(ring != null and ring.icon != null and not ring.tooltip_text.is_empty(), "a rune shows its price before confirming")
	if ring == null:
		return
	var before: int = sp.state.next_rune
	await _click_control(ring)
	await _frames(5)
	_check(sp.state.next_rune == before + 2 and sp.state.phase == "prep", "one click grants two runes and starts preparation")
	_check(run.bell_strip.is_visible_in_tree() and run.bell_buttons[2].is_visible_in_tree(), "all three guards fit the final preparation")
	_check(get_viewport().get_visible_rect().encloses(run.phase_pill.get_global_rect()), "guard portraits remain inside the HUD")
	if sp.state.phase != "prep":
		return
	var plan: Dictionary = sp.invasions.bell_targets()
	_check(plan.size() == 3, "each token predicts one entrance")
	if plan.size() < 3:
		return
	var expected: Vector2 = run.view.cell_center(plan[0].cell)
	run.cam.position = expected
	run._clamp_cam(220.0)
	expected = run.cam.position
	run.cam.position = Vector2.ZERO
	await _click_control(run.bell_buttons[0])
	_check(run.cam.position.distance_to(expected) < 1.0, "portrait click centers the actual gate")
	sp.invasions.start_wave()
	for i in 30:
		if sp.state.spawn_queue.is_empty():
			break
		sp.invasions.tick(10.0)
	var live: Dictionary = sp.invasions.bell_targets()
	_check(live.size() == 3 and live[0].uid != live[1].uid, "identical knights have distinct targets")
	if live.size() == 3:
		sp.state.units.erase(live[0].uid)
		run._refresh_guards()
		_check(run.bell_buttons[0].disabled and not run.bell_buttons[1].disabled, "only the defeated twin is greyed out")


func _check_rival_ui(button: Button, run) -> bool:
	var fits := button != null and get_viewport().get_visible_rect().encloses(run.modal.get_rect())
	_check(fits, "rival choice is visible and fits")
	return fits
