extends "res://tests/ag/late_threats.gd"
## Live optional-boss skills rendered on the actual run HUD.

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Secret = preload("res://scripts/ag/ui/secret_boss_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func _test() -> void:
	Saves.dir = "user://ag_secret_boss_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 9
	campaign.sprouts_rooted = 9
	for f in ["gated", "prologue", "first_steps", "drill_arrive", "core_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated optional-boss fixture")
	await _open("biome.drill", 9009)
	sp.set_process(false)
	_atlas(Art.VOSS)
	await _voss()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.core", 9010)
	sp.set_process(false)
	_atlas(Art.VOID_KING)
	await _king()
	print("SECRET BOSS ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _atlas(id: String) -> void:
	var tx: Texture2D = run.view.tex(id + ".atlas")
	_check(Kit.tex(id) != null and Kit.tex(id) == run.view.tex(id), "same portrait in archive and field: " + id)
	_check(tx != null, "original 56px atlas: " + id)
	if tx == null:
		return
	var pixels := tx.get_image()
	for st in Art.clip(id)["states"]:
		var frames := {}
		var complete := true
		for i in int(Art.clip(id)["states"][st]["frames"]):
			var patch := pixels.get_region(Rect2i(i * 56, int(Art.ATLAS_ROWS[st]) * 56, 56, 56))
			complete = complete and patch.get_used_rect().has_area()
			frames[hash(patch.get_data())] = true
		_check(complete and frames.size() > 1, "%s has moving frames: %s" % [id, st])


func _voss() -> void:
	var mid: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var at := _safe(mid + Vector2i(-1, -2))
	var uid: int = sp.bosses.spawn(Art.VOSS, at)
	var a: int = sp.creatures.spawn_creature("species.bone_crawler", _safe(at + Vector2i(-2, 0)))
	var b: int = sp.creatures.spawn_creature("species.blood_tick", _safe(at + Vector2i(3, 0)))
	var enemy: int = sp.creatures.spawn_enemy("enemy.knight", _safe(at + Vector2i(0, 2)))
	_check(uid >= 0 and a >= 0 and b >= 0 and enemy >= 0, "spawned Voss, two allies and a hostile knight")
	if uid < 0 or a < 0 or b < 0 or enemy < 0:
		return
	var v: Dictionary = sp.state.units[uid]
	sp.state.units[a]["pos"] = [at.x - 2.0, at.y + 0.4]
	sp.state.units[b]["pos"] = [at.x + 3.2, at.y + 0.6]
	v["rewrite_cd"] = 0.0
	v["hp"] = float(v["max_hp"]) * 0.46
	v["assist_cd"] = 0.0
	sp.bosses.tick(0.1)
	var initial: Dictionary = sp.bosses.warnings()[0]
	_check(initial["kind"] == "rewrite" and initial["radius"] == 3.0 and initial["units"] == [a]
		and initial["left"] == 1.5, "warning shows the true radius, 1.5 s, and only the threatened ally")
	var assistants: Array = sp.state.units.values().filter(func(u): return u["def"] == "enemy.archivist")
	_check(assistants.size() == 2, "phase two still calls two original Archivists")
	for i in assistants.size():
		assistants[i]["pos"] = [at.x - 0.5 + i * 2.5, at.y - 2.7]
	_check(_saved_field(uid, "rewrite_t") == initial["left"] and Secret.pose(v).get("state") == "rewrite",
		"saved cast timer drives the original cast frames")
	await _check_hud("Assistants", "Rewrite in %s s · Move creatures out of the circle", "rewrite")
	_focus(at)
	var before: int = sp.state.state_hash()
	await _shot("01-rewrite")
	_check(before == sp.state.state_hash() and sp.bosses.warnings()[0] == initial, "rendered frames do not consume the real warning")
	v["pos"] = [at.x + 1.9, at.y]
	var moved: Dictionary = sp.bosses.warnings()[0]
	_check(moved["at"] == Vector2(at) + Vector2(1.9,0) and moved["units"] == [b],
		"warning follows Voss and drops anyone who escapes")
	sp.bosses.tick(1.51)
	_check(sp.bosses.warnings().is_empty() and not Secret.rewritten(sp.state.units[a])
		and Secret.rewritten(sp.state.units[b]) and not Secret.rewritten(sp.state.units[enemy]),
		"the real hit infects only the final marked ally")
	_check(float(sp.state.units[b]["slow_t"]) == 5.0 and float(sp.state.units[b]["infect_t"]) == 6.0,
		"marked infection and slow use the original durations")
	v["hp"] = float(v["max_hp"]) * 0.18
	sp.bosses.tick(0.1)
	_check(Secret.pose(v).get("state") == "unstable" and sp.bosses.warnings().is_empty(), "last phase sheds the casting circle and flickers")
	await _shot("02-infected")


func _king() -> void:
	var mid: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var at := mid + Vector2i(2, 0)
	var uid: int = sp.bosses.spawn(Art.VOID_KING, at)
	var a: int = sp.creatures.spawn_creature("species.bone_crawler", _safe(at + Vector2i(-3, -2)))
	_check(uid >= 0 and a >= 0, "spawned king and a real ally to mirror")
	if uid < 0 or a < 0:
		return
	var k: Dictionary = sp.state.units[uid]
	k["mirror_cd"] = 0.0
	sp.bosses.tick(0.1)
	var echoes: Array = sp.state.units.values().filter(Secret.mirror)
	_check(echoes.size() == 1 and not Secret.mirror(sp.state.units[a]),
		"a real copy gets the hostile marker, but the original does not")
	var charmed: Dictionary = sp.state.units[a].duplicate()
	charmed["team"] = "order"
	charmed["orig_team"] = "abyss"
	_check(not Secret.mirror(charmed), "a charmed ally is not a copy")
	if echoes.is_empty():
		return
	var twin: Dictionary = echoes[0]
	twin["pos"] = [at.x - 1.0, at.y + 1.5]
	_check(twin["def"] == sp.state.units[a]["def"], "copy keeps the real original species")
	var copy = State.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict())))
	_check(copy != null and Secret.mirror(copy.units[int(twin["uid"])]), "hostile marker can be reconstructed after saving")
	_focus(at + Vector2i(-1, 0))
	await _shot("03-mirror")
	k["hp"] = float(k["max_hp"]) * 0.18
	k["mirror_cd"] = 0.0
	sp.bosses.tick(0.1)
	_check(Secret.child(k) and Secret.pose(k).get("state") == "child" and float(k["atk"]) == 0.0
		and not bool(k["goal_heart"]) and sp.state.units.values().filter(Secret.mirror).size() == 1,
		"child art matches the existing harmless phase, which no longer creates twins")
	await _shot("04-child")


func _check_hud(phase: String, message: String, _image_name: String) -> void:
	run._refresh_run()
	var button: Button = run.boss_warning
	_check(run.boss_label.visible and run.boss_label.text.contains(Loc.t(phase)), "HUD names real phase")
	_check(button.visible and button.text == Loc.t(message) % "1.5", "localized countdown: " + button.text)
	_check(run.get_viewport().get_visible_rect().encloses(button.get_rect()) and not button.get_rect().intersects(run.boss_bar.get_rect())
		and not button.get_rect().intersects(run.minimap.get_rect()), "warning stays clear of boss bar and minimap")


func _safe(at: Vector2i) -> Vector2i:
	if sp.state.grid.walkable(at):
		return at
	for radius in [1, 2, 3]:
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var found := at + Vector2i(x, y)
				if sp.state.grid.walkable(found):
					return found
	return at


func _focus(at: Vector2i) -> void:
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = run.view.cell_center(at) + Vector2(24, -23)


func _shot(suffix: String) -> void:
	run.banner_t = 0.0
	run.banner.visible = false
	run.whisper_label.visible = false # leave unrelated campaign dialogue out of isolated QA frames
	run.view.rings.clear()
	run.view.flash.clear()
	for i in 4:
		await get_tree().process_frame
	if screenshot_prefix.is_empty() or DisplayServer.get_name() == "headless":
		return
	run.banner.visible = false
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(screenshot_prefix + "-" + suffix + ".png") == OK, "actual Godot frame: " + suffix)
