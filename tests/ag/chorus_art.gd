extends Node
## Exercises the real Chorus targets, healing, and Echo death in the run UI.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const ChorusArt = preload("res://scripts/ag/ui/chorus_art.gd")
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
	Saves.dir = "user://ag_chorus_art_%d/" % OS.get_process_id()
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
	for id in [Art.CHORUS, Art.ECHO]:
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
	var sites: Array[int] = []
	for offset in [Vector2i(-3,-2), Vector2i(-2,2), Vector2i(3,-1), Vector2i(2,2)]:
		var candidate: int = sp.organs.place("organ.nerve_node", mid + offset)
		if candidate >= 0:
			sites.append(candidate)
	if not _check(sites.size() >= 3, "placed three distinct installations"):
		get_tree().quit(1)
		return
	sp.invasions.start_wave()
	var at := mid + Vector2i(-4, 0)
	var uid: int = sp.bosses.spawn(Art.CHORUS, at)
	if not _check(uid >= 0, "spawned the actual Chorus"):
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[uid]
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(mid + Vector2i(-1, 0)) + Vector2(16, -24)
	run.minimap.set_detail(true)
	u["hp"] = float(u["max_hp"]) * 0.6
	u["seize_cd"] = 0.01
	u["echo_cd"] = 0.01
	sp.bosses.tick(0.1)
	var echoes: Array = sp.state.units.values().filter(func(un): return un["def"] == Art.ECHO)
	_check(echoes.size() == 3, "phase two really summons three original Echoes")
	for i in echoes.size():
		echoes[i]["pos"] = [at.x - 1 + i * 1.5, at.y + 3 + i % 2]
	var status: Dictionary = ChorusArt.snapshot(sp)[uid]
	var first: Array = status["targets"]
	_check(first.size() == 2 and not first.has(sp.organs.heart_uid()) and status["left"] == 2.0,
		"cast previews two eligible buildings, not the Core")
	var before: int = sp.state.state_hash()
	await _shot(run, "01-grasp")
	var alerts: Array = run._hud_warnings()
	_check(alerts.any(func(w): return w.kind == "grasp" and w.at == Vector2(sp.organs.cells_of(first[0])[0])), "warning focuses the real cast location")
	var old_position: Vector2 = run.cam.position
	run._refresh_boss_warning()
	for step in 3:
		_check(run.boss_warning.text.ends_with("%d/2" % [1 + step % 2]), "next target index")
		run.boss_warning.pressed.emit()
		var actual: Vector2 = run.cam.position
		run.cam.position = view.cell_center(Vector2i(alerts[step % 2].at))
		run._clamp_cam(220.0)
		_check(actual == run.cam.position, "focus cycles through both targets and wraps")
	run.cam.position = old_position
	_check(before == sp.state.state_hash() and view.chorus_map()[uid] == status
		and run.boss_label.text.contains("Цели: 2"), "paused world, map, and localized HUD read the same cast")
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and loaded.units[uid]["seize_t"] == status["left"], "the pending cast survives serialization")
	u["pos"] = [mid.x + 0.3, mid.y + 3.1]
	var moved: Array = ChorusArt.snapshot(sp)[uid]["targets"]
	_check(moved.size() == 2 and not moved.all(func(o): return first.has(o)), "movement visibly retargets the existing cast")
	u["seize_t"] = 0.05
	sp.bosses.tick(0.1)
	_check(ChorusArt.snapshot(sp)[uid]["targets"].is_empty() and sp.chorus.seized_count() == 2
		and moved.all(func(o): return sp.chorus.is_seized(o)), "impact captures exactly the latest two shown buildings")
	u["hp"] = float(u["max_hp"]) * 0.29
	var baseline := float(u["hp"])
	sp.bosses.tick(0.5)
	var expected := float(u["max_hp"]) * 0.006 * 2.0 * 0.5
	status = ChorusArt.snapshot(sp)[uid]
	_check(is_equal_approx(float(u["hp"]) - baseline, expected) and status["drain"].size() == 2,
		"phase three draws health from exactly the seized installations")
	await _shot(run, "02-drain")
	_check(run.boss_label.text.contains("Лечится от захваченных: 2"), "Russian HUD explains the pink healing links")
	sp.economy.apply("resource.energy", 50.0, "Fixture")
	_check(sp.chorus.name_voice(moved[0]), "released one seized installation using the existing action")
	baseline = float(u["hp"])
	sp.bosses.tick(0.5)
	_check(is_equal_approx(float(u["hp"]) - baseline, expected / 2.0) and ChorusArt.snapshot(sp)[uid]["drain"] == [moved[1]],
		"release removes the matching visual link and halves the actual healing")
	sp.chorus.name_voice(moved[1])
	var cell: Vector2i = sp.organs.cells_of(sites[0])[0]
	if not _check(not echoes.is_empty(), "a real summoned Echo is available"):
		get_tree().quit(1)
		return
	var echo_id := int(echoes[0]["uid"])
	echoes[0]["pos"] = [cell.x - 1.0, cell.y + 0.6]
	await _frames(3)
	var before_echo_hp := float(u["hp"])
	sp.creatures.hurt(-1, echo_id, 9999.0, "Fixture")
	_check(sp.chorus.is_seized(sites[0]) and sp.chorus.seized_count() == 1
		and not sp.chorus.is_seized(sp.organs.heart_uid())
		and view._echo_links.size() == 1 and int(view._echo_links[0]["to"]) == sites[0],
		"the dying Echo links only to the actual captured installation")
	sp.bosses.tick(0.1)
	_check(float(u["hp"]) > before_echo_hp and ChorusArt.snapshot(sp)[uid]["drain"] == [sites[0]],
		"the Chorus also draws health from an Echo's real seizure")
	await _shot(run, "03-echo")
	sp.creatures.hurt(-1, uid, 999999.0, "Fixture")
	await _frames(3)
	_check(view.chorus_map().is_empty() and view.corpses.any(func(c): return c["def"] == Art.CHORUS),
		"boss death removes the boss links and plays its original collapse")
	print("CHORUS ART: %d failed" % failures)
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
