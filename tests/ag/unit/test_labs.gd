extends "res://tests/ag/unit_case.gd"
## Act III, White Labs: quarantine bulkheads, terminals, batteries, Archivists, the Collector (E3).

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run(seed_value: int, c = null):
	if c == null:
		c = Campaign.new()
		c.flags["prologue"] = true
		c.flags["labs_arrive"] = true
	var sp = SproutRoot.new()
	sp.start_run(seed_value, "biome.labs", c)
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	return sp


func _count(sp, tissue: int) -> int:
	var n := 0
	for v in sp.state.grid.tissue:
		if v == tissue:
			n += 1
	return n


func _near_core(sp) -> Vector2i:
	var hu: int = sp.organs.heart_uid()
	return sp.creatures.paths.stand_cells(sp.organs.cells_of(hu))[0]


func test_map_and_quarantine_plan() -> void:
	var sp = _run(3)
	check(_count(sp, Grid.T_BATTERY) >= 2, "old batteries")
	check(_count(sp, Grid.T_TERMINAL) >= 1, "quarantine terminals")
	sp.invasions.choose(-1)
	check(not sp.state.quarantine_plan.is_empty(), "halls planned for sealing in preparation")
	sp.invasions.start_wave()
	var sealed: int = sp.state.grid.bulkhead.count(1)
	check(sealed > 0, "bulkheads sealed at the wave start")
	# every entrance still reaches the Core
	var hc: Vector2i = _near_core(sp)
	for e in sp.state.grid.entrances:
		check(not sp.creatures.paths.path(e, hc).is_empty(), "entrance %s reaches the Core" % str(e))
	var loaded = Sprout.unpack(sp.state.pack())
	eq(loaded.grid.bulkhead, sp.state.grid.bulkhead, "bulkheads saved")
	sp.state.phase = "reward"
	sp.quarantine.tick(0.1)
	eq(sp.state.grid.bulkhead.count(1), 0, "bulkheads open after the wave")
	sp.free()


func test_terminal_rewrites_the_plan() -> void:
	var sp = _run(4)
	sp.invasions.choose(-1)
	var plan: Array = sp.state.quarantine_plan.duplicate()
	check(not plan.is_empty(), "a plan")
	var room := int(plan[0])
	check(sp.quarantine.toggle(room) != "", "no terminal: the plan stays")
	var t: Vector2i = sp.quarantine.terminals()[0]
	var placed := -1
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if placed < 0:
				placed = sp.organs.place("organ.nerve_node", t + Vector2i(dx, dy))
	check(placed >= 0, "room for a structure by the terminal")
	sp.state.organs[placed]["state"] = "normal"
	eq(sp.quarantine.toggle(room), "", "seized terminal: keep that hall open")
	check(not sp.state.quarantine_plan.has(room), "hall removed from the plan")
	sp.free()


func test_battery_feeds_a_mana_crystal() -> void:
	var sp = _run(5)
	var g = sp.state.grid
	var cell := Vector2i(-1, -1)
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_BATTERY:
			cell = Vector2i(i % g.w, i / g.w)
			break
	var uid: int = sp.organs.place("organ.mana_crystal", cell)
	check(uid >= 0, "crystal on the battery")
	check(sp.economy.on_vein(uid), "the battery counts as its vein")
	sp.free()


func test_archivist_steals_a_rune_and_gives_it_back() -> void:
	var sp = _run(6)
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var rid: int = sp.runes.add_rune("rune.fire", 1)
	check(sp.runes.socket(rid, hu), "a rune in the Core")
	var a: int = sp.creatures.spawn_enemy("enemy.archivist", _near_core(sp))
	eq(sp.creatures._invader_goal(sp.state.units[a]), hu, "it goes for the structure with runes")
	sp.creatures._strike_organ(sp.state.units[a], hu)
	check(not sp.state.runes.has(rid), "the rune was cut out")
	eq(str(sp.state.units[a]["state"]), "flee", "and it runs")
	sp.creatures.hurt(-1, a, 9999.0, "test")
	check(sp.state.runes.has(rid), "killed: the rune is back")
	eq(int(sp.state.runes[rid]["host"]), -1, "in the bag")
	sp.free()


func test_collector_samples_locks_and_kneels() -> void:
	var sp = _run(7)
	var c = sp.campaign
	sp.invasions.choose(-1)
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var rid: int = sp.runes.add_rune("rune.ice", 1)
	sp.runes.socket(rid, hu)
	var b: int = sp.bosses.spawn("boss.tessen", _near_core(sp))
	var u: Dictionary = sp.state.units[b]
	u["sample_cd"] = 0.0
	sp.bosses.tick(0.1)
	check(not (u["sample"] as Dictionary).is_empty(), "sample telegraphed")
	for i in 25:
		sp.bosses.tick(0.1)
	check(not sp.state.runes.has(rid), "he cut the rune out")
	eq((u["stolen"] as Array).size(), 1, "he carries it")
	# phase 3: stronger per stolen rune
	u["hp"] = float(u["max_hp"]) * 0.3
	sp.bosses.tick(0.1)
	check(float(u["rune_atk"]) > 1.0, "the shard burns")
	# kneels while E3 is open
	sp.creatures.hurt(-1, b, float(u["hp"]) - float(u["max_hp"]) * 0.1, "test")
	check(not sp.state.units.has(b), "Tessen kneels")
	check(sp.state.runes.has(rid), "the stolen rune is back")
	check((sp.state.story["queue"] as Array).has("scene.tessen"), "his scene waits")
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.poll()
	eq(str(sp.state.story["current"].get("id", "")), "scene.tessen", "his scene")
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 20:
		sp.story.advance()
		guard += 1
	sp.story.choose("spare")
	eq(str(c.decisions["E3"]), "spare", "E3 saved")
	check(c.flags.has("evidence_ledgers"), "the ledgers are evidence")
	sp.free()


func _decide_v2(sp, option: String) -> void:
	sp.state.wave = int(Defs.STORY["voss_beta_after_wave"])
	sp.state.phase = "prep"
	sp.state.alerts.clear()
	sp.story.tick(0.1)
	eq(str(sp.state.story["current"].get("id", "")), "scene.voss_beta", "Voss-beta asks for shelter")
	var guard := 0
	while sp.story.active() and not sp.story.at_choice() and guard < 20:
		sp.story.advance()
		guard += 1
	sp.story.choose(option)


func _shard(sp) -> int:
	for o in sp.state.organs:
		if str(sp.state.organs[o]["def"]) == "organ.voss_shard":
			return int(o)
	return -1


func test_voss_beta_protect() -> void:
	var sp = _run(8)
	sp.invasions.choose(-1)
	_decide_v2(sp, "protect")
	eq(str(sp.campaign.decisions["V2"]), "protect", "V2 saved")
	var sh := _shard(sp)
	check(sh >= 0, "her fragment stands by the Core")
	var a: int = sp.creatures.spawn_enemy("enemy.archivist", _near_core(sp))
	eq(sp.creatures._invader_goal(sp.state.units[a]), sh, "the Archivists go for her first")
	var sp2 = _run(9, sp.campaign)
	check(_shard(sp2) >= 0, "she comes back in the next White Labs sprout")
	sp2.free()
	sp.free()


func test_voss_beta_abandon() -> void:
	var sp = _run(10)
	sp.invasions.choose(-1)
	_decide_v2(sp, "abandon")
	eq(_shard(sp), -1, "no fragment")
	sp.state.phase = "wave"
	var hu: int = sp.organs.heart_uid()
	var rid: int = sp.runes.add_rune("rune.fire", 1)
	sp.runes.socket(rid, hu)
	var a: int = sp.creatures.spawn_enemy("enemy.archivist", _near_core(sp))
	sp.creatures._strike_organ(sp.state.units[a], hu)
	check(sp.state.runes.has(rid), "sated Archivists no longer cut runes")
	sp.free()



func test_archivist_replans_when_a_preferred_target_is_behind_a_bulkhead() -> void:
	var sp = _run(6)
	sp.invasions.choose(-1)
	_decide_v2(sp, "protect")
	var shard := _shard(sp)
	var core: int = sp.organs.heart_uid()
	var rune: int = sp.runes.add_rune("rune.fire", 1)
	check(shard >= 0 and sp.runes.socket(rune, core), "story fragment and a runed Core")
	var id: int = sp.creatures.spawn_enemy("enemy.archivist", _near_core(sp))
	var scout: Dictionary = sp.state.units[id]
	eq(sp.creatures._invader_goal(scout), shard, "the story target retains first priority when reachable")
	sp.creatures._mark_unreachable(scout, shard)
	eq(sp.creatures._invader_goal(scout), core, "the failed path sends the Archivist to a second runed structure")
	sp.state.tick += sp.creatures.UNREACHABLE_TICKS
	eq(sp.creatures._invader_goal(scout), shard, "the Archivist can try the story target when the paths change")
	sp.free()


func test_archivist_chooses_another_rune_after_a_failed_path() -> void:
	var sp = _run(6)
	sp.invasions.choose(-1)
	var core: int = sp.organs.heart_uid()
	var gate := -1
	for key in sp.state.organs:
		if sp.state.organs[key]["def"] == "organ.incubator":
			gate = int(key)
			break
	check(gate >= 0, "the opening Gate is present")
	check(sp.runes.socket(sp.runes.add_rune("rune.fire", 1), core), "rune at the Core")
	check(sp.runes.socket(sp.runes.add_rune("rune.ice", 1), gate), "another rune at the Gate")
	var id: int = sp.creatures.spawn_enemy("enemy.archivist", _near_core(sp))
	var scout: Dictionary = sp.state.units[id]
	var first: int = sp.creatures._invader_goal(scout)
	check(first == core or first == gate, "a runed structure is preferred")
	sp.creatures._mark_unreachable(scout, first)
	eq(sp.creatures._invader_goal(scout), gate if first == core else core, "a second rune is considered instead of retrying the same sealed hall")
	sp.free()
