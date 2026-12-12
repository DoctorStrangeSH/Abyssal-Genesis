extends Node
## Plays the production UI across the boss handoff. Combat fixture shortens the seven-day wait.
const Rift = preload("res://scripts/ag/run/expedition.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const MapGen = preload("res://scripts/ag/systems/map_gen.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
var failures := 0
var capture := ""
var capture_motion := false

func _ready() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	capture_motion = "--capture-motion" in OS.get_cmdline_user_args()
	if not capture.is_empty():
		DirAccess.make_dir_recursive_absolute(capture)
		if capture_motion:
			DirAccess.make_dir_recursive_absolute(capture.path_join("motion"))
	if "--rift-ru" in OS.get_cmdline_user_args() or not capture.is_empty():
		Loc.set_language("ru", false)
	Meta.no_save = true
	Achievements.disabled = true
	Saves.dir = "user://rift-test-%s/" % str(Time.get_ticks_usec())
	_check(not Saves.has_sprout(), "isolated save slot")
	var menu := preload("res://scenes/ag/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var start: Button = menu.find_child("Expedition", true, false)
	_check(start != null, "normal game menu contains expedition entry")
	menu.queue_free()
	Saves.next_run = "expedition"
	var game := preload("res://scenes/ag/run.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	game.sp.set_process(false)
	var sp = game.sp
	var s = sp.state
	_check(sp.invasions.total_waves() == 7 and sp.invasions.is_boss_wave(7), "Catacombs boss is on day 7")
	_check(Saves.has_sprout() and not FileAccess.file_exists(Saves.campaign_path()), "expedition saves without writing the campaign")
	var slot: int = -1
	var d: int = -1
	sp.invasions.choose(0)
	s.resources["resource.biomass"] = 250.0
	s.resources["resource.ore"] = 70.0
	for y in range(s.grid.h):
		for x in range(s.grid.w):
			var c := Vector2i(x, y)
			if s.grid.tissue_at(c) == Grid.T_ORE:
				d = sp.organs.place_joined("organ.ore_drill", c)
				if d >= 0:
					slot = Rift.room_of(sp, d)
					break
		if d >= 0:
			break
	if not _check(slot >= 0 and d >= 0, "source hall has a real drill"):
		_finish()
		return
	_check(sp.organs.upgrade(d), "source drill is upgraded through game rules")
	var core: int = sp.organs.heart_uid()
	var rune: int = sp.runes.add_rune("rune.ward", 2)
	_check(sp.runes.socket(rune, core), "socket a persistent rune on the Core")
	var uid: int = sp.creatures.spawn_creature("species.blood_tick", sp.creatures.spawn_cell_near(core))
	if not _check(uid >= 0, "creature spawned"):
		_finish()
		return
	var u: Dictionary = s.units[uid]
	var form: String = Defs.EVOLUTIONS["species.blood_tick"]["forms"].keys()[0]
	u["chime_name"] = "Flint"
	u["chime_power"] = "fire"
	u["chime_hits"] = 2
	u["xp"] = 11
	u["level"] = 2
	u["kills"] = 3
	u["items"] = ["item.rusty_blade"]
	u["quirks"] = [Defs.QUIRKS["pool"].keys()[0]]
	u["burn_t"] = 6.0
	u["order"] = "protect"
	_check(sp.creatures.choose_evolution(uid, form), "game evolution accepted")
	var enemy: int = sp.creatures.spawn_enemy("enemy.knight", sp.creatures.spawn_cell_near(core))
	s.units[enemy]["orig_team"] = "order"
	s.units[enemy]["team"] = "abyss"
	var prior_map: int = MapGen.map_hash(s.grid)
	s.resources["resource.ore"] = 58.0
	s.resources["resource.energy"] = 82.0
	s.wave = 7
	s.stats["waves_cleared"] = 2
	s.stats["tasks_done"] = 1
	s.stats["bosses_slain"] = 1
	for _i in 6:
		sp.creatures._count_line_kill("species.blood_tick")
	_check(sp.creatures.choose_branch("species.blood_tick", "branch.swift"), "line evolves before its later Act I/II/III kills")
	sp.creatures._count_line_kill("species.blood_tick")
	s.story["current"] = {}
	s.story["queue"] = []
	sp.invasions._wave_cleared()
	sp.story._end_sprout(true)
	_check(sp.campaign.sprouts == 0 and sp.campaign.memory == 0, "no campaign rewards are issued at the mid-expedition boss")
	var loaded = Saves.load_sprout()
	_check(loaded != null and Rift.can_cross(loaded) and Saves.has_sprout(), "old act can resume at the Rift choice")
	await get_tree().process_frame
	await get_tree().process_frame
	var select_hall: Control = game.modal.find_child("RiftHall", true, false)
	var select_cargo: Control = game.modal.find_child("RiftCargo", true, false)
	var cross: Button = game.modal.find_child("OpenRift", true, false)
	if not _check(select_hall != null and select_cargo != null and cross != null, "victory shows real hall/cargo choices"):
		_finish()
		return
	if not await _pick_rift(select_hall, "RiftHall_%d" % slot) or not await _pick_rift(select_cargo, "RiftSupply_ore"):
		_finish()
		return
	_check(Rift.pending_hall(sp) == slot and Rift.pending_cargo(s) == "resource.ore",
		"clicking an actual room and supply card updates the manifest inputs")
	var relief: TextureRect = select_hall.find_child("RiftFloorRelief", true, false)
	var pin: TextureRect = select_hall.find_child("RiftCorePin", true, false)
	_check(relief != null and relief.texture != null and pin != null and pin.texture != null,
		"the relief shows the actual layout and has a distinct Core marker")
	var hall_note: Label = select_hall.find_child("RiftHallPreview", true, false)
	_check(hall_note != null and hall_note.text.contains(Loc.t("Deep Drill") + " II"),
		"selected hall identifies the carried building and level before crossing")
	var baseline = Rift.prepare_leg(sp, -1, "resource.biomass")
	_check(baseline != null and baseline.expedition["landing"] == baseline.grid.heart_room, "Core-only choice is valid")
	_check(Rift.prepare_leg(sp, 99, "resource.ore") == null and s.phase == "won", "invalid hall leaves source untouched")
	if not capture.is_empty():
		await _shot("01-hall-and-cargo")
	await _click(cross.get_global_transform_with_canvas() * (cross.size * 0.5))
	var cut = null
	for i in 120:
		for layer in game.get_children():
			for control in layer.get_children():
				if control.get_script() == game.RiftSequence:
					cut = control
					break
			if cut != null:
				break
		if cut != null:
			break
		await get_tree().process_frame
	if not _check(cut != null, "cinematic layer starts before the map changes"):
		_finish()
		return
	if "--skip-rift" in OS.get_cmdline_user_args():
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		get_viewport().push_input(e, true)
	elif not capture.is_empty():
		_check(cut.fragment != null and cut.old_board != null and cut.core_sprite != null, "cinematic uses real Core and full hall textures")
		var hall: Rect2i = s.grid.rooms[slot]
		_check(cut.fragment != null and cut.fragment.get_size() == Vector2(hall.size) * 32.0, "chosen far hall is captured whole, not cut by the viewport")
		_check(absf(cut.departure_at.x - game.get_viewport().get_visible_rect().size.x * 0.5) <= 8.0, "Core starts at centre, not in the corner")
		_check(cut.tow_label.contains("II"), "the cinematic labels the selected hall and tier-II drill")
		var poses := [[0.60, "02-core-lifts"], [2.28, "03-rift-seam"], [4.68, "04-mines-reveal"], [5.45, "04b-core-at-pedestal"]]
		var frame := 0
		var docking_checked := false
		while is_instance_valid(cut) and cut.running:
			await RenderingServer.frame_post_draw
			if not is_instance_valid(cut):
				break
			if not docking_checked and cut.clock >= cut.IMPACT:
				var footprint: Rect2i = sp.state.expedition["annex_footprint"]
				var tform: Transform2D = game.view.get_global_transform_with_canvas()
				var world := Rect2(Vector2(footprint.position) * 16.0, Vector2(footprint.size) * 16.0)
				var screen_left: Vector2 = tform * world.position
				var screen_right: Vector2 = tform * world.end
				_check(cut.dock_rect.position.is_equal_approx(screen_left) and cut.dock_rect.end.is_equal_approx(screen_right),
					"cinematic arrives at the exact installed footprint, not the chamber centre")
				var pedestal: Vector2 = game.view.organ_rect(sp.organs.heart_uid()).position + Vector2(16.0, 7.5)
				_check(cut.home_at.is_equal_approx(tform * pedestal), "the Core returns to its actual pedestal")
				docking_checked = true
			if not poses.is_empty() and cut.clock >= float(poses[0][0]):
				var pose: Array = poses.pop_front()
				_save_frame(str(pose[1]))
			if capture_motion and frame % 3 == 0:
				_save_frame("motion/%04d" % (frame / 3), true)
			frame += 1
		_check(poses.is_empty() and docking_checked, "captured flight, docking and the Core settling")
	for attempt in 1500:
		if sp.state.biome_id == Rift.ROUTE[1] and not game.rift_playing:
			break
		await get_tree().process_frame
	if not _check(sp.state.biome_id == Rift.ROUTE[1], "the Open Rift button animates and enters Flooded Mines"):
		_finish()
		return
	if not capture.is_empty():
		await _shot("05-mines-arrival")
	var result = sp.state
	_check(result.phase == "prep" and not result.paused and result.wave == 0 and sp.invasions.is_boss_wave(7), "landing starts fresh day 1 and another boss on day 7")
	_check(MapGen.map_hash(result.grid) != prior_map and result.seed_value != s.seed_value and result.biome_id == "biome.mines" and result.grid != s.grid, "next act is a newly generated dungeon")
	_check(result.units.has(uid) and not result.units.has(enemy) and result.units.size() == 1, "same ally identity, no enemy or duplicate")
	if result.units.has(uid):
		var a: Dictionary = result.units[uid]
		_check(a.get("chime_name") == "Flint" and a.get("chime_power") == "fire" and a.get("chime_hits") == 2, "earned power and next double hit survive")
		_check(a["level"] == 2 and a["xp"] == 11 and a["evolution"] == form and a["items"] == u["items"] and a["quirks"] == u["quirks"], "XP, form, gear and birth quirks survive")
		_check(float(a["burn_t"]) == 0 and a["order"] == "" and result.grid.walkable(sp.creatures.cell_of(a)), "combat effects and past orders cleared")
	var drill_found := false
	var footprint: Rect2i = result.expedition.get("annex_footprint", Rect2i())
	var original: Rect2i = s.grid.rooms[slot]
	_check(footprint.size == original.size and result.grid.rooms[int(result.expedition["landing"])].encloses(footprint),
		"the saved landing footprint has the source dimensions inside the receiving chamber")
	for o in result.organs.values():
		if o["def"] == "organ.ore_drill":
			drill_found = int(o.get("level", 0)) == 2 and bool(o["connected"]) and sp.economy.seam_left(int(o["uid"])) > 0.0
			var before := Vector2i(s.organs[d]["cell"][0], s.organs[d]["cell"][1])
			var after := Vector2i(o["cell"][0], o["cell"][1])
			_check(after - footprint.position == before - original.position, "the drill remains on the same local tile during docking")
	_check(drill_found, "installed tier-II drill is reconnected to a fresh limited seam")
	_check(not (result.mods.get("closed", []) as Array).has("organ.guard_post"), "the second act provides Guard Posts without a blueprint reward")
	_check(float(result.resources["resource.ore"]) == 25.0 and float(result.resources["resource.energy"]) != 82.0, "ore cargo capped and mana does not cross")
	var sockets: Array = sp.runes.socketed(sp.organs.heart_uid())
	_check(sockets.size() == 1 and int(result.runes[sockets[0]]["level"]) == 2, "socketed rune carried exactly once")
	loaded = Saves.load_sprout()
	_check(loaded != null and loaded.state_hash() == result.state_hash() and Saves.has_sprout(), "arrival survives reload exactly")
	if loaded != null:
		sp.resume(loaded, sp.campaign)
		sp.step()
		_check(sp.state.tick == loaded.tick and sp.state.phase == "prep", "loaded leg can simulate again")
	await _check_outpost_card(game, sp)
	await _check_act_iii(game, sp)
	_finish()

func _check_act_iii(game, sp) -> void:
	var mines = sp.state
	var hall: int = int(mines.expedition["annex_room"])
	var drill: int = -1
	var abandoned_post: int = -1
	for uid in mines.organs:
		match str(mines.organs[uid]["def"]):
			"organ.ore_drill":
				drill = int(uid)
			"organ.guard_post":
				if Rift.room_of(sp, int(uid)) != hall:
					abandoned_post = int(uid)
	if not _check(hall >= 0 and drill >= 0 and abandoned_post >= 0, "Mines has a carried Drill and a Post in a different hall"):
		return
	var thrift: int = sp.runes.add_rune("rune.thrift", 2)
	var hearth_rune: int = sp.runes.add_rune("rune.ice", 1)
	var pocket: int = sp.runes.add_rune("rune.abundance", 1)
	_check(sp.runes.socket(thrift, drill) and sp.runes.socket(hearth_rune, abandoned_post), "runes are split between selected and abandoned buildings")
	_check(sp.runes.free_runes().has(pocket), "one rune remains in the bag")
	var expected := _runes_by_host(mines, [sp.organs.heart_uid(), drill])
	var core_only_count := _runes_by_host(mines, [sp.organs.heart_uid()]).size()
	var all_count: int = mines.runes.size()
	# Some seeds spawn a hostile knight after the first simulation step.
	var passengers := []
	for id in mines.units:
		var actor: Dictionary = mines.units[id]
		if actor.get("orig_team", actor.team) == "abyss" and actor.hp > 0:
			passengers.append(id)
	passengers.sort()
	if not _check(not passengers.is_empty(), "at least one ally can cross"):
		return
	var traveller: int = int(passengers[0])
	mines.items.append("item.waxed_cloak")
	_check(sp.creatures.equip(mines.items.size() - 1, traveller), "equip a real fire-resistant item for the risk preview")
	var original: Dictionary = mines.units[traveller].duplicate(true)
	mines.story["queue"] = []
	mines.story["active"] = ""
	mines.wave = 7
	mines.stats["waves_cleared"] = 3
	mines.stats["tasks_done"] = 2
	mines.stats["bosses_slain"] = 1
	for _i in 3:
		sp.creatures._count_line_kill("species.blood_tick")
	var before: int = sp.campaign.sprouts
	sp.invasions._wave_cleared()
	sp.story._end_sprout(true)
	_check(sp.campaign.sprouts == before and mines.story["ended"] == "rift", "Mines victory is a checkpoint, not a second run")
	_check(Rift.prepare_leg(sp, -1, "resource.biomass") == null and Rift.prepare_leg(sp, -1, "resource.biomass", "biome.mines") == null,
		"the fork requires an explicit valid destination")
	for id in Rift.ACT_III:
		var candidate = Rift.prepare_leg(sp, -1, "resource.biomass", id)
		if not _check(candidate != null and candidate.biome_id == id and int(candidate.expedition["act"]) == 2, "staged Act III: " + id):
			continue
		_check(not candidate.expedition.has("annex_footprint") and not candidate.expedition.has("rift_destination"),
			"Core-only crossing drops the last leg's annex and destination")
		var reloaded = State.unpack(candidate.pack())
		_check(reloaded != null and reloaded.biome_id == id and reloaded.state_hash() == candidate.state_hash(), "Act III checkpoint roundtrip")
		var arrivals: Array = candidate.units.keys()
		arrivals.sort()
		_check(arrivals == passengers, "only living allies cross and retain every identity on both branches")
		var towed = Rift.prepare_leg(sp, hall, "resource.biomass", id)
		if _check(towed != null and towed.units.has(traveller), "selected hall and traveller arrive on " + id):
			_check_arrival_loadout(towed, traveller, original, expected)
	_check(not mines.expedition.has("rift_hall") and Rift.room_options(sp).has(Rift.pending_hall(sp)),
		"an older save without hall or cargo choices uses the normal defaults")
	mines.expedition["rift_hall"] = 99999
	mines.expedition["rift_cargo"] = "resource.energy"
	_check(Rift.pending_hall(sp) == -1 and Rift.pending_cargo(mines) == "resource.biomass",
		"an obsolete hall cannot silently tow a different one; unknown cargo falls back to essence")
	mines.expedition.erase("rift_hall")
	mines.expedition.erase("rift_cargo")
	game.modal_sig = ""
	game._refresh_run()
	await get_tree().process_frame
	var ash: Button = game.modal.find_child("RiftAsh", true, false)
	var labs: Button = game.modal.find_child("RiftLabs", true, false)
	var cross: Button = game.modal.find_child("OpenRift", true, false)
	if not _check(ash != null and labs != null and cross != null and cross.disabled, "both branches are visible; no accidental default"):
		return
	var summary: Label = game.modal.find_child("RiftLoadout", true, false)
	var select_hall: Control = game.modal.find_child("RiftHall", true, false)
	if not _check(summary != null and select_hall != null, "Rift shows an actual loadout summary"):
		return
	var labs_risk: Label = game.modal.find_child("RiftLabsRisk", true, false)
	var ash_risk: Label = game.modal.find_child("RiftAshRisk", true, false)
	if not _check(labs_risk != null and ash_risk != null, "both branches show readiness for this loadout"):
		return
	var spare_count: int = sp.runes.free_runes().size()
	var exposed_core: int = core_only_count - spare_count
	var draft_profile: Dictionary = game.RiftRisks.profile(sp, -1, Rift.pending_cargo(mines))
	var frost_profile := draft_profile.duplicate()
	# Seed 1271 can bring spare Ice from Act I. Isolate the Frost Lock
	# fallback deliberately rather than expecting it to outrank real Ice.
	for option in ["ice_set", "ice_spare", "quench_skill"]:
		frost_profile[option] = false
	frost_profile["frost_skill"] = true
	_check(str(game.RiftRisks.advice(frost_profile, "biome.ash")["text"]).contains(Loc.t("Frost Lock slows the Colossus but cannot quench the floor.")),
		"slowing the boss is not confused with quenching a floor tile")
	var floor_profile := draft_profile.duplicate()
	floor_profile["travellers"] = 3
	floor_profile["immune"] = 1
	_check(str(game.RiftRisks.advice(floor_profile, "biome.ash")["text"]).contains(Loc.t("Burning floor harms %d of your %d fighters.") % [2, 3]),
		"mixed squad states how many are vulnerable, not how many are immune")
	floor_profile["immune"] = 3
	_check(str(game.RiftRisks.advice(floor_profile, "biome.ash")["text"]).contains(Loc.t("Burning floor will not harm your fighters.")),
		"fully protected squad does not show a confusing zero count")
	_check(ash_risk.text != ash_risk.tooltip_text and not ash_risk.text.contains("\n")
		and labs_risk.text != labs_risk.tooltip_text and not labs_risk.text.contains("\n"),
		"route shows one short warning and keeps exceptions in details")
	var before_select_hash: int = mines.state_hash()
	game.RiftRisks.profile(sp, Rift.pending_hall(sp), Rift.pending_cargo(mines))
	_check(mines.state_hash() == before_select_hash, "inspecting dangers does not alter the run")
	if not await _pick_rift(select_hall, "RiftHall_core"):
		return
	_check(summary.text.contains(Loc.t("Runes: %d travel · %d left behind") % [core_only_count, all_count - core_only_count]),
		"Core only preview counts the pocket and Core, not the two abandoned sockets")
	_check(ash_risk.tooltip_text.contains(Loc.t("Burning floor harms your only fighter."))
		and ash_risk.tooltip_text.contains(Loc.t("Your fighter takes less damage from fire attacks.")),
		"equipped cloak resists fire attacks but confers no floor immunity")
	_check(labs_risk.tooltip_text == Loc.t("Collector can steal %d installed runes. %d in your bag are safe.") % [exposed_core, spare_count],
		"Collector only threatens socketed runes that will cross")
	var ice_hall: int = Rift.room_of(sp, abandoned_post)
	if not await _pick_rift(select_hall, "RiftHall_%d" % ice_hall):
		return
	_check(ash_risk.tooltip_text.contains(Loc.t("Your socketed Ice rune can quench nearby flames.")),
		"selecting an Ice-socketed hall immediately updates Ash readiness")
	_check(labs_risk.tooltip_text.contains(Loc.t("Collector can steal %d installed runes. %d in your bag are safe.") % [exposed_core + 1, spare_count]),
		"the same Ice socket is exposed to the Collector if that hall travels")
	if not await _pick_rift(select_hall, "RiftHall_%d" % hall):
		return
	var hall_note: Label = select_hall.find_child("RiftHallPreview", true, false)
	_check(summary.text.contains(Loc.t("Runes: %d travel · %d left behind") % [expected.size(), all_count - expected.size()]) and hall_note != null and hall_note.text.contains(Loc.t("Deep Drill") + " II"),
		"choosing the Drill's hall updates preserved and abandoned runes immediately")
	labs.button_pressed = true
	labs.pressed.emit()
	_check(not cross.disabled and mines.expedition.get("rift_destination") == "biome.labs", "Labs can be chosen")
	ash.button_pressed = true
	ash.pressed.emit()
	_check(not cross.disabled and not labs.button_pressed and mines.expedition.get("rift_destination") == "biome.ash", "switching to Ash updates the target")
	var destination := "biome.ash"
	var expected_boss := "boss.colossus"
	if "--rift-labs" in OS.get_cmdline_user_args():
		labs.button_pressed = true
		labs.pressed.emit()
		destination = "biome.labs"
		expected_boss = str(Defs.BIOMES["biome.labs"]["boss_id"])
	var select_cargo: Control = game.modal.find_child("RiftCargo", true, false)
	if not await _pick_rift(select_cargo, "RiftSupply_genome"):
		return
	var expected_shards := minf(float(mines.resources["resource.genome"]), float(Rift.CARGO["resource.genome"]))
	var before_exit := summary.text
	var before_ash := ash_risk.text
	var before_labs := labs_risk.text
	await get_tree().process_frame
	_check(game.get_viewport().get_visible_rect().encloses(game.modal.get_global_rect()),
		"the Rift selection with loadout summary fits the viewport")
	var later: Button = game.modal.find_child("RiftSaveForLater", true, false)
	_check(is_equal_approx(labs_risk.get_global_rect().position.y, ash_risk.get_global_rect().position.y),
		"route risks follow the same horizontal baseline")
	_check(is_equal_approx(ash_risk.get_global_rect().position.x, select_cargo.get_global_rect().position.x)
		and is_equal_approx(labs_risk.get_global_rect().position.x, select_hall.get_global_rect().position.x)
		and later != null and is_equal_approx(labs_risk.get_global_rect().position.x, cross.get_global_rect().position.x)
		and is_equal_approx(ash_risk.get_global_rect().position.x, later.get_global_rect().position.x),
		"route cards, cargo controls and action buttons share their columns")
	if not capture.is_empty():
		await _shot("07-act-three-fork")
	game = await _resume_from_rift(game)
	if game == null:
		return
	sp = game.sp
	_check(sp.state.expedition.get("rift_destination") == destination, "saved branch survives leaving for the main menu")
	select_hall = game.modal.find_child("RiftHall", true, false)
	select_cargo = game.modal.find_child("RiftCargo", true, false)
	summary = game.modal.find_child("RiftLoadout", true, false)
	cross = game.modal.find_child("OpenRift", true, false)
	if not _check(select_hall != null and select_cargo != null and summary != null and cross != null and not cross.disabled,
		"Continue brings back the Rift controls and enables the selected route"):
		return
	var hall_saved: Button = select_hall.find_child("RiftHall_%d" % hall, true, false)
	var supply_saved: Button = select_cargo.find_child("RiftSupply_genome", true, false)
	_check(hall_saved != null and hall_saved.button_pressed and supply_saved != null and supply_saved.button_pressed and summary.text == before_exit,
		"saved hall, cargo and rune preview survive actual Save and Exit / Continue")
	labs_risk = game.modal.find_child("RiftLabsRisk", true, false)
	ash_risk = game.modal.find_child("RiftAshRisk", true, false)
	_check(labs_risk != null and ash_risk != null and ash_risk.text == before_ash and labs_risk.text == before_labs,
		"Continue recalculates both risk hints from the saved loadout")
	# Skip only this already retested cinematic, not the actual transition.
	await _click(cross.get_global_transform_with_canvas() * (cross.size * 0.5))
	for i in 180:
		await get_tree().process_frame
		if game.rift_playing:
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.pressed = true
			get_viewport().push_input(ev, true)
		elif sp.state.biome_id == destination:
			break
	if _check(sp.state.biome_id == destination, "actual Open Rift UI enters " + destination):
		_check(sp.invasions.total_waves() == 7 and sp.invasions.w("boss") == expected_boss, "Act III retains seven days and the new boss")
		_check_arrival_loadout(sp.state, traveller, original, expected)
		var landed: float = float(sp.state.ledger.get("resource.genome", {}).get("Rift cargo", 0.0))
		_check(expected_shards > 0.0 and is_equal_approx(landed, expected_shards),
			"the restored cargo actually reaches the next act")
		_check(not sp.state.expedition.has("rift_hall") and not sp.state.expedition.has("rift_cargo"),
			"the next act has no stale choices from the previous map")
		var loaded = Saves.load_sprout()
		_check(loaded != null and loaded.state_hash() == sp.state.state_hash(), "selected hall and loadout survive a real Act III save")
		await _check_final_rewards(game, sp)


func _check_final_rewards(game, sp) -> void:
	var s = sp.state
	var profile = Saves.load_campaign()
	profile.memory = 100
	profile.line_kills["species.blood_tick"] = 22
	profile.rooted.append("biome.roots")
	_check(Saves.save_campaign(profile), "real profile saved separately from the isolated expedition")
	var before := s.expedition["previous_stats"] as Dictionary
	_check(int(before.get("waves_cleared", 0)) == 7 and int(before.get("bosses_slain", 0)) == 2,
		"both earlier acts survive the real Act II save / exit / continue")
	s.stats["waves_cleared"] = 5
	s.stats["tasks_done"] = 3
	s.stats["bosses_slain"] = 1
	for _i in 5:
		sp.creatures._count_line_kill("species.blood_tick")
	s.phase = "lost" if "--rift-progress-loss" in OS.get_cmdline_user_args() else "won"
	s.lost = s.phase == "lost"
	s.story["current"] = {}
	s.story["queue"] = []
	sp.story._end_sprout(not s.lost)
	var credited: int = 18 if s.lost else 28
	_check(s.story["memory_parts"] == ([6, 0, 6, 6] if s.lost else [12, 4, 6, 6]),
		"final breakdown counts all three acts; only the wave share is halved on a loss")
	_check(int(s.story["memory"]) == credited and int(s.line_kills["species.blood_tick"]) == 15,
		"full-run kills include contributions after choosing the branch")
	sp.story._end_sprout(not s.lost)
	_check(int(sp.campaign.memory) == credited and int(Saves.load_campaign().memory) == 100,
		"repeat of the terminal event does not pay twice or overwrite the live profile")
	s.story["current"] = {}
	s.story["queue"] = []
	await get_tree().process_frame
	await get_tree().process_frame
	var finish: Button = game.modal.find_child("FinalSettlement", true, false)
	var payout: Label = game.modal.find_child("FinalMemory", true, false)
	var detail: Label = game.modal.find_child("FinalMemoryBreakdown", true, false)
	if not _check(finish != null and payout != null and detail != null and payout.text.ends_with(str(credited)),
		"the real end screen shows the expedition payout and its breakdown"):
		return
	await _click(finish.get_global_rect().get_center())
	profile = Saves.load_campaign()
	_check(int(profile.memory) == 100 + credited and int(profile.line_kills["species.blood_tick"]) == 37,
		"clicking View inheritances credits only the expedition reward to the real profile")
	_check(profile.rooted == ["biome.roots"] and profile.flags.has("gated") and profile.sprouts == 0,
		"ordinary unlocks and story state remain untouched")
	_check(not Saves.has_sprout() and Saves.record_expedition_progress(s) and int(Saves.load_campaign().memory) == 100 + credited,
		"the checkpoint is discarded only after a committed award; replay cannot pay again")


func _resume_from_rift(game):
	var later: Button
	for control in game.modal.find_children("*", "Button", true, false):
		if control.text == Loc.t("Save and continue later"):
			later = control
			break
	if not _check(later != null, "found the visible Save and Exit button"):
		return null
	var tree := get_tree()
	# Keep this test runner alive while the production buttons swap menu/run scenes.
	tree.current_scene = null
	await _click(later.get_global_transform_with_canvas() * (later.size * 0.5))
	game.queue_free()
	for i in 12:
		await tree.process_frame
		if tree.current_scene != null:
			break
	var menu := tree.current_scene
	if not _check(menu != null and menu.scene_file_path == "res://scenes/ag/menu.tscn", "Save and Exit returns to the real main menu"):
		return null
	var button: Button = menu.find_child("Menu_continue", true, false)
	if not _check(button != null, "Continue is available after saving"):
		return null
	await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))
	for i in 12:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == "res://scenes/ag/run.tscn":
			break
	var resumed := tree.current_scene
	if not _check(resumed != null and resumed.scene_file_path == "res://scenes/ag/run.tscn", "Continue reopens a fresh run scene"):
		return null
	resumed.sp.set_process(false)
	await tree.process_frame
	return resumed


func _runes_by_host(state, selected: Array) -> Array[String]:
	var found: Array[String] = []
	for rune in state.runes.values():
		var host: int = int(rune["host"])
		if host >= 0 and not selected.has(host):
			continue
		var installed: String = "bag" if host < 0 else str(state.organs[host]["def"])
		found.append("%s:%d@%s" % [rune["rune"], rune["level"], installed])
	found.sort()
	return found


func _check_arrival_loadout(state, uid: int, from: Dictionary, expected: Array[String]) -> void:
	var present: Dictionary = state.units.get(uid, {})
	for field in ["xp", "level", "evolution", "items", "quirks", "chime_name", "chime_power", "chime_hits"]:
		_check(present.get(field) == from.get(field), "traveller preserves " + field)
	_check(_runes_by_host(state, state.organs.keys()) == expected,
		"exactly the Core, bag and selected hall runes arrive; no duplication")


func _check_outpost_card(game, sp) -> void:
	AutoPlayer.new().story(sp)
	var g = sp.state.grid
	var post := -1
	var room := -1
	sp.economy.apply("resource.biomass", 300.0, "test budget")
	for ri in g.rooms.size():
		if ri == g.heart_room:
			continue
		var c: Vector2i = g.room_center(ri)
		post = sp.organs.place_joined("organ.guard_post", c)
		if post >= 0:
			room = ri
			break
	if not _check(post >= 0, "arrival can build a real connected Guard Post"):
		return
	game._open_structure(post)
	await get_tree().process_frame
	var upgrade: Button = null
	var preview := false
	for row in game.breed_box.get_children():
		if row is Label and row.text.contains("0% → −18%"):
			preview = true
		if row is Button and row.text.begins_with((Loc.t("Strengthen to level %d · %s") % [2, ""]).strip_edges()):
			upgrade = row
	_check(preview, "real structure card previews local damage reduction before paying")
	if not _check(upgrade != null and not upgrade.disabled, "ore cargo pays for an actual level II button"):
		return
	var ore_before: float = sp.economy.amount("resource.ore")
	upgrade.pressed.emit()
	_check(int(sp.state.organs[post]["level"]) == 2 and is_equal_approx(sp.economy.amount("resource.ore"), ore_before - 20.0), "upgrade button spends 20 ore and strengthens the post")
	_check(game._hall_tip(g.room_center(room)).contains("18%"), "live hall tooltip shows activated fortification")
	if not capture.is_empty():
		game.cam.position = game.view.cell_center(g.room_center(room))
		game.cam.force_update_scroll()
		await get_tree().create_timer(0.35).timeout
		await _shot("06-fortified-hall")


func _shot(key: String) -> void:
	await RenderingServer.frame_post_draw
	_save_frame(key)

func _save_frame(key: String, motion: bool = false) -> void:
	var actual: Image = get_viewport().get_texture().get_image()
	if actual != null and motion:
		actual.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var ok := actual != null and actual.save_png(capture.path_join(key + ".png")) == OK
	if not motion or not ok:
		_check(ok, "saved frame " + key)

func _pick_rift(parent: Control, tag: String) -> bool:
	var b: Button = parent.find_child(tag, true, false) if parent != null else null
	if not _check(b != null and b.is_visible_in_tree() and not b.disabled, "available choice: " + tag):
		return false
	await get_tree().process_frame
	await _click(b.get_global_rect().get_center())
	return _check(b.button_pressed, "mouse selects " + tag)


func _click(at: Vector2) -> void:
	var hover := InputEventMouseMotion.new()
	hover.position = at
	hover.global_position = at
	get_viewport().push_input(hover, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	for pressed in [true, false]:
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await get_tree().process_frame

func _check(ok: bool, label: String) -> bool:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
	return ok

func _finish() -> void:
	print("EXPEDITION: %d failed" % failures)
	get_tree().quit(1 if failures else 0)
