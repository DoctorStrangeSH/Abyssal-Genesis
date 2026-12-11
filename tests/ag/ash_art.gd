extends Node
## Plays the actual vent timer in the run scene, isolated from RNG fire spread.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const AshArt = preload("res://scripts/ag/ui/ash_art.gd")

var failures := 0
var capture := ""
var signals: Array[String] = []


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
	Saves.dir = "user://ag_ash_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.flags["ash_arrive"] = true
	campaign.sprouts = 5
	campaign.sprouts_rooted = 5
	campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.ash"
	run.seed_given = true
	run.seed_value = 6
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
	var atlas := load("res://art/ag/obsidian/ash.atlas.png") as Texture2D
	_check(sp.fire.active() and view._pack_set() == "ash" and atlas != null and atlas.get_size() == Vector2(128, 48),
		"original PNG tiles are selected in the actual biome")
	if atlas != null:
		var bitmap := atlas.get_image()
		for i in [0, 5, 6, 13, 14, 16, 17, 18, 19, 20, 21, 22, 23]:
			var r := Rect2i(i % 8 * 16, i / 8 * 16, 16, 16)
			_check(bitmap.get_region(r).get_used_rect().has_area(), "original terrain/vent/fire frame %d is present" % i)
	if not _check(AshArt.snapshot(sp)["vents"].size() >= 2 and AshArt.snapshot(sp)["forecast"].is_empty(),
		"vents do not warn before the wave and genuine vents exist"):
		get_tree().quit(1)
		return
	var vent: Vector2i = sp.fire.vents()[0]
	var radius: int = int(sp.fire.k("vent_radius"))
	var nearby: Array = sp.fire.ignition_cells(vent, radius)
	if not _check(nearby.size() > 2, "vent has a live footprint"):
		get_tree().quit(1)
		return
	var blocked: Vector2i = nearby.filter(func(c): return c != vent)[0]
	var separate := Vector2i(-1, -1)
	for y in range(vent.y - 5, vent.y + 6):
		for x in range(vent.x - 5, vent.x + 6):
			var c := Vector2i(x, y)
			if not sp.fire.ignition_cells(c, 0).is_empty() and not sp.fire.vents().any(func(v): return sp.fire.ignition_cells(v, radius).has(c)):
				separate = c
				break
		if separate.x >= 0:
			break
	if not _check(separate.x >= 0, "nearby fire can be distinguished from the vent warning"):
		get_tree().quit(1)
		return
	# Fixture seal, using the same real grid predicate as a command-created seal.
	g.sealed[g.idx(blocked)] = 1
	sp.fire.ignite(separate)
	sp.invasions.start_wave()
	sp.state.fx.connect(func(kind, _target, _amount):
		if kind in ["vent_warn", "vent_flare"]:
			signals.append(kind))
	var period: float = sp.fire.k("vent_period")
	sp.state.vent_t = period - sp.fire.k("vent_telegraph") - 0.05
	sp.fire.tick(0.1)
	var info := AshArt.snapshot(sp)
	var forecast: Dictionary = info["forecast"]
	_check(forecast.has(vent) and not forecast.has(blocked) and info["burning"].has(separate) and not forecast.has(separate),
		"warning excludes sealed tiles and distinguishes a separate fire")
	_check(signals == ["vent_warn"] and not g.on_fire(vent), "warning has not lit the vent yet")
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and loaded.vent_warn and is_equal_approx(float(loaded.vent_t), float(sp.state.vent_t)),
		"saved countdown and warning survive loading")
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(vent) + Vector2(10, -5)
	var before: int = sp.state.state_hash()
	await _shot(run, "01-warning")
	_check(before == sp.state.state_hash() and view.ash_map() == info, "map and world render the same warning without advancing it")
	_check(not run.rule_chip.get_global_rect().intersects(run.speed_btn.get_global_rect()), "compact fire status fits beside speed")

	sp.state.vent_t = period - 0.05
	sp.fire.tick(0.1)
	var after := AshArt.snapshot(sp)
	_check(signals.count("vent_flare") == sp.fire.vents().size() and after["forecast"].is_empty(),
		"warnings clear as the actual vents flare")
	_check(forecast.keys().all(func(c): return g.on_fire(c)) and not g.on_fire(blocked),
		"the forecast equals the live ignition footprint, with the seal still protecting its cell")
	await _shot(run, "02-fire")
	var mana: float = sp.economy.amount("resource.energy")
	_check(sp.fire.player_quench(vent) == "" and not g.on_fire(vent) and sp.economy.amount("resource.energy") < mana,
		"paid quench removes a live hazard")
	await _shot(run, "03-quenched")
	_check(not view.ash_map()["burning"].has(vent), "the map drops extinguished fire")
	print("ASH ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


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
