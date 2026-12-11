extends Node
## Plays the real cave song in the live Run UI, with preparatory builds.

const Run = preload("res://scenes/ag/run.tscn")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const CrystalArt = preload("res://scripts/ag/ui/crystal_art.gd")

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
	Saves.dir = "user://ag_crystal_art_%d/" % OS.get_process_id()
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
	var atlas := load("res://art/ag/obsidian/crystal_caves.atlas.png") as Texture2D
	var cluster := load("res://art/ag/obsidian/crystal_caves.singing.png") as Texture2D
	_check(sp.resonance.active() and view._pack_set() == "crystal" and atlas != null and atlas.get_size() == Vector2(128, 32),
		"original PNG terrain is used in the real caves")
	_check(cluster != null and cluster.get_size() == Vector2(128, 32), "four original 32 px cluster frames")
	var start := CrystalArt.snapshot(sp)
	if not _check(start["crystals"].size() >= 4 and start["notes"].size() == 1 and float(start["left"]) == 0.0,
		"real map crystals and one collectible note, no false song during prep"):
		get_tree().quit(1)
		return

	var c: Vector2i = start["crystals"][0]
	var placed: Array[int] = []
	for off in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(1, 1),
			Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1)]:
		var inst: int = sp.organs.place("organ.nerve_node", c + off)
		if inst >= 0:
			placed.append(inst)
		if placed.size() == 2:
			break
	if not _check(placed.size() == 2, "placed two real installations in the same crystal's radius"):
		get_tree().quit(1)
		return
	var rune: int = sp.runes.add_rune("rune.fire", 1)
	_check(sp.runes.socket(rune, placed[1]), "one installation has a real socketed rune")
	var foe: int = sp.creatures.spawn_enemy("enemy.pilgrim", c)
	var deaf: int = sp.creatures.spawn_enemy("enemy.zealot", c)
	var ally: int = sp.creatures.spawn_creature("species.bone_crawler", c)
	if not _check(foe >= 0 and deaf >= 0 and ally >= 0, "spawned listeners near a crystal"):
		get_tree().quit(1)
		return
	# Keep units separated so the actual status glyphs are readable in the preview.
	sp.creatures._move_to(sp.state.units[foe], c + Vector2i(1, 0), 0.9)
	sp.creatures._move_to(sp.state.units[deaf], c + Vector2i(0, 1), 0.9)
	sp.creatures._move_to(sp.state.units[ally], c + Vector2i(0, -1), 0.9)
	var n: Vector2i = start["notes"][0]
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = view.cell_center(n)
	await _shot(run, "01-note")
	_press_tile(run, n)
	_check(CrystalArt.snapshot(sp)["notes"].is_empty() and sp.resonance.notes_found(sp.campaign) == 1,
		"taking a note through the actual click clears its map marker")
	sp.invasions.start_wave()
	sp.state.fx.connect(func(kind, _target, _amount):
		if kind in ["song_warn", "song"]:
			signals.append(kind))
	var period: float = sp.resonance.k("period")
	sp.state.song_t = period - sp.resonance.k("telegraph") - 0.05
	sp.resonance.tick(0.1)
	var info := CrystalArt.snapshot(sp)
	_check(info["effects"].get(placed[0]) == "asleep" and info["effects"].get(placed[1]) == "tuned"
		and not info["effects"].has(sp.organs.heart_uid()), "song forecasts sleep and tuning but never marks the Core")
	_check(signals == ["song_warn"] and float(info["radius"]) == 3.0 and float(info["left"]) > 0.0,
		"warning reports the exact live radius and timer")
	var loaded = State.unpack(sp.state.pack())
	_check(loaded != null and loaded.song_warn and is_equal_approx(float(loaded.song_t), float(sp.state.song_t)),
		"saved song warning restores the same countdown")
	run.cam.position = view.cell_center(c) + Vector2(12,-5)
	var before: int = sp.state.state_hash()
	await _shot(run, "02-warning")
	_check(before == sp.state.state_hash() and view.crystal_map() == info, "map and world render the same warning without advancing it")
	_check(not run.rule_chip.get_global_rect().intersects(run.speed_btn.get_global_rect()), "compact cave status does not cover speed")
	var old_radius: float = sp.runes.aura_radius(placed[1])
	sp.state.song_t = period - 0.05
	sp.resonance.tick(0.1)
	var after := CrystalArt.snapshot(sp)
	_check(signals == ["song_warn", "song"] and is_zero_approx(float(after["left"])), "real song fires once and clears the forecast")
	_check(float(sp.state.organs[placed[0]]["lull_t"]) > 0.0 and sp.runes.aura_radius(placed[1]) > old_radius,
		"live sleep and rune boost match their symbols")
	_check(float(sp.state.units[foe].get("stun_t", 0.0)) > 0.0 and float(sp.state.units[deaf].get("stun_t", 0.0)) <= 0.0
		and float(sp.state.units[ally].get("stun_t", 0.0)) <= 0.0, "the song lulls the pilgrim, not the deaf or allies")
	await _shot(run, "03-song")
	print("CRYSTAL CAVES ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _press_tile(run, c: Vector2i) -> void:
	var position: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(c)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = position
	run._unhandled_input(e)
	e.pressed = false
	run._unhandled_input(e)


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
