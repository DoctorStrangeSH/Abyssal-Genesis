extends Node
## Plays a real clean-profile campaign through the normal menu, waves and final screen.
## godot --headless res://tests/ag/first_run_test.tscn -- --seed=41839 [--lose]

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const MENU := "res://scenes/ag/menu.tscn"

var driver := false
var fails := 0
var expect_loss := false


func _ready() -> void:
	if not driver:
		var test = load("res://tests/ag/first_run_test.gd").new()
		test.driver = true
		get_tree().root.add_child.call_deferred(test)
		return
	expect_loss = OS.get_cmdline_user_args().has("--lose")
	if OS.get_cmdline_user_args().has("--russian"):
		Loc.set_language("ru", false)
	# Unique isolated profile. No campaign, settings or save slots belonging to the player are touched.
	Saves.dir = "user://ag_first_run_test_%d_%d/" % [OS.get_process_id(), int(Time.get_unix_time_from_system() * 1000000.0)]
	Saves.legacy_path = Saves.dir + "no_legacy_profile.json"
	Achievements.disabled = true
	get_tree().node_added.connect(_on_node_added)
	get_tree().change_scene_to_file(MENU)
	await _frames(5)
	var menu = get_tree().current_scene
	if not _check(menu.name == "Menu" and menu.campaign.sprouts == 0 and not Saves.has_sprout(), "main menu opens with a clean campaign"):
		print("  scene=%s has_save=%s" % [menu.name, str(Saves.has_sprout())])
		_finish()
		return
	if not _click(menu, "Grow a new sprout"):
		_finish()
		return
	await _frames(6)
	var run = get_tree().current_scene
	if not _check(run.name == "Run", "new game enters the actual run scene"):
		_finish()
		return
	_check(int(run.sp.state.mods.get("tutorial", 0)) > 0 and run.sp.story.active(), "first profile enters the prologue and tutorial schedule")
	var ap := AutoPlayer.new()
	ap.story(run.sp)
	await _frames(3)
	_check(run.modal.visible and _click(run.modal, "Take both runes"), "the first real reward offers a starter pair")
	if run.sp.state.phase != "prep":
		_finish()
		return

	var take_risk := OS.get_cmdline_user_args().has("--take-risk")
	if take_risk:
		await _frames(3)
		_check(run.dawn_trial_btn.visible and not run.dawn_trial_btn.button_pressed,
			"first-wave elite is optional, not preselected")
		run.dawn_trial_btn.button_pressed = true
		await _frames(3)
		_check(run.sp.invasions.dawn_trial_selected() and run.dawn_trial_focus_btn.visible
			and run.view.minimap_forecast().get("elite", Vector2i(-1, -1)) == run.sp.invasions.dawn_trial_entry(),
			"arming the elite shows its actual approach on the minimap")
	var risk_reward_seen := false
	var boss_forecast_seen := false

	var saved_and_loaded := false
	var seen_boss := ""
	var last_progress := ""
	for i in 18000:
		var sp = run.sp
		ap.story(sp)
		var phase := str(sp.state.phase)
		var label := "%d:%s" % [int(sp.state.wave), phase]
		if label != last_progress:
			last_progress = label
			print("  run %s tick=%d core=%s army=%d" % [label, int(sp.state.tick), str(sp.state.organs.get(sp.organs.heart_uid(), {}).get("hp", 0)), sp.creatures.team_units("abyss").size()])
		if sp.invasions.is_over():
			break
		# Save after the second wave has actually spawned a hostile unit, not at a safe menu.
		if not expect_loss and not saved_and_loaded and int(sp.state.wave) == 2 and phase == "wave" and not sp.creatures.team_units("order").is_empty():
			var loaded = await _save_and_resume(run)
			if loaded == null:
				_finish()
				return
			run = loaded
			sp = run.sp
			saved_and_loaded = true
		if phase == "prep" and sp.invasions.boss_approach().x >= 0 and not boss_forecast_seen:
			boss_forecast_seen = true
			await _boss_forecast(run)

		if phase == "reward":
			if take_risk and sp.state.wave == 1 and not risk_reward_seen:
				risk_reward_seen = true
				await _frames(3)
				_check(run.modal.visible and _has_text(run.modal, Loc.t("Risk paid off: offered runes are one level higher (up to III).")),
					"the actual reward screen confirms the elite bonus")

			if expect_loss:
				sp.invasions.choose(-1)
			else:
				ap.pick(sp)
		if not expect_loss and i % 10 == 0:
			ap.play(sp)
		sp.step()
		for uid in sp.bosses.bosses():
			var boss_id := str(sp.state.units[uid]["def"])
			if seen_boss.is_empty():
				await _frames(3)
				_check(run.boss_bar.visible and run.boss_label.text.contains(Loc.t("Iron Executioner")), "the living boss is presented in the HUD")
			seen_boss = boss_id
		if i % 90 == 0:
			await get_tree().process_frame

	# Run the final story beats the same way a player would advance through them.
	# Each frame can make the next queued scene eligible after the previous one ends.
	for _beat in 12:
		await _frames(2)
		ap.story(run.sp)
	await _frames(3)
	var state = run.sp.state
	_check(not run.banner.visible, "transient combat banners stay behind the finished run")
	if expect_loss:
		_check(state.phase == "lost" and state.lost and run.sp.organs.heart_uid() < 0, "an undefended Core falls in an actual fight")
		_check(run.modal.visible and _has_text(run.modal, Loc.t("The Core has shattered")), "the defeat result is visible")
		await _capture_result(run)
		var run_before: int = run.get_instance_id()
		if _click(run.modal, "Play again"):
			await _frames(6)
			var again = get_tree().current_scene
			_check(again.get_instance_id() != run_before and again.name == "Run" and again.sp.state.wave == 0 and again.sp.state.phase == "reward", "Play again starts a fresh sprout right from defeat")
			if again.name == "Run":
				_check(again.sp.campaign.sprouts == 1 and again.sp.campaign.sprouts_rooted == 0, "restart preserves one loss without granting a rooted biome")
				_check(int(again.sp.state.mods.get("tutorial", 0)) > 0 and not str(again.sp.state.reward["options"][0].get("recipe", "")).is_empty(),
					"retry keeps the first-run difficulty and starter rune pair until the first win")
	else:
		_check(boss_forecast_seen, "the preparation warning appeared before the boss")
		if take_risk:
			_check(risk_reward_seen, "the optional elite was defeated and its reward displayed")

		_check(saved_and_loaded, "an actual battle was saved and resumed")
		_check(seen_boss == "boss.iron_executioner" and int(state.stats.get("bosses_slain", 0)) == 1, "the Iron Executioner spawned and was defeated in combat")
		_check(state.phase == "won" and int(state.stats.get("waves_cleared", 0)) == run.sp.invasions.total_waves(), "every first-run wave cleared")
		_check(run.modal.visible and _has_text(run.modal, Loc.t("The sprout has taken root")), "the victory result is visible")
		var waves := "%s · %s" % [Loc.t("Training run"), Loc.t("Waves cleared: %d of %d") % [5, 5]]
		_check(_has_text(run.modal, waves), "the result labels the shortened run and counts waves, not calendar days")
		if OS.get_cmdline_user_args().has("--russian"):
			_check(waves.begins_with("Учебный забег"), "Russian terminology uses a run, not a sprout")
		_check(_has_text(run.modal, Loc.t("Live play time was not measured.")), "a simulated playthrough does not show fake minutes")
		await _capture_result(run)
		if _click(run.modal, "Fall asleep"):
			await _frames(6)
			menu = get_tree().current_scene
			_check(menu.name == "Menu" and menu.campaign.sprouts_rooted == 1 and menu.campaign.rooted.has("biome.catacombs"), "Sleep preserves the victory and rooted biome")
			_check(Saves.last_summary.get("won", false) and int(Saves.last_summary.get("memory", 0)) > 0 and not Saves.has_sprout(), "Sleep preserves rewards and removes the finished save")
			if _click(menu, "Grow a new sprout"):
				await _frames(3)
				var root_branch := OS.get_cmdline_user_args().has("--next-roots")
				if get_tree().current_scene == menu:
					if root_branch:
						_check(_choose_roots(menu.screen), "newly unlocked Root Passages can be selected in the biome menu")
					else:
						_click(menu.screen, "Grow here")
					await _frames(3)
				if get_tree().current_scene == menu:
					if root_branch:
						_check(_has_text(menu.screen, Loc.t("Root Passages: corridors can shift at dawn. Keep defenders mobile or protect a key cell with a rune channel.")), "the equipment screen explains the Root Passages rule")
						var descend := _button(menu.screen, "Descend")
						_check(descend != null and get_viewport().get_visible_rect().encloses(descend.get_global_rect()), "the root hint keeps the Descend button in view")
					_click(menu.screen, "Descend")
					await _frames(6)
				var new_run = get_tree().current_scene
				_check(new_run.name == "Run" and new_run.sp.state.wave == 0 and new_run.sp.state.phase == "reward" and new_run.sp.campaign.sprouts_rooted == 1 and int(new_run.sp.state.mods.get("tutorial", 0)) == 0,
					"the Sleep screen can start another sprout with campaign progress intact")
				if root_branch and new_run.name == "Run":
					_check(new_run.sp.state.biome_id == "biome.roots", "Root Passages open as an ordinary seven-wave run")
					ap.story(new_run.sp)
					new_run.sp.invasions.choose(0)
					await _frames(5)
					_check(not new_run.sp.roots.forecast_key().is_empty() and not new_run.view.minimap_forecast().get("routes", []).is_empty(),
						"the UI draws the projected Root Passages routes before dawn")
					_check(new_run.rule_chip.visible and new_run.rule_chip.text == Loc.t("Routes shown after the roots move"), "the map tells the player when it shows the post-shift route")
					if OS.get_cmdline_user_args().has("--check-root-turn"):
						await _check_root_turn(new_run, ap)


	_finish()


func _boss_forecast(run) -> void:
	await _frames(4)
	var entry: Vector2i = run.sp.invasions.boss_approach()
	_check(entry.x >= 0 and run.view.minimap_forecast().get("boss_entry") == entry,
		"the minimap marks the actual boss entrance, even if it is reused")
	var bounds: Rect2 = run.get_viewport().get_visible_rect()
	var heading: String = Loc.t("At dawn: %s · entrance marked") % Loc.t("Iron Executioner")
	_check(run.forecast_label.text == heading and bounds.encloses(run.forecast_label.get_global_rect()),
		"the upcoming boss remains named at the top of the screen")
	_check(run.forecast_label.get_theme_font("font").get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1,
		run.forecast_label.get_theme_font_size("font_size")).x < run.forecast_label.size.x, "the warning does not truncate")
	var btn = run.dawn_trial_focus_btn
	_check(btn.visible and btn.text == Loc.t("Find boss entrance") and bounds.encloses(btn.get_global_rect()),
		"the map has a visible boss entrance action")
	_check(btn.tooltip_text.contains(Loc.t("He marks a structure; two seconds later it burns. Renew it, shield it, or draw him away.")),
		"the entrance action offers a first-phase preparation tip")
	run.banner_t = 0.0
	btn.pressed.emit()
	await _frames(3)
	var local: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(entry)
	_check(bounds.has_point(local), "the entrance action brings the boss entrance into view")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--boss-screenshot=") and DisplayServer.get_name() != "headless":
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(3)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--boss-screenshot=")) == OK, "rendered the actual boss warning")


func _check_root_turn(run, ap) -> void:
	var sp = run.sp
	for i in 20000:
		ap.story(sp)
		if sp.invasions.is_over():
			break
		if sp.state.phase == "reward":
			ap.pick(sp)
		if int(sp.state.wave) == 3 and sp.state.phase == "prep":
			break
		if i % 10 == 0:
			ap.play(sp)
		sp.step()
		if i % 90 == 0:
			await get_tree().process_frame
	await _frames(5)
	var plan: Dictionary = sp.state.roots_plan
	var turn: Array = plan.get("turn", [])
	if not _check(turn.size() == 3 and run.rule_chip.visible and run.rule_chip.text == Loc.t("Dawn: a corridor moves"),
			"the fourth-wave corridor bend gets its own visible map control"):
		return
	var p: Array = plan["grow"][0]
	var held := Vector2i(p[0], p[1])
	var hash_before: int = sp.state.state_hash()
	var before: Dictionary = run.view.minimap_forecast().duplicate(true)
	var changes: Dictionary = before["root_terrain"]
	_check(before["root_opening"] == turn, "the minimap marks the three new floor cells")
	_check(changes["open"].size() == 3 and changes["close"] == [held] and changes["held"].is_empty(),
		"both map views report exact opens and closures before dawn")
	var atlas := load("res://art/ag/obsidian/roots.atlas.png") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(128, 32) and run.view._pack_set() == "roots",
		"Root Passages uses its original sixteen-tile atlas")
	_check(sp.state.state_hash() == hash_before, "visual forecast does not mutate the run")
	run.minimap.set_detail(true)
	_check(run.minimap._root_legend(changes), "expanded minimap reserves room for the root legend")
	var old_camera: Vector2 = run.cam.position
	run.rule_chip.pressed.emit()
	_check(run.cam.position != old_camera, "the corridor control moves the camera to the warning")
	await _root_shot(run, "--turn-screenshot=")
	_check(sp.organs.lay_channel(held), "a paid channel keeps the contested tile")
	await _frames(3)
	var after: Dictionary = run.view.minimap_forecast()
	_check(before["routes"] != after["routes"] and after["routes"].any(func(route): return route.has(held)),
		"the minimap shows the preserved route without waiting for dawn")
	var defended: Dictionary = after["root_terrain"]
	_check(defended["open"] == changes["open"] and defended["close"].is_empty() and defended["held"] == [held],
		"the cross becomes a held marker immediately; the new passage still opens")
	await _root_shot(run, "--held-screenshot=")
	sp.invasions.start_wave()
	_check(sp.state.grid.is_floor(held) and defended["open"].all(func(c): return sp.state.grid.is_floor(c)),
		"the crossing stays open and all forecast openings appear after dawn")
	_check(sp.roots.terrain_preview().is_empty(), "forecast glyphs clear when the wave starts")


func _root_shot(run, flag: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(flag) and DisplayServer.get_name() != "headless":
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(3)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix(flag)) == OK, "rendered the actual fourth-wave detour")


func _choose_roots(screen: Control) -> bool:
	for label in screen.find_children("*", "Label", true, false):
		if label.text == Loc.t("Root Passages"):
			return _click(label.get_parent(), "Grow here")
	return false


func _capture_result(run) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--result-screenshot=") and DisplayServer.get_name() != "headless":
			run.get_viewport().warp_mouse(Vector2(15, 20))
			await _frames(2)
			await RenderingServer.frame_post_draw
			var screen := run.get_viewport().get_texture().get_image() as Image
			_check(screen != null and screen.save_png(arg.trim_prefix("--result-screenshot=")) == OK, "the natural result is rendered")


func _save_and_resume(run):
	var tick: int = run.sp.state.tick
	var hash_before: int = run.sp.state.state_hash()
	var report: Dictionary = run.sp.state.wave_report.duplicate(true)
	run._toggle_pause_menu()
	if not _click(run.pause_panel, "Save and exit to menu"):
		return null
	await _frames(6)
	var menu = get_tree().current_scene
	if not _check(menu.name == "Menu" and Saves.has_sprout(), "the pause-menu save reaches disk and exposes Continue"):
		return null
	if not _click(menu, "Continue the sprout"):
		return null
	await _frames(6)
	var loaded = get_tree().current_scene
	if not _check(loaded.name == "Run" and loaded.sp.state.phase == "wave" and loaded.sp.state.wave == 2, "Continue restores the live second wave"):
		return null
	_check(loaded.sp.state.tick == tick and loaded.sp.state.state_hash() == hash_before and loaded.sp.state.wave_report == report,
		"the checkpoint restores the exact state and battle counters")
	_check(not Saves.has_sprout(), "Continue consumes the Ironman checkpoint")
	return loaded


func _on_node_added(node: Node) -> void:
	if node is Sprout:
		node.ready.connect(node.set_process.bind(false), CONNECT_ONE_SHOT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _button(root: Node, title: String) -> Button:
	if root is Button and root.text == Loc.t(title) and root.is_visible_in_tree() and not root.disabled:
		return root
	for child in root.get_children():
		var found := _button(child, title)
		if found != null:
			return found
	return null


func _click(root: Node, title: String) -> bool:
	var b := _button(root, title)
	if not _check(b != null, "available control: " + title):
		return false
	b.pressed.emit()
	return true


func _has_text(root: Node, title: String) -> bool:
	if root is Label and root.text == title and root.is_visible_in_tree():
		return true
	for child in root.get_children():
		if _has_text(child, title):
			return true
	return false


func _check(ok: bool, label: String) -> bool:
	print(("  ok    " if ok else "  FAIL  ") + label)
	if not ok:
		fails += 1
	return ok


func _finish() -> void:
	for file in DirAccess.get_files_at(Saves.dir):
		DirAccess.remove_absolute(Saves.dir.path_join(file))
	DirAccess.remove_absolute(Saves.dir)
	print("FIRST RUN %s: %d failed" % ["LOSS" if expect_loss else "WIN", fails])
	get_tree().quit(1 if fails > 0 else 0)
