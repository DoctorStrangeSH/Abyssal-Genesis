extends Node
## Controlled combat states on the playable HUD, not a full campaign.

const Run = preload("res://scenes/ag/run.tscn")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Sprout = preload("res://scripts/ag/run/sprout.gd")

var failures := 0
var run
var sp
var screenshot_prefix := ""


func _ready() -> void:
	Saves.dir = "user://ag_late_threats/"
	Achievements.disabled = true
	Loc.set_language("en" if "--english" in OS.get_cmdline_user_args() else "ru", false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			screenshot_prefix = arg.substr(10)
	call_deferred("_test")


func _open(biome: String, seed_value: int) -> void:
	run = Run.instantiate()
	run.biome_arg = biome
	run.seed_value = seed_value
	run.seed_given = true
	add_child(run)
	run.save_campaign = false
	sp = run.sp
	for i in 12:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.state.paused = true
	sp.state.phase = "wave"
	sp.state.wave = sp.invasions.total_waves()
	_check(sp.state.wave == 7, "standard seven-wave rules")
	run.minimap.set_detail(false)
	await get_tree().process_frame


func _test() -> void:
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 9
	campaign.sprouts_rooted = 9
	for f in ["gated", "prologue", "first_steps", "drill_arrive", "core_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated late-campaign test profile")
	_check_escort_rules()
	await _open("biome.mines", 9000)
	await _check_mines_intel()
	_check_keeper_hold_hint()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.core", 9010)
	_check_escort_hud()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.core", 9010)
	await _archon()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.drill", 9009)
	await _drill()
	run.queue_free()
	await get_tree().process_frame
	await _open("biome.mines", 9000)
	await _defeat_debrief()
	run.queue_free()
	print("LATE THREATS: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _defeat_debrief() -> void:
	var state = sp.state
	var core: int = sp.organs.heart_uid()
	state.expedition = {"version": 1, "act": 1}
	state.wave_report = {"wave": state.wave, "escort_flank": true}
	sp.creatures.spawn_enemy("enemy.knight", sp.creatures.spawn_cell_near(core))
	var hp: float = float(state.organs[core]["hp"])
	sp.organs.damage(core, hp - 20.0, "physical", "boss.keeper")
	sp.organs.damage(core, 9999.0, "physical", "enemy.knight")
	sp.invasions.tick(0.0)
	for i in 3:
		run._refresh_run()
		AutoPlayer.new().story(sp)
		await get_tree().process_frame
	run._refresh_run()
	await get_tree().process_frame
	var line: Label = run.modal.find_child("FinalDamageSource", true, false)
	var tip: Label = run.modal.find_child("FinalRouteHint", true, false)
	var hits: Dictionary = state.wave_report["core_hits"]
	var expected := Loc.t("Most Core damage in the final wave: %s (%s HP).") % [
		Loc.t(str(Defs.BOSSES["boss.keeper"]["name"])), str(roundi(float(hits["boss.keeper"])))]
	_check(state.phase == "lost" and line != null and line.text == expected and float(hits["boss.keeper"]) > float(hits["enemy.knight"]) and float(hits["enemy.knight"]) < 9999.0,
		"defeat names the measured largest damage source, excluding overkill")
	_check(tip != null and tip.text == Loc.t("The escort entered from two sides."), "defeat reports the two-entrance event without prescribing a move")
	_check(get_viewport().get_visible_rect().encloses(run.modal.get_global_rect()), "defeat summary fits the viewport")
	if not screenshot_prefix.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		_check(frame != null and frame.save_png(screenshot_prefix + "-defeat.png") == OK, "actual final-wave defeat summary screenshot")
	state.wave_report.erase("escort_flank")
	run.modal_sig = ""
	run._refresh_run()
	await get_tree().process_frame
	_check(run.modal.find_child("FinalRouteHint", true, false) == null, "one-entrance defeat does not claim an escort split")


func _check_escort_rules() -> void:
	var model = Sprout.new()
	for spec in [["biome.catacombs", {}, false], ["biome.mines", {}, false],
			["biome.mines", {"version": 1, "act": 1}, true], ["biome.ash", {}, true],
			["biome.labs", {}, true], ["biome.crystal", {}, true], ["biome.nerve", {}, true],
			["biome.drill", {}, false], ["biome.core", {}, true]]:
		var changed := 0
		var verified := true
		for i in range(12):
			model.start(9000 + i, spec[0], null, spec[1])
			model.state.phase = "prep"
			model.state.wave = model.invasions.total_waves() - 2
			model.invasions._plan_next()
			var normal: Array = model.state.next_wave["queue"]
			verified = verified and model.invasions.planned_queue() == normal
			model.state.wave += 1
			model.invasions._plan_next()
			var original: Array = model.state.next_wave["queue"].duplicate(true)
			var queue: Array = model.invasions.planned_queue()
			var entrance: Vector2i = model.invasions.boss_escort_flank()
			if entrance.x < 0:
				verified = verified and queue == original
				continue
			changed += 1
			var boss: Vector2i = model.invasions.boss_approach()
			var expected: Array = original.duplicate(true)
			for j in [1, 3]:
				expected[j]["cell"] = [entrance.x, entrance.y]
			verified = verified and original == model.state.next_wave["queue"] and queue == expected and boss != entrance
			var dupe = State.from_dict(JSON.parse_string(JSON.stringify(model.state.to_dict())))
			var resumed = Sprout.new()
			resumed.resume(dupe)
			var restored: Array = resumed.invasions.planned_queue()
			verified = verified and restored.size() == queue.size()
			if restored.size() == queue.size():
				for j in range(queue.size()):
					var old: Array = queue[j]["cell"]
					var now: Array = restored[j]["cell"]
					verified = verified and restored[j]["enemy"] == queue[j]["enemy"] \
						and int(now[0]) == int(old[0]) and int(now[1]) == int(old[1])
			if i == 0:
				# A map without an independent approach keeps the original boss queue.
				resumed.state.grid.entrances.assign([boss])
				resumed.state.grid_version += 1
				verified = verified and resumed.invasions.boss_escort_flank().x < 0
			model.invasions.start_wave()
			verified = verified and model.state.spawn_queue == queue and not model.creatures.rallied()
			if i == 0:
				resumed.resume(State.from_dict(JSON.parse_string(JSON.stringify(model.state.to_dict()))))
				verified = verified and not resumed.creatures.rallied()
			resumed.free()
			# Consume the actual spawn events through the main invasion tick.
			for j in range(queue.size()):
				model.invasions.tick(60.0)
			verified = verified and model.state.spawn_queue.is_empty() and model.creatures.rallied()
		var name: String = spec[0] + (" expedition" if not (spec[1] as Dictionary).is_empty() else "")
		_check(verified and (changed > 0) == spec[2], "%s: %d / 12 flanks; same preview, spawn, save, and budget" % [name, changed])
	model.free()


func _check_mines_intel() -> void:
	var state = sp.state
	state.phase = "prep"
	state.wave = 2
	var first: Vector2i = state.grid.entrances[0]
	var second: Vector2i = state.grid.entrances[1]
	var queue := [
		{"enemy": "enemy.pilgrim", "cell": [first.x, first.y]},
		{"enemy": "enemy.knight", "cell": [second.x, second.y]},
		{"enemy": "enemy.knight", "cell": [second.x, second.y]},
	]
	state.next_wave = {"number": 3, "boss": "", "queue": queue}
	run._refresh_run()
	await get_tree().process_frame
	_check(run.forecast_label.text == Loc.t("Next wave · Approaches: %d") % 2, "Mines preparation shows approaches, not exact force without scouting")
	var snapshot: Dictionary = run.view.minimap_forecast()
	_check(snapshot["routes"].size() == 2 and snapshot["posts"].is_empty() and not run.first_steps.visible,
		"both approaches are visible, with no free tactical solution or lesson panel")
	var core_hall: int = state.grid.heart_room
	var brief: String = run.view.hall_route_brief(core_hall)
	_check(brief.contains(Loc.t("Projected approaches through this hall: %d / %d").split("%d")[0]), "hovering offers approximate map information")
	sp.relics.add("relic.lantern_eye")
	run._refresh_run()
	var sentry := Loc.t("Next wave: %s").split("%s")[0]
	_check(run.forecast_label.text.begins_with(sentry) and run.forecast_label.text.contains(Loc.t("Knight") + " ×2"),
		"working scouting reveals the exact force without recommending a counter")
	_check(sp.invasions.planned_queue() == queue and (run.view.minimap_forecast()["posts"] as Dictionary).is_empty(),
		"opening intel does not change the encounter or re-enable recommendations")


func _check_keeper_hold_hint() -> void:
	var state = sp.state
	state.expedition = {"version": 1, "act": 1}
	state.wave = sp.invasions.total_waves() - 1
	sp.invasions._prepare_next_day()
	var flank: int = sp.invasions.keeper_flank_hall()
	var hint := Loc.t("A manually posted defender here delays the rally by up to 8 seconds.")
	_check(flank >= 0 and run.view.hall_route_brief(flank).contains(hint), "Keeper flank explains the local manual order in the selected language")
	_check(not run.view.hall_route_brief(state.grid.heart_room).contains(hint), "Core does not show the flank-only order")


func _check_escort_hud() -> void:
	var state = sp.state
	var initial: Dictionary = state.next_wave
	state.phase = "prep"
	state.wave = sp.invasions.total_waves() - 1
	for entry in state.grid.entrances:
		var boss: String = str(sp.invasions.w("boss"))
		var queue: Array = []
		for unit in Defs.BOSSES[boss]["escort"] + [boss]:
			queue.append({"enemy": unit, "cell": [entry.x, entry.y]})
		state.next_wave = {"number": state.wave + 1, "boss": boss, "queue": queue}
		if sp.invasions.boss_escort_flank().x >= 0:
			break
	var flank: Vector2i = sp.invasions.boss_escort_flank()
	_check(flank.x >= 0, "test map contains a distinct outer escort route")
	if flank.x >= 0:
		run._refresh_run()
		var notice := Loc.t("At dawn: %s · escort flanks via a second entrance") % Loc.t(Defs.BOSSES[str(state.next_wave["boss"])]["name"])
		_check(run.forecast_label.text == notice, "HUD announces the second entrance in the selected language")
		var map: Dictionary = run.view.minimap_forecast()
		var route_count := 0
		for route in map["routes"]:
			if route[0] == flank:
				route_count += 1
		_check(route_count == 1 and map["routes"].size() == 2 and map["posts"].is_empty(), "minimap shows both real approaches without choosing garrisons")
	state.next_wave = initial
	state.phase = "wave"
	state.wave = sp.invasions.total_waves()


func _archon() -> void:
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	sp.state.phase = "prep"
	sp.economy.apply("resource.biomass", 90.0, "QA")
	sp.economy.apply("resource.mana", 50.0, "QA")
	var tower: int = -1
	for y in range(-4, 5):
		for x in range(-4, 5):
			if tower < 0:
				tower = sp.organs.place_joined("organ.stomach", hc + Vector2i(x, y))
	_check(tower >= 0, "could build a working target")
	if tower < 0:
		return
	var c: Vector2i = sp.organs.cells_of(tower)[0]
	sp.state.phase = "wave"
	var spawn: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(tower))
	_check(not spawn.is_empty(), "walkable cell beside the target")
	if spawn.is_empty():
		return
	var a: int = sp.bosses.spawn("boss.archon", spawn[0])
	_check(a >= 0, "Archon spawned")
	if a < 0:
		return
	var u: Dictionary = sp.state.units[a]
	u["hp"] = float(u["max_hp"]) * 0.5
	u["burst_cd"] = 0.0
	sp.bosses.tick(0.1)
	var marks: Array = sp.bosses.warnings()
	_check(marks.size() == 1, "one active Archon warning")
	if marks.is_empty():
		return
	var w: Dictionary = marks[0]
	_check(w["at"] == Vector2(c) and w["left"] == 2.0, "2.0s and exact target in phase two")
	_check(_saved_field(a, "burst") == JSON.parse_string(JSON.stringify(u["burst"])), "charge survives the save format")
	await _check_hud("Sunbursts", "Sunburst in %s s · Shockwave", "archon")
	_check(sp.bosses.warnings()[0]["left"] == 2.0, "rendered frames do not spend a paused warning")
	# Resolve in phase 3 so radiance doesn't add damage during this comparison.
	u["hp"] = float(u["max_hp"]) * 0.3
	var hp0 := float(sp.state.organs[tower]["hp"])
	sp.bosses.tick(1.9)
	_check(float(sp.state.organs[tower]["hp"]) == hp0 and not sp.bosses.warnings().is_empty(), "no blast before the shown count expires")
	sp.bosses.tick(0.11)
	var damaged := float(sp.state.organs[tower]["hp"])
	_check(damaged < hp0 and sp.bosses.warnings().is_empty(), "blast damages target and clears warning")
	sp.state.impulses = 20.0
	sp.economy.apply("resource.biomass", 50.0, "QA")
	var key := InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	run._unhandled_input(key)
	_check(float(sp.state.organs[tower]["hp"]) > damaged, "the player's Emergency Renewal heals the hit structure")
	u["burst_cd"] = 0.0
	sp.bosses.tick(0.1)
	marks = sp.bosses.warnings()
	_check(marks.size() == 1 and marks[0]["left"] == 1.5, "phase three advertises the actual faster 1.5s hit")


func _drill() -> void:
	var entry: Vector2i = sp.state.grid.entrances[0]
	var b: int = sp.bosses.spawn("boss.drill", entry)
	var u: Dictionary = sp.state.units[b]
	u["bore_cd"] = 0.0
	sp.bosses.tick(0.1)
	var marks: Array = sp.bosses.warnings()
	_check(marks.size() == 1 and marks[0]["kind"] == "bore", "tunnel charge is announced")
	if marks.is_empty():
		return
	var cells: Array = marks[0]["cells"].duplicate(true)
	_check(_saved_field(b, "bore_cells") == JSON.parse_string(JSON.stringify(cells)), "locked cells survive the save format")
	await _check_hud("Boring", "New tunnel in %s s", "drill")
	var g = sp.state.grid
	var other: Vector2i = g.room_center(g.heart_room)
	u["pos"] = [float(other.x), float(other.y)]
	sp.bosses.tick(1.9)
	var tiles: Array[Vector2i] = []
	for p in cells:
		var c := Vector2i(p[0], p[1])
		tiles.append(c)
		_check(not g.is_floor(c), "marked tile is rock before impact")
	sp.bosses.tick(0.11)
	for c in tiles:
		_check(g.is_floor(c) and g.tissue_at(c) == Grid.T_BORE, "only predicted position is drilled despite boss movement")
	_check(int(sp.state.stats.get("drill_bored", 0)) == tiles.size(), "number carved equals number predicted")
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	u["pos"] = [float(hc.x), float(hc.y)]
	u["hp"] = float(u["max_hp"]) * 0.5
	u["dawn_cd"] = 0.0
	sp.bosses.tick(0.1)
	marks = sp.bosses.warnings()
	_check(marks.size() == 1 and marks[0]["kind"] == "dawnlight" and marks[0]["at"] == Vector2(hc), "phase-two radius centers on the engine")
	var h: int = sp.organs.heart_uid()
	var hp0 := float(sp.state.organs[h]["hp"])
	await _check_hud("Dawnlight", "Dawnlight in %s s · Nearby structures are in danger", "dawnlight")
	sp.bosses.tick(2.01)
	_check(float(sp.state.organs[h]["hp"]) < hp0 and sp.bosses.warnings().is_empty(), "Dawnlight only hits after the countdown")


func _check_hud(phase: String, message: String, image_name: String) -> void:
	run._refresh_run()
	_check(run.boss_label.visible and run.boss_label.text.contains(Loc.t(phase)), "HUD names " + phase)
	var button: Button = run.boss_warning
	_check(button.visible and button.text == Loc.t(message) % "2.0", "persistent localized countdown: " + button.text)
	_check(run.get_viewport().get_visible_rect().encloses(button.get_rect()) and not button.get_rect().intersects(run.boss_bar.get_rect()) and not button.get_rect().intersects(run.minimap.get_rect()), "warning clear of HUD and minimap")
	button.pressed.emit()
	var marks: Array = sp.bosses.warnings()
	await get_tree().process_frame
	run._refresh_run()
	var screen: Vector2 = run.view.get_global_transform_with_canvas() * run.view.cell_center(Vector2i((marks[0]["at"] as Vector2).round()))
	_check(run.get_viewport().get_visible_rect().grow(-30).has_point(screen), "click brings warning area into view")
	_check(not run.banner.visible or not button.get_rect().intersects(run.banner.get_rect()), "phase notice cannot cover the countdown")
	if not screenshot_prefix.is_empty() and DisplayServer.get_name() != "headless":
		run.get_viewport().warp_mouse(Vector2(15, 20))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		run.get_viewport().get_texture().get_image().save_png(screenshot_prefix + "-" + image_name + ".png")


func _saved_field(uid: int, field: String):
	var copy = State.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict())))
	return copy.units.get(uid, {}).get(field) if copy != null else null


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print(("  ok    " if ok else "  FAIL  ") + label)
