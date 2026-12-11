extends Node
## Exercises the actual Run UI and battle transitions in White Labs.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")

var failures := 0
var capture := ""


func _ready() -> void:
	exercise.call_deferred()


func exercise() -> void:
	Loc.set_language("ru", false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	if capture != "" and DirAccess.make_dir_recursive_absolute(capture) != OK:
		get_tree().quit(1)
		return
	Saves.dir = "user://ag_white_labs_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.flags["labs_arrive"] = true
	campaign.sprouts = 4
	campaign.sprouts_rooted = 4
	campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.labs"
	run.seed_given = true
	run.seed_value = 4
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	sp.set_process(false)
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	var view = run.view
	var g = sp.state.grid
	var atlas := load("res://art/ag/obsidian/white_labs.atlas.png") as Texture2D
	var props := load("res://art/ag/obsidian/white_labs.props.png") as Texture2D
	_check(props != null and props.get_size() == Vector2(96, 32), "two original terminal states and one capsule are present")
	_check(sp.quarantine.active() and view._pack_set() == "labs" and atlas != null and atlas.get_size() == Vector2(128, 64),
		"White Labs uses original PNG panels and animated terminal lights")
	if atlas != null:
		var bitmap := atlas.get_image()
		for i in [0, 5, 6, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27]:
			var r := Rect2i(i % 8 * 16, i / 8 * 16, 16, 16)
			_check(bitmap.get_region(r).get_used_rect().has_area(), "original atlas tile %d is present" % i)
	if not _check(not sp.state.quarantine_plan.is_empty(), "ordinary run has a quarantine plan"):
		get_tree().quit(1)
		return
	var room: int = sp.state.quarantine_plan[0]
	var door: Vector2i = sp.quarantine.doors(room)[0]
	var terminal: Vector2i = sp.quarantine.terminals()[0]
	var exact: Dictionary = sp.quarantine.dawn_doors()
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(door)
	await _shot("01-planned")
	_check(view.lab_map()["doors"][door]["kind"] == "planned" and not view.lab_map()["terminals"][terminal],
		"planned shutter and uncaptured terminal share real state with the map")
	_check(not run.rule_chip.get_global_rect().intersects(run.speed_btn.get_global_rect()), "compact status does not cover the speed control")
	_click_door(run, door)
	_check(sp.state.quarantine_plan.has(room), "cannot edit a door without a terminal")

	var installed := -1
	for y in range(-1, 2):
		for x in range(-1, 2):
			if installed < 0:
				installed = sp.organs.place("organ.nerve_node", terminal + Vector2i(x, y))
	if not _check(installed >= 0, "paid structure is placed by the actual terminal"):
		get_tree().quit(1)
		return
	# Isolate the control scenario; restore a live power state as a real network would.
	sp.state.organs[installed]["state"] = "normal"
	_check(sp.quarantine.seized(terminal), "powered terminal grants control")
	_click_door(run, door)
	await _frames(4)
	_check(not sp.state.quarantine_plan.has(room) and not sp.quarantine.dawn_doors().has(door)
		and view.lab_map()["doors"][door]["kind"] == "open" and view.lab_map()["terminals"][terminal],
		"normal click keeps the hall open and updates both map layers immediately")
	await _shot("02-open")
	run.cam.position = view.cell_center(terminal) + Vector2(12, -15)
	await _shot("03-terminal")
	run.cam.position = view.cell_center(door)
	await _frames(3)
	_click_door(run, door)
	await _frames(4)
	_check(sp.state.quarantine_plan.has(room) and sp.quarantine.dawn_doors().size() == exact.size()
		and view.lab_map()["doors"][door]["kind"] == "planned", "second click restores the exact dawn plan")
	var forecast: Dictionary = sp.quarantine.dawn_doors()
	var before: int = sp.state.state_hash()
	await _frames(4)
	_check(before == sp.state.state_hash(), "visuals do not change the quarantine plan")
	sp.invasions.start_wave()
	await _shot("04-sealed")
	var every_closed := forecast.keys().all(func(c): return g.bulkhead[g.idx(c)] == 1 and view.lab_map()["doors"][c]["kind"] == "closed")
	_check(g.bulkhead.count(1) == forecast.size() and every_closed, "real sealed doors match the forecast and block passage")
	_check(not g.walkable(door), "shut bulkhead actually blocks walking")
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and loaded.grid.bulkhead == g.bulkhead, "sealed state survives save/load")
	sp.invasions._offer_reward()
	sp.quarantine.tick(0.1)
	await _frames(4)
	_check(g.bulkhead.count(1) == 0 and not view.lab_map()["doors"].has(door) and g.walkable(door),
		"shutters reopen at wave end and blocked marks disappear")
	print("WHITE LABS ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _click_door(run, door: Vector2i) -> void:
	var position: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(door)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = position
	run._unhandled_input(e)
	e.pressed = false
	run._unhandled_input(e)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
	await _frames(4)
	if capture == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(capture.path_join(id + ".png")) == OK, "actual Godot frame: " + id)


func _check(ok: bool, label: String) -> bool:
	print(("  ok   " if ok else "  FAIL ") + label)
	failures += int(not ok)
	return ok
