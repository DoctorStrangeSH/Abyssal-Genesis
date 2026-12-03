extends Node2D
## Runs the real boss and creature systems in a fixed arena to verify art timing.
## Optional -- --capture=/directory for real engine frames.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

var failures := 0
var warning := -1
var release := -1
var capture := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	if capture != "" and DirAccess.make_dir_recursive_absolute(capture) != OK:
		get_tree().quit(1)
		return
	var sp := Sprout.new()
	add_child(sp)
	sp.set_process(false)
	sp.start(41839, "biome.roots")
	var view := View.new()
	view.sp = sp
	add_child(view)
	sp.state.fx.connect(view.add_fx)
	sp.state.fx.connect(func(k, _uid, _amount):
		if k == "hunger_swell":
			warning = sp.state.tick
		if k == "offshoots":
			release = sp.state.tick)
	for id in [Art.HUNGER, Art.OFFSHOOT]:
		var clip := Art.clip(id)
		var unit_size := int(clip.get("size", 32))
		var atlas := view.tex(clip["atlas"])
		_check(atlas != null and atlas.get_size() == Vector2(8, clip["states"].size()) * unit_size, "atlas dimensions for " + id)
		if atlas != null:
			var bitmap := atlas.get_image()
			for action in clip["states"]:
				var n := int(clip["states"][action]["frames"])
				var row := int(Art.ATLAS_ROWS[action])
				for i in n:
					var pixels := bitmap.get_region(Rect2i(i * unit_size, row * unit_size, unit_size, unit_size))
					_check_frame(not pixels.get_used_rect().has_area(), id, action, i)
		_check(Kit.tex(id) == view.tex(id) and Kit.tex(id) != null, "same portrait in the archive and world for " + id)

	var g = sp.state.grid
	var at: Vector2i = g.room_center(g.heart_room) + Vector2i(3, 0)
	var uid: int = sp.bosses.spawn(Art.HUNGER, at)
	if uid < 0:
		_check(false, "boss spawns on playable floor")
		get_tree().quit(1)
		return
	var cam := Camera2D.new()
	cam.position = view.cell_center(at) + Vector2(-14, -12)
	cam.zoom = Vector2(5, 5)
	add_child(cam)
	cam.make_current()
	view.facing[uid] = -1
	var boss: Dictionary = sp.state.units[uid]
	boss["speed"] = 0.0
	boss["atk"] = 0.0
	await get_tree().process_frame
	await _shot("01-hunger")
	_check(View.hunger_progress(boss) < 0.0, "no cast before phase two")
	boss["hp"] = float(boss["max_hp"]) * 0.55
	boss["spawn_cd"] = 0.01
	sp.step()
	_check(int(boss["phase"]) == 2 and is_zero_approx(View.hunger_progress(boss)), "phase two starts the real cast at zero progress")
	for i in 9:
		sp.step()
	var progress: float = View.hunger_progress(boss)
	var snap = State.unpack(sp.state.pack())
	_check(snap != null and is_equal_approx(View.hunger_progress(snap.units[uid]), progress) and progress > 0.5,
		"saved cast preserves the same animation frame and indicator")
	var before: int = sp.state.state_hash()
	await get_tree().process_frame
	await _shot("02-swell")
	_check(sp.state.state_hash() == before and View.hunger_progress(boss) == progress, "rendering never advances the cast")
	var count: int = Defs.BOSSES[Art.HUNGER]["offshoots"]["count"]
	for i in 7:
		if release >= 0:
			break
		sp.step()
	_check(warning >= 0 and release - warning == 15, "real cast hatches exactly 15 ticks after the warning")
	var young: Array = sp.state.units.values().filter(func(u): return u["def"] == Art.OFFSHOOT)
	_check(young.size() == count and View.hunger_progress(boss) < 0.0, "three actual Offshoots and no lingering warning")
	for i in 12:
		sp.step()
		if i % 2 == 0:
			await get_tree().process_frame
	await _shot("03-offshoots")
	boss["spawn_cd"] = 0.01
	sp.step()
	_check(View.hunger_progress(boss) >= 0.0, "second cast really starts")
	boss["hp"] = float(boss["max_hp"]) * 0.25
	sp.step()
	_check(int(boss["phase"]) == 3 and View.hunger_progress(boss) < 0.0, "phase three cancels the telegraph")
	var last := release
	for i in 18:
		sp.step()
	_check(release == last, "no phantom release after the phase changes")
	await get_tree().process_frame
	sp.creatures.hurt(-1, uid, 100000.0, "Test")
	_check(not sp.state.units.has(uid) and view.corpses.any(func(c): return str(c["def"]) == Art.HUNGER), "the real death uses the new root collapse")
	print("HUNGER ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _check_frame(empty: bool, id: String, action: String, frame: int) -> void:
	if empty:
		_check(false, "%s frame %s/%d is empty" % [id, action, frame])


func _shot(id: String) -> void:
	if capture == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var shape := Vector2i(960, 540)
	var crop := frame.get_region(Rect2i((frame.get_size() - shape) / 2, shape))
	_check(crop.save_png(capture.path_join(id + ".png")) == OK, "actual Godot frame: " + id)


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	failures += int(not ok)
