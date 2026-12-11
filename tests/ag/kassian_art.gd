extends Node2D
## Deterministic encounter fixture, not a balance test. Optional -- --capture=/directory.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")

var fails := 0
var warned := -1
var hit := -1
var checked_save := false
var capture := ""
var hero: int


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	if capture != "" and DirAccess.make_dir_recursive_absolute(capture) != OK:
		get_tree().quit(1)
		return
	var sp = Sprout.new()
	add_child(sp)
	sp.set_process(false)
	sp.start(41839)
	var v = View.new()
	v.sp = sp
	add_child(v)
	sp.state.fx.connect(v.add_fx)
	sp.state.fx.connect(func(k, _target, _amount):
		if k == "brand_warn" and warned < 0:
			warned = sp.state.tick
		if k == "brand_hit" and hit < 0:
			hit = sp.state.tick)
	var core: int = sp.organs.heart_uid()
	var r: Rect2 = v.organ_rect(core)
	var cam := Camera2D.new()
	cam.position = r.get_center() + Vector2(10, -5)
	cam.zoom = Vector2(6, 6)
	add_child(cam)
	cam.make_current()
	v.draw_zoom = 6.0
	for key in [Art.KASSIAN, Art.BARE]:
		var states: Dictionary = v.anim_info(key)["states"]
		for clip in states:
			if key == Art.BARE and clip == "brand":
				continue
			var tx: Texture2D = v.tex("anim.%s.%s" % [key, clip])
			_check(tx != null and tx.get_size() == Vector2(48 * int(states[clip]["frames"]), 48), key + " " + str(clip))
	var near: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(core))
	var at: Vector2i = near[0]
	for c in near:
		if v.cell_center(c).x > r.end.x and v.cell_center(c).y >= r.get_center().y:
			at = c
			break
	hero = sp.bosses.spawn(Art.KASSIAN, at)
	if hero < 0:
		_check(false, "spawned next to the Core")
		get_tree().quit(1)
		return
	v.facing[hero] = -1
	var u: Dictionary = sp.state.units[hero]
	u["speed"] = 0.0
	u["atk"] = 0.0
	u["brand_cd"] = 0.6
	var playback := 192 if capture != "" else 180
	for i in playback:
		if i == 108:
			u["hp"] = float(u["max_hp"]) * 0.55
		elif i == 138:
			u["hp"] = float(u["max_hp"]) * 0.25
			u["atk"] = 16.0
		elif i == 174:
			sp.creatures.hurt(-1, hero, 100000.0, "Test")
		if i % 4 == 0:
			sp.step()
		if i == 112:
			_check(int(u["phase"]) == 2, "Dampening phase reached")
		if i == 142:
			_check(bool(u["unhelmed"]) and v.last_art.get(hero) == Art.BARE and v.discarded_helms.size() == 1, "no helmet in phase 3")
		if View.brand_progress(u) > 0.35 and not checked_save:
			var before: float = View.brand_progress(u)
			var snap = State.unpack(sp.state.pack())
			_check(snap != null and is_equal_approx(View.brand_progress(snap.units[hero]), before), "same pose and ring after a saved countdown")
			var hash_before: int = sp.state.state_hash()
			await get_tree().process_frame
			_check(is_equal_approx(View.brand_progress(u), before) and sp.state.state_hash() == hash_before, "rendering alone cannot advance the timer")
			checked_save = true
		await get_tree().process_frame
		if capture != "" and i % 2 == 0:
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			var shape := Vector2i(700, 438)
			var crop := image.get_region(Rect2i((image.get_size() - shape) / 2, shape))
			if crop.save_png(capture.path_join("%03d.png" % (i / 2))) != OK:
				_check(false, "capture write")
				break
	_check(checked_save and warned >= 0 and hit - warned == 20, "real Brand hits exactly 20 ticks after warning")
	_check(not sp.state.units.has(hero) and v.corpses.any(func(c): return str(c["def"]) == Art.BARE), "corpse matches the unhelmed phase")
	print("KASSIAN ART: %d failed" % fails)
	get_tree().quit(1 if fails else 0)


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		fails += 1
