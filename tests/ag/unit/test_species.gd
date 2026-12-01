extends "res://tests/ag/unit_case.gd"
## Creatures opened by rooting biomes: Wailing Skull (ranged), Bone Reaper (cleave), Brass Thrall (wades, shocks).

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")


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


## The summoner that calls this line (Design 5.4): the Gate, or its own nest, placed by the Core.
func _summoner(sp, sid: String) -> int:
	var home := str(Reg.get_def(sid).get("home", "organ.incubator"))
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == home:
			return int(uid)
	sp.economy.apply("resource.biomass", 80.0, "test")
	sp.economy.apply("resource.genome", 20.0, "test")
	sp.economy.apply("resource.ore", 20.0, "test")
	var hu: int = sp.organs.heart_uid()
	var hc: Vector2i = sp.organs.cells_of(hu)[0]
	return _near(sp, home, hc)


## Design 6.3: summoners stand outside the Core's hall; the nearest spot that joins the network.
func _near(sp, def_id: String, hc: Vector2i) -> int:
	var spots: Array = []
	for dy in range(-14, 15):
		for dx in range(-14, 15):
			spots.append(hc + Vector2i(dx, dy))
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	for c in spots:
		var n: int = sp.organs.place_joined(def_id, c)
		if n >= 0:
			return n
	return -1


func _gate(sp) -> int:
	return _near(sp, "organ.incubator", sp.organs.cells_of(sp.organs.heart_uid())[0])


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
	check(not sp2.creatures.can_breed(g2, "species.skull")["ok"], "the Gate does not call the Skull (Design 5.4)")
	check(sp2.creatures.can_breed(_summoner(sp2, "species.skull"), "species.skull")["ok"], "rooted Catacombs open the Skull at the Hunter's Nest")
	check(sp2.creatures.can_breed(_summoner(sp2, "species.reaper"), "species.reaper")["ok"], "rooted Roots open the Reaper")
	check(not sp2.creatures.can_breed(_summoner(sp2, "species.thrall"), "species.thrall")["ok"], "the Thrall waits for the Mines")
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


func test_later_biomes_open_their_creatures() -> void:
	var opens := {"species.puffcap": "biome.fungal", "species.lantern": "biome.labs", "species.salamander": "biome.ash",
		"species.crystal_guard": "biome.crystal", "species.echo_kin": "biome.nerve"}
	var sp = _run([])
	var g := _gate(sp)
	sp.economy.apply("resource.biomass", 200.0, "test")
	sp.economy.apply("resource.genome", 80.0, "test")
	for sid in opens:
		check(not sp.creatures.can_breed(g, sid)["ok"], "%s locked" % sid)
	sp.free()
	var sp2 = _run(opens.values())
	var g2 := _gate(sp2)
	sp2.economy.apply("resource.biomass", 200.0, "test")
	sp2.economy.apply("resource.genome", 80.0, "test")
	for sid in opens:
		check(sp2.creatures.can_breed(_summoner(sp2, sid), sid)["ok"], "%s opened by %s" % [sid, opens[sid]])
	var u: int = sp2.creatures.spawn_creature("species.salamander", sp2.creatures.paths.stand_cells(sp2.organs.cells_of(sp2.organs.heart_uid()))[1])
	check(sp2.fire.fireproof(sp2.state.units[u]), "the Salamander walks through fire")
	var l: int = sp2.creatures.spawn_creature("species.lantern", sp2.creatures.paths.stand_cells(sp2.organs.cells_of(sp2.organs.heart_uid()))[2])
	check(sp2.creatures.reach(sp2.state.units[l]) > 3.0, "the Lantern strikes from afar")
	sp2.free()
