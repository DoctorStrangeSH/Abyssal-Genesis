extends Node
## Makes real preparations and triggers the scheduled pulse through WaterSystem.
const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const MinesArt = preload("res://scripts/ag/ui/mines_art.gd")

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
	Saves.dir = "user://ag_mines_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.flags["mines_arrive"] = true
	campaign.sprouts = 3
	campaign.sprouts_rooted = 3
	campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.mines"
	run.seed_given = true
	run.seed_value = 5
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	sp.set_process(false)
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	var view = run.view
	var atlas := load("res://art/ag/obsidian/mines.atlas.png") as Texture2D
	_check(sp.water.active() and view._pack_set() == "mines" and atlas != null and atlas.get_size() == Vector2(128, 48),
		"the original mines atlas is used independently of optional art")
	var forecast := MinesArt.spread(sp)
	if not _check(forecast["flood"].size() >= 2 and forecast["dam"].is_empty(), "actual dawn flood is marked"):
		get_tree().quit(1)
		return
	var chosen := Vector2i(-1, -1)
	for c in forecast["flood"]:
		if sp.organs.lay_channel(c):
			chosen = c
			break
	if not _check(chosen.x >= 0, "paid channel placed through the real construction rule"):
		get_tree().quit(1)
		return
	var guarded := MinesArt.spread(sp)
	_check(guarded["dam"] == [chosen] and not guarded["flood"].has(chosen)
		and guarded["flood"].size() == forecast["flood"].size() - 1, "dam immediately replaces the flood marker")
	run.minimap.set_detail(true)
	run.rule_jump = -1
	run.rule_chip.pressed.emit()
	run.cam.zoom = Vector2(3, 3)
	run.cam.position = view.cell_center(chosen)
	await _shot("01-flood")
	_check(not run.rule_chip.get_global_rect().intersects(run.speed_btn.get_global_rect()), "flood count does not overlap speed control")
	sp.invasions.start_wave()
	_check(not sp.water.in_water(chosen) and guarded["flood"].all(func(c): return sp.water.in_water(c))
		and MinesArt.spread(sp)["flood"].is_empty(), "the dam and forecast match the exact state at dawn")

	var pumps: Array = sp.water.pumps()
	if not _check(not pumps.is_empty(), "map has actual pumps"):
		get_tree().quit(1)
		return
	var pump: Vector2i = pumps[0]
	var body: Dictionary = sp.water.pump_body(pump)
	var wet: Vector2i = body.keys()[body.size() / 2]
	var ally: int = sp.creatures.spawn_creature("species.bone_crawler", wet)
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", wet)
	if not _check(ally >= 0 and foe >= 0, "two real units are standing in a pump pool"):
		get_tree().quit(1)
		return
	var period: float = sp.water.k("pulse_period")
	var lead: float = sp.water.k("telegraph")
	sp.state.water_t = period - lead - 0.05
	sp.water.tick(0.1)
	var danger := MinesArt.charge(sp)
	_check(bool(sp.state.water_warn) and danger.keys().has(wet) and bool(danger[wet])
		and danger.size() == sp.water.charged_cells().size(), "warning covers every connected wet cell and marks hostile current")
	var save = State.unpack(sp.state.pack())
	_check(save != null and save.water_warn and is_equal_approx(float(save.water_t), float(sp.state.water_t)), "authoritative warning survives save/load")
	run.cam.position = view.cell_center(pump) + Vector2(24, 0)
	await _shot("02-current")
	_check(view.mine_current() == danger, "map and dungeon read the same live warning")
	var ah := float(sp.state.units[ally]["hp"])
	var fh := float(sp.state.units[foe]["hp"])
	for i in 16:
		sp.water.tick(0.1)
	_check(MinesArt.charge(sp).is_empty() and float(sp.state.units[ally]["hp"]) < ah
		and float(sp.state.units[foe]["hp"]) < fh, "pulse hits both teams in hostile water, then clears preview")

	var organ := -1
	for y in range(-1, 2):
		for x in range(-1, 2):
			if organ < 0:
				organ = sp.organs.place("organ.nerve_node", pump + Vector2i(x, y))
	if not _check(organ >= 0, "placed an actual installation next to the pump"):
		get_tree().quit(1)
		return
	# Simulate connecting power without editing this fixture's generated corridors.
	sp.state.organs[organ]["state"] = "normal"
	_check(sp.water.seized(pump), "working installation seizes the pump")
	sp.state.water_t = period - lead - 0.05
	sp.water.tick(0.1)
	var shared := false
	for p in pumps:
		shared = shared or (p != pump and not sp.water.seized(p) and sp.water.pump_body(p).has(wet))
	var after := MinesArt.charge(sp)
	_check(after.has(wet) and bool(after[wet]) == shared, "friendly current has its own mark unless it shares hostile water")
	await _shot("03-captured")
	ah = float(sp.state.units[ally]["hp"])
	fh = float(sp.state.units[foe]["hp"])
	sp.water.pulse(pump)
	_check(float(sp.state.units[ally]["hp"]) == ah and float(sp.state.units[foe]["hp"]) < fh,
		"real captured pulse spares allies in the same pool")
	print("MINES ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _shot(id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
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
