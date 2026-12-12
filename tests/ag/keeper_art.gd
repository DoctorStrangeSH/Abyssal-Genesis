extends Node
## Exercises actual boss actions in the live Mines scene. Optional -- --capture=/directory.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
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
	Saves.dir = "user://ag_keeper_art_%d/" % OS.get_process_id()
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
	run.seed_value = 11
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
	for id in [Art.KEEPER, Art.SENTINEL]:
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
	var pool := mid + Vector2i(-3, 0)
	var pos := mid + Vector2i(-3, -2)
	var uid: int = sp.bosses.spawn(Art.KEEPER, pos)
	var sentinel: int = sp.creatures.spawn_enemy(Art.SENTINEL, mid + Vector2i(-1, -3))
	var ally: int = sp.creatures.spawn_creature("species.bone_crawler", pool)
	var dry: int = sp.creatures.spawn_creature("species.bone_crawler", pool + Vector2i(0, 3))
	if not _check(uid >= 0 and sentinel >= 0 and ally >= 0 and dry >= 0, "spawned Keeper, Sentinel, and two allies"):
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[uid]
	view.facing[uid] = -1
	run.cam.position = view.cell_center(pool) + Vector2(16, -21)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.minimap.set_detail(true)
	u["flood_cd"] = 0.01
	sp.bosses.tick(0.1)
	var before: Dictionary = sp.bosses.keeper_warnings(u)
	if not _check(before.has("flood") and before["flood"]["at"] == pool and before["flood"]["cells"].size() >= 4
		and not before.has("surge"), "first cast previews a real flood"):
		get_tree().quit(1)
		return
	var dam: Vector2i = before["flood"]["cells"].filter(func(c): return c != pool)[0]
	_check(sp.organs.lay_channel(dam), "paid channel built inside the warning")
	for i in 5:
		sp.bosses.tick(0.1)
	var pending: Dictionary = sp.bosses.keeper_warnings(u)
	_check(not pending["flood"]["cells"].has(dam), "dam is removed immediately from the exact flood footprint")
	var saved = State.unpack(sp.state.pack())
	_check(saved != null and saved.units[uid]["flood"] == u["flood"], "flood cell and countdown survive a saved encounter")
	var hash_before: int = sp.state.state_hash()
	await _shot("01-quarantine")
	var alerts: Array = run._hud_warnings()
	_check(alerts.any(func(w): return w.kind == "flood" and w.at == Vector2(pending.flood.at)), "warning focuses the real cast location")
	_check(view.keeper_casts()[uid] == pending and sp.state.state_hash() == hash_before, "dungeon/map share the saved timer and do not advance it")
	for i in 15:
		sp.bosses.tick(0.1)
	_check(sp.bosses.keeper_warnings(u).is_empty() and not sp.water.in_water(dam)
		and pending["flood"]["cells"].all(func(c): return sp.water.in_water(c)), "only the predicted cells flood at impact")

	u["hp"] = float(u["max_hp"]) * 0.55
	u["surge_cd"] = 0.01
	sp.bosses.tick(0.1)
	for i in 5:
		sp.bosses.tick(0.1)
	var current: Dictionary = sp.bosses.keeper_warnings(u)
	if not _check(current.has("surge") and current["surge"]["cells"].has(pool) and not current["surge"]["cells"].has(pool + Vector2i(0, 3)),
		"phase two predicts the connected wet pool and excludes dry ground"):
		get_tree().quit(1)
		return
	await _shot("02-surge")
	var wet_hp := float(sp.state.units[ally]["hp"])
	var dry_hp := float(sp.state.units[dry]["hp"])
	for i in 10:
		sp.bosses.tick(0.1)
	_check(sp.bosses.keeper_warnings(u).is_empty() and float(sp.state.units[ally]["hp"]) < wet_hp
		and float(sp.state.units[dry]["hp"]) == dry_hp, "real surge hurts only the ally in the marked pool")

	# Both casts exist at once: simulate a naturally possible cooldown alignment.
	var junction := pool + Vector2i(0, 2)
	u["flood"] = {"cell": [junction.x, junction.y], "t": 0.1}
	u["surge_t"] = 0.1
	var both: Dictionary = sp.bosses.keeper_warnings(u)
	_check(both.has("flood") and both.has("surge") and both["flood"]["cells"].has(junction)
		and both["surge"]["cells"].has(junction), "same-tick flood joins the forecasted surge circuit")
	await _shot("02-parallel")
	run._refresh_boss_warning()
	var first: Button = run.boss_warning
	var second: Button = run.second_warning
	_check(first.visible and second.visible and first.text.contains("Затопление") and second.text.contains("Разряд"), "two named casts, flood precedes simultaneous surge")
	_check(not first.get_rect().intersects(second.get_rect()) and not second.get_rect().intersects(run.minimap.get_rect()), "paired controls fit")
	_check(run.minimap.boss_points == [Vector2(both.flood.at), Vector2(both.surge.at)], "map marks both live centers")
	var snapshot: int = sp.state.state_hash()
	for pair in [[first, both.flood.at], [second, both.surge.at], [run.boss_focus, sp.creatures.cell_of(u)]]:
		run.cam.position = Vector2.ZERO
		pair[0].pressed.emit()
		_check(run.cam.position.distance_to(view.cell_center(pair[1])) < 2.0, "camera visits the chosen target")
	_check(run.boss_focus.tooltip_text.contains("33%") and run.boss_focus.tooltip_text.contains(Loc.t("False Orders")), "phase preview reads next threshold and title")
	_check(snapshot == sp.state.state_hash(), "inspection leaves combat untouched")
	sp.bosses.tick(0.1)
	_check(sp.water.in_water(junction), "overlapping casts apply the projected flood first")

	# Phase three can no longer resolve Quarantine; do not keep a stale glyph.
	u["flood"] = {"cell": [pool.x, pool.y], "t": 1.0}
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	_check(not sp.bosses.keeper_warnings(u).has("flood"), "phase three suppresses an obsolete warning")
	await _shot("03-phase")
	_check(view.phase_changes.has(uid) and not run.second_warning.visible and run.minimap.boss_points.is_empty(), "phase crest replaces expired targets")
	_check(not run.boss_focus.tooltip_text.contains("33%"), "no next phase at final threshold")
	sp.state.mods["voss_recipes"] = 1
	sp.creatures.hurt(-1, uid, float(u["hp"]) - float(u["max_hp"]) * 0.2, "Fixture")
	await _shot("03-stand-down")
	_check(not sp.state.units.has(uid) and sp.campaign.flags.has("keeper_released") and view.keeper_casts().is_empty(),
		"the Voss resolution still removes the boss and its warnings")
	_check(not view.phase_changes.has(uid) and not run.boss_focus.is_visible_in_tree(), "no crest or focus target after surrender")
	print("KEEPER ART: %d failed" % failures)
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
