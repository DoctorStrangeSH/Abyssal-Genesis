extends "res://tests/ag/unit_case.gd"
## Act II, first biome: Mushroom Depths - spores, Ivara (IV), Mother of Plague.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int, c = null):
	if c == null:
		c = Campaign.new()
		c.flags["prologue"] = true
		c.flags["fungal_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.fungal", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	return sp


func _free_cell(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func test_spores_seed_spread_and_save() -> void:
	var sp = _run(3)
	var n0: int = sp.spores.count()
	check(n0 > 0, "patches at the start")
	var caps := 0
	for v in sp.state.grid.tissue:
		if v == Grid.T_CAP:
			caps += 1
	check(caps >= 2, "spore caps")
	sp.invasions.choose(-1)
	check(not sp.state.spores_plan.is_empty(), "spread planned in preparation")
	sp.invasions.start_wave()
	check(sp.spores.count() > n0, "spread at the wave start")
	var loaded = Sprout.unpack(sp.state.pack())
	eq(loaded.grid.spore, sp.state.grid.spore, "spores saved")
	var cat = SproutRoot.new()
	cat.start_run(3, "biome.catacombs", Campaign.new())
	eq(cat.spores.count(), 0, "no spores in the Catacombs")
	cat.free()
	sp.free()


func test_spores_hurt_order_and_abyss_unless_allied() -> void:
	var sp = _run(5)
	sp.invasions.choose(-1)
	var c := _free_cell(sp)
	sp.spores.plant(c, 0)
	var e: int = sp.creatures.spawn_enemy("enemy.knight", c)
	var z: int = sp.creatures.spawn_creature("species.blood_tick", c)
	var he := float(sp.state.units[e]["hp"])
	sp.state.units[z]["hp"] = float(sp.state.units[z]["max_hp"]) * 0.5
	var hz := float(sp.state.units[z]["hp"])
	sp.spores.tick(1.0)
	check(float(sp.state.units[e]["hp"]) < he, "the Order is poisoned")
	check(float(sp.state.units[e]["slow_t"]) > 0.0, "and slowed")
	check(float(sp.state.units[z]["hp"]) < hz, "your creature too")
	sp.state.mods["spore_ally"] = 1
	var hz2 := float(sp.state.units[z]["hp"])
	sp.spores.tick(1.0)
	check(float(sp.state.units[z]["hp"]) > hz2, "allied: spores heal")
	sp.free()


func test_burners_burn_bearers_plant_children_burst() -> void:
	var sp = _run(7)
	sp.invasions.choose(-1)
	var c := _free_cell(sp)
	sp.spores.plant(c, 0)
	var b: int = sp.creatures.spawn_enemy("enemy.burner", c)
	sp.spores.tick(0.1)
	check(not sp.spores.on_spore(c), "the Burner burned it")
	sp.creatures.hurt(-1, b, 9999.0, "test")
	var ch: int = sp.creatures.spawn_enemy("enemy.spore_child", c)
	var g0: float = sp.economy.amount("resource.genome")
	sp.creatures.hurt(-1, ch, 9999.0, "test")
	check(sp.spores.on_spore(c), "the Child burst into spores")
	var k: int = sp.creatures.spawn_enemy("enemy.pilgrim", c)
	sp.creatures.hurt(-1, k, 9999.0, "test")
	check(sp.economy.amount("resource.genome") > g0, "death on spores feeds shards")
	sp.free()


func test_ivara_decision() -> void:
	for option in ["ally", "refuse"]:
		var sp = _run(9)
		var c = sp.campaign
		sp.invasions.choose(-1)
		sp.state.wave = int(Defs.STORY["ivara_after_wave"])
		sp.state.phase = "prep"
		sp.state.alerts.clear()
		sp.story.tick(0.1)
		eq(str(sp.state.story["current"].get("id", "")), "scene.ivara", "Ivara comes")
		var guard := 0
		while sp.story.active() and not sp.story.at_choice() and guard < 20:
			sp.story.advance()
			guard += 1
		var gen: float = sp.economy.amount("resource.genome")
		sp.story.choose(option)
		eq(str(c.decisions["IV"]), option, "IV saved")
		if option == "ally":
			eq(int(sp.state.mods.get("spore_ally", 0)), 1, "spores on your side")
			sp.state.wave = 4
			sp.invasions._plan_next()
			var burners := 0
			for q in sp.state.next_wave["queue"]:
				check(str(Defs.ENEMIES.get(str(q["enemy"]), {}).get("faction", "")) != "faction.spore", "no Children of the Spore")
				if str(q["enemy"]) == "enemy.burner":
					burners += 1
			check(burners >= int(Defs.STORY["ivara_burners"]), "the Order sends Burners")
			var sp2 = _run(10, c)
			eq(int(sp2.state.mods.get("spore_ally", 0)), 1, "the alliance holds in the next sprout")
			sp2.free()
		else:
			check(sp.economy.amount("resource.genome") > gen or sp.economy.amount("resource.genome") >= 119.0, "samples")
			eq(int(sp.state.mods.get("spore_immune", 0)), 1, "creatures bear the spores")
			var cc := _free_cell(sp)
			sp.spores.plant(cc, 0)
			var z: int = sp.creatures.spawn_creature("species.blood_tick", cc)
			var hz := float(sp.state.units[z]["hp"])
			sp.spores.tick(1.0)
			eq(float(sp.state.units[z]["hp"]), hz, "no poison for your creatures")
		sp.free()


func test_plague_mother() -> void:
	var sp = _run(11)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var c := _free_cell(sp)
	var b: int = sp.bosses.spawn("boss.plague_mother", c)
	var u: Dictionary = sp.state.units[b]
	var crowd: Array = []
	for i in 3:
		crowd.append(sp.creatures.spawn_creature("species.blood_tick", c))
	u["cloud_cd"] = 0.0
	sp.bosses.tick(0.1)
	check(not (u["cloud"] as Dictionary).is_empty(), "cloud telegraphed")
	for i in 25:
		sp.bosses.tick(0.1)
	check(float(sp.state.units[crowd[0]]["infect_t"]) > 0.0, "the crowd is infected")
	check(sp.spores.on_spore(c), "spores where it fell")
	# phase 2: enthral creatures on spores, then they come back
	u["hp"] = float(u["max_hp"]) * 0.6
	sp.bosses.tick(0.1)
	u["charm_cd"] = 0.0
	sp.bosses.tick(0.1)
	eq(str(sp.state.units[crowd[0]]["team"]), "order", "enthralled")
	for i in 70:
		sp.creatures._timers(sp.state.units[crowd[0]], 0.1)
	eq(str(sp.state.units[crowd[0]]["team"]), "abyss", "comes back")
	# phase 3: roots and heals on spores, unless burning
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	var h0 := float(u["hp"])
	sp.bosses.tick(1.0)
	check(bool(u["rooted"]), "rooted")
	check(float(u["hp"]) > h0, "heals on spores")
	u["burn_t"] = 2.0
	var h1 := float(u["hp"])
	sp.bosses.tick(1.0)
	eq(float(u["hp"]), h1, "not while burning")
	sp.free()
