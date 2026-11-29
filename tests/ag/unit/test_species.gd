extends "res://tests/ag/unit_case.gd"
## Creatures opened by rooting biomes: Wailing Skull (ranged), Bone Reaper (cleave), Brass Thrall (wades, shocks).

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(rooted: Array, biome: String = "biome.catacombs"):
	var c = Campaign.new()
	c.flags["prologue"] = true
	c.rooted = rooted.duplicate()
	var sp = SproutRoot.new()
	sp.start_run(31, biome, c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


func _gate(sp) -> int:
	var hu: int = sp.organs.heart_uid()
	for c in sp.creatures.paths.stand_cells(sp.organs.cells_of(hu)):
		var g: int = sp.organs.place("organ.incubator", c)
		if g >= 0:
			return g
	return -1


func test_locked_until_rooted() -> void:
	var sp = _run([])
	var g := _gate(sp)
	check(g >= 0, "a Gate")
	sp.economy.apply("resource.biomass", 200.0, "test")
	sp.economy.apply("resource.genome", 50.0, "test")
	check(not sp.creatures.can_breed(g, "species.skull")["ok"], "the Skull is locked on a fresh campaign")
	check(sp.creatures.can_breed(g, "species.bone_crawler")["ok"], "the Golem is not")
	sp.free()
	var sp2 = _run(["biome.catacombs", "biome.roots"])
	var g2 := _gate(sp2)
	sp2.economy.apply("resource.biomass", 200.0, "test")
	sp2.economy.apply("resource.genome", 50.0, "test")
	check(sp2.creatures.can_breed(g2, "species.skull")["ok"], "rooted Catacombs open the Skull")
	check(sp2.creatures.can_breed(g2, "species.reaper")["ok"], "rooted Roots open the Reaper")
	check(not sp2.creatures.can_breed(g2, "species.thrall")["ok"], "the Thrall waits for the Mines")
	var loaded = load("res://scripts/ag/run/sprout_state.gd").unpack(sp2.state.pack())
	eq(loaded.mods.get("species", []), sp2.state.mods["species"], "opened creatures saved")
	sp2.free()


func test_skull_shoots_from_range() -> void:
	var sp = _run(["biome.catacombs"])
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var c: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]
	var s: int = sp.creatures.spawn_creature("species.skull", c)
	check(sp.creatures.reach(sp.state.units[s]) > 3.0, "long reach")
	eq(sp.creatures.reach(sp.state.units[sp.creatures.spawn_creature("species.bone_crawler", c)]), float(Defs.AI["attack_range"]), "a Golem fights in melee")
	sp.free()


func test_reaper_cleaves() -> void:
	var sp = _run(["biome.catacombs", "biome.roots"])
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var c: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]
	var r: int = sp.creatures.spawn_creature("species.reaper", c)
	var a: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var b: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var hb := float(sp.state.units[b]["hp"])
	sp.creatures._strike_unit(r, a)
	check(float(sp.state.units[b]["hp"]) < hb, "the swing cut the knight next to the target")
	sp.free()
