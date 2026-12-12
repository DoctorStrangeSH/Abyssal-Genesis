extends Node2D
## Presentation and scenario checks. -- --cast-shot=/abs/file.png renders a posed showcase.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

const SUBJECTS := ["enemy.burner", "enemy.sapper", "species.devourer",
	"species.nerve_stalker", "species.zero", "species.skull"]

var failed := 0


func _ready() -> void:
	var sp := Sprout.new()
	add_child(sp)
	sp.set_process(false)
	sp.start(41839)
	var view := View.new()
	view.sp = sp
	sp.state.fx.connect(view.add_fx)
	add_child(view)
	for id in SUBJECTS:
		var info := view.anim_info(id)
		for state in info["states"]:
			var tex := view.tex("anim.%s.%s" % [id, state])
			var n := int(info["states"][state]["frames"])
			_check(tex != null and tex.get_size() == Vector2(32 * n, 32), id + " " + str(state))
		_check(Kit.tex(id) == view.tex(id), "portrait matches: " + id)
	_check_mimic_art(view)
	for id in Defs.BOSSES[Art.KASSIAN]["escort"]:
		_check(not view.anim_info(id).is_empty() and id in Art.CAST, "escort original: " + id)
	for id in Defs.WAVES["cost"]:
		_check(id in Art.CAST, "Catacombs wave original: " + id)

	var g = sp.state.grid
	var ctr: Vector2i = g.room_center(g.heart_room)
	var sap: int = sp.creatures.spawn_enemy("enemy.sapper", ctr + Vector2i(-3, 0))
	var mimic: int = sp.creatures.spawn_creature("species.nerve_stalker", ctr + Vector2i(3, 0))
	var victim: int = sp.creatures.spawn_enemy("enemy.pilgrim", ctr + Vector2i(3, -1))
	_check(sap >= 0 and mimic >= 0 and victim >= 0, "spawned role fixtures")
	if sap < 0 or mimic < 0 or victim < 0:
		get_tree().quit(1)
		return
	var u: Dictionary = sp.state.units[sap]
	var cell: Vector2i = sp.creatures.cell_of(u)
	g.channel[g.idx(cell)] = 1
	u["state"] = "sabotage"
	u["cut_cell"] = [cell.x, cell.y]
	_check(View.catacomb_pose(u) == "", "no cutting pose on approach")
	sp.creatures._act(u, 0.1)
	_check(View.catacomb_pose(u) == "work" and g.has_channel(cell), "sapper cuts visually before the channel breaks")
	for i in 14:
		sp.creatures._act(u, 0.1)
	_check(not g.has_channel(cell) and View.catacomb_pose(u) == "", "the normal cutoff ends the work pose")

	var m: Dictionary = sp.state.units[mimic]
	m["hidden"] = true
	_check(View.catacomb_pose(m) == "disguise", "same chest pose the hidden flag asks for")
	var base_shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mimic-base-frames="):
			base_shots = arg.trim_prefix("--mimic-base-frames=")
	if not base_shots.is_empty() and DisplayServer.get_name() != "headless":
		await _mimic_frames(sp, view, mimic, victim, base_shots)
	else:
		_mimic_strike(sp, view, mimic, victim)
	_check(not bool(m["hidden"]) and View.catacomb_pose(m) == "", "a real attack reveals the mimic")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cast-shot=") and DisplayServer.get_name() != "headless":
			await _showcase(sp, view, arg.trim_prefix("--cast-shot="))
	_test_strikes(sp, view, ctr + Vector2i(-2, 3))
	print("CATACOMB CAST: %d failed" % failed)
	get_tree().quit(1 if failed else 0)


func _check_mimic_art(view) -> void:
	var prefix := "anim.species.nerve_stalker."
	var idle: Image = view.tex(prefix + "idle").get_image()
	var disguise: Image = view.tex(prefix + "disguise").get_image()
	var clip := idle.get_region(Rect2i(0, 0, 32, 32))
	var eye := Color("f4ce81")
	_check(clip.get_used_rect().size.x <= 20 and clip.get_used_rect().end.y == 27, "revealed Mimic keeps a low anchored silhouette")
	_check(disguise.get_used_rect().size.x <= 19 and disguise.get_used_rect().end.y == 26, "closed coffer has neither protruding limbs nor a jump")
	_check(clip.get_pixel(17, 18).is_equal_approx(eye) and not disguise.get_pixel(17, 18).is_equal_approx(eye),
		"the eye is visible inside the open seam, not on the locked chest")
	var attack: Image = view.tex(prefix + "attack").get_image()
	var opens := attack.get_region(Rect2i(64, 0, 32, 32))
	_check(opens.get_used_rect().position.y + 3 < clip.get_used_rect().position.y,
		"bite lifts the lid visibly without making the coffer wider than a tile and a quarter")
	_check(opens.get_used_rect().size.x <= 20 and opens.get_pixel(0, 0).a == 0.0, "bite is compact with transparent corners")
	var walk: Image = view.tex(prefix + "move").get_image()
	_check(walk.get_region(Rect2i(0, 0, 32, 32)).get_data() != walk.get_region(Rect2i(128, 0, 32, 32)).get_data(),
		"walking has different planted feet")


func _mimic_frames(sp, view, uid: int, victim: int, folder: String) -> void:
	_check(DirAccess.make_dir_recursive_absolute(folder) == OK, "native Mimic capture folder")
	var camera := Camera2D.new()
	add_child(camera)
	camera.position = view.unit_screen_pos(sp.state.units[uid]) + Vector2(0, -4)
	camera.zoom = Vector2.ONE
	camera.make_current()
	view.set_process(false)
	view.facing[uid] = 1
	await _crop_mimic(view, folder.path_join("mimic-closed-1x.png"))
	_mimic_strike(sp, view, uid, victim)
	view.t += 2.3 / 18.0
	view.floaters.clear()
	await _crop_mimic(view, folder.path_join("mimic-bite-1x.png"))
	camera.queue_free()
	view.set_process(true)


func _mimic_strike(sp, view, uid: int, victim: int) -> void:
	view._process(0.0)
	sp.creatures._strike_unit(uid, victim)
	view._process(0.0)
	_check(view.acts.has(uid) and str(view.acts[uid]["k"]) == "attack", "real strike drives the painted bite")


func _crop_mimic(view, path: String) -> void:
	view.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var bounds := Vector2i(104, 72)
	var crop := image.get_region(Rect2i((image.get_size() - bounds) / 2, bounds))
	_check(crop.save_png(path) == OK, "saved a real native-scale Mimic frame")


func _showcase(sp, view, output: String) -> void:
	for uid in sp.state.units.keys():
		sp.state.units.erase(uid)
	var ctr: Vector2i = sp.state.grid.room_center(sp.state.grid.heart_room)
	var cam := Camera2D.new()
	cam.position = view.cell_center(ctr) + Vector2(2, 1)
	cam.zoom = Vector2(5, 5)
	add_child(cam)
	cam.make_current()
	view.draw_zoom = 5.0
	for i in SUBJECTS.size():
		var id: String = SUBJECTS[i]
		var cell := ctr + Vector2i(-3 + 3 * (i % 3), -3 if i < 3 else 3)
		var uid: int = sp.creatures.spawn_enemy(id, cell) if id.begins_with("enemy.") else sp.creatures.spawn_creature(id, cell)
		if uid >= 0:
			view.facing[uid] = 1
			if id == "enemy.sapper":
				sp.state.units[uid]["state"] = "sabotage"
				sp.state.units[uid]["cut_t"] = 0.7
			if id == "species.nerve_stalker":
				view.acts[uid] = {"t0": view.t, "k": "attack"}
		else:
			_check(false, "placed artist showcase: " + id)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var box := Vector2i(760, 678)
	var crop := image.get_region(Rect2i((image.get_size() - box) / 2, box))
	_check(crop.save_png(output) == OK, "saved a frame from the actual renderer")


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failed += 1


func _test_strikes(sp, view, ctr: Vector2i) -> void:
	var golem: int = sp.creatures.spawn_creature("species.bone_crawler", ctr)
	var guard: int = sp.creatures.spawn_enemy("enemy.knight", ctr + Vector2i.LEFT)
	var units: Dictionary = sp.state.units
	view._process(0.0)
	units[golem].cd = 2.0
	view._process(0.0)
	_check(not view.acts.has(golem), "a cooldown change alone is silent")
	view.facing[golem] = 1
	units[guard].shield = 100.0
	sp.creatures._strike_unit(golem, guard)
	_check(view.facing[golem] == -1 and view.strike_trails[golem].style == "swing_heavy", "turn to strike behind")
	_check(not view.recoils.has(guard) and not view.flash.has(guard), "absorbed hits do not stagger")
	_check(view._attack_shift(golem, 0.1, -1).x > 0 and view._attack_shift(golem, 0.4, -1).x < 0, "heavy anticipation then contact")
	units[guard].shield = 0.0
	sp.creatures._strike_unit(golem, guard)
	_check(view.recoils[guard].shift.x < 0, "recoil away from the hit")
	var numbers: Array = view.floaters.filter(func(f): return f.get("damage_uid") == guard)
	_check(numbers.size() == 1 and view._damage_rect(Kit.pixel_font(), numbers[0]).end.x < view.unit_screen_pos(units[guard]).x, "damage appears away from the attacker")
	sp.creatures._strike_organ(units[guard], sp.organs.heart_uid())
	_check(view.strike_trails.has(guard) and view.facing[guard] == 1, "structure strike faces Core")
	var skull: int = sp.creatures.spawn_creature("species.skull", ctr + Vector2i(2, 0))
	units[guard].hp = 1.0
	sp.creatures._strike_unit(skull, guard)
	_check(view.strike_trails[skull].style == "shot" and view._attack_shift(skull, 0.1, -1).x > 0, "ranged recoil")
	_check(not units.has(guard) and view.strike_trails[skull].axis.x < 0, "killing blow keeps aim")
	var before: int = sp.state.state_hash()
	view._process(1.5)
	_check(view.recoils.is_empty() and view.strike_trails.is_empty(), "combat effects expire")
	_check(before == sp.state.state_hash(), "motion leaves simulation intact")
