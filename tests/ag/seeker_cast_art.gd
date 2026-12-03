extends "res://tests/ag/late_threats.gd"
## Plays the real loot, surrender and song rules under the original PNGs.

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Seek = preload("res://scripts/ag/ui/seeker_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func _test() -> void:
	Saves.dir = "user://ag_seeker_cast_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 6
	campaign.sprouts_rooted = 6
	for f in ["gated", "prologue", "first_steps", "roots_arrive", "crystal_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated art fixture")
	await _open("biome.roots", 31)
	sp.set_process(false)
	for id in [Art.SEEKER, Art.BRANN, Art.ZEALOT]:
		_atlas(id)
	await _seekers()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.crystal", 7)
	sp.set_process(false)
	await _zealot()
	print("SEEKER CAST ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _atlas(id: String) -> void:
	var tx: Texture2D = run.view.tex(id + ".atlas")
	_check(Kit.tex(id) != null and Kit.tex(id) == run.view.tex(id), "same portrait in archive and field: " + id)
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


func _seekers() -> void:
	var heart: int = sp.organs.heart_uid()
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(heart))
	_check(stand.size() >= 2, "room for the original Seekers")
	if stand.size() < 2:
		return
	var a: int = sp.creatures.spawn_enemy(Art.SEEKER, stand[0])
	var b: int = sp.creatures.spawn_enemy(Art.BRANN, stand.back())
	_check(a >= 0 and b >= 0, "spawned the actual Seeker and captain")
	if a < 0 or b < 0:
		return
	var thief: Dictionary = sp.state.units[a]
	var captain: Dictionary = sp.state.units[b]
	_check(Seek.cargo(thief) == 0.0 and Seek.cargo(captain) == 0.0, "no bag markers before the steal")
	var stock: float = sp.economy.amount("resource.biomass")
	sp.creatures._strike_organ(thief, heart)
	_check(Seek.cargo(thief) == 25.0 and thief["state"] == "flee"
		and is_equal_approx(stock - float(sp.economy.amount("resource.biomass")), Seek.cargo(thief)),
		"real theft starts the flee state and marks exactly what was stolen")
	_check(_saved_field(a, "loot") == Seek.cargo(thief), "the bag and amount can be restored from an old save")
	_focus(sp.creatures.cell_of(thief))
	await _shot("01-cargo")
	sp.creatures.hurt(-1, a, 999.0, "Fixture")
	_check(not sp.state.units.has(a) and is_equal_approx(float(sp.economy.amount("resource.biomass")), stock),
		"intercepting the carrier returns the exact resource")
	sp.creatures._strike_organ(captain, heart)
	_check(Seek.cargo(captain) == 40.0, "Brann uses the same visual bag with his own real amount")
	await get_tree().process_frame
	var bodies: int = sp.state.bodies.size()
	sp.creatures.hurt(-1, b, float(captain["max_hp"]) * 0.70, "Fixture")
	_check(not sp.state.units.has(b) and run.view._brann_bows.size() == 1 and sp.state.bodies.size() == bodies,
		"actual surrender captures the bow, not a corpse")
	_check((sp.state.story["queue"] as Array).has("scene.brann") and is_equal_approx(float(sp.economy.amount("resource.biomass")), stock),
		"the existing story choice and resource return both remain intact")
	_focus(stand.back())
	await _shot("02-surrender", 25)
	run.view._process(Seek.YIELD_TIME)
	_check(run.view._brann_bows.is_empty(), "the cosmetic bow expires")


func _zealot() -> void:
	var crystals: Array = sp.resonance.crystals()
	_check(not crystals.is_empty(), "real singing crystal in generated cave")
	if crystals.is_empty():
		return
	var c: Vector2i = crystals[0]
	var points: Array[Vector2i] = []
	for x in range(-2, 3):
		for y in range(-2, 3):
			var at := c + Vector2i(x, y)
			if sp.state.grid.walkable(at):
				points.append(at)
	_check(points.size() >= 2, "room for two invaders in the song")
	if points.size() < 2:
		return
	var z: int = sp.creatures.spawn_enemy(Art.ZEALOT, points[0])
	var n: int = sp.creatures.spawn_enemy("enemy.knight", points.back())
	_check(z >= 0 and n >= 0, "spawned a Fanatic and a knight")
	if z < 0 or n < 0:
		return
	var effects: Dictionary = sp.resonance.sing([c], sp.resonance.k("radius"))
	_check(effects["lulled"] == 1 and float(sp.state.units[z]["stun_t"]) == 0.0 and float(sp.state.units[n]["stun_t"]) > 0.0,
		"the Fanatic with wax earplugs is immune to the song; the knight really sleeps")
	_focus(c)
	await _shot("03-fanatic")


func _focus(at: Vector2i) -> void:
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	run.cam.position = run.view.cell_center(at) + Vector2(24, -23)


func _shot(suffix: String, frames := 4) -> void:
	run.banner_t = 0.0
	run.banner.hide()
	run.whisper_label.hide()
	run.view.flash.clear()
	run.view.floaters.clear()
	for i in frames:
		await get_tree().process_frame
	if screenshot_prefix.is_empty() or DisplayServer.get_name() == "headless":
		return
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(screenshot_prefix + "-" + suffix + ".png") == OK, "actual Godot frame: " + suffix)
