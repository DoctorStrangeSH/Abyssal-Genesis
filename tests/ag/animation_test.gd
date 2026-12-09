extends Node2D
## Run with --fixed-fps 60. Optional -- --capture=/absolute/folder writes 20 fps PNGs.
## --baseline keeps the same simulated duel when comparing with the previous renderer.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const SUBJECTS := ["species.bone_crawler", "species.blood_tick", "species.lymphatic"]

var fails := 0
var capture := ""
var baseline := false
var keyframes := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		baseline = baseline or arg == "--baseline"
		keyframes = keyframes or arg == "--keyframes"
	if not capture.is_empty():
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(capture) != OK:
			_check(false, "capture requires a graphical display and writable folder")
			get_tree().quit(1)
			return
	for index in SUBJECTS.size():
		await _duel(SUBJECTS[index], index)
	print("ANIMATION TEST: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _duel(species: String, index: int) -> void:
	var sp := Sprout.new()
	add_child(sp)
	sp.start(41839)
	var view := View.new()
	view.sp = sp
	add_child(view)
	sp.state.fx.connect(view.add_fx)
	var camera := Camera2D.new()
	camera.zoom = Vector2(5, 5)
	add_child(camera)
	camera.make_current()
	var lane := _lane(sp)
	if lane == Vector2i(-1, -1):
		_check(false, "found an open lane")
	else:
		camera.position = view.cell_center(lane + Vector2i(2, 0))
		var uid: int = sp.creatures.spawn_creature(species, lane)
		var foe := -1
		var went_idle := false
		var went_moving := false
		var first_step := -1
		var poses := {}
		var attacked := false
		var hurt := false
		var ooze_frames := {}
		var attack_frame := -1
		var hurt_frame := -1
		var checked_recoil := false
		for frame in 396:
			if frame == 39:
				foe = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(4, 0))
			await get_tree().process_frame
			var u: Dictionary = sp.state.units.get(uid, {})
			var action := str(view.acts.get(uid, {}).get("k", ""))
			# Check recoil separately from the intentional rule that an active swing wins.
			if attacked and action.is_empty() and not checked_recoil and not u.is_empty():
				sp.creatures.hurt(-1, uid, 1.0, "Animation test")
				action = str(view.acts.get(uid, {}).get("k", ""))
				checked_recoil = true
			var walking := not u.is_empty() and not (u["path"] as Array).is_empty() and action.is_empty()
			went_idle = went_idle or (frame < 39 and not u.is_empty() and not walking and action.is_empty())
			went_moving = went_moving or walking
			if walking and first_step < 0:
				first_step = frame
			if action == "attack" and not attacked:
				attack_frame = frame
			attacked = attacked or action == "attack"
			if action == "hurt" and not hurt:
				hurt_frame = frame
			hurt = hurt or action == "hurt"
			if walking and species == "species.blood_tick" and not baseline:
				ooze_frames[view.call("_ooze_frame", uid)] = true
			var still := ""
			if keyframes and index < 2:
				if frame == 37 and action.is_empty() and not walking:
					still = "idle"
				elif walking and not poses.has("move") and frame >= first_step + 5:
					still = "move"
				elif frame == attack_frame + 8 and action == "attack":
					still = "attack"
				if not still.is_empty():
					poses[still] = true
			if not capture.is_empty() and ((keyframes and not still.is_empty()) or (not keyframes and frame % 3 == 0)):
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				var bounds := image.get_size()
				var size := Vector2i(480, 320)
				var crop := image.get_region(Rect2i((bounds - size) / 2, size))
				var file := "%s-%s.png" % [["golem", "slime"][index], still] if keyframes else "%d-%03d.png" % [index, frame / 3]
				if crop.save_png(capture.path_join(file)) != OK:
					_check(false, "wrote comparison frame")
					break
		_check(uid >= 0 and foe >= 0 and went_idle and went_moving, species + " idles and moves")
		_check(attacked and hurt, species + " plays a live attack and a separate damage event")
		if keyframes and index < 2:
			_check(poses.size() == 3, species + " captured idle, movement and attack from the duel")
		if not baseline and species == "species.blood_tick":
			_check(ooze_frames.has(1) and ooze_frames.has(3), "ooze gathers and pushes with separate frames")
		print("DUEL %s: tick=%d hash=%d attack=%d hurt=%d" % [species, sp.state.tick, sp.state.state_hash(), attack_frame, hurt_frame])
	for node in [camera, view, sp]:
		remove_child(node)
		node.queue_free()


func _lane(sp) -> Vector2i:
	var g = sp.state.grid
	var c: Vector2i = g.room_center(g.heart_room)
	for dy in [-3, 3, -2, 2, -4, 4]:
		var left := c + Vector2i(-2, dy)
		var clear := true
		for dx in 5:
			var p := left + Vector2i(dx, 0)
			if not g.walkable(p) or int(g.room[g.idx(p)]) != g.heart_room:
				clear = false
				break
		if clear:
			return left
	return Vector2i(-1, -1)


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		fails += 1
