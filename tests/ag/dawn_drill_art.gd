extends "res://tests/ag/late_threats.gd"
## Runs the established exact-footprint boss checks plus both preparation outcomes.

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const DrillArt = preload("res://scripts/ag/ui/dawn_drill_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func _test() -> void:
	Saves.dir = "user://ag_dawn_drill_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 9
	campaign.sprouts_rooted = 9
	for f in ["gated", "prologue", "first_steps", "drill_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated drill fixture")
	for jam in [false, true]:
		await _open("biome.drill", 9009)
		await _prep(jam)
		run.queue_free()
		await get_tree().process_frame
	await _open("biome.drill", 9009)
	sp.set_process(false)
	var tex: Texture2D = run.view.tex(Art.DRILL + ".atlas")
	var atlas := load("res://art/ag/obsidian/dawn_drill.atlas.png") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(128, 48) and run.view._pack_set() == "dawn_drill", "original biome tiles selected")
	_check(Kit.tex(Art.DRILL) != null and Kit.tex(Art.DRILL) == run.view.tex(Art.DRILL), "shared original boss portrait")
	_check(tex != null and tex.get_size() == Vector2(448, 448), "full 56px animation atlas")
	if tex != null:
		for action in Art.clip(Art.DRILL)["states"]:
			var n := int(Art.clip(Art.DRILL)["states"][action]["frames"])
			var row := int(Art.ATLAS_ROWS[action])
			var pixels := tex.get_image()
			var bytes := {}
			for frame in n:
				var patch := pixels.get_region(Rect2i(frame * 56, row * 56, 56, 56))
				_check(patch.get_used_rect().has_area(), "opaque frame %s %d" % [action, frame])
				bytes[hash(patch.get_data())] = true
			_check(bytes.size() > 1, "animation has distinct frames: " + action)
	await _drill()
	var b: int = sp.bosses.bosses()[0]
	var u: Dictionary = sp.state.units[b]
	u["hp"] = float(u["max_hp"]) * 0.30
	sp.bosses.tick(0.1)
	_check(DrillArt.pose(u).get("state") == "overheat" and sp.bosses.warnings().is_empty(), "hot-open plates follow the real last phase")
	await _shot("04-overheat")
	print("DAWN DRILL ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _prep(jam: bool) -> void:
	sp.set_process(false)
	sp.state.phase = "prep"
	sp.state.wave = 1
	sp.drill.plan()
	var open := DrillArt.route(sp)
	_check(open.get("cells", []).size() >= 2 and open.get("plugs", []).is_empty(), "real approaching tunnel on generated map")
	if open.is_empty():
		return
	var breach: Vector2i = open["breach"]
	var g = sp.state.grid
	var plug := -1
	if jam:
		for dy in [0,-1,1]:
			for dx in [0,-1,1]:
				if plug < 0:
					plug = sp.organs.place("organ.nerve_node", breach + Vector2i(dx, dy))
		_check(plug >= 0, "placed legitimate blocking structure")
		if plug < 0:
			return
	var plan := DrillArt.route(sp)
	var before: int = sp.state.state_hash()
	var entrance_count: int = g.entrances.size()
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = run.view.cell_center(breach) + Vector2(22, -20)
	await _shot("02-jammed" if jam else "01-plan")
	_check(before == sp.state.state_hash(), "preview does not mutate the real plan")
	if jam:
		_check(plan["plugs"] == [plug] and plan["stop"] == open["cells"].back()
			and plan["cells"].size() == open["cells"].size() - 1, "predicts only the final rock tile stays closed")
	var hp := float(sp.state.organs[plug]["hp"]) if jam else 0.0
	sp.drill.apply()
	_check(DrillArt.route(sp).is_empty() and plan["cells"].all(func(c): return g.is_floor(c) and g.tissue_at(c) == Grid.T_BORE),
		"the forecast becomes exactly the scorched route")
	if jam:
		_check(not g.is_floor(plan["stop"]) and g.entrances.size() == entrance_count
			and float(sp.state.organs[plug]["hp"]) < hp, "jam leaves the shown wall, harms the plug, creates no entrance")
	else:
		_check(g.entrances.size() == entrance_count + 1 and g.entrances.back() == plan["cells"][0], "open tunnel creates its real entrance")
		await _shot("03-open")


func _check_hud(phase: String, message: String, image_name: String) -> void:
	var prefix := screenshot_prefix
	screenshot_prefix = ""
	await super._check_hud(phase, message, image_name)
	screenshot_prefix = prefix
	var b: int = sp.bosses.bosses()[0]
	var u: Dictionary = sp.state.units[b]
	var kind := "boring" if image_name == "drill" else "dawn"
	_check(DrillArt.pose(u).get("state") == kind, "draw pose follows current boss warning")
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	var pos: Vector2 = sp.creatures.pos_of(u)
	var aim: Vector2 = sp.bosses.warnings()[0]["at"]
	run.cam.position = run.view.cell_center(Vector2i(((pos + aim) * 0.5).round())) + Vector2(24, 6 if image_name == "drill" else -23)
	await _shot("boss-" + image_name)


func _shot(suffix: String) -> void:
	run.banner_t = 0.0
	run.banner.visible = false
	run.view.rings.clear()
	run.view.flash.clear()
	for i in 4:
		await get_tree().process_frame
	if screenshot_prefix.is_empty() or DisplayServer.get_name() == "headless":
		return
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(screenshot_prefix + "-" + suffix + ".png") == OK, "actual Godot frame: " + suffix)
