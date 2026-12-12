extends Node
## Exercises actual sampling, theft and rune return in the White Labs run view.
const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const CollectorArt = preload("res://scripts/ag/ui/collector_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

var failures := 0
var capture := ""
var transfers: Array[Vector2i] = []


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
	Saves.dir = "user://ag_collector_art_%d/" % OS.get_process_id()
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
	run.seed_value = 7
	add_child(run)
	run.save_campaign = false
	var sp = run.sp
	sp.set_process(false)
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.invasions.start_wave()
	sp.state.fx.connect(func(k, who, source):
		if k == "rune_carried":
			transfers.append(Vector2i(int(who), int(source))))
	var view = run.view
	for id in [Art.COLLECTOR, Art.ARCHIVIST]:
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
		_check(Kit.tex(id) != null and Kit.tex(id) == view.tex(id), "same portrait in archive and world for " + id)
	var heart: int = sp.organs.heart_uid()
	var mid: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var chief: int = sp.bosses.spawn(Art.COLLECTOR, mid + Vector2i(-3, -2))
	var reader: int = sp.creatures.spawn_enemy(Art.ARCHIVIST, mid + Vector2i(1, -3))
	if not _check(chief >= 0 and reader >= 0, "spawned the actual boss and an Archivist"):
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[chief]
	var a: Dictionary = sp.state.units[reader]
	var rune: int = sp.runes.add_rune("rune.fire", 1)
	_check(sp.runes.socket(rune, heart), "socketed a real rune at the Core")
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(mid + Vector2i(-1, -1))
	run.minimap.set_detail(true)
	u["sample_cd"] = 0.01
	sp.bosses.tick(0.1)
	for i in 7:
		sp.bosses.tick(0.1)
	var mark := CollectorArt.sample(sp, u)
	if not _check(mark.get("target") == heart and bool(mark.get("takes_rune", false)) and CollectorArt.carried(u) == 0,
		"the real sampling cast targets the runed Core without marking the boss as a carrier yet"):
		get_tree().quit(1)
		return
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and CollectorArt.sample(sp, loaded.units[chief]) == mark, "sampling warning survives save/load")
	var hash_before: int = sp.state.state_hash()
	await _shot(run, "01-sampling")
	var alerts: Array = run._hud_warnings()
	_check(alerts.any(func(w): return w.kind == "steal" and w.at == Vector2(sp.organs.cells_of(heart)[0])), "warning focuses the real cast location")
	_check(hash_before == sp.state.state_hash(), "drawing does not advance the cast")
	for i in 13:
		sp.bosses.tick(0.1)
	_check(CollectorArt.sample(sp, u).is_empty() and CollectorArt.carried(u) == 1 and not sp.state.runes.has(rune)
		and transfers == [Vector2i(chief, heart)], "one real sample produces one carrier and transfer")
	await _shot(run, "02-carrier")

	var next: int = sp.runes.add_rune("rune.ice", 1)
	_check(sp.runes.socket(next, heart), "socketed a separate rune for the Archivist")
	sp.creatures._strike_organ(a, heart)
	_check(CollectorArt.carried(a) == 1 and str(a["state"]) == "flee" and not sp.state.runes.has(next)
		and transfers.back() == Vector2i(reader, heart), "Archivist carries the real rune and starts fleeing")
	loaded = State.unpack(sp.state.pack())
	_check(loaded != null and CollectorArt.carried(loaded.units[reader]) == 1, "the carrier marker survives save/load")
	await _shot(run, "03-archivist")
	sp.creatures.hurt(-1, reader, 100000.0, "Fixture")
	_check(not sp.state.units.has(reader) and sp.state.runes.has(next) and int(sp.state.runes[next]["host"]) == -1,
		"defeated Archivist returns the rune to the bag")

	_check(sp.runes.socket(next, heart), "returned rune can be equipped again")
	u["sample_cd"] = 0.01
	sp.bosses.tick(0.1)
	var grew: Dictionary = CollectorArt.sample(sp, u)
	if _check(not grew.is_empty(), "second real cast started"):
		sp.runes.unsocket(next)
		_check(not CollectorArt.sample(sp, u).is_empty() and not bool(CollectorArt.sample(sp, u)["takes_rune"]),
			"an emptied target still warns of the hit without claiming a rune will be cut")
	u["hp"] = float(u["max_hp"]) * 0.30
	sp.bosses.tick(0.1)
	_check(CollectorArt.sample(sp, u).is_empty() and float(u["rune_atk"]) > 1.0, "the shard phase shows no stale cast")
	await _shot(run, "04-shard")
	sp.creatures.hurt(-1, chief, float(u["hp"]) - float(u["max_hp"]) * 0.1, "Fixture")
	_check(not sp.state.units.has(chief) and sp.state.runes.has(rune)
		and sp.state.story["queue"].has("scene.tessen"), "Tessen still kneels, returns runes and opens his story choice")
	print("COLLECTOR ART: %d failed" % failures)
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
