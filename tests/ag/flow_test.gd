extends Node
## Stage 11 flow: menu -> new sprout (prologue) -> autosave -> continue (ironman) -> end -> the Sleep.
## xvfb-run godot --rendering-driver opengl3 res://tests/ag/flow_test.tscn   (prints FLOW TEST: N failed)

var driver := false
var fails := 0


func _ready() -> void:
	if not driver:
		var d = load("res://tests/ag/flow_test.gd").new()
		d.driver = true
		get_tree().root.add_child.call_deferred(d)
		return
	Saves.dir = "user://ag_flowtest/"
	for f in ["campaign.json", "campaign.json.bak", "sprout.json", "sprout.json.bak"]:
		DirAccess.remove_absolute(Saves.dir + f)
	await _frames(2)
	get_tree().change_scene_to_file("res://scenes/ag/menu.tscn")
	await _frames(5)
	_check(get_tree().current_scene.name == "Menu", "menu opens")
	get_tree().current_scene._start("new")
	await _frames(10)
	var run = get_tree().current_scene
	_check(run.run_mode, "run scene")
	_check(run.sp.story.active() and str(run.sp.state.story["current"]["id"]) == "scene.prologue", "prologue at the first sprout")
	run.sp.story.skip()
	run.sp.invasions.choose(0)
	for i in 300:
		run.sp.step()
	var tick: int = run.sp.state.tick
	var h: int = run.sp.state.state_hash()
	run._save_and_exit()
	await _frames(5)
	_check(Saves.has_sprout(), "sprout saved")
	_check(get_tree().current_scene.name == "Menu", "back in the menu")
	get_tree().current_scene._start("continue")
	await _frames(10)
	run = get_tree().current_scene
	_check(run.sp.state.tick >= tick and run.sp.state.tick - tick < 20, "continued where it stopped (%d -> %d)" % [tick, run.sp.state.tick])
	_check(h != 0, "state hash")
	_check(not Saves.has_sprout(), "ironman: the file is consumed")
	_check(run.sp.campaign.act == 1, "campaign loaded (Act I)")
	run.sp.state.phase = "lost"
	run.sp.state.lost = true
	await _frames(3)
	run.sp.story.skip()
	await _frames(3)
	run._fall_asleep()
	await _frames(5)
	var menu = get_tree().current_scene
	_check(menu.name == "Menu", "the Sleep is in the menu")
	_check(menu.campaign.sprouts == 1, "the sprout is counted")
	_check(not menu.sleep_lines.is_empty(), "while you slept")
	print("FLOW TEST: %d failed" % fails)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		fails += 1
