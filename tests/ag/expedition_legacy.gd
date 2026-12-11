extends Node
## Exercises the actual legacy menu and the same disk paths used by expedition autosave.
const Root = preload("res://scripts/ag/run/sprout.gd")
const Expedition = preload("res://scripts/ag/run/expedition.gd")
const Legacy = preload("res://scripts/ag/run/expedition_legacy.gd")
const Profile = preload("res://scripts/ag/core/campaign_state.gd")
var failures := 0

func _ready() -> void:
	exercise.call_deferred()

func exercise() -> void:
	Meta.no_save = true
	Achievements.disabled = true
	Saves.disabled = false
	Saves.dir = "user://legacy-test-%d/" % Time.get_ticks_usec()
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--legacy-shot="):
			shot = arg.trim_prefix("--legacy-shot=")
			Loc.set_language("ru", false)
	var menu := preload("res://scenes/ag/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var launch: Button = menu.find_child("Expedition", true, false)
	_check(launch != null, "normal menu opens inheritance screen")
	if launch == null:
		_end_test()
		return
	launch.pressed.emit()
	await get_tree().process_frame
	_check(menu.find_child("ExpeditionPack_standard", true, false) != null, "new profile can start normally")
	_check(menu.find_child("ExpeditionPack_ore", true, false) == null, "cannot pick a locked inheritance")
	_check(Legacy.valid_pack("ore", Saves.expedition_inheritances()) == "standard", "locked or forged loadout falls back")
	var base := _start("standard")
	var ore := _start("ore")
	_check(is_equal_approx(float(ore.state.resources["resource.biomass"]), float(base.state.resources["resource.biomass"]) - 35.0), "ore kit pays the full essence price")
	_check(is_equal_approx(float(ore.state.resources["resource.ore"]), float(base.state.resources.get("resource.ore", 0.0)) + 20.0), "ore kit grants ore exactly once")
	_check(base.state.organs[base.organs.heart_uid()]["max_hp"] == ore.state.organs[ore.organs.heart_uid()]["max_hp"], "no persistent Core stat multiplier")
	var ward := _start("ward")
	var offer: Array = ward.state.reward["options"]
	_check(offer.size() == base.state.reward["options"].size() - 1 and offer[0]["rune"] == "rune.ward" and offer[0]["level"] == 1, "glyph trades one choice for a guaranteed Ward I")
	var guard := _start("guard")
	_check(guard.state.units.size() == base.state.units.size() + 1 and float(guard.state.resources["resource.biomass"]) == float(base.state.resources["resource.biomass"]) - 45.0, "pact trades essence for one starting ally")
	var ordinary := Root.new()
	add_child(ordinary)
	ordinary.set_process(false)
	ordinary.start_run(41839, "biome.catacombs", Profile.new())
	_check(ordinary.state.resources == base.state.resources and ordinary.state.reward == base.state.reward, "ordinary runs keep their original start")
	ore.state.phase = "lost"
	_check(Saves.save_sprout(ore.state) and Saves.expedition_inheritances().is_empty(), "a loss buys nothing")
	base.state.phase = "won"
	base.state.wave = 7
	_check(Saves.save_sprout(base.state) and Saves.expedition_inheritances().is_empty(), "cleared wave flag alone does not award a milestone")
	base.state.stats["bosses_slain"] = 1
	_check(Saves.save_sprout(base.state) and Saves.expedition_inheritances() == ["ore"], "boss victory awards the first unlock on checkpoint")
	_check(not FileAccess.file_exists(Saves.expedition_path() + ".bak"), "first unlock wrote one profile")
	_check(Saves.record_expedition_victory(base.state) and not FileAccess.file_exists(Saves.expedition_path() + ".bak"), "replaying same checkpoint does not rewrite or duplicate the award")
	var s: int = base.creatures.spawn_creature("species.blood_tick", base.creatures.spawn_cell_near(base.organs.heart_uid()))
	_check(s >= 0, "spawned an eligible survivor")
	if s < 0:
		_end_test()
		return
	base.state.units[s]["xp"] = 11
	_check(base.creatures.choose_evolution(s, "form.ember_ooze"), "selected a real evolution")
	_check(Saves.save_sprout(base.state) and Saves.expedition_inheritances() == ["ore", "ward"], "surviving evolution earns the glyph")
	var leg = Expedition.prepare_leg(base, -1, "resource.biomass")
	if not _check(leg != null, "result can cross into the Mines"):
		_end_test()
		return
	leg.phase = "won"
	leg.wave = 7
	leg.stats["bosses_slain"] = 1
	_check(Saves.save_sprout(leg) and Saves.expedition_inheritances() == ["ore", "ward", "guard"], "Mines boss completes the third unlock")
	_check(not FileAccess.file_exists(Saves.campaign_path()), "expedition unlocks do not touch campaign progress")
	Saves.discard_sprout()
	_check(Saves.expedition_inheritances().size() == 3, "the next run retains the milestone set")
	menu._show_main()
	await get_tree().process_frame
	menu.find_child("Expedition", true, false).pressed.emit()
	await get_tree().process_frame
	for tag in ["standard", "ore", "ward", "guard"]:
		_check(menu.find_child("ExpeditionPack_" + tag, true, false) != null, "next expedition can pick " + tag)
	if shot != "":
		await get_tree().create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		_check(frame != null and frame.save_png(shot) == OK, "saved the actual inheritance screen")
	_end_test()

func _start(pack: String) -> Root:
	var run := Root.new()
	add_child(run)
	run.set_process(false)
	var expedition := Expedition.new_state(41839)
	expedition["pack"] = pack
	run.start_run(41839, Expedition.ROUTE[0], Profile.new(), 0, expedition)
	return run

func _check(ok: bool, label: String) -> bool:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
	return ok

func _end_test() -> void:
	print("EXPEDITION LEGACY: %d failed" % failures)
	get_tree().quit(1 if failures else 0)
