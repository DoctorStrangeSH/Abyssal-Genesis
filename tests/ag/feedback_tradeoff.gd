extends Node
## Explicit first-playtest fixture: compares the same generated second-dawn route with and without the gap.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
var failures := 0
var interactive := false


func _ready() -> void:
	exercise.call_deferred()


func check(ok: bool, label: String) -> void:
	failures += int(not ok)
	print(("  ok    " if ok else "  FAIL  ") + label)


func exercise() -> void:
	Loc.set_language("ru", false)
	interactive = "--try-it" in OS.get_cmdline_user_args()
	Saves.dir = "user://ag_ore_trial/" if interactive else "user://ag_feedback_check/"
	Achievements.disabled = true
	var cp := Campaign.new()
	cp.flags["gated"] = true
	cp.flags["prologue"] = true
	if interactive:
		cp.flags["first_steps"] = true
	cp.sprouts = 1
	cp.sprouts_rooted = 1
	cp.rooted = ["biome.catacombs"]
	check(Saves.save_campaign(cp), "isolated post-training profile")
	await check_trial(1000, true)
	if interactive:
		return
	await check_trial(1008, false)
	print("FEEDBACK TRADEOFF: %d failed" % failures)
	get_tree().quit(int(failures > 0))


func check_trial(seed_value: int, open: bool) -> void:
	var run = Run.instantiate()
	run.biome_arg = "biome.roots"
	run.seed_given = true
	run.seed_value = seed_value
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	if interactive:
		sp.state.mods["ore_tradeoff_trial"] = true
	check(bool(sp.state.mods.get("ore_tradeoff_trial", false)), "enabled by experimental launch flag")
	for i in 4:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	# Deterministic isolated fixture, not an assertion that someone played wave one.
	sp.state.wave = 1
	sp.state.phase = "prep"
	sp.state.paused = true
	sp.invasions._plan_next()
	sp.roots.plan()
	run._refresh_run()
	var trial: Dictionary = sp.roots.ore_trial()
	check(not trial.is_empty(), "choice on seed %d" % seed_value)
	if trial.is_empty():
		run.queue_free()
		await get_tree().process_frame
		return
	if interactive:
		var near: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
		for i in 2:
			sp.creatures.spawn_creature("species.bone_crawler", near)
		sp.state.paused = false
		return
	var ore := Vector2i(trial["ore"][0], trial["ore"][1])
	var entry := Vector2i(trial["entry"][0], trial["entry"][1])
	var g = sp.state.grid
	var cut := Vector2i(trial["cells"][0][0], trial["cells"][0][1])
	var core: int = sp.organs.heart_uid()
	var stands: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(core))
	var before_ally := distance(sp.creatures.paths, ore, stands)
	var before_foe := distance(sp.creatures.paths, entry, stands)
	check(g.tissue_at(ore) == Grid.T_ORE and not g.is_floor(cut), "actual ore and initially solid rock")
	check(not sp.roots.ore_trial_selected() and run.rule_chip.text == Loc.t("Open a path to the ore"), "default is safe and the HUD names the choice")
	check(run.socket_rune_preview(core, "rune.lightning", 1).begins_with(Loc.t("The Core's shots also strike enemies clustered near the target.")), "Core's pre-install preview names what Lightning does")
	run.rule_chip.pressed.emit()
	run._refresh_run()
	var preview = sp.roots.forecast_paths(sp.roots.forecast_key())
	var chosen_ally := distance(preview, ore, stands)
	var chosen_foe := distance(preview, entry, stands)
	check(before_ally - chosen_ally == int(trial["ally_steps"]), "same map: shorter route between the Core and ore")
	check(before_foe - chosen_foe == int(trial["enemy_steps"]), "same map: actual invasion route also shorter")
	check(not sp.roots.tactical_opening().is_empty() and not g.is_floor(cut), "choice previews the shared tunnel without carving it")
	check(run.forecast_label.text.contains(str(trial["ally_steps"])), "summary shows the measured trade-off before dawn")
	check(run.get_viewport().get_visible_rect().encloses(run.rule_chip.get_rect()), "choice button fits the canvas")
	if open and DisplayServer.get_name() != "headless":
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--capture="):
				run.banner_t = 0.0
				run.get_viewport().warp_mouse(Vector2(15, 20))
				await get_tree().process_frame
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				check(run.get_viewport().get_texture().get_image().save_png(arg.substr(10)) == OK, "rendered chosen trade-off")
	var saved = State.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict())))
	check(not saved.roots_plan.is_empty() and bool(saved.roots_plan.get("ore_selected", false)), "pending choice survives JSON save format")
	if not open:
		run.rule_chip.pressed.emit()
		run._refresh_run()
		check(sp.roots.tactical_opening().is_empty(), "second click cancels the forecast")
	check(str(sp.state.phase) == "prep", "still in preparation")
	sp.invasions.start_wave()
	check(g.is_floor(cut) == open, "chosen terrain applies at dawn")
	check(distance(sp.creatures.paths, ore, stands) == (chosen_ally if open else before_ally), "live ore path matches the forecast")
	check(distance(sp.creatures.paths, entry, stands) == (chosen_foe if open else before_foe), "live invader path matches the forecast")
	check(bool(sp.state.mods.get("ore_trial_seen", false)), "choice is offered only once")
	if open:
		print("ORE PROOF: seed %d, ore %d -> %d, enemy %d -> %d" % [seed_value, before_ally, chosen_ally, before_foe, chosen_foe])
	run.queue_free()
	await get_tree().process_frame


func distance(pathing, from: Vector2i, goals: Array) -> int:
	var best := 100000
	for goal in goals:
		var path: Array = pathing.path(from, goal)
		if not path.is_empty():
			best = mini(best, path.size() - 1)
	return best
