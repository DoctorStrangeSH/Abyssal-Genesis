extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", msg)


func _exercise() -> void:
	root.get_node("Meta").no_save = true
	root.get_node("Loc").set_language("ru" if OS.get_cmdline_user_args().has("--ru") else "en", false)
	var game = load("res://scenes/ag/sandbox.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var sp = game.sp
	sp.set_process(false)
	var core: int = sp.organs.heart_uid()
	var ore := "resource.ore"
	var essence := "resource.biomass"
	sp.economy.apply(ore, -sp.economy.amount(ore), "test")
	sp.economy.apply(essence, -sp.economy.amount(essence), "test")
	game._open_family("economy")
	game._refresh_bench()
	var price = game.buttons["organ.ore_drill"].get_node("MachinePrice")
	_check(price.text == game._shortfall({essence: 30}), "missing resources on the dock")
	sp.economy.apply(essence, 100, "test")
	game._refresh_bench()
	_check(price.text == price.get_meta("base_price"), "affordable again")
	sp.runes.socket(sp.runes.add_rune("rune.fire"), core)
	var ice: int = sp.runes.add_rune("rune.ice")
	game._open_structure(core)
	for i in 6:
		await process_frame
	var preview = game.breed_box.find_child("RuneFusion", true, false)
	_check(preview != null and preview.is_visible_in_tree(), "visible recipe")
	_check(game.upgrade_shortfall.visible and game.upgrade_shortfall.text.contains("20"), "short by 20 ore")
	var pane: Rect2 = game.breed_panel.get_global_rect()
	print("Panel ", pane)
	_check(root.get_visible_rect().encloses(pane), "panel contained")
	var chosen := false
	for button in game.breed_box.find_children("*", "Button", true, false):
		if button.get_meta("socket_rune", -1) == ice:
			button.pressed.emit()
			chosen = true
			break
	_check(chosen and sp.state.runes[ice].host == core, "apply the forecast rune")
	_check(game.view.rings.any(func(r): return r.get("icon") == "icon.rune.ice"), "rune feedback")
	sp.economy.apply(ore, 80, "test")
	for i in 6:
		await process_frame
	for level in [2, 3]:
		var button = game.breed_box.find_child("Strengthen", true, false)
		var summary = game.breed_box.find_child("UpgradePreview", true, false)
		if button == null or button.disabled or summary == null:
			_check(false, "upgrade available")
			break
		var forecast: String = summary.text
		button.pressed.emit()
		for i in 5:
			await process_frame
		var machine: Dictionary = sp.state.organs[core]
		_check(machine.level == level and forecast.contains("→ " + str(roundi(machine.max_hp))), "predicted HP")
	_check(game.breed_box.find_child("Strengthen", true, false) == null, "no fourth tier")
	print("WORKSHOP: %d failed" % failures)
	quit(1 if failures else 0)
