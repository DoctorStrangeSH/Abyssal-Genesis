extends "res://tests/ag/unit_case.gd"
## Design 6.2: the night is the old preparation stretched in real time; meeting the dawn plays the rest at once.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(8, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func test_meeting_the_dawn_is_the_same_as_waiting() -> void:
	var a = _run()
	var b = _run()
	a.night_scale = float(Defs.WAVES["night_scale"])
	check(a.night_left() > float(a.state.phase_t) * 4.0, "the night is long in real time")
	a.request_dawn()
	a._process(0.0)
	check(a.dawn_requested, "the first batch leaves time for the UI")
	var frames := 1
	while a.dawn_requested and frames < 600:
		a._process(0.0)
		frames += 1
	eq(str(a.state.phase), "wave", "the day has come")
	var n := 0
	while str(b.state.phase) == "prep" and n < 4000:
		b.step()
		n += 1
	eq(a.state.tick, b.state.tick, "the same simulated night")
	eq(a.state.state_hash(), b.state.state_hash(), "frame batching does not alter the run")
	eq(snappedf(float(a.state.resources["resource.biomass"]), 0.01), snappedf(float(b.state.resources["resource.biomass"]), 0.01), "the same essence")
	a.free()
	b.free()
