extends Node
## Exercises actual ambient Chorus warning, seizure and release in the Run UI.
const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const NerveArt = preload("res://scripts/ag/ui/nerve_art.gd")

var failures := 0
var capture := ""
var events: Array[String] = []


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
	Saves.dir = "user://ag_nerve_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.flags["nerve_arrive"] = true
	campaign.sprouts = 7
	campaign.sprouts_rooted = 7
	campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs", "biome.ash", "biome.crystal"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.nerve"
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
	var atlas := load("res://art/ag/obsidian/nerve.atlas.png") as Texture2D
	_check(sp.chorus.active() and view._pack_set() == "nerve" and atlas != null and atlas.get_size() == Vector2(128, 64),
		"Nerve Labyrinth uses original PNGs without external art")
	if atlas != null:
		var bitmap := atlas.get_image()
		for mask in 16:
			var cell := 16 + mask
			var im := bitmap.get_region(Rect2i(cell % 8 * 16, cell / 8 * 16, 16, 16))
			_check(im.get_used_rect().has_area(), "real thread variant %02d" % mask)
	var threads: Array = sp.chorus.threads()
	var packed := NerveArt.status(sp, threads)
	_check(threads.size() > 10 and packed["warning"].is_empty() and packed["seized"].is_empty(), "ordinary preparation has threads but no false warning")
	var uid := -1
	for t in threads:
		for d in NerveArt.PORTS:
			if uid < 0:
				uid = sp.organs.place("organ.nerve_node", t + d)
		if uid >= 0:
			break
	if not _check(uid >= 0 and sp.chorus.candidates().has(uid), "a real installation near a thread was placed"):
		get_tree().quit(1)
		return
	sp.state.organs[uid]["state"] = "normal"
	var cell: Vector2i = sp.organs.cells_of(uid)[0]
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(cell) + Vector2(11,-5)
	await _shot(run, "01-threads")
	sp.invasions.start_wave()
	sp.state.fx.connect(func(kind, _target, _amount):
		if kind in ["chorus_warn", "seized", "named"]:
			events.append(kind))
	var period: float = sp.chorus.period()
	sp.state.chorus_t = period - sp.chorus.k("telegraph") - 0.05
	sp.chorus.tick(0.1)
	var warning := NerveArt.status(sp, threads)
	var target: Dictionary = warning["warning"]
	if not _check(target.get("target", -1) == uid and events == ["chorus_warn"] and warning["seized"].is_empty(),
		"the real warning names the exact target, which is not yet seized"):
		get_tree().quit(1)
		return
	_check(threads.has(target["from"]) and Vector2(cell).distance_to(Vector2(target["from"])) <= sp.chorus.k("reach"),
		"the warning line starts at a real thread in reach")
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and loaded.chorus_target == uid and is_equal_approx(float(loaded.chorus_t), float(sp.state.chorus_t)),
		"saved warning retains target and countdown")
	var before: int = sp.state.state_hash()
	await _shot(run, "02-warning")
	_check(before == sp.state.state_hash() and view.nerve_map()["warning"] == target,
		"map and world render the same saved timer without advancing it")
	_check(not run.rule_chip.get_global_rect().intersects(run.speed_btn.get_global_rect()), "compact Chorus status fits next to speed")

	sp.state.chorus_t = period - 0.05
	sp.chorus.tick(0.1)
	var seized := NerveArt.status(sp, threads)
	_check(events == ["chorus_warn", "seized"] and seized["warning"].is_empty() and seized["seized"].has(uid)
		and not sp.economy.is_working(uid), "warning immediately becomes the real seizure")
	await _shot(run, "03-seized")
	sp.economy.apply("resource.energy", 50.0, "test")
	var mana: float = sp.economy.amount("resource.energy")
	_press_tile(run, cell)
	await _shot(run, "04-released")
	_check(events == ["chorus_warn", "seized", "named"] and not sp.chorus.is_seized(uid)
		and is_equal_approx(mana - float(sp.economy.amount("resource.energy")), sp.chorus.name_cost())
		and view.nerve_map()["seized"].is_empty(), "normal click releases the installation, pays mana and clears the badge")
	print("NERVE ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _press_tile(run, c: Vector2i) -> void:
	var position: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(c)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = position
	run._unhandled_input(e)
	e.pressed = false
	run._unhandled_input(e)


func _shot(run, id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
		run.banner_t = 0.0
		run.banner.visible = false
	for i in 4:
		await get_tree().process_frame
	if capture == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(capture.path_join(id + ".png")) == OK, "actual Godot frame: " + id)


func _check(ok: bool, label: String) -> bool:
	print(("  ok   " if ok else "  FAIL ") + label)
	failures += int(not ok)
	return ok
