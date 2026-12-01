extends "res://tests/ag/unit_case.gd"
## Design 5.13: a line that killed enough invaders takes an evolution branch for the rest of the sprout.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func test_a_line_earns_and_takes_a_branch() -> void:
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(12, "biome.catacombs", c)
	sp.state.mods["no_quirks"] = 1   # Design 6.4: compare without random quirks
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var g: int = sp.creatures.spawn_creature("species.bone_crawler", sp.creatures.spawn_cell_near(sp.organs.heart_uid()))
	var hp0 := float(sp.state.units[g]["max_hp"])
	check(sp.creatures.branch_ready().is_empty(), "nothing earned yet")
	for i in int(Defs.BRANCHES["kills"]):
		var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", sp.creatures.cell_of(sp.state.units[g]))
		sp.creatures._die(e, g)
	eq(sp.creatures.branch_ready(), ["species.bone_crawler"], "the golems earned a branch")
	check(not sp.creatures.choose_branch("species.bone_crawler", "branch.nothing"), "unknown branch refused")
	check(sp.creatures.choose_branch("species.bone_crawler", "branch.bulwark"), "Bulwark")
	check(float(sp.state.units[g]["max_hp"]) > hp0 * 1.3, "the golem alive now is tougher")
	var g2: int = sp.creatures.spawn_creature("species.bone_crawler", sp.creatures.spawn_cell_near(sp.organs.heart_uid()))
	check(float(sp.state.units[g2]["max_hp"]) > hp0 * 1.3, "and so is the next one")
	check(sp.creatures.branch_ready().is_empty(), "taken once")
	var back = Sprout.unpack(sp.state.pack())
	eq(str(back.branches.get("species.bone_crawler", "")), "branch.bulwark", "saved with the sprout")
	sp.free()
