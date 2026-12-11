extends "res://tests/ag/late_threats.gd"
## Real Root verse, exact star radius, shared targeting and actual Sunburst damage.

const Art = preload("res://scripts/ag/ui/obsidian_art.gd")
const Primordial = preload("res://scripts/ag/ui/primordial_art.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")


func _test() -> void:
	Saves.dir = "user://ag_primordial_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 9
	campaign.sprouts_rooted = 9
	for f in ["gated", "prologue", "first_steps", "core_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated Primordial fixture")
	await _open("biome.core", 9010)
	sp.set_process(false)
	run.minimap.set_detail(true)
	run.cam.zoom = Vector2(3.0, 3.0)
	var atlas := load("res://art/ag/obsidian/primordial.atlas.png") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(128, 48) and run.view._pack_set() == "primordial", "original Primordial tiles are selected")
	var tex: Texture2D = run.view.tex(Art.ARCHON + ".atlas")
	_check(Kit.tex(Art.ARCHON) != null and Kit.tex(Art.ARCHON) == run.view.tex(Art.ARCHON), "shared portrait in world and archive")
	if tex == null:
		_check(false, "animated Archon atlas")
		get_tree().quit(1)
		return
	var pixels := tex.get_image()
	for action in Art.clip(Art.ARCHON)["states"]:
		var count := int(Art.clip(Art.ARCHON)["states"][action]["frames"])
		var frames := {}
		for frame in count:
			var patch := pixels.get_region(Rect2i(frame * 56, int(Art.ATLAS_ROWS[action]) * 56, 56, 56))
			_check(patch.get_used_rect().has_area(), "actual PNG %s %d" % [action, frame])
			frames[hash(patch.get_data())] = true
		_check(frames.size() > 1, "motion in " + action)

	var stars: Array = sp.root_song.stars()
	_check(not stars.is_empty(), "generated map has real starlit roots")
	if stars.is_empty():
		get_tree().quit(1)
		return
	var star: Vector2i = stars[0]
	var edge := Vector2(star) + Vector2(sp.root_song.k("light") - 0.02, 0)
	_check(sp.root_song.in_starlight(edge), "visible blue radius matches the protected zone")
	var dark := Vector2(star)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var probe: Vector2 = Vector2(star) + d * (sp.root_song.k("light") + 0.02)
		if not sp.root_song.in_starlight(probe):
			dark = probe
			break
	_check(dark != Vector2(star), "test found a point just beyond the true light")
	sp.state.root_t = sp.root_song.k("period") - 0.02
	sp.root_song.tick(0.04)
	var scout: int = sp.creatures.spawn_enemy("enemy.knight", star)
	_check(scout >= 0 and sp.root_song.singing(), "real verse with an enemy at a starlit root")
	if scout >= 0:
		var u: Dictionary = sp.state.units[scout]
		_check(sp.root_song.mult(u) == 1.0, "verse leaves the knight in the light at full speed")
		u["pos"] = [dark.x, dark.y]
		_check(sp.root_song.mult(u) == sp.root_song.k("slow"), "knight just outside the halo is slowed")
	run.cam.position = run.view.cell_center(star) + Vector2(30, -15)
	await _shot("01-starlight")
	sp.root_song.tick(sp.root_song.k("verse") + 0.01)
	_check(not sp.root_song.singing(), "the verse ends on its real timer")

	sp.state.phase = "prep"
	sp.economy.apply("resource.biomass", 90.0, "QA")
	sp.economy.apply("resource.energy", 50.0, "QA")
	var heart: int = sp.organs.heart_uid()
	var hc: Vector2i = sp.organs.cells_of(heart)[0]
	var a := _place(hc, 1.0, 2.0)
	var b := _place(_cell(a), 1.0, 2.0) if a >= 0 else -1
	var far := _place(_cell(a), 4.0, 6.0) if a >= 0 else -1
	_check(a >= 0 and b >= 0 and far >= 0, "real near, adjacent and remote installations")
	if a < 0 or b < 0 or far < 0:
		get_tree().quit(1)
		return
	sp.state.phase = "wave"
	var near: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(a))
	if near.is_empty():
		_check(false, "walkable spawn")
		get_tree().quit(1)
		return
	var uid: int = sp.bosses.spawn(Art.ARCHON, near[0])
	if uid < 0:
		_check(false, "real Archon spawn")
		get_tree().quit(1)
		return
	var archon: Dictionary = sp.state.units[uid]
	archon["hp"] = float(archon["max_hp"]) * 0.5
	archon["burst_cd"] = 0.0
	sp.bosses.tick(0.1)
	var marks: Array = sp.bosses.warnings()
	_check(marks.size() == 1 and marks[0]["kind"] == "sunburst" and marks[0]["left"] == 2.0, "real warning and real two-second countdown")
	if marks.is_empty():
		get_tree().quit(1)
		return
	var cast: Dictionary = marks[0]
	var targets: Array = cast["organs"]
	_check(targets.has(a) and targets.has(b) and not targets.has(far) and not targets.has(heart),
		"only reachable structures are outlined; Core and remote station are not")
	_check(_saved_field(uid, "burst") == JSON.parse_string(JSON.stringify(archon["burst"])), "target and timer survive save")
	_check(Primordial.pose(archon).get("state") == "flare", "stone raised in the real casting pose")
	await _check_hud("Sunbursts", "Sunburst in %s s · Renew damaged structures after the hit", "sunburst")
	run.cam.position = run.view.cell_center(Vector2i(cast["at"])) + Vector2(25, -20)
	var before: int = sp.state.state_hash()
	await _shot("02-sunburst")
	_check(before == sp.state.state_hash() and sp.bosses.warnings()[0] == cast, "paired map and world render without consuming countdown")
	var hp := {}
	for o in [a, b, far, heart]:
		hp[o] = float(sp.state.organs[o]["hp"])
	archon["hp"] = float(archon["max_hp"]) * 0.30 # avoids the steady phase-two radiance tick in the damage comparison
	sp.bosses.tick(2.01)
	for o in hp:
		_check((float(sp.state.organs[o]["hp"]) < hp[o]) == targets.has(o), "the outline matches actual damage on structure %d" % o)
	_check(Primordial.pose(archon).get("state") == "weathered", "last phase sheds the gold plates")
	archon["burst_cd"] = 0.0
	sp.bosses.tick(0.1)
	_check(Primordial.pose(archon).get("state") == "oldflare" and sp.bosses.warnings()[0]["left"] == 1.5,
		"aged casting pose synchronized with true 1.5-second cast")
	await _shot("03-oldflare")
	print("PRIMORDIAL ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _cell(uid: int) -> Vector2i:
	return sp.organs.cells_of(uid)[0]


func _place(at: Vector2i, min_dist: float, max_dist: float) -> int:
	for y in range(-ceili(max_dist), ceili(max_dist) + 1):
		for x in range(-ceili(max_dist), ceili(max_dist) + 1):
			var dist := Vector2(x, y).length()
			if dist >= min_dist and dist <= max_dist:
				var uid: int = sp.organs.place("organ.nerve_node", at + Vector2i(x, y))
				if uid >= 0:
					return uid
	return -1


func _shot(suffix: String) -> void:
	run.banner_t = 0.0
	run.banner.visible = false
	run.view.rings.clear()
	run.view.flash.clear()
	for i in 4:
		await get_tree().process_frame
	if screenshot_prefix.is_empty() or DisplayServer.get_name() == "headless":
		return
	get_viewport().warp_mouse(Vector2(15, 20))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(screenshot_prefix + "-" + suffix + ".png") == OK, "actual Godot frame: " + suffix)
