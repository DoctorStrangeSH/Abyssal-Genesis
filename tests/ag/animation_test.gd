extends Node2D
## Run with --fixed-fps 60. Optional -- --capture=/absolute/folder writes 20 fps PNGs.
## --baseline keeps the same simulated duel when comparing with the previous renderer.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const View = preload("res://scripts/ag/ui/anatomy_view.gd")
const Obsidian = preload("res://scripts/ag/ui/obsidian_art.gd")
const AlliedArt = preload("res://scripts/ag/ui/allied_roles_art.gd")
const SUBJECTS := ["species.bone_crawler", "species.blood_tick", "species.lymphatic"]

var fails := 0
var capture := ""
var baseline := false
var keyframes := false
var evolution_shots := false
var golem_shots := false
var skeleton_shots := false
var mimic_shots := false
var wisp_shots := false
var skull_shots := false
var reaper_shots := false
var thrall_shots := false
var puffcap_shots := false
var lantern_shots := false
var salamander_shots := false
var crystal_shots := false
var echo_shots := false
var ren_shots := false
var native_scale := false
var painted_skill := ""
var spacing_shot := false
var condition_shot := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		baseline = baseline or arg == "--baseline"
		keyframes = keyframes or arg == "--keyframes"
		evolution_shots = evolution_shots or arg == "--evolution-shots"
		golem_shots = golem_shots or arg == "--golem-shots"
		skeleton_shots = skeleton_shots or arg == "--skeleton-shots"
		wisp_shots = wisp_shots or arg == "--wisp-shots"
		skull_shots = skull_shots or arg == "--skull-shots"
		reaper_shots = reaper_shots or arg == "--reaper-shots"
		thrall_shots = thrall_shots or arg == "--thrall-shots"
		crystal_shots = crystal_shots or arg == "--crystal-shots"
		echo_shots = echo_shots or arg == "--echo-shots"
		ren_shots = ren_shots or arg == "--ren-shots"
		salamander_shots = salamander_shots or arg == "--salamander-shots"
		lantern_shots = lantern_shots or arg == "--lantern-shots"
		puffcap_shots = puffcap_shots or arg == "--puffcap-shots"
		mimic_shots = mimic_shots or arg == "--mimic-shots"
		native_scale = native_scale or arg == "--native-scale"
		spacing_shot = spacing_shot or arg == "--spacing-shots"
		condition_shot = condition_shot or arg == "--condition-shots"
		if arg == "--ember-shots":
			painted_skill = "ember_splash"
		elif arg == "--frost-shots":
			painted_skill = "frost_lock"
		elif arg == "--corrosion-shots":
			painted_skill = "corrosive_bite"
		elif arg == "--storm-shots":
			painted_skill = "storm_arc"
	if not capture.is_empty():
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(capture) != OK:
			_check(false, "capture requires a graphical display and writable folder")
			get_tree().quit(1)
			return
	if condition_shot:
		await _live_conditions()
	elif spacing_shot:
		await _live_formation()
	elif not painted_skill.is_empty():
		var forms := {"frost_lock": "form.frost_ooze", "ember_splash": "form.ember_ooze",
			"corrosive_bite": "form.corrosive_ooze", "storm_arc": "form.storm_ooze"}
		await _duel("species.blood_tick", 0 if painted_skill != "storm_arc" else 1, str(forms[painted_skill]))
	elif ren_shots:
		await _duel("species.zero", 0, "form.threshold_keeper")
		await _duel("species.zero", 1, "form.broken_vigil")
	elif echo_shots:
		await _duel("species.echo_kin", 0, "form.veil_courier")
		await _duel("species.echo_kin", 1, "form.mirror_lancer")
	elif crystal_shots:
		await _duel("species.crystal_guard", 0, "form.vault_buttress")
		await _duel("species.crystal_guard", 1, "form.fracture_prism")
	elif salamander_shots:
		await _duel("species.salamander", 0, "form.kiln_crest")
		await _duel("species.salamander", 1, "form.ash_needle")
	elif lantern_shots:
		await _duel("species.lantern", 0, "form.shutter_lamp")
		await _duel("species.lantern", 1, "form.arc_cage")
	elif puffcap_shots:
		await _duel("species.puffcap", 0, "form.dew_shelf")
		await _duel("species.puffcap", 1, "form.ink_spore")
	elif thrall_shots:
		await _duel("species.thrall", 0, "form.drydock_sentinel")
		await _duel("species.thrall", 1, "form.flood_coil")
	elif reaper_shots:
		await _duel("species.reaper", 0, "form.cairn_harvester")
		await _duel("species.reaper", 1, "form.chain_scythe")
	elif skull_shots:
		await _duel("species.skull", 0, "form.ivory_lookout")
		await _duel("species.skull", 1, "form.ossuary_bell")
	elif wisp_shots:
		await _duel("species.lymphatic", 0, "form.vigil_wisp")
		await _duel("species.lymphatic", 1, "form.wayfinder_wisp")
	elif mimic_shots:
		await _duel("species.nerve_stalker", 0, "form.gilt_decoy")
		await _duel("species.nerve_stalker", 1, "form.iron_snapper")
	elif skeleton_shots:
		await _duel("species.devourer", 0, "form.grave_captain")
		await _duel("species.devourer", 1, "form.crypt_duelist")
	elif golem_shots:
		await _duel("species.bone_crawler", 0, "form.rampart_golem")
		await _duel("species.bone_crawler", 1, "form.faultline_golem")
	elif evolution_shots:
		await _duel("species.blood_tick", 0, "form.ember_ooze")
		await _duel("species.blood_tick", 1, "form.frost_ooze")
		await _duel("species.blood_tick", 0, "form.corrosive_ooze")
		await _duel("species.blood_tick", 1, "form.storm_ooze")
		await _duel("species.blood_tick", 0, "form.bastion_ooze")
		await _duel("species.blood_tick", 1, "form.spore_ooze")
		await _duel("species.blood_tick", 0, "form.prism_ooze")
		await _duel("species.blood_tick", 1, "form.shade_ooze")
	else:
		for index in SUBJECTS.size():
			await _duel(SUBJECTS[index], index)
	print("ANIMATION TEST: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _live_formation() -> void:
	var sp := Sprout.new()
	add_child(sp)
	sp.start(41839)
	sp.set_process(false)
	var lane := _lane(sp)
	_check(lane.x >= 0, "real Catacombs floor for a live fight")
	if lane.x < 0:
		return
	var view := View.new()
	view.sp = sp
	add_child(view)
	view.set_process(false)
	sp.state.fx.connect(view.add_fx)
	var live := {"hit": false}
	sp.state.fx.connect(func(kind, _target, amount):
		if kind == "unit_hit" and amount > 0.0:
			live["hit"] = true)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE if native_scale else Vector2(2, 2)
	add_child(camera)
	camera.position = view.cell_center(lane + Vector2i(2, 0))
	camera.make_current()
	for i in 3:
		var p := lane + [Vector2i.ZERO, Vector2i.RIGHT, Vector2i(0, -1)][i] as Vector2i
		if not sp.state.grid.walkable(p):
			p = lane + Vector2i(0, 1)
		sp.creatures.spawn_creature(SUBJECTS[i], p)
		var ep := lane + [Vector2i(4, 0), Vector2i(3, 0), Vector2i(4, 1)][i] as Vector2i
		if not sp.state.grid.walkable(ep):
			ep = lane + Vector2i(4, -1)
		sp.creatures.spawn_enemy("enemy.knight", ep)
	_check(sp.state.units.size() == 6, "six units start from separate floor points")
	var seen := false
	for k in 170:
		sp.step()
		var units: Array = sp.state.units.keys()
		if units.size() < 3:
			break
		var before := _close_pairs(view, units, false)
		var sim_hash: int = sp.state.state_hash()
		for f in 6:
			view._process(1.0 / 60.0)
		var after := _close_pairs(view, units, true)
		if k >= 6 and live["hit"] and before > 0 and after < before:
			seen = true
			_check(sim_hash == sp.state.state_hash(), "visual spacing leaves the exact simulation state unchanged")
			for uid in units:
				var u: Dictionary = sp.state.units[uid]
				_check(view.unit_screen_pos(u).distance_to(view.unit_motion_pos(u)) <= 7.51, "visual offsets stay below half a tile")
			print("FORMATION: tick %d, pairs under 6px %d -> %d" % [k, before, after])
			if not capture.is_empty():
				var spread: Dictionary = view._visual_separation.duplicate()
				view.floaters.clear()
				view.sparks.clear()
				view.ritual_motion.beats.clear()
				for layout in ["before", "after"]:
					view._visual_separation = {} if layout == "before" else spread
					view.queue_redraw()
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					var size := Vector2i(176, 112) if native_scale else Vector2i(352, 224)
					var crop := im.get_region(Rect2i((im.get_size() - size) / 2, size))
					_check(crop.save_png(capture.path_join(layout + ".png")) == OK, "live snapshot " + layout)
			break
	_check(seen, "live pathfinding reproduced crowding and the new placement reduced it")
	sp.queue_free()
	view.queue_free()
	camera.queue_free()
	await get_tree().process_frame


func _live_conditions() -> void:
	_check(View.condition_marks({"burn_t": 1.0, "ember_t": 1.0}) == [0], "two fire sources have one flame")
	_check(View.condition_marks({"ember_t": 1.0}) == [0], "ember evolution is visible after the initial burst")
	_check(View.condition_marks({"burn_t": 0.0, "slow_t": -1.0, "corrosion_t": 0.0}).is_empty(), "expired conditions are not shown")
	var sp := Sprout.new()
	add_child(sp)
	sp.start(41839)
	sp.set_process(false)
	var lane := _lane(sp)
	_check(lane.x >= 0, "Catacombs floor for status test")
	if lane.x < 0:
		return
	var view := View.new()
	view.sp = sp
	add_child(view)
	view.set_process(false)
	sp.state.fx.connect(view.add_fx)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE if native_scale else Vector2(2, 2)
	add_child(camera)
	camera.position = view.cell_center(lane + Vector2i(2, 0))
	camera.make_current()
	var uid: int = sp.creatures.spawn_creature("species.blood_tick", lane)
	for i in 2:
		var victim: int = sp.creatures.spawn_enemy("enemy.offshoot", lane)
		sp.creatures.hurt(uid, victim, 1000.0, "earned experience")
	_check(sp.creatures.choose_evolution(uid, "form.corrosive_ooze"), "unlocked the corrosion skill by fighting")
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(4, 0))
	sp.state.phase = "wave"
	sp.creatures.assign(uid, sp.state.grid.heart_room)
	sp.state.units[foe]["atk"] = 1.0
	sp.state.units[foe]["hp"] = 200.0
	sp.state.units[foe]["max_hp"] = 200.0
	var seen := false
	for k in 130:
		sp.step()
		if not sp.state.units.has(foe):
			break
		var target: Dictionary = sp.state.units[foe]
		if not View.condition_marks(target).has(2):
			continue
		sp.runes.ignite(foe, 1, "abyss")
		sp.runes.chill(foe, 1)
		_check(View.condition_marks(target) == [0, 1, 2], "live corrosion, fire and chill have distinct simultaneous marks")
		var sim_hash: int = sp.state.state_hash()
		for f in 6:
			view._process(1.0 / 60.0)
		_check(sim_hash == sp.state.state_hash(), "reading conditions does not change the fight")
		if not capture.is_empty():
			view.queue_redraw()
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var size := Vector2i(160, 96) if native_scale else Vector2i(320, 192)
			var crop := im.get_region(Rect2i((im.get_size() - size) / 2, size))
			_check(crop.save_png(capture.path_join("conditions.png")) == OK, "native condition snapshot saved")
		seen = true
		break
	_check(seen, "live Corrosive Ooze landed its armor-breaking attack")
	sp.queue_free()
	view.queue_free()
	camera.queue_free()
	await get_tree().process_frame


func _close_pairs(view, uids: Array, render_space: bool) -> int:
	var total := 0
	for i in uids.size():
		var a: Dictionary = view.sp.state.units[uids[i]]
		var apos: Vector2 = view.unit_screen_pos(a) if render_space else view.unit_motion_pos(a)
		for j in range(i):
			var b: Dictionary = view.sp.state.units[uids[j]]
			var bpos: Vector2 = view.unit_screen_pos(b) if render_space else view.unit_motion_pos(b)
			if apos.distance_squared_to(bpos) < 36.0:
				total += 1
	return total


func _duel(species: String, index: int, form := "") -> void:
	var sp := Sprout.new()
	add_child(sp)
	sp.start(41839)
	var view := View.new()
	view.sp = sp
	add_child(view)
	sp.state.fx.connect(view.add_fx)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE if native_scale else Vector2(5, 5)
	add_child(camera)
	camera.make_current()
	var lane := _lane(sp)
	if lane == Vector2i(-1, -1):
		_check(false, "found an open lane")
	else:
		camera.position = view.cell_center(lane + Vector2i(2, 0))
		if form == "form.flood_coil":
			var grid = sp.state.grid
			var grid_def = preload("res://scripts/ag/run/grid_state.gd")
			for dx in 5:
				for dy in [-1, 0, 1]:
					var pool := lane + Vector2i(dx, dy)
					if grid.walkable(pool):
						grid.tissue[grid.idx(pool)] = grid_def.T_WATER
		var uid: int = sp.creatures.embody_zero() if ren_shots else sp.creatures.spawn_creature(species, lane)
		if uid < 0:
			_check(false, "summoned the featured ally")
			return
		if ren_shots:
			sp.state.units[uid]["pos"] = [float(lane.x), float(lane.y)]
			sp.state.units[uid]["home"] = [lane.x, lane.y]
		if not form.is_empty():
			for j in (1 if wisp_shots or puffcap_shots else 2):
				var victim := sp.creatures.spawn_enemy("enemy.offshoot", lane)
				sp.creatures.hurt(uid, victim, 1000.0, "earned experience")
			_check(sp.creatures.choose_evolution(uid, form), "the form was unlocked by real kills")
			# Discard setup-only XP and resource popups from the actual presentation.
			view.floaters.clear()
			view.pillars.clear()
			view.sparks.clear()
			var info := view.anim_info(form)
			var atlas := view.tex(form + ".atlas")
			var custom_row := mimic_shots or form == "form.shutter_lamp"
			_check(info["states"].size() == (7 if custom_row else 6) and atlas.get_size() == Vector2(256, 224 if custom_row else 192), "all authored pixel motion rows load")
			if lantern_shots:
				var art := atlas.get_image()
				var idle := art.get_region(Rect2i(0, 0, 32, 32))
				_check(idle.get_used_rect().size.x <= 20, "lantern stays smaller than a Knight")
				if index == 0:
					var closed := Obsidian.ATLAS_ROWS["closed_lamp"] as int
					_check(closed == 6 and art.get_region(Rect2i(0, closed * 32, 32, 32)).get_data() != idle.get_data(), "closed shutter has its own raster pose")
			if mimic_shots:
				var art := atlas.get_image()
				var idle: Rect2i = art.get_region(Rect2i(0, 0, 32, 32)).get_used_rect()
				var disguise_row := int(Obsidian.ATLAS_ROWS.get("disguise", -1))
				var disguised := art.get_region(Rect2i(0, maxi(0, disguise_row) * 32, 32, 32))
				_check(disguise_row == 6 and disguised.get_data() != art.get_region(Rect2i(0, 0, 32, 32)).get_data(),
					"the rendering row switches from the creature to a distinct chest")
				_check(idle.size.x <= 19 and idle.size.y <= 14 and disguised.get_used_rect().end.y == 26,
					"the chest is visibly smaller than a Knight and retains its ground anchor")
			if puffcap_shots:
				var profile := atlas.get_image().get_region(Rect2i(0, 0, 32, 32)).get_used_rect()
				_check(profile.size.x <= 20 and profile.size.y <= 19 and profile.end.y <= 27,
					"readable compact footprint at native scale")
			if form.ends_with("_ooze") and not baseline:
				var idle: Rect2i = atlas.get_image().get_region(Rect2i(0, 0, 32, 32)).get_used_rect()
				_check(idle.size.x <= 22 and idle.size.y <= 16 and idle.end.y == 26,
					form + " fits inside its compact native silhouette and stays grounded")
		var foe := -1
		var went_idle := false
		var went_moving := false
		var first_step := -1
		var used_disguise := false
		var poses := {}
		var attacked := false
		var hurt := false
		var first_cast := -1
		var first_counter := -1
		var splash_cels := {}
		var beneficiary_spawned := false
		var ooze_frames := {}
		var attack_frame := -1
		var hurt_frame := -1
		var checked_recoil := false
		var stitch_site := -1
		var echo_beneficiary := -1
		for frame in (650 if crystal_shots or echo_shots else (510 if lantern_shots or salamander_shots else 396)):
			if frame == 39:
				foe = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(4, 0))
				if not form.is_empty() and foe >= 0:
					sp.state.phase = "wave"  # the sandbox intentionally suppresses automatic abilities
					sp.creatures.assign(uid, sp.state.grid.heart_room)
					# Keep the sparring partner alive through the fresh summon
					# cooldown, without triggering or resetting the ability by hand.
					sp.state.units[foe]["atk"] = 1.0
					if lantern_shots:
						sp.state.units[foe]["pos"][0] += 0.45
						sp.state.units[foe]["cd"] = 8.0
					sp.state.units[foe]["hp"] = 200.0
					sp.state.units[foe]["max_hp"] = 200.0
					if form == "form.storm_ooze":
						var rear: int = sp.creatures.spawn_enemy("enemy.knight", lane + Vector2i(4, -1))
						if rear >= 0:
							sp.state.units[rear]["atk"] = 1.0
			if form in ["form.rampart_golem", "form.bastion_ooze", "form.spore_ooze", "form.shade_ooze", "form.grave_captain"] and foe >= 0 and not beneficiary_spawned:
				var guard: Dictionary = sp.state.units.get(uid, {})
				var invader: Dictionary = sp.state.units.get(foe, {})
				if not guard.is_empty() and not invader.is_empty() and float(guard["skill_cd"]) <= 0.06:
					var gx := roundi(float(guard["pos"][0]))
					var gy := roundi(float(guard["pos"][1]))
					var side := Vector2i(gx, gy - 1)
					if not sp.state.grid.walkable(side):
						side = Vector2i(gx, gy)
					var ally: int = sp.creatures.spawn_creature("species.bone_crawler" if form == "form.shade_ooze" else "species.blood_tick", side)
					beneficiary_spawned = ally >= 0
					if beneficiary_spawned:
						sp.creatures.assign(ally, sp.state.grid.heart_room)
						if form == "form.spore_ooze":
							sp.state.units[ally]["hp"] = 16.0
						elif form == "form.shade_ooze":
							# The tank takes the enemy's attention; Shade still casts on its own.
							sp.creatures.hurt(ally, foe, 1.0, "Sparring distraction")
							invader["target_kind"] = "unit"
							invader["target"] = ally
			if form == "form.drydock_sentinel" and foe >= 0 and attacked and not beneficiary_spawned:
				var guard: Dictionary = sp.state.units.get(uid, {})
				if not guard.is_empty() and float(guard["skill_cd"]) <= 0.1:
					var here: Vector2i = sp.creatures.cell_of(guard)
					var added := 0
					for delta in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						var rival: int = sp.creatures.spawn_enemy("enemy.knight", here + delta)
						if rival < 0:
							continue
						sp.state.units[rival]["atk"] = 1.0
						sp.state.units[rival]["aggro"] = uid
						sp.state.units[rival]["aggro_t"] = 2.0
						sp.creatures._set_target(sp.state.units[rival], uid, "unit", "engage")
						added += 1
						if added == 2:
							break
					beneficiary_spawned = added > 0
			if reaper_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var reaper: Dictionary = sp.state.units.get(uid, {})
				var rival: Dictionary = sp.state.units.get(foe, {})
				if not reaper.is_empty() and not rival.is_empty() and float(reaper["skill_cd"]) <= 0.06:
					if form == "form.cairn_harvester":
						reaper["hp"] = minf(float(reaper["hp"]), 54.0)
						reaper["cd"] = 0.3  # stage a wounded enemy between ordinary swings
						var caster_at: Vector2 = sp.creatures.pos_of(reaper)
						var enemy_at: Vector2 = sp.creatures.pos_of(rival)
						var near := enemy_at.move_toward(caster_at, maxf(0.0, enemy_at.distance_to(caster_at) - 1.1))
						rival["pos"] = [near.x, near.y]
						rival["path"] = []
						rival["hp"] = minf(float(rival["hp"]), 15.0)
						beneficiary_spawned = true
					else:
						var cell: Vector2i = sp.creatures.cell_of(reaper)
						for offset in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
							var spot: Vector2i = cell + offset
							if not sp.creatures._clear_skill_line(sp.creatures.pos_of(reaper), Vector2(spot), true):
								continue
							if not sp.creatures.in_my_hall(reaper, {"pos": [spot.x, spot.y]}):
								continue
							var extra: int = sp.creatures.spawn_enemy("enemy.knight", spot)
							if extra >= 0:
								sp.state.units[extra]["speed"] = 0.0
								sp.creatures._set_target(reaper, extra, "unit", "engage")
								beneficiary_spawned = true
								break
			if skull_shots and foe >= 0 and frame > 105 and attacked and not beneficiary_spawned:
				var skull: Dictionary = sp.state.units.get(uid, {})
				if not skull.is_empty() and float(skull["skill_cd"]) <= 0.19:
					beneficiary_spawned = _stage_skull_attackers(sp, skull, form == "form.ivory_lookout")
			if ren_shots and foe >= 0 and attacked and not beneficiary_spawned and frame >= attack_frame + 28:
				var ren: Dictionary = sp.state.units.get(uid, {})
				var knight: Dictionary = sp.state.units.get(foe, {})
				if not ren.is_empty() and not knight.is_empty():
					if index == 0:
						var near_cell: Vector2i = sp.creatures.cell_of(ren)
						for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
							var tile: Vector2i = near_cell + Vector2i(d)
							if not sp.creatures._clear_skill_line(sp.creatures.pos_of(ren), Vector2(tile), true) \
									or not sp.creatures._clear_skill_line(Vector2(tile), sp.creatures.pos_of(knight), true):
								continue
							echo_beneficiary = sp.creatures.spawn_creature("species.bone_crawler", tile)
							if echo_beneficiary < 0:
								continue
							var ally: Dictionary = sp.state.units[echo_beneficiary]
							ally["hp"] = 20.0
							knight["cd"] = 0.6
							sp.creatures._set_target(knight, echo_beneficiary, "unit", "engage")
							break
					else:
						echo_beneficiary = foe
					if echo_beneficiary >= 0:
						_check(sp.creatures.zero_storm(), "Ren's manual Q activated the chosen art")
						beneficiary_spawned = true
			if echo_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var echo: Dictionary = sp.state.units.get(uid, {})
				var front: Dictionary = sp.state.units.get(foe, {})
				if not echo.is_empty() and not front.is_empty() and float(echo["skill_cd"]) <= 0.045:
					var here: Vector2i = sp.creatures.cell_of(echo)
					var origin: Vector2 = sp.creatures.pos_of(echo)
					for offset in [Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT]:
						var near_cell: Vector2i = here + offset
						var far_cell: Vector2i = here + offset * 2
						if not sp.creatures._clear_skill_line(origin, Vector2(near_cell if index == 0 else far_cell), true):
							continue
						if not sp.creatures.in_my_hall(echo, {"pos": [far_cell.x, far_cell.y]}):
							continue
						if index == 0:
							echo_beneficiary = sp.creatures.spawn_creature("species.bone_crawler", near_cell)
							if echo_beneficiary < 0:
								continue
							var ally: Dictionary = sp.state.units[echo_beneficiary]
							ally["hp"] = 4.0
							ally["speed"] = 0.0
							sp.creatures.assign(echo_beneficiary, int(echo["hall"]))
							sp.creatures._set_target(ally, -1, "", "retreat")
							# Simulate a lull before the threatened ally passes its cover.
							echo["hide_t"] = sp.creatures.ai("rehide_time")
						else:
							echo_beneficiary = sp.creatures.spawn_enemy("enemy.knight", far_cell)
							if echo_beneficiary < 0:
								continue
							var rear_at := origin.lerp(Vector2(far_cell), 0.98)
							var near_at := origin.lerp(rear_at, 0.5)
							sp.state.units[echo_beneficiary]["pos"] = [rear_at.x, rear_at.y]
							sp.state.units[echo_beneficiary]["speed"] = 0.0
							front["pos"] = [near_at.x, near_at.y]
							front["speed"] = 0.0
							echo["cd"] = 0.4
							sp.creatures._set_target(echo, foe, "unit", "engage")
						beneficiary_spawned = true
						break
			if crystal_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var guard: Dictionary = sp.state.units.get(uid, {})
				var knight: Dictionary = sp.state.units.get(foe, {})
				if not guard.is_empty() and not knight.is_empty() and float(guard["skill_cd"]) <= 0.04:
					if index == 0:
						var here: Vector2i = sp.creatures.cell_of(guard)
						for offset in [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(0, -1), Vector2i(0, 1)]:
							var spot: Vector2i = here + Vector2i(offset)
							if not sp.state.grid.walkable(spot) or not sp.creatures._clear_skill_line(sp.creatures.pos_of(guard), Vector2(spot)):
								continue
							sp.state.phase = "sandbox"
							stitch_site = sp.organs.place("organ.stomach", spot)
							sp.state.phase = "wave"
							if stitch_site >= 0:
								sp.state.units[foe]["cd"] = 0.4
								sp.state.organs[stitch_site]["hp"] = 30.0
								sp.creatures._set_target(knight, stitch_site, "organ", "engage")
								beneficiary_spawned = true
								break
					elif sp.creatures.pos_of(guard).distance_to(sp.creatures.pos_of(knight)) <= 1.60:
						knight["slow_t"] = 1.75
						beneficiary_spawned = true
			if salamander_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var sal: Dictionary = sp.state.units.get(uid, {})
				if not sal.is_empty() and float(sal["skill_cd"]) <= 0.04:
					var here: Vector2i = sp.creatures.cell_of(sal)
					if index == 0:
						sal["hp"] = minf(float(sal["hp"]), 34.0)
						sp.state.grid.fire[sp.state.grid.idx(here)] = 6.0
						beneficiary_spawned = true
					else:
						for offset in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
							var spot: Vector2i = here + Vector2i(offset)
							if not sp.creatures._clear_skill_line(sp.creatures.pos_of(sal), Vector2(spot), true) or not sp.creatures.in_my_hall(sal, {"pos": [spot.x, spot.y]}):
								continue
							var siege: int = sp.creatures.spawn_enemy("enemy.knight", spot)
							if siege >= 0:
								var rival: Dictionary = sp.state.units[siege]
								rival["speed"] = 0.0
								sp.creatures._set_target(rival, sp.organs.heart_uid(), "organ", "engage")
								sp.creatures._set_target(sal, siege, "unit", "engage")
								beneficiary_spawned = true
								break
			if lantern_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var emitter: Dictionary = sp.state.units.get(uid, {})
				var knight: Dictionary = sp.state.units.get(foe, {})
				if not emitter.is_empty() and not knight.is_empty() and float(emitter["skill_cd"]) <= 0.07:
					if index == 0:
						sp.creatures._set_target(knight, uid, "unit", "engage")
						beneficiary_spawned = sp.creatures.pos_of(knight).distance_to(sp.creatures.pos_of(emitter)) <= 2.35
					else:
						var here: Vector2i = sp.creatures.cell_of(knight)
						var partner: int = sp.creatures.spawn_creature("species.bone_crawler", here)
						if partner >= 0:
							sp.creatures.assign(partner, sp.state.grid.heart_room)
							sp.creatures._set_target(sp.state.units[partner], foe, "unit", "engage")
							beneficiary_spawned = true
			if puffcap_shots and foe >= 0 and attacked and not beneficiary_spawned:
				var fungus: Dictionary = sp.state.units.get(uid, {})
				var rival: Dictionary = sp.state.units.get(foe, {})
				if not fungus.is_empty() and not rival.is_empty() and float(fungus["skill_cd"]) <= 0.06:
					var here: Vector2i = sp.creatures.cell_of(fungus)
					if index == 0:
						var injured: int = sp.creatures.spawn_creature("species.blood_tick", here)
						if injured >= 0:
							sp.creatures.assign(injured, sp.state.grid.heart_room)
							sp.state.units[injured]["hp"] = 4.0
							sp.state.units[injured]["infect_t"] = 2.0
							beneficiary_spawned = true
					else:
						var enemy_at: Vector2i = sp.creatures.cell_of(rival)
						if sp.creatures.pos_of(fungus).distance_to(sp.creatures.pos_of(rival)) <= 2.0:
							var second: int = sp.creatures.spawn_enemy("enemy.knight", enemy_at)
							if second >= 0:
								sp.state.units[second]["atk"] = 1.0
								sp.state.units[second]["speed"] = 0.0
								beneficiary_spawned = true
			if wisp_shots and foe >= 0 and frame > 105 and attacked and not beneficiary_spawned:
				var wisp: Dictionary = sp.state.units.get(uid, {})
				if not wisp.is_empty() and float(wisp["skill_cd"]) <= 0.08:
					var here: Vector2i = sp.creatures.cell_of(wisp)
					var ally: int = sp.creatures.spawn_creature("species.blood_tick", here)
					beneficiary_spawned = ally >= 0
					if beneficiary_spawned:
						sp.creatures.assign(ally, sp.state.grid.heart_room)
						if form == "form.vigil_wisp":
							sp.state.units[ally]["hp"] = 2.0
						else:
							sp.state.units[ally]["slow_t"] = 2.0
			if form == "form.gilt_decoy" and foe >= 0 and not beneficiary_spawned:
				var chest: Dictionary = sp.state.units.get(uid, {})
				var rival: Dictionary = sp.state.units.get(foe, {})
				if not chest.is_empty() and not rival.is_empty() and float(chest["skill_cd"]) <= 0.11 \
						and sp.creatures.pos_of(chest).distance_to(sp.creatures.pos_of(rival)) <= 2.0:
					sp.creatures._set_target(rival, sp.organs.heart_uid(), "organ", "engage")
					beneficiary_spawned = true  # the invader commits to the Core instead of the chest
			await get_tree().process_frame
			var u: Dictionary = sp.state.units.get(uid, {})
			if mimic_shots and frame < 39 and not u.is_empty():
				used_disguise = used_disguise or view.catacomb_pose(u) == "disguise"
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
			if not form.is_empty() and view._role_beats.has(uid) and first_cast < 0:
				first_cast = frame
				if ren_shots:
					var beat: Dictionary = view._role_beats[uid]
					var expected := "ren_guard" if index == 0 else "ren_sentence"
					_check(str(beat["kind"]) == expected and float(u["storm_cd"]) > 0.0, "native action uses Ren's actual manual cooldown")
					if index == 0:
						_check(float(sp.state.units[echo_beneficiary].get("rampart_hp", 0.0)) == 18.0, "the fighting ally actually received Ren's barrier")
				if echo_shots:
					var beat: Dictionary = view._role_beats[uid]
					var expected := "echo_courier" if index == 0 else "echo_rank"
					_check(str(beat["kind"]) == expected, "activated the correct Echo skill")
					var other: Dictionary = sp.state.units.get(echo_beneficiary, {})
					if index == 0:
						_check(float(other.get("echo_passage_t", 0.0)) > 0.0 and not bool(u["hidden"]), "the real cast helped a retreat and spent concealment")
					else:
						_check(beat["arc_points"].size() == 1 and float(other["hp"]) < float(other["max_hp"]), "the real cast hit through the front Knight")
				if crystal_shots:
					var beat: Dictionary = view._role_beats[uid]
					var expected := "crystal_stitch" if index == 0 else "crystal_shatter"
					_check(str(beat["kind"]) == expected, "activated the correct crystal skill")
					if index == 0:
						_check(stitch_site >= 0 and float(sp.state.organs[stitch_site]["hp"]) >= 47.9, "building gained 18 HP in the real fight")
					else:
						_check(float(sp.state.units[foe]["slow_t"]) == 0.0, "real frost impact consumed slow")
				if salamander_shots:
					var beat: Dictionary = view._role_beats[uid]
					var expected := "sal_quench" if index == 0 else "sal_dart"
					_check(str(beat["kind"]) == expected, "activated the correct Salamander skill")
					if index == 0:
						_check(not sp.state.grid.on_fire(Vector2i(beat["at"])), "the floor was actually quenched")
					else:
						_check(Vector2(beat["at"]).distance_to(Vector2(beat["from"])) > sp.creatures.reach(u), "actual dart shot beyond bite range")
				if lantern_shots:
					var beat: Dictionary = view._role_beats[uid]
					var expected := "lamp_shutter" if index == 0 else "lamp_crossfire"
					_check(str(beat["kind"]) == expected, "activated the correct lantern form during combat")
					if index == 0:
						_check(float(u.get("lamp_shutter_t", 0.0)) > 0.0, "shutter is protecting right now")
					else:
						_check(beat["arc_points"].size() == 1, "crossfire required a genuine supporting attacker")
				if puffcap_shots:
					var beat: Dictionary = view._role_beats[uid]
					_check(str(beat["kind"]) == ("puff_clear" if index == 0 else "puff_bloom"), "expected automatic spore technique")
					_check(beat["arc_points"].size() == (1 if index == 0 else 2), "effects mark precisely the affected units")
				if thrall_shots:
					var beat: Dictionary = view._role_beats[uid]
					var kind := str(beat["kind"])
					_check(kind == ("thrall_anchor" if index == 0 else "thrall_flood"), "automatic cast selected its own technique")
					if index == 0:
						_check(sp.creatures._move_speed(u) == 0.0, "dry stance engaged during the fight")
					else:
						_check(beat["arc_points"].size() >= 1, "water effect marks an actual submerged foe")
				if reaper_shots:
					var beat: Dictionary = view._role_beats[uid]
					var kind := str(beat["kind"])
					_check(kind == ("reaper_gather" if index == 0 else "reaper_hook"), "automatic cast selected its own technique")
					if index == 0:
						_check(not sp.state.units.has(foe) and float(u["hp"]) >= 60.0, "the finishing blow restored the Reaper")
					else:
						var pulled: PackedVector2Array = beat["arc_points"]
						var shift := pulled[0].distance_to(beat["at"]) if pulled.size() == 1 else 0.0
						_check(shift > 0.0 and shift <= 0.901, "hook records both ends of a real pull within its limit")
				if skull_shots:
					var beat: Dictionary = view._role_beats[uid]
					var kind := str(beat["kind"])
					_check(kind == ("skull_far_toll" if index == 0 else "skull_break_press"), "automatic cast selected its own technique")
					if index == 1:
						_check(beat["arc_points"].size() >= 2, "bell drew only around the actual attackers")
				if wisp_shots:
					var beat: Dictionary = view._role_beats[uid]
					var kind := str(beat["kind"])
					_check(kind == ("wisp_vigil" if index == 0 else "wisp_clear"), "cast uses the intended painted skill")
					if index == 1:
						_check(beat["arc_points"].size() == 1, "effect marks only the ally whose slow was removed")
				if form == "form.storm_ooze":
					_check(view._role_beats[uid]["arc_points"].size() >= 3, "the rendered arc includes the first jump")
				if form == "form.corrosive_ooze":
					_check(float(sp.state.units.get(foe, {}).get("corrosion_t", 0.0)) > 0.0, "the rendered target is corroded")
			if form == "form.crypt_duelist" and first_counter < 0 and str(view._role_beats.get(uid, {}).get("kind", "")) == "crypt_counter":
				first_counter = frame
			var still := ""
			if not painted_skill.is_empty() and first_cast >= 0 and frame < first_cast + 40:
				var beat: Dictionary = view._role_beats.get(uid, {})
				if not beat.is_empty() and str(beat.get("kind")) == painted_skill:
					var age: float = (view.t - float(beat["t0"])) / AlliedArt.LENGTH
					var cel := AlliedArt.mineral_hop_cel(age, 0) if painted_skill == "storm_arc" else AlliedArt.painted_cel(painted_skill, age)
					if cel >= 0:
						splash_cels[cel] = true
			if keyframes and index < 2:
				if frame == 37 and action.is_empty() and not walking:
					still = "idle"
				elif walking and not poses.has("move") and frame >= first_step + 5:
					still = "move"
				elif frame == attack_frame + 8 and action == "attack":
					still = "attack"
				if first_cast >= 0 and frame == first_cast + (5 if mimic_shots else 9):
					still = "cast"
				if first_counter >= 0 and frame == first_counter + 6:
					still = "counter"
				if not still.is_empty():
					poses[still] = true
			var painted_clip := not painted_skill.is_empty() and first_cast >= 0 and frame <= first_cast + 53
			var capture_frame := (not still.is_empty()) if keyframes else (painted_clip and frame % 2 == 0 if not painted_skill.is_empty() else frame % 3 == 0)
			if not capture.is_empty() and capture_frame:
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				var bounds := image.get_size()
				var size := (Vector2i(144, 96) if native_scale else Vector2i(480, 320))
				var crop := image.get_region(Rect2i((bounds - size) / 2, size))
				var label: String = form.trim_prefix("form.").get_slice("_", 0) if not form.is_empty() else ["golem", "slime"][mini(index, 1)]
				var file := "%s-%s.png" % [label, still] if keyframes else "%d-%03d.png" % [index, frame if not painted_skill.is_empty() else frame / 3]
				if crop.save_png(capture.path_join(file)) != OK:
					_check(false, "wrote comparison frame")
					break
		if not painted_skill.is_empty():
			_check(splash_cels.size() == 8, "the live cast plays all eight painted cels")
		if mimic_shots:
			_check(used_disguise, "the real hidden state activates the closed chest row")
		_check(uid >= 0 and foe >= 0 and went_idle and went_moving, species + " idles and moves")
		_check(attacked and hurt, species + " plays a live attack and a separate damage event")
		if keyframes and index < 2:
			_check(poses.has("idle") and poses.has("move") and poses.has("attack"), species + " captured idle, movement and attack from the duel")
		if form == "form.crypt_duelist":
			_check(first_counter >= 0 and (not keyframes or poses.has("counter")), "real incoming hit produced a rendered riposte")
		if not form.is_empty():
			_check(first_cast >= 0 and (not keyframes or poses.has("cast")), form + " cast its real skill during the fight")
		if not baseline and species == "species.blood_tick":
			_check(ooze_frames.has(1) and ooze_frames.has(3), "ooze gathers and pushes with separate frames")
		print("DUEL %s: tick=%d hash=%d attack=%d hurt=%d" % [species, sp.state.tick, sp.state.state_hash(), attack_frame, hurt_frame])
	for node in [camera, view, sp]:
		remove_child(node)
		node.queue_free()


func _stage_skull_attackers(sp, skull: Dictionary, far: bool) -> bool:
	var start: Vector2i = sp.creatures.cell_of(skull)
	var g = sp.state.grid
	if far:
		for offset in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(5, 0), Vector2i(-5, 0),
				Vector2i(4, 1), Vector2i(-4, 1), Vector2i(0, 4), Vector2i(0, -4),
				Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]:
			var spot: Vector2i = start + offset
			var from: Vector2 = sp.creatures.pos_of(skull)
			var dist := from.distance_to(Vector2(spot))
			if not g.walkable(spot) or dist < 4.0 or dist > 5.5 or not sp.creatures._clear_skill_line(from, Vector2(spot)):
				continue
			if not sp.creatures.in_my_hall(skull, {"pos": [spot.x, spot.y]}):
				continue
			var rear: int = sp.creatures.spawn_enemy("enemy.knight", spot)
			if rear >= 0:
				sp.state.units[rear]["speed"] = 0.0
				return true
		return false
	for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var here: Vector2i = start + offset
		if not g.walkable(here) or not sp.creatures.in_my_hall(skull, {"pos": [here.x, here.y]}):
			continue
		var ally: int = sp.creatures.spawn_creature("species.bone_crawler", here)
		if ally < 0:
			continue
		sp.creatures.assign(ally, g.heart_room)
		for j in 2:
			var e: int = sp.creatures.spawn_enemy("enemy.knight", here)
			sp.state.units[e]["atk"] = 1.0
			sp.state.units[e]["aggro"] = ally
			sp.state.units[e]["aggro_t"] = 2.0
			sp.creatures._set_target(sp.state.units[e], ally, "unit", "engage")
		return true
	return false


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
