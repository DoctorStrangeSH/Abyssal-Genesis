extends "res://tests/ag/unit_case.gd"
## Design 6.4: creatures are born with random quirks; every line has an ability that fires in battle.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(23, "biome.catacombs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func test_quirks_vary_and_change_stats() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var kinds := {}
	var some := 0
	for i in 30:
		var uid: int = sp.creatures.spawn_creature("species.bone_crawler", at)
		if uid < 0:
			continue
		var qs: Array = sp.state.units[uid].get("quirks", [])
		check(qs.size() <= 2, "at most two quirks")
		if not qs.is_empty():
			some += 1
		for q in qs:
			kinds[q] = true
		check(not (qs.has("quirk.thick") and qs.has("quirk.frail")), "no contradictions")
		if qs == ["quirk.thick"]:
			check(float(sp.state.units[uid]["max_hp"]) > float(Defs.SPECIES["species.bone_crawler"]["stats"]["hp"]), "Thick-skinned is tougher")
		sp.creatures._die(uid, -1)
	check(some >= 10, "most creatures have a quirk")
	check(kinds.size() >= 5, "many different quirks")
	var keep: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var back = Sprout.unpack(sp.state.pack())
	eq(back.units[keep].get("quirks", []), sp.state.units[keep].get("quirks", []), "quirks are saved")
	sp.free()


func test_every_line_has_an_ability() -> void:
	for sid in Defs.SPECIES:
		check(Defs.SKILLS.has(sid), "%s has an ability" % sid)


func test_a_golem_slams_and_stuns() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var g: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", at)
	var u: Dictionary = sp.state.units[g]
	u["skill_cd"] = 0.0
	u["target"] = e
	u["target_kind"] = "unit"
	check(sp.creatures.use_skill(u), "Ground Slam")
	check(float(sp.state.units[e]["stun_t"]) > 0.0, "the pilgrim is stunned")
	check(float(u["skill_cd"]) > 0.0, "and the slam must recharge")
	check(not sp.creatures.use_skill(u), "not twice at once")
	sp.free()


func test_a_wisp_mends_the_hurt() -> void:
	var sp = _run()
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var w: int = sp.creatures.spawn_creature("species.lymphatic", at)
	var g: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	sp.state.units[g]["hp"] = 10.0
	sp.state.units[w]["skill_cd"] = 0.0
	check(sp.creatures.use_skill(sp.state.units[w]), "Soul Mend")
	check(float(sp.state.units[g]["hp"]) > 10.0, "the golem is healed")
	sp.free()
