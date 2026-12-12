extends Node2D
## Real build/work checks plus optional -- --machine-shot=/abs/file.png.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

var failures := 0


func _ready() -> void:
	var sp := Sprout.new()
	add_child(sp)
	sp.set_process(false)
	sp.start(41839)
	var view := View.new()
	view.sp = sp
	add_child(view)
	sp.state.fx.connect(view.add_fx)
	_check(Art.MACHINES.size() == Defs.ORGANS.size(), "one original for each structure definition")
	for id in Defs.ORGANS:
		var tex := view.tex(id)
		var width := 0
		for c in Defs.ORGANS[id]["footprint"]:
			width = maxi(width, c.x + 1)
		_check(id in Art.MACHINES and tex != null and int(tex.get_width()) == width * 16, id + " fits the world footprint")
		_check(Kit.tex(id) == view.structure_art(id), id + " shares the card portrait")
		var rect := View.building_rect(id, Rect2(0, 0, width * 16, 16))
		_check(rect.end.y == 16 and rect.get_center().x == width * 8, id + " stays centered on the footprint")
		if id in Art.MOTION_MACHINES:
			var strip := view.tex("machine." + id.trim_prefix("organ."))
			_check(strip != null and strip.get_size() == tex.get_size() * Vector2(5, 1), id + " has five complete machine frames")

	var g = sp.state.grid
	var ctr: Vector2i = g.room_center(g.heart_room)
	var gate := _place(sp, "organ.incubator", ctr + Vector2i(-4, 0))
	var cauldron := _place(sp, "organ.stomach", ctr + Vector2i(1, -3))
	var second := _place(sp, "organ.stomach", ctr + Vector2i(3, -3))
	var forge := _place(sp, "organ.rune_forge", ctr + Vector2i(-3, 3))
	var turret := _place(sp, "organ.bone_turret", ctr + Vector2i(3, 2))
	var drill := _place(sp, "organ.ore_drill", Vector2i.ZERO)
	_check(gate >= 0 and cauldron >= 0 and second >= 0 and forge >= 0 and turret >= 0 and drill >= 0, "placed through normal construction")
	if failures > 0:
		get_tree().quit(1)
		return

	_check(not view.machine_in_motion(gate), "an empty Gate waits")
	_check(sp.creatures.queue_breed(gate, "species.blood_tick") and view.machine_in_motion(gate), "a real queue moves the Gate")
	sp.state.organs[gate]["lull_t"] = 1.0
	_check(not view.machine_in_motion(gate), "a dulled Gate stops")
	sp.state.organs[gate]["lull_t"] = 0.0
	sp.state.breeding[gate]["progress"] = sp.creatures.breed_time("species.blood_tick") + 0.1
	_check(not view.machine_in_motion(gate), "blocked ready summon does not keep charging")
	sp.state.breeding[gate]["progress"] = 0.0

	_check(not view.machine_in_motion(cauldron), "no bodies: no boiling")
	sp.economy.add_body("body.pilgrim")
	_check(view.machine_in_motion(cauldron) and not view.machine_in_motion(second), "one body, only the first Cauldron bubbles")
	sp.state.organs[cauldron]["state"] = "asleep"
	_check(not view.machine_in_motion(cauldron) and view.machine_in_motion(second), "sleep passes the body to the next Cauldron")
	sp.state.organs[cauldron]["state"] = "normal"

	sp.state.resources["resource.ore"] = 0.0
	_check(not view.machine_in_motion(forge), "a Forge waits without ore")
	sp.economy.apply("resource.ore", 35.0, "Test")
	_check(view.machine_in_motion(forge), "a stocked Forge lights up")

	_check(view.machine_in_motion(drill), "a powered Drill spins while the seam remains")
	var key: String = sp.economy.seam_key(drill)
	var stock: float = sp.economy.seam_left(drill)
	sp.state.ore_left[key] = 0.0
	_check(not view.machine_in_motion(drill), "the dry Drill stops")
	sp.state.ore_left[key] = stock

	_check(not view.machine_in_motion(turret), "Turret idles before the shot")
	var adjacent: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(turret))
	if adjacent.size() > 0:
		sp.creatures.spawn_enemy("enemy.knight", adjacent[0])
		sp.creatures._turrets(0.1)
	_check(view.machine_in_motion(turret), "real turret shot starts recoil")
	view.t += 0.26
	_check(not view.machine_in_motion(turret), "recoil ends")

	var before: int = sp.state.state_hash()
	for uid in sp.state.organs:
		view.machine_in_motion(int(uid))
	_check(before == sp.state.state_hash(), "visual queries mutate no gameplay state")
	for id in ["field.gate", "field.drill"]:
		var pixels: Image = view.tex(id).get_image()
		var width := pixels.get_width() / 4
		var idle := pixels.get_region(Rect2i(0, 0, width, 24)).get_data()
		for f in range(1, 4):
			_check(idle != pixels.get_region(Rect2i(f * width, 0, width, 24)).get_data(), id + " has distinct working pixels")
	await _core_damage(sp, view)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--machine-shot=") and DisplayServer.get_name() != "headless":
			await _shot(sp, view, arg.trim_prefix("--machine-shot="))
		elif arg.begins_with("--native-core=") and DisplayServer.get_name() != "headless":
			await _core_damage(sp, view, arg.trim_prefix("--native-core="))
		elif arg.begins_with("--machine-states=") and DisplayServer.get_name() != "headless":
			await _state_shots(sp, view, gate, drill, key, stock, arg.trim_prefix("--machine-states="))
	print("OBSIDIAN MACHINES: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _core_damage(sp, view, capture := "") -> void:
	var uid: int = sp.organs.heart_uid()
	var o: Dictionary = sp.state.organs[uid]
	var hp_max := float(o["max_hp"])
	var frames := View.CORE_FRACTURES.get_image()
	var base: Image = view.tex("organ.heart").get_image()
	var inside := true
	for y in frames.get_height():
		for x in frames.get_width():
			if frames.get_pixel(x, y).a > 0.0 and base.get_pixel(x % 32, y).a == 0.0:
				inside = false
	_check(inside and frames.get_size() == Vector2i(64, 23), "both drawn fractures fit inside the crystal")
	var cam: Camera2D
	if not capture.is_empty():
		_check(DirAccess.make_dir_recursive_absolute(capture) == OK, "native Core capture folder")
		cam = Camera2D.new()
		cam.zoom = Vector2.ONE
		add_child(cam)
		cam.position = view.organ_rect(uid).get_center()
		cam.make_current()
		view.set_process(false)
	var before := Image.new()
	for stage in ["normal", "damaged", "critical", "repaired"]:
		if stage == "damaged":
			sp.organs.damage(uid, hp_max * 0.54)
		elif stage == "critical":
			sp.organs.damage(uid, hp_max * 0.31)
		elif stage == "repaired":
			sp.organs.heal(uid, hp_max)
		var frame := View.core_fracture_frame(str(o["state"]))
		var wanted := 0 if stage == "damaged" else (1 if stage == "critical" else -1)
		_check(frame == wanted, "real damage and repair choose the correct overlay: " + stage)
		if cam != null:
			view.t += 0.55
			view._process(0.45)  # let the initial hit flash settle for the persistent-state shot
			view.floaters.clear()
			view.queue_redraw()
			cam.force_update_scroll()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var rect := Rect2i((im.get_size() - Vector2i(112, 80)) / 2, Vector2i(112, 80))
			var crop := im.get_region(rect)
			_check(crop.save_png(capture.path_join("core-" + stage + "-1x.png")) == OK, "saved native Core state")
			if stage in ["damaged", "critical"]:
				_check(crop.get_data() != before.get_data(), "persistent stage changes the view")
			before = crop
	if cam != null:
		cam.queue_free()
		view.set_process(true)


func _place(sp, id: String, preferred: Vector2i) -> int:
	for r in ["resource.biomass", "resource.energy", "resource.genome", "resource.ore"]:
		sp.economy.apply(r, 200.0, "Test")
	var g = sp.state.grid
	var candidates: Array[Vector2i] = []
	for y in g.h:
		for x in g.w:
			if g.is_floor(Vector2i(x, y)):
				candidates.append(Vector2i(x, y))
	candidates.sort_custom(func(a, b): return a.distance_squared_to(preferred) < b.distance_squared_to(preferred))
	for c in candidates:
		if sp.organs.can_place(id, c)["ok"]:
			var out: int = sp.organs.place_joined(id, c)
			if out >= 0:
				return out
	return -1


func _shot(sp, view, path: String) -> void:
	var ctr: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	_place(sp, "organ.mana_crystal", ctr + Vector2i(-3, -3))
	_place(sp, "organ.sensor", ctr + Vector2i(3, 0))
	_place(sp, "organ.nerve_node", ctr + Vector2i(2, 3))
	var cam := Camera2D.new()
	cam.position = view.cell_center(ctr)
	cam.zoom = Vector2(5, 5)
	add_child(cam)
	cam.make_current()
	view.draw_zoom = 5.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var box := Vector2i(960, 680)
	var crop := image.get_region(Rect2i((image.get_size() - box) / 2, box))
	_check(crop.save_png(path) == OK, "saved a real map frame")


func _state_shots(sp, view, gate: int, drill: int, key: String, stock: float, folder: String) -> void:
	var cam := Camera2D.new()
	cam.zoom = Vector2(6, 6)
	add_child(cam)
	cam.make_current()
	view.draw_zoom = 6.0
	view.set_process(false)
	var queued: Dictionary = sp.state.breeding[gate].duplicate(true)
	var gate_center: Vector2 = view.organ_rect(gate).get_center()
	cam.position = gate_center
	sp.state.breeding[gate]["queue"] = []
	var gate_idle := await _detail(cam, view, folder.path_join("gate-idle.png"))
	sp.state.breeding[gate] = queued
	sp.state.breeding[gate]["progress"] = sp.creatures.breed_time("species.blood_tick") * 0.62
	_check(view.machine_in_motion(gate), "captured Gate is charging")
	var gate_work := await _detail(cam, view, folder.path_join("gate-working.png"))
	_check(gate_idle.get_data() != gate_work.get_data(), "Gate visibly changes while charging")
	cam.position = view.organ_rect(drill).get_center()
	sp.state.ore_left[key] = 0.0
	var drill_idle := await _detail(cam, view, folder.path_join("drill-dry.png"))
	sp.state.ore_left[key] = stock
	_check(view.machine_in_motion(drill), "captured Drill has ore and power")
	var drill_work := await _detail(cam, view, folder.path_join("drill-working.png"))
	_check(drill_idle.get_data() != drill_work.get_data(), "Drill visibly changes while mining")
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == "organ.heart":
			cam.position = view.organ_rect(int(uid)).get_center()
			await _detail(cam, view, folder.path_join("core-reflection.png"))
			break


func _detail(cam: Camera2D, view: Node2D, path: String) -> Image:
	cam.force_update_scroll()
	view.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var box := Vector2i(312, 288)
	var out := image.get_region(Rect2i((image.get_size() - box) / 2, box))
	_check(out.save_png(path) == OK, "saved " + path.get_file())
	return out


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
