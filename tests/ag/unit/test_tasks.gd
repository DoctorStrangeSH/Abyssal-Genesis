extends "res://tests/ag/unit_case.gd"
## Design 6.7: tasks of the night and the day, with rewards.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(41, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func test_a_night_brings_two_tasks() -> void:
	var sp = _run()
	for i in 6:
		sp.step()
	eq(sp.state.tasks.size(), 2, "one for the night, one for the day")
	eq(str(sp.state.tasks[0]["when"]), "night", "first the night")
	eq(str(sp.state.tasks[1]["when"]), "day", "then the day")
	var back = Sprout.unpack(sp.state.pack())
	eq(back.tasks.size(), 2, "tasks are saved")
	sp.free()


func test_a_counting_task_pays_when_done() -> void:
	var sp = _run()
	for i in 6:
		sp.step()
	var t: Dictionary = {}
	for tk in sp.state.tasks:
		if str(tk["when"]) == "night":
			t = tk
	var d: Dictionary = sp.tasks.def_of(t)
	var before: Dictionary = {}
	for r in d["reward"]:
		if str(r).begins_with("resource."):
			before[r] = sp.economy.amount(str(r))
	sp.state.stats[str(d["stat"])] = int(sp.state.stats.get(str(d["stat"]), 0)) + int(t["need"])
	for i in 6:
		sp.step()
	check(bool(t["done"]), "done")
	for r in before:
		check(sp.economy.amount(str(r)) > float(before[r]) - 0.01, "rewarded")
	eq(int(sp.state.stats.get("tasks_done", 0)), 1, "counted")
	sp.free()
