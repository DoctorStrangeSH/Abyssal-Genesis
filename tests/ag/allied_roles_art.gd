extends "res://tests/ag/late_threats.gd"
## Plays the three real skills and checks their actual anchors and targets.

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Roles = preload("res://scripts/ag/ui/allied_roles_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func _test() -> void:
	Saves.dir = "user://ag_allied_roles_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 6
	campaign.sprouts_rooted = 6
	for f in ["gated", "prologue", "first_steps", "roots_arrive", "mines_arrive", "labs_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated art fixture")
	var schedule := [[Art.REAPER, "biome.roots", 31], [Art.THRALL, "biome.mines", 31], [Art.LANTERN, "biome.labs", 31]]
	for entry in schedule:
		await _open(str(entry[1]), int(entry[2]))
		sp.set_process(false)
		_atlas(str(entry[0]))
		await _skill(str(entry[0]))
		run.queue_free()
		await get_tree().process_frame
	await _open("biome.catacombs", 41839)
	sp.set_process(false)
	await _support_marks()
	run.queue_free()
	await get_tree().process_frame
	for biome in ["biome.catacombs", "biome.mines"]:
		await _open(biome, 41839)
		sp.set_process(false)
		await _clustered_damage_tags(biome.get_slice(".", 1))
		await _saturated_damage_tags(biome.get_slice(".", 1))
		run.queue_free()
		await get_tree().process_frame
	print("ALLIED ROLES ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _atlas(id: String) -> void:
	var tx: Texture2D = run.view.tex(id + ".atlas")
	_check(Kit.tex(id) != null and Kit.tex(id) == run.view.tex(id), "same portrait in archive, roster and field: " + id)
	_check(tx != null, "original atlas: " + id)
	if tx == null:
		return
	var pixels := tx.get_image()
	var size_px := int(Art.clip(id).get("size", 32))
	for st in Art.clip(id)["states"]:
		var frames := {}
		var complete := true
		for i in int(Art.clip(id)["states"][st]["frames"]):
			var patch := pixels.get_region(Rect2i(i * size_px, int(Art.ATLAS_ROWS[st]) * size_px, size_px, size_px))
			complete = complete and patch.get_used_rect().has_area()
			frames[hash(patch.get_data())] = true
		_check(complete and frames.size() > 1, "%s has moving frames: %s" % [id, st])


func _skill(id: String) -> void:
	var heart: int = sp.organs.heart_uid()
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(heart))
	if stand.is_empty():
		_check(false, "walkable fixture")
		return
	var at: Vector2i = stand[0]
	var aside := at + Vector2i(-1, -1)
	if id != Art.THRALL and sp.state.grid.walkable(aside):
		at = aside
	if id == Art.THRALL:
		var g = sp.state.grid
		var waters: Array[Vector2i] = []
		for i in g.tissue.size():
			var c := Vector2i(i % g.w, i / g.w)
			if g.tissue[i] == Grid.T_WATER and g.walkable(c):
				waters.append(c)
		waters.sort_custom(func(a, b): return a.distance_squared_to(at) < b.distance_squared_to(at))
		if not waters.is_empty():
			at = waters[0]
		_check(g.tissue_at(at) == Grid.T_WATER and bool(Defs.SPECIES[id]["wades"]), "Thrall is standing in real water")
	var a: int = sp.creatures.spawn_creature(id, at)
	var foes: Array[int] = []
	for i in 3:
		foes.append(sp.creatures.spawn_enemy("enemy.knight", at))
	_check(a >= 0 and not foes.has(-1), "real allied creature and three enemies")
	if a < 0 or foes.has(-1):
		return
	var u: Dictionary = sp.state.units[a]
	var reach := 1.0 if id == Art.REAPER else (1.3 if id == Art.THRALL else 3.2)
	var placements := [Vector2(reach, 0), Vector2(reach, 1.0), Vector2(reach, 2.8)]
	if id == Art.REAPER:
		placements = [Vector2(1.0, 0), Vector2(0, 1.4), Vector2(-2.2, 0)]
	var old_hp: Array[float] = []
	for i in 3:
		var target = sp.state.units[foes[i]]
		var p := Vector2(at) + Vector2(placements[i])
		target["pos"] = [p.x, p.y]
		old_hp.append(float(target["hp"]))
	var skill: Dictionary = Defs.SKILLS[id]
	u["target_kind"] = "unit"
	u["target"] = foes[0]
	u["skill_cd"] = 0.0
	_focus(at + Vector2i(1, 0))
	await get_tree().process_frame
	_check(sp.creatures.use_skill(u), "the real skill fires: " + str(skill["kind"]))
	var beat: Dictionary = run.view._role_beats.get(a, {})
	var exact: Vector2 = Vector2(at) if id == Art.REAPER else sp.creatures.pos_of(sp.state.units[foes[0]])
	_check(beat.get("at") == exact and beat.get("from") == Vector2(at)
		and beat.get("kind") == skill["kind"] and beat.get("radius") == skill["radius"],
		"effect uses the ability's resolved center and exact radius")
	for i in 3:
		var enemy = sp.state.units[foes[i]]
		var hit := i < 2
		if id == Art.REAPER:
			_check((float(enemy["hp"]) < old_hp[i]) == hit, "Harvest damage only in reach: %d" % i)
		else:
			_check((float(enemy.get("stun_t", 0.0)) > 0.0) == hit, "stun only in the actual radius: %d" % i)
			_check((float(enemy["hp"]) < old_hp[i]) == (hit and id == Art.THRALL), "Shock damages; Flash only stuns: %d" % i)
	var before: int = sp.state.state_hash()
	await _shot(str(skill["kind"]))
	_check(before == sp.state.state_hash(), "visual frames do not change simulation")
	var last: Dictionary = run.view._role_beats.duplicate(true)
	_check(not sp.creatures.use_skill(u) and run.view._role_beats == last, "cooldown creates no false cast")
	run.view._process(Roles.LENGTH)
	_check(run.view._role_beats.is_empty(), "the impact and pose expire")
	if id == Art.THRALL:
		sp.state.units[foes[0]]["hp"] = 1.0
		u["skill_cd"] = 0.0
		_check(sp.creatures.use_skill(u) and not sp.state.units.has(foes[0])
			and run.view._role_beats.get(a, {}).get("at") == exact,
			"Shock keeps the real impact anchor even when the primary target dies")


func _focus(at: Vector2i) -> void:
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = run.view.cell_center(at) + Vector2(24, -23)


func _shot(suffix: String) -> void:
	run.banner_t = 0.0
	run.banner.hide()
	run.whisper_label.hide()
	run.view.flash.clear()
	run.view.ritual_motion.beats.clear()
	for i in 6:
		await get_tree().process_frame
	if screenshot_prefix.is_empty() or DisplayServer.get_name() == "headless":
		return
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(screenshot_prefix + "-" + suffix + ".png") == OK, "actual Godot frame: " + suffix)


func _support_marks() -> void:
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var wisp: int = sp.creatures.spawn_creature("species.lymphatic", at)
	var crystal: int = sp.creatures.spawn_creature("species.crystal_guard", at)
	var fighter: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var ally: Dictionary = sp.state.units[fighter]
	var healer: Dictionary = sp.state.units[wisp]
	var guard: Dictionary = sp.state.units[crystal]
	ally["pos"] = [float(at.x) + 1.0, float(at.y) + 1.0]
	guard["pos"] = [float(at.x) + 2.0, float(at.y) + 1.0]
	sp.state.wave_report = {"wave": sp.state.wave}
	run.cam.zoom = Vector2.ONE
	run.cam.position = run.view.cell_center(at)
	var view = run.view
	var tempo: float = view.SUPPORT_MARK_TIME
	sp.creatures._heal_with_credit(healer, ally, 18.0)
	_check(view._support_beats.is_empty(), "full health does not flash a healing mark")
	ally["hp"] = 20.0
	guard["skill_cd"] = 0.0
	_check(sp.creatures.use_skill(guard), "Crystal Ward really casts beside the injured ally")
	_check(float(ally["shield"]) > 0.0 and view._support_beats.get(fighter, {}).has("support_ward")
		and not view._support_beats.get(fighter, {}).has("support_mend"),
		"actual shielding is marked without disguising it as healing")
	view._process(tempo + 0.01)
	guard["skill_cd"] = 0.0
	_check(sp.creatures.use_skill(guard) and view._support_beats.is_empty(),
		"an already stronger barrier produces no false mark")
	ally["shield"] = 0.0
	guard["skill_cd"] = 0.0
	_check(sp.creatures.use_skill(guard), "the first real barrier can be applied again")
	healer["skill_cd"] = 0.0
	_check(sp.creatures.use_skill(healer), "the Wisp really heals the wounded ally")
	var marks: Dictionary = view._support_beats.get(fighter, {})
	_check(float(ally["hp"]) > 20.0 and marks.has("support_mend") and marks.has("support_ward"),
		"one ally shows two distinct marks after actual HP and shield gains")
	_check(not view.floaters.any(func(f): return f["text"] in [Loc.t("Soul Mend"), Loc.t("Crystal Ward")]),
		"base support marks replace competing cast-name labels")
	var first: float = marks["support_mend"]
	view._process(0.10)
	sp.creatures._heal_with_credit(healer, ally, 0.5)
	_check(view._support_beats[fighter]["support_mend"] == first, "small repeated heals do not restart the mark")
	var before: int = sp.state.state_hash()
	await _shot("support-1x")
	_check(run.cam.zoom == Vector2.ONE and sp.state.state_hash() == before, "the native-scale render does not change combat")
	view._process(tempo + 0.01)
	_check(view._support_beats.is_empty(), "marks expire; they do not clutter the battle")


func _clustered_damage_tags(biome: String) -> void:
	var stand: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var a: int = sp.creatures.spawn_creature("species.bone_crawler", stand)
	var b: int = sp.creatures.spawn_creature("species.bone_crawler", stand)
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", stand)
	var heart: int = sp.organs.heart_uid()
	sp.state.units[b]["pos"] = [stand.x + 0.35, stand.y + 0.15]
	sp.state.units[foe]["pos"] = [stand.x + 1.15, stand.y + 0.60]
	run.cam.zoom = Vector2.ONE
	run.cam.position = run.view.cell_center(stand)
	var v = run.view
	var unit: Dictionary = sp.state.units[a]
	var hp0 := float(unit["hp"])
	unit["shield"] = 5.0
	sp.creatures.hurt(foe, a, 5.0, "test shield")
	_check(float(unit["hp"]) == hp0 and not v.flash.has(a) and v.floaters.is_empty(),
		"fully absorbed impact has no damage label or false hurt flash")
	for hit in [2.4, 3.2, 4.4]:
		sp.creatures.hurt(foe, a, hit, "test ordinary strike")
	_check(is_equal_approx(hp0 - float(unit["hp"]), 10.0) and v.floaters.size() == 1
		and v.floaters[0].get("text") == "10", "three real hits sum before rounding with one tag")
	sp.creatures.hurt(foe, b, 7.0, "test nearby strike")
	sp.organs.damage(heart, 24.0, "physical", "enemy.knight")
	var font := Kit.pixel_font()
	var tags: Array = v.floaters.filter(func(f): return f.has("damage_uid"))
	_check(tags.size() == 3 and tags.any(func(f): return f["damage_uid"] == heart and f["big"]),
		"neighbor and heavy Core hit remain distinct")
	var overlap := false
	for i in tags.size():
		var rect: Rect2 = v._damage_rect(font, tags[i])
		for j in range(i):
			overlap = overlap or rect.intersects(v._damage_rect(font, tags[j]))
	_check(not overlap, "actual compact damage plaques do not overlap at native scale (%s)" % biome)
	await _shot("damage-1x-" + biome)
	sp.creatures.hurt(foe, a, 22.0, "test heavy strike")
	_check(v.floaters.any(func(f): return f.get("damage_uid") == a and f["big"] and f["text"] == "22"),
		"an individual heavy hit replaces the ordinary total instead of being hidden")
	v._process(v.DAMAGE_FLOATER_TIME + 0.01)
	_check(not v.floaters.any(func(f): return f.has("damage_uid")), "short-lived damage notices clear")


func _saturated_damage_tags(biome: String) -> void:
	var cell: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var view = run.view
	var suspects: Array[int] = []
	for i in 14:
		var uid: int = sp.creatures.spawn_creature("species.bone_crawler", cell)
		sp.state.units[uid]["pos"] = [cell.x, cell.y]
		view.add_fx("unit_hit", uid, 6.0)
		suspects.append(uid)
	var target: int = sp.creatures.spawn_creature("species.bone_crawler", cell)
	sp.state.units[target]["pos"] = [cell.x, cell.y]
	view.add_fx("unit_hit", target, 32.0)
	var tags: Array = view.floaters.filter(func(f): return f.has("damage_uid"))
	var font := Kit.pixel_font()
	var overlap := false
	for i in tags.size():
		var rect: Rect2 = view._damage_rect(font, tags[i])
		for j in range(i):
			overlap = overlap or rect.intersects(view._damage_rect(font, tags[j]))
	_check(tags.size() < suspects.size() and tags.size() > 1 and not overlap,
		"overcrowded lane skips unreadable minor labels (%s)" % biome)
	_check(tags.any(func(f): return f["damage_uid"] == target and f["text"] == "32" and f["big"]),
		"major hit stays readable even when its neighbours fill the lanes (%s)" % biome)
	await _shot("damage-dense-1x-" + biome)
	view._process(view.DAMAGE_FLOATER_TIME + 0.01)
