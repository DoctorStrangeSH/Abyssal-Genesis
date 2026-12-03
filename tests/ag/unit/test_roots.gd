extends "res://tests/ag/unit_case.gd"
## Act I, second biome: Root Passages - essence veins, growing roots, Seekers, Wild Offshoots.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int):
	var c = Campaign.new()
	c.flags["prologue"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.roots", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	return sp


func test_map_has_essence_veins() -> void:
	for sd in [1, 2, 3]:
		var sp = _run(sd)
		var veins := 0
		for i in sp.state.grid.tissue.size():
			if sp.state.grid.tissue[i] == Grid.T_VEIN:
				veins += 1
		check(veins >= 2, "seed %d: essence veins (%d)" % [sd, veins])
		sp.free()


func test_catacombs_unchanged() -> void:
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs", Campaign.new())
	check(sp.state.roots_plan.is_empty(), "no root plan in the Catacombs")
	eq(sp.invasions.w("boss"), "boss.iron_executioner", "Catacombs boss")
	sp.free()


func test_roots_plan_and_apply_keep_routes() -> void:
	for sd in [11, 12, 13, 14]:
		var sp = _run(sd)
		sp.invasions.choose(-1)
		var plan: Dictionary = sp.state.roots_plan
		check(not plan.is_empty(), "seed %d: a plan in preparation" % sd)
		check((plan["grow"] as Array).size() >= 1, "seed %d: roots will grow" % sd)
		var v: int = sp.state.grid_version
		sp.invasions.start_wave()
		check(sp.state.roots_plan.is_empty(), "plan used")
		check(sp.state.grid_version > v, "the grid changed")
		var heart: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
		var reach: Dictionary = sp.state.grid.flood_floor(heart)
		for e in sp.state.grid.entrances:
			check(reach.has(e), "seed %d: entrance %s still reaches the Core" % [sd, e])
		for p in plan["grow"]:
			var c := Vector2i(int(p[0]), int(p[1]))
			if not sp.state.grid.is_floor(c):
				eq(sp.state.grid.tissue_at(c), Grid.T_ROOT, "grown cells are roots")
		sp.free()


func test_roots_deterministic_and_saved() -> void:
	var a = _run(21)
	var b = _run(21)
	a.invasions.choose(-1)
	b.invasions.choose(-1)
	eq(a.state.roots_plan, b.state.roots_plan, "same seed, same roots")
	var loaded = Sprout.unpack(a.state.pack())
	eq(loaded.roots_plan, a.state.roots_plan, "plan survives a save")
	a.free()
	b.free()


func test_seeker_steals_flees_and_returns_loot() -> void:
	var sp = _run(31)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))
	var uid: int = sp.creatures.spawn_enemy("enemy.seeker", stand[0])
	var before: float = sp.economy.amount("resource.biomass")
	for i in 60:
		sp.step()
		if float(sp.state.units.get(uid, {}).get("loot", 0.0)) > 0.0:
			break
	check(sp.state.units.has(uid), "the Seeker lives")
	var loot := float(sp.state.units[uid].get("loot", 0.0))
	check(loot > 0.0, "it stole essence")
	check(sp.economy.amount("resource.biomass") < before + 5.0, "the stock went down")
	eq(str(sp.state.units[uid]["state"]), "flee", "and runs")
	var mid: float = sp.economy.amount("resource.biomass")
	sp.creatures.hurt(-1, uid, 999.0, "test")
	check(sp.economy.amount("resource.biomass") >= mid + loot - 0.01, "killed: the essence comes back")
	# one that reaches the exit keeps it
	var e: Vector2i = sp.state.grid.entrances[0]
	var u2: int = sp.creatures.spawn_enemy("enemy.seeker", e)
	sp.state.units[u2]["loot"] = 10.0
	sp.step()
	check(not sp.state.units.has(u2), "escaped through the entrance")
	eq(int(sp.state.stats.get("loot_lost", 0)), 10, "loss counted")
	sp.free()


func test_root_waves_and_vein_altar() -> void:
	var sp = _run(41)
	var kinds := {}
	for n in range(1, 4):
		sp.state.wave = n - 1
		sp.invasions._plan_next()
		for q in sp.state.next_wave["queue"]:
			kinds[str(q["enemy"])] = true
	check(kinds.has("enemy.offshoot") or kinds.has("enemy.seeker"), "new enemies in the Root Passages")
	eq(sp.invasions.w("boss"), "boss.first_hunger" if Defs.BOSSES.has("boss.first_hunger") else "", "biome boss")
	# an Altar on an essence vein gives essence
	var placed := -1
	for i in sp.state.grid.tissue.size():
		if sp.state.grid.tissue[i] == Grid.T_VEIN:
			var c := Vector2i(i % sp.state.grid.w, i / sp.state.grid.w)
			for off in [Vector2i(0, 0), Vector2i(-1, 0)]:
				if placed < 0 and sp.organs.can_place("organ.stomach", c + off)["ok"]:
					placed = sp.organs.place("organ.stomach", c + off)
	if placed >= 0:
		check(sp.economy.on_vein(placed), "on the vein")
		sp.state.organs[placed]["state"] = "normal"
		var found := false
		for f in sp.economy.rates():
			if str(f["source"]) == "Essence vein":
				found = true
		check(found, "the vein feeds essence")
	sp.free()


## First Hunger: heals from bites, sheds offshoots after a telegraph, then rushes the Core and takes more damage.
func test_first_hunger_phases() -> void:
	var sp = _run(51)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var cell: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]
	var b: int = sp.bosses.spawn("boss.first_hunger", cell)
	check(b >= 0, "spawned")
	var u: Dictionary = sp.state.units[b]
	check(float(u["devour"]) > 0.0, "phase 1 devours")
	# a bite of a structure heals it
	u["hp"] = float(u["max_hp"]) * 0.8
	var hp0 := float(u["hp"])
	u["cd"] = 0.0
	sp.creatures._strike_organ(u, hu)
	check(float(u["hp"]) > hp0, "healed from the bite")
	# phase 2: swell, then offshoots
	u["hp"] = float(u["max_hp"]) * 0.6
	sp.bosses.tick(0.1)
	eq(int(u["phase"]), 2, "phase 2")
	u["spawn_cd"] = 0.0
	var before: int = sp.creatures.team_units("order").size()
	sp.bosses.tick(0.1)
	check(float(u["swell_t"]) > 0.0, "telegraphed swell")
	eq(sp.creatures.team_units("order").size(), before, "nothing yet")
	for i in 20:
		sp.bosses.tick(0.1)
	check(sp.creatures.team_units("order").size() >= before + 2, "offshoots shed")
	# phase 3: starving
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	eq(int(u["phase"]), 3, "phase 3")
	eq(float(u["devour"]), 0.0, "no more healing")
	eq(sp.creatures._invader_goal(u), hu, "goes for the Core")
	var hp1 := float(u["hp"])
	sp.creatures.hurt(-1, b, 10.0, "test")
	check(hp1 - float(u["hp"]) > 10.0, "takes extra damage")
	sp.free()


## Brann leads a Root Passages wave, surrenders when beaten, and E1 is decided in his scene.
func test_brann_surrender_and_e1() -> void:
	for option in ["spare", "devour"]:
		var sp = _run(61)
		var c = sp.campaign
		sp.invasions.choose(-1)
		sp.state.wave = int(Defs.STORY["brann_wave"]) - 1
		sp.state.phase = "prep"
		sp.invasions._plan_next()
		sp.story.tick(0.1)
		var has := false
		for q in sp.state.next_wave["queue"]:
			has = has or str(q["enemy"]) == "enemy.brann"
		check(has, "Brann leads the wave")
		sp.story.tick(0.1)
		var count := 0
		for q in sp.state.next_wave["queue"]:
			if str(q["enemy"]) == "enemy.brann":
				count += 1
		eq(count, 1, "only once")
		sp.state.phase = "wave"
		var b: int = sp.creatures.spawn_enemy("enemy.brann", sp.state.grid.entrances[0])
		sp.creatures.hurt(-1, b, float(sp.state.units[b]["max_hp"]) * 0.7, "test")
		check(not sp.state.units.has(b), "he surrendered")
		eq(int(sp.state.stats.get("surrenders", 0)), 1, "counted")
		check((sp.state.story["queue"] as Array).has("scene.brann"), "his scene waits")
		sp.state.phase = "prep"
		sp.state.alerts.clear()
		sp.story.poll()
		eq(str(sp.state.story["current"].get("id", "")), "scene.brann", "plays when calm")
		var guard := 0
		while sp.story.active() and not sp.story.at_choice() and guard < 20:
			sp.story.advance()
			guard += 1
		var ess: float = sp.economy.amount("resource.biomass")
		sp.story.choose(option)
		eq(str(c.decisions["E1"]), option, "E1 saved")
		if option == "spare":
			check(c.flags.has("evidence_photo"), "evidence")
			sp.state.wave = 4
			sp.invasions._plan_next()
			for q in sp.state.next_wave["queue"]:
				check(str(q["enemy"]) != "enemy.seeker", "no more Seekers")
		else:
			check(sp.economy.amount("resource.biomass") > ess or sp.economy.amount("resource.biomass") >= 299.0, "absorbed")
		sp.free()


## Finds: click to read once per campaign; listed in the Archive.
func test_finds() -> void:
	var sp = _run(71)
	var relic := -1
	for i in sp.state.grid.tissue.size():
		if sp.state.grid.tissue[i] == Grid.T_RELIC:
			relic = i
	check(relic >= 0, "the wooden sword lies somewhere in the roots")
	sp.invasions.choose(-1)
	check(sp.story.find("find.wooden_sword"), "found")
	sp.story.poll()
	eq(str(sp.state.story["current"].get("id", "")), "scene.wooden_sword", "its scene")
	sp.story.skip()
	check(sp.campaign.flags.has("find.wooden_sword"), "remembered")
	check(not sp.story.find("find.wooden_sword"), "only once")
	var text: String = load("res://scripts/ag/ui/archive_text.gd").build(sp.campaign)
	check(text.contains("Wooden sword") or text.contains("Деревянный"), "in the Archive")
	sp.free()

func test_forecast_matches_dawn_and_updates_when_a_channel_holds_a_passage() -> void:
	var sp = _run(11)
	sp.invasions.choose(-1)
	var before: int = sp.state.state_hash()
	var key: String = sp.roots.forecast_key()
	var paths = sp.roots.forecast_paths(key)
	paths.ensure()
	eq(sp.state.state_hash(), before, "looking at the next routes does not advance or mutate the run")
	var grow: Array = sp.state.roots_plan.get("grow", [])
	check(not grow.is_empty(), "at least one threatened passage")
	if not grow.is_empty():
		var cell := Vector2i(grow[0][0], grow[0][1])
		check(paths.walk.is_point_solid(cell), "unprotected corridor closes in the forecast")
		check(sp.organs.lay_channel(cell), "build a channel on the threatened cell")
		var changed: String = sp.roots.forecast_key()
		check(changed != key, "placing a channel invalidates the cached projected route")
		paths = sp.roots.forecast_paths(changed)
		paths.ensure()
		check(not paths.walk.is_point_solid(cell), "protected corridor stays open in the forecast")
	var core: Array = sp.organs.cells_of(sp.organs.heart_uid())
	var expected: Array = []
	for entry in sp.state.grid.entrances:
		expected.append(paths.path_to_any(entry, paths.stand_cells(core)))
	sp.invasions.start_wave()
	var actual: Array = []
	for entry in sp.state.grid.entrances:
		actual.append(sp.creatures.paths.path_to_any(entry, sp.creatures.paths.stand_cells(core)))
	eq(actual, expected, "the route drawn before dawn matches the path after roots shift")
	sp.free()


## Actual map and invasion rules, with two copies of the same preparation.
func test_corridor_turn_changes_the_route_unless_player_holds_the_old_tile() -> void:
	for seed_value in [41839, 5017, 7319]:
		var a = _run(seed_value)
		var b = _run(seed_value)
		for sp in [a, b]:
			sp.invasions.choose(-1)
			sp.state.wave = 3
			sp.invasions._plan_next()
			sp.roots.plan()
		var plan: Dictionary = a.state.roots_plan
		var turn: Array = plan.get("turn", [])
		check(not turn.is_empty(), "seed %d: scheduled wave uses a paired shift" % seed_value)
		eq(b.state.roots_plan, plan, "same seed and actions produce the same shift")
		eq(Sprout.unpack(a.state.pack()).roots_plan, plan, "paired closure/opening survives the save")
		if not turn.is_empty():
			var p: Array = plan["grow"][0]
			var held := Vector2i(p[0], p[1])
			var before: Dictionary = _root_test_routes(a, a.creatures.paths)
			var free_routes: Dictionary = _root_test_routes(a, a.roots.forecast_paths(a.roots.forecast_key()))
			var use_count := 0
			for e in before:
				if not before[e].has(held):
					continue
				for pair in turn:
					if free_routes[e].has(Vector2i(pair[0], pair[1])) and free_routes[e].size() == before[e].size() + 2:
						use_count += 1
						break
			check(use_count > 0, "an invader must leave the old line and go through the new bend")
			var biomass: float = b.economy.amount("resource.biomass")
			check(b.organs.lay_channel(held), "the contested cell can be held by a real channel")
			check(b.economy.amount("resource.biomass") < biomass, "holding the cell costs resources")
			var held_routes: Dictionary = _root_test_routes(b, b.roots.forecast_paths(b.roots.forecast_key()))
			eq(held_routes, before, "the preview keeps the existing invasion line when the channel holds")
			a.invasions.start_wave()
			b.invasions.start_wave()
			check(not a.state.grid.is_floor(held) and b.state.grid.is_floor(held), "dawn closes only the unprotected corridor")
			eq(_root_test_routes(a, a.creatures.paths), free_routes, "dawn matches the unprotected preview")
			eq(_root_test_routes(b, b.creatures.paths), held_routes, "dawn matches the protected preview")
		a.free()
		b.free()


func _root_test_routes(sp, paths) -> Dictionary:
	var cells: Array = sp.organs.cells_of(sp.organs.heart_uid())
	var goals: Array = paths.stand_cells(cells)
	var routes := {}
	for enemy in sp.invasions.planned_queue():
		var entry := Vector2i(enemy["cell"][0], enemy["cell"][1])
		if not routes.has(entry):
			routes[entry] = paths.path_to_any(entry, goals)
	return routes


func test_new_opening_shortens_a_real_scheduled_approach() -> void:
	var sp = _run(5000)
	sp.invasions.choose(-1)
	# Sixth-wave generated queue on this map includes the entrance west of the Core.
	sp.state.wave = 5
	sp.invasions._plan_next()
	sp.roots.plan()
	var opening: Array = sp.roots.tactical_opening()
	check(not opening.is_empty() and not sp.state.roots_plan.has("turn"), "a true shortcut is planned on the sixth wave")
	check(opening.size() <= 3, "the opening stays local")
	var old_routes: Dictionary = _root_test_routes(sp, sp.creatures.paths)
	var routes: Dictionary = _root_test_routes(sp, sp.roots.forecast_paths(sp.roots.forecast_key()))
	var saved_steps := 0
	for entry in old_routes:
		if not routes[entry].is_empty():
			saved_steps = maxi(saved_steps, old_routes[entry].size() - routes[entry].size())
	check(saved_steps >= 5, "a scheduled entrance actually reaches the Core sooner")
	sp.invasions.start_wave()
	eq(_root_test_routes(sp, sp.creatures.paths), routes, "the opening matches the drawn route at dawn")
	sp.free()
