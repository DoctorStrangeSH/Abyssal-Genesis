extends Node
## Plays real Ash Colossus phases in the live Ash Depths scene.
const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const AshArt = preload("res://scripts/ag/ui/ash_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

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
	Saves.dir = "user://ag_colossus_art_%d/" % OS.get_process_id()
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
	sp.state.fx.connect(func(k, _uid, _amount):
		if k in ["erupt_warn", "eruption"]:
			signals.append(k))
	var g = sp.state.grid
	var view = run.view
	for id in [Art.COLOSSUS, Art.BROOD]:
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
	var mid: Vector2i = g.room_center(g.heart_room)
	var at := mid + Vector2i(-3, -1)
	var chief: int = sp.bosses.spawn(Art.COLOSSUS, at)
	if not _check(chief >= 0, "spawned the actual Colossus"):
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[chief]
	view.facing[chief] = -1
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(at) + Vector2(12, -24)
	run.minimap.set_detail(true)
	sp.creatures.hurt(-1, chief, 30.0, "Fixture")
	sp.bosses.tick(0.1)
	var young: Array = sp.state.units.values().filter(func(a): return a["def"] == Art.BROOD)
	if not _check(young.size() == 1 and sp.fire.fireproof(young[0]), "a real hit shakes off one fireproof Brood"):
		get_tree().quit(1)
		return
	var a: Dictionary = young[0]
	var aim := at + Vector2i(1, -2)
	for i in 14:
		sp.creatures._move_to(a, aim, 0.1)
	await _shot(run, "01-brood")
	u["hp"] = float(u["max_hp"]) * 0.55
	sp.bosses.tick(0.1)
	_check(int(u["phase"]) == 2 and g.on_fire(at), "phase two still leaves a live trail")
	u["hp"] = float(u["max_hp"]) * 0.30
	u["erupt_cd"] = 0.01
	sp.bosses.tick(0.1)
	var start := AshArt.eruption(sp, u)
	_check(signals == ["erupt_warn"] and start.get("at") == at, "the real eruption countdown starts with the boss at its current cell")
	var next := at + Vector2i(0, 1)
	for i in 10:
		sp.creatures._move_to(u, next, 0.1)
		sp.bosses.tick(0.1)
	var cast := AshArt.eruption(sp, u)
	if not _check(cast.get("at") == next and cast["cells"] != start["cells"],
		"the forecast follows the moving boss rather than an old point"):
		get_tree().quit(1)
		return
	var blocked: Vector2i = cast["cells"].filter(func(c): return c != at and c != next and not g.on_fire(c))[0]
	g.sealed[g.idx(blocked)] = 1
	var pending := AshArt.eruption(sp, u)
	_check(not pending["cells"].has(blocked), "sealed terrain is excluded from the exact attack footprint")
	var saved = State.unpack(sp.state.pack())
	_check(saved != null and AshArt.eruption(sp, saved.units[chief]) == pending, "eruption timer and footprint survive save/load")
	var hash_before: int = sp.state.state_hash()
	await _shot(run, "02-eruption")
	var alerts: Array = run._hud_warnings()
	_check(alerts.any(func(w): return w.kind == "erupt" and w.at == Vector2(pending.at)), "warning focuses the real cast location")
	_check(hash_before == sp.state.state_hash() and view.eruptions()[chief] == pending, "arena and minimap use the same read-only warning")
	for i in 10:
		sp.bosses.tick(0.1)
	_check(signals == ["erupt_warn", "eruption"] and AshArt.eruption(sp, u).is_empty()
		and pending["cells"].all(func(c): return g.on_fire(c)) and not g.on_fire(blocked),
		"real eruption lights precisely the marked cells after two seconds")
	await _shot(run, "03-impact")
	var bcell: Vector2i = sp.creatures.cell_of(a)
	sp.fire.quench(bcell, 0)
	sp.creatures.hurt(-1, int(a["uid"]), 100000.0, "Fixture")
	_check(g.on_fire(bcell), "Brood's real death still ignites its tile")
	sp.creatures.hurt(-1, chief, 100000.0, "Fixture")
	await _frames(3)
	_check(view.eruptions().is_empty() and view.corpses.any(func(c): return c["def"] == Art.COLOSSUS),
		"visible collapse has the original Colossus frames and no stale warning")
	print("COLOSSUS ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(run, id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
		run.banner_t = 0.0
		run.banner.visible = false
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
