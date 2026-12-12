extends Node
## Exercises actual note shielding, death and the boss song in the run UI.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const GuardianArt = preload("res://scripts/ag/ui/guardian_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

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
	Saves.dir = "user://ag_guardian_art_%d/" % OS.get_process_id()
	Achievements.disabled = true
	var campaign := Campaign.new()
	campaign.flags["gated"] = true
	campaign.flags["prologue"] = true
	campaign.flags["first_steps"] = true
	campaign.flags["crystal_arrive"] = true
	campaign.sprouts = 6
	campaign.sprouts_rooted = 6
	campaign.rooted = ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs", "biome.ash"]
	Saves.save_campaign(campaign)
	var run = Run.instantiate()
	run.biome_arg = "biome.crystal"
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
	var view = run.view
	for id in [Art.GUARDIAN, Art.SHIELD_NOTE]:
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
	var mid: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var at := mid + Vector2i(-3, 0)
	var uid: int = sp.bosses.spawn(Art.GUARDIAN, at)
	if not _check(uid >= 0, "spawned the actual Guardian"):
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[uid]
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(at) + Vector2(10, -20)
	run.minimap.set_detail(true)
	u["hp"] = float(u["max_hp"]) * 0.60
	u["notes_cd"] = 0.01
	u["song_cd"] = 99.0
	sp.bosses.tick(0.1)
	var notes: Array[int] = sp.bosses.notes_of(uid)
	if not _check(notes.size() == 3 and float(u["shield_mult"]) < 1.0, "phase two spawns three real shield notes"):
		get_tree().quit(1)
		return
	_check(sp.bosses.notes_of(-1).is_empty() and notes.all(func(n): return int(sp.state.units[n]["note_of"]) == uid), "shield tracks owner-linked notes only")
	var saved = State.unpack(sp.state.pack())
	_check(saved != null and notes.all(func(n): return int(saved.units[n]["note_of"]) == uid), "save restores the shield links")
	await _shot(run, "01-shield")
	_check(view.guardian_map()[uid]["notes"] == notes, "arena and minimap use the same three links")
	var hp := float(u["hp"])
	sp.creatures.hurt(-1, uid, 100.0, "Fixture")
	var shielded := hp - float(u["hp"])
	sp.creatures.hurt(-1, notes[0], 100000.0, "Fixture")
	await _frames(3)
	_check(view.guardian_map()[uid]["notes"].size() == 2 and not view.guardian_map()[uid]["notes"].has(notes[0]),
		"destroying a note removes exactly one visual link")
	sp.creatures.hurt(-1, notes[1], 100000.0, "Fixture")
	sp.creatures.hurt(-1, notes[2], 100000.0, "Fixture")
	sp.bosses.tick(0.1)
	await _shot(run, "02-shield-gone")
	hp = float(u["hp"])
	sp.creatures.hurt(-1, uid, 100.0, "Fixture")
	_check(view.guardian_map()[uid]["notes"].is_empty() and is_equal_approx(float(u["shield_mult"]), 1.0)
		and hp - float(u["hp"]) > shielded * 2.0, "the last note genuinely removes protection and all links")

	var near: int = sp.creatures.spawn_creature("species.bone_crawler", at + Vector2i(1, 0))
	var far_cell := mid + Vector2i(3, 0)
	var far: int = sp.creatures.spawn_creature("species.bone_crawler", far_cell)
	if not _check(near >= 0 and far >= 0, "spawned listeners inside and outside final song"):
		get_tree().quit(1)
		return
	u["hp"] = float(u["max_hp"]) * 0.29
	u["last_cd"] = 0.01
	sp.bosses.tick(0.1)
	for i in 6:
		sp.bosses.tick(0.1)
	var cast := GuardianArt.cast(u)
	_check(cast.get("kind") == "last" and float(cast.get("radius", 0.0)) == 4.0, "final song uses the real four-cell radius")
	var before: int = sp.state.state_hash()
	await _shot(run, "03-door")
	var alerts: Array = run._hud_warnings()
	_check(alerts.any(func(w): return w.kind == "last" and w.at == Vector2(sp.creatures.pos_of(u))), "warning focuses the real cast location")
	_check(before == sp.state.state_hash() and view.guardian_map()[uid]["cast"] == cast, "the warning is read-only and identical on map")
	for i in 9:
		sp.bosses.tick(0.1)
	_check(GuardianArt.cast(u).is_empty() and float(sp.state.units[near].get("stun_t", 0.0)) > 0.0
		and float(sp.state.units[far].get("stun_t", 0.0)) <= 0.0, "actual final song hits only the ally in the marked radius")
	sp.creatures.hurt(-1, uid, 100000.0, "Fixture")
	await _frames(3)
	_check(view.guardian_map().is_empty() and view.corpses.any(func(c): return c["def"] == Art.GUARDIAN),
		"the boss leaves no stale links and uses the original collapse")
	print("GUARDIAN ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(run, id: String) -> void:
	if capture != "" and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(Vector2(20, 13))
		run.banner_t = 0.0
		run.banner.visible = false
		run.view.floaters.clear()
		run.view.flash.clear()
		run.view.rings.clear()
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
