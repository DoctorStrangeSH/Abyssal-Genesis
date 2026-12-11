extends Node
## Plays actual planning UI; runs a controlled encounter through the real boss system.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const FungalArt = preload("res://scripts/ag/ui/fungal_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

var failures := 0
var capture := ""
var fx_targets: Array[Vector2i] = []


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
	Saves.dir = "user://ag_fungal_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.sprouts = 2
	campaign.sprouts_rooted = 2
	campaign.rooted = ["biome.catacombs", "biome.roots"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.fungal"
	run.seed_given = true
	run.seed_value = 41839
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	sp.set_process(false)
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(0)
	var view = run.view
	var g = sp.state.grid
	_check(sp.spores.active() and view._pack_set() == "fungal", "original biome terrain chosen")
	for id in [Art.MOTHER, Art.SPORE_CHILD, Art.SPORE_BEARER]:
		var data := Art.clip(id)
		var tex: Texture2D = view.tex(data["atlas"])
		var size := int(data.get("size", 32))
		if _check(tex != null and tex.get_size() == Vector2(8, data["states"].size()) * size, "complete atlas for " + id):
			var bitmap := tex.get_image()
			for action in data["states"]:
				for i in int(data["states"][action]["frames"]):
					var row := int(Art.ATLAS_ROWS[action])
					if not bitmap.get_region(Rect2i(i * size, row * size, size, size)).get_used_rect().has_area():
						_check(false, "%s:%s:%d has no pixels" % [id, action, i])
		_check(Kit.tex(id) != null and Kit.tex(id) == view.tex(id), "portrait for " + id)
	for i in range(3):
		await get_tree().process_frame
	var forecast := FungalArt.spread(sp)
	if not _check(not forecast.is_empty(), "dawn forecast has real cells"):
		get_tree().quit(1)
		return
	_check(FungalArt.spore_tint({}) != FungalArt.spore_tint({"spore_ally": 1})
		and FungalArt.spore_tint({"spore_immune": 1}) != FungalArt.spore_tint({}), "three clearly distinct spore modes")
	run.minimap.set_detail(true)
	run.rule_jump = -1
	run.rule_chip.pressed.emit()
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(forecast[0])
	_check(run.minimap.point_to_cell(run.minimap.map_rect().get_center()).x >= 0, "expanded map remains navigable")
	await _shot("01-spores")
	sp.invasions.start_wave()
	_check(FungalArt.spread(sp).is_empty() and forecast.all(func(c): return sp.spores.on_spore(c)),
		"forecast exactly becomes live spore patches, then clears")

	var mid: Vector2i = g.room_center(g.heart_room)
	var impact_cell := mid + Vector2i(-3, 0)
	var boss_cell := mid + Vector2i(-3, -3)
	var target: int = sp.creatures.spawn_creature("species.bone_crawler", impact_cell)
	var outside: int = sp.creatures.spawn_creature("species.bone_crawler", impact_cell + Vector2i(0, 2))
	var boss: int = sp.bosses.spawn(Art.MOTHER, boss_cell)
	if not _check(target >= 0 and outside >= 0 and boss >= 0, "isolated real boss and two allies"):
		get_tree().quit(1)
		return
	sp.state.fx.connect(func(k, p, _amount):
		if k == "cloud_hit":
			fx_targets.append(p))
	var u: Dictionary = sp.state.units[boss]
	u["cloud_cd"] = 0.01
	sp.bosses.tick(0.1)
	var cloud := FungalArt.cloud(u)
	_check(not cloud.is_empty() and cloud.get("at") == impact_cell and is_equal_approx(float(cloud.get("radius", 0.0)), 1.6),
		"target and radius match the live ability")
	for i in 7:
		sp.bosses.tick(0.1)
	var saved = State.unpack(sp.state.pack())
	var pending := FungalArt.cloud(u)
	_check(saved != null and FungalArt.cloud(saved.units[boss]) == pending, "cloud shape and timer survive save/load")
	var hash_before: int = sp.state.state_hash()
	run.cam.position = view.cell_center(impact_cell) + Vector2(17, -27)
	run.cam.zoom = Vector2(3, 3)
	await _shot("02-cloud")
	_check(hash_before == sp.state.state_hash() and FungalArt.cloud(u) == pending, "render does not advance the attack")
	for i in 13:
		sp.bosses.tick(0.1)
	_check(fx_targets == [impact_cell] and FungalArt.cloud(u).is_empty() and sp.spores.on_spore(impact_cell),
		"one impact after two seconds, no stale warning")
	_check(float(sp.state.units[target].get("infect_t", 0.0)) > 0.0 and float(sp.state.units[outside].get("infect_t", 0.0)) <= 0.0,
		"ally inside the exact radius is infected; ally outside is not")
	u["cloud_cd"] = 0.01
	sp.bosses.tick(0.1)
	_check(not FungalArt.cloud(u).is_empty(), "second cast really starts")
	u["hp"] = float(u["max_hp"]) * 0.20
	u["spawn_cd"] = 0.01
	sp.bosses.tick(0.1)
	_check(FungalArt.cloud(u).is_empty() and bool(u["rooted"]) and sp.state.units.values().filter(func(a): return a["def"] == Art.SPORE_CHILD).size() == 2,
		"bloom cancels the forecast and spawns two actual Spore Children")
	await _shot("03-bloom")
	print("FUNGAL ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _shot(id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
	for i in 3:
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
