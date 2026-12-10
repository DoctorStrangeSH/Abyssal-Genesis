extends "res://tests/ag/frontline_balance.gd"
## Compare loadouts for one eight-creature roster against the actual Mines boss.
## This is a fixed day-seven snapshot: no simulated purchases or orders during the wave.

const MINES := "biome.mines"
const KEEPER := "boss.keeper"
const TEST_SEEDS := [9000, 9001, 9002, 9003, 9004, 9005, 9006, 9007]
const ROSTER := ["species.bone_crawler", "species.blood_tick", "species.blood_tick",
	"species.thrall", "species.reaper", "species.bone_crawler", "species.blood_tick", "species.lymphatic"]
const GARRISONS := ["main", "main", "main", "flank", "flank", "rear", "rear", "rear"]
const KITS := {
	"breaker": {
		"forms": ["form.faultline_golem", "form.corrosive_ooze", "form.shade_ooze",
			"form.drydock_sentinel", "form.cairn_harvester", "form.rampart_golem", "form.spore_ooze", "form.vigil_wisp"],
		"core": ["rune.might", "rune.haste"], "posts": ["rune.might", "rune.ward"],
		"loot": ["item.knight_sword", "item.swift_charm", "item.knight_sword", "item.moss_heart", "item.knight_sword", "item.holy_plate", "item.swift_charm", "item.swift_charm"],
	},
	"arc": {
		"forms": ["form.rampart_golem", "form.ember_ooze", "form.storm_ooze",
			"form.flood_coil", "form.chain_scythe", "form.rampart_golem", "form.storm_ooze", "form.wayfinder_wisp"],
		"core": ["rune.fire", "rune.lightning"], "posts": ["rune.fire", "rune.lightning"],
		"loot": ["item.holy_plate", "item.swift_charm", "item.swift_charm", "item.swift_charm", "item.knight_sword", "item.moss_heart", "item.swift_charm", "item.swift_charm"],
	},
	"wall": {
		"forms": ["form.rampart_golem", "form.corrosive_ooze", "form.bastion_ooze",
			"form.drydock_sentinel", "form.cairn_harvester", "form.rampart_golem", "form.spore_ooze", "form.vigil_wisp"],
		"core": ["rune.ward", "rune.mending"], "posts": ["rune.ward", "rune.mending"],
		"loot": ["item.moss_heart", "item.swift_charm", "item.moss_heart", "item.holy_plate", "item.knight_sword", "item.moss_heart", "item.swift_charm", "item.swift_charm"],
	},
}

func _ready() -> void:
	var kits := KITS.keys()
	kits.append("wall_might")
	var seeds: Array = TEST_SEEDS.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kit="):
			kits.assign([arg.substr(6)])
		elif arg == "--ci":
			seeds.assign(TEST_SEEDS.slice(0, 3))
		elif arg.begins_with("--seed="):
			seeds.assign([int(arg.substr(7))])
	var completed := 0
	for seed_value in seeds:
		var first := {}
		for kit in kits:
			if not KITS.has(kit) and kit != "wall_might":
				_fail("unknown kit: " + kit)
				continue
			var r := _fight(seed_value, kit)
			if not r.get("valid", false):
				_fail("%d/%s invalid fixture or battle: %s" % [seed_value, kit, r])
			elif not first.is_empty() and (r["queue"] != first["queue"] or r["stock"] != first["stock"] or r["buildings"] != first["buildings"]):
				_fail("%d/%s changed the paired fixture" % [seed_value, kit])
			else:
				completed += 1
			first = r
			var compact := r.duplicate()
			for field in ["queue", "stock", "buildings"]:
				compact.erase(field)
			print("LOADOUT " + JSON.stringify(compact))
			await get_tree().process_frame
	if completed != seeds.size() * kits.size():
		_fail("incomplete cohort")
	print("KEEPER LOADOUTS: %d completed, %d failed" % [completed, failures])
	get_tree().quit(1 if failures else 0)


func _fight(seed_value: int, kit_id: String) -> Dictionary:
	var kit: Dictionary = KITS["wall" if kit_id == "wall_might" else kit_id]
	if kit_id == "wall_might":
		kit = kit.duplicate()
		kit["core"] = ["rune.ward", "rune.might"]
		kit["posts"] = ["rune.ward", "rune.might"]
	var sp := Run.new()
	add_child(sp)
	sp.start(seed_value, MINES, null, {"version": 1, "act": 1})
	var s = sp.state
	s.phase = "prep"
	s.wave = sp.invasions.total_waves() - 1
	sp.invasions._prepare_next_day()
	var rear: int = s.grid.heart_room
	var heart: int = sp.organs.heart_uid()
	var boss_entry: Vector2i = sp.invasions.boss_approach()
	var flank_entry: Vector2i = sp.invasions.boss_escort_flank()
	if flank_entry.x < 0:
		sp.queue_free()
		return {"no_flank": true}
	var main_hall := _approach_hall(sp, heart, boss_entry)
	var flank_hall := _approach_hall(sp, heart, flank_entry)
	if main_hall < 0 or flank_hall < 0 or main_hall == flank_hall:
		return _abort(sp, "need two distinct outer halls")

	for grant in [["resource.biomass", 300.0], ["resource.ore", 150.0], ["resource.energy", 100.0]]:
		sp.economy.apply(grant[0], grant[1], "day-seven fixture")
	if not sp.organs.upgrade(heart):
		return _abort(sp, "Core II unavailable")
	var buildings: Array = []
	for i in 6:
		var hall: int = [main_hall, flank_hall, rear, rear, main_hall, flank_hall][i]
		sp.economy.apply("resource.biomass", 300.0, "funded day-seven construction")
		sp.economy.apply("resource.ore", 100.0, "funded day-seven construction")
		var site := _place(sp, "organ.guard_post" if i < 2 else "organ.bone_turret", hall)
		if site < 0 or not sp.organs.upgrade(site):
			return _abort(sp, "building in hall %s: uid=%s stock=%s" % [hall, site, s.resources])
		buildings.append([site, sp.organs.cells_of(site).duplicate()])
	if float(s.ledger.get("resource.ore", {}).get("Strengthening", 0.0)) != -140.0:
		return _abort(sp, "expected the same 140-ore upgrade budget")
	for slot in [heart, buildings[0][0], buildings[1][0], buildings[2][0], buildings[3][0], buildings[4][0], buildings[5][0]]:
		var pair: Array = kit["core"] if slot == heart else (
			[kit["posts"][0]] if slot in [buildings[0][0], buildings[1][0]] else [kit["posts"][1]])
		for rune in pair:
			if not sp.runes.socket(sp.runes.add_rune(rune, 2), slot):
				return _abort(sp, "loadout runes could not be socketed")

	var halls := {"main": main_hall, "flank": flank_hall, "rear": rear}
	for i in ROSTER.size():
		var uid: int = sp.creatures.spawn_creature(ROSTER[i], sp.creatures._post_cell(rear, 0))
		if uid < 0:
			return _abort(sp, "roster spawn failed")
		var u: Dictionary = s.units[uid]
		sp.creatures._gain_xp(u, 22)
		if not sp.creatures.choose_evolution(uid, kit["forms"][i]):
			return _abort(sp, "earned form missing")
		s.items.append(kit["loot"][i])
		if not sp.creatures.equip(s.items.size() - 1, uid):
			return _abort(sp, "equipment unavailable")
		u["hp"] = u["max_hp"]
		if not sp.creatures.assign(uid, halls[GARRISONS[i]])["ok"]:
			return _abort(sp, "manual assignment failed")
		var cell: Vector2i = sp.creatures.home_of(u)
		u["pos"] = [float(cell.x), float(cell.y)]

	var stock: Dictionary = s.resources.duplicate()
	var predicted: Array = sp.invasions.planned_queue().duplicate(true)
	sp.invasions.start_wave()
	var queue: Array = s.spawn_queue.duplicate(true)
	if queue != predicted or queue.filter(func(e): return e["enemy"] == KEEPER).size() != 1 or not s.wave_report.get("escort_flank", false):
		return _abort(sp, "queue and map forecast disagree")
	var flank_alive_at_rally := -1
	var flank_spawned: Array[int] = []
	var tick_count := 0
	var keeper_tick := -1
	var delay := -1
	var boss_hp := -1.0
	var boss_max := -1.0
	var boss_uid := -1
	var mana_floor := 100.0
	for tick in 6500:
		if s.phase != "wave":
			break
		tick_count = tick + 1
		var head: Dictionary = s.spawn_queue[0] if not s.spawn_queue.is_empty() else {}
		var size: int = s.spawn_queue.size()
		var next_uid: int = s.next_uid
		sp.step()
		if s.spawn_queue.size() < size:
			if head.get("cell", []) == [flank_entry.x, flank_entry.y] and s.units.has(next_uid):
				flank_spawned.append(next_uid)
			if head.get("enemy") == KEEPER:
				keeper_tick = int(s.tick)
				boss_uid = next_uid
				boss_max = float(s.units.get(boss_uid, {}).get("max_hp", -1.0))
		if boss_uid >= 0:
			boss_hp = float(s.units.get(boss_uid, {}).get("hp", 0.0))
			mana_floor = minf(mana_floor, float(s.resources["resource.energy"]))
		if flank_alive_at_rally < 0 and sp.creatures.rallied():
			flank_alive_at_rally = flank_spawned.filter(func(uid): return s.units.has(uid)).size()
			delay = int(s.tick) - keeper_tick
	var result := {
		"valid": s.phase in ["won", "lost"] and flank_spawned.size() == 2 and flank_alive_at_rally >= 0
			and (delay >= 0 and delay <= sp.creatures.KEEPER_FLANK_TICKS)
			and is_equal_approx(boss_max, float(Defs.BOSSES[KEEPER]["stats"]["hp"])),
		"seed": seed_value, "kit": kit_id, "boss_hp": snappedf(boss_hp, 0.1), "mana_floor": snappedf(mana_floor, 0.1), "phase": s.phase,
		"main_hall": main_hall, "flank_hall": flank_hall, "ticks": tick_count,
		"escorts_at_rally": flank_alive_at_rally, "delay_ticks": delay,
		"core_hp": snappedf(float(s.organs.get(heart, {}).get("hp", 0.0)), 0.1),
		"losses": int(s.stats.get("creatures_lost", 0)),
		"bulwark_shield": snappedf(float(s.wave_report.get("build_combos", {}).get("bulwark_shield", 0.0)), 0.1),
		"queue": queue, "stock": stock, "buildings": buildings,
	}
	sp.queue_free()
	return result


func _approach_hall(sp, heart: int, from: Vector2i) -> int:
	var goals: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(heart))
	return sp.invasions._first_post(from, sp.creatures.paths.path_to_any(from, goals))
