extends Node
## Compares two legal openings with the same map, starting pair and waves.
## godot --headless res://tests/ag/opening_tactics.tscn -- [--seed=41839] [--full]
## --full keeps the same opening, then compares adaptation through the campaign's first boss.

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const Guide = preload("res://scripts/ag/ui/first_steps.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const TURRET := "organ.bone_turret"
const ARMY := ["species.bone_crawler", "species.blood_tick", "species.bone_crawler", "species.blood_tick",
	"species.bone_crawler", "species.blood_tick"]
var fails := 0
var full_run := false


func _ready() -> void:
	full_run = OS.get_cmdline_user_args().has("--full")
	var seeds: Array[int] = [41839, 5000, 5017]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seeds = [int(arg.trim_prefix("--seed="))]
	for seed in seeds:
		var garrison := _play(seed, false)
		var guard := _play(seed, true)
		_check(garrison["plan"].slice(0, 2) == guard["plan"].slice(0, 2) and garrison["defeated"].slice(0, 2) == guard["defeated"].slice(0, 2) \
			and garrison["defeated"].size() >= 2 and guard["defeated"].size() >= 2,
			"seed %d: both openings cleanly face the same two waves" % seed)
		if full_run:
			_check(garrison.get("won", false) and guard.get("won", false),
				"seed %d: both strategies defeat the boss" % seed)
		await get_tree().process_frame
	print("%s: %d failed (%d paired starts)" % ["FULL TACTICS" if full_run else "OPENING TACTICS", fails, seeds.size()])
	get_tree().quit(1 if fails > 0 else 0)


func _play(seed: int, turret_first: bool) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	var cp := Campaign.new()
	cp.flags["gated"] = true
	sp.start_run(seed, "biome.catacombs", cp)
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var reader := AutoPlayer.new()
	reader.story(sp)
	var style := "turrets" if turret_first else "garrison"
	var plan: Array = []
	var defeated: Array = []
	var core: int = sp.organs.heart_uid()
	var gate := -1
	for uid in sp.state.organs:
		if sp.state.organs[uid]["def"] == "organ.incubator":
			gate = int(uid)
			break
	var picked := int(sp.state.mods.get("tutorial", 0)) > 0 and sp.invasions.choose(2)
	if not picked or gate < 0:
		_check(false, "seed %d has a clean-profile starter pair and Gate" % seed)
		sp.queue_free()
		return {"plan": plan, "defeated": defeated}
	var starter_runes: Array = sp.runes.free_runes()
	var turrets: Array[int] = []
	var turret_cells: Array[Vector2i] = []
	if turret_first:
		for rid in starter_runes:
			var uid := _build_turret(sp, turrets)
			if uid < 0:
				break
			if sp.runes.socket(int(rid), uid):
				turrets.append(uid)
				turret_cells.append(sp.organs.cells_of(uid)[0])
		_check(turrets.size() == 2, "seed %d: two affordable, connected turrets take the two starter runes" % seed)
		if turrets.size() == 2:
			var guide := Guide.new()
			guide.sp = sp
			guide.campaign = cp
			add_child(guide)
			guide.help_toggle.button_pressed = true
			guide.refresh(0.0, false)
			_check(guide.guide_step == "turret" and not guide.guide_action.visible and guide.progress.text.ends_with("2/2"),
				"seed %d: the guide accepts turret defence without a summon" % seed)
			remove_child(guide)
			guide.queue_free()
	else:
		var fitted := 0
		for rid in starter_runes:
			fitted += int(sp.runes.socket(int(rid), gate))
		_check(fitted == 2, "seed %d: the Gate is equipped for the garrison opening" % seed)
	# A guardian can wake while the first Gate's hall becomes claimed, before dawn.
	# Count that encounter in the opening even if one defence resolves it during prep.
	var encounter_tick := 0
	var wave_limit: int = sp.invasions.total_waves() if full_run else 2
	var total_moves := 0
	var total_refits := 0
	var late_ally_damage := 0.0
	var late_turret_damage := 0.0
	for wave in range(1, wave_limit + 1):
		if wave > 1:
			reader.story(sp)
			if not sp.invasions.choose(-1):
				break
		plan.append(sp.state.next_wave.get("queue", []).duplicate(true))
		var rebuilt := 0
		var moves := 0
		var spend_before: float = sp.economy.amount("resource.biomass")
		if turret_first:
			if wave > 1:
				var roads := _roads(sp)
				for uid in turrets.duplicate():
					if sp.state.organs.has(uid) and _coverage(sp.organs.cells_of(uid)[0], roads) >= 4:
						continue
					if sp.state.organs.has(uid):
						var cell: Vector2i = sp.organs.cells_of(uid)[0]
						sp.organs.reabsorb(uid)
						turret_cells.erase(cell)
						rebuilt += 1
					turrets.erase(uid)
			# The final boss actively destroys structures. Buy a small screen, not another army.
			if full_run and wave == wave_limit:
				if not sp.state.organs.has(gate):
					reader.beat = 10
					gate = reader._place_smart(sp, "organ.incubator")
				if gate >= 0:
					for _guard in 3:
						_queue_and_wait(sp, gate, "species.bone_crawler")
			var turret_goal := 3 if wave <= 2 else (6 if wave < wave_limit else 9)
			while turrets.size() < turret_goal:
				var support := _build_turret(sp, turrets)
				if support < 0:
					break
				turrets.append(support)
				turret_cells.append(sp.organs.cells_of(support)[0])
			for rid in sp.runes.free_runes():
				for turret in turrets:
					if sp.runes.socket(int(rid), turret):
						break
		else:
			var limit := ARMY.size() if wave <= 2 else mini(26, 6 + 6 * (wave - 2))
			if wave >= 3:
				# The mobile army needs time to rally and a second production line if the first is lost.
				var gates := _army_gates(sp, gate, reader)
				for g in gates:
					for rid in sp.runes.free_runes():
						sp.runes.socket(rid, g)
				for i in limit:
					if float(sp.state.phase_t) < 8.0 or sp.creatures.team_units("abyss").size() >= limit or gates.is_empty():
						break
					_queue_and_wait(sp, int(gates[i % gates.size()]), ARMY[i % ARMY.size()])
			elif sp.state.organs.has(gate):
				for i in limit:
					if wave > 1 and sp.creatures.team_units("abyss").size() >= limit:
						break
					_queue_and_wait(sp, gate, ARMY[i % ARMY.size()])
			moves = _post_garrison(sp, wave >= 3)
			for _i in 90:
				if sp.state.phase != "prep" or float(sp.state.phase_t) <= 0.3:
					break
				reader.story(sp)
				sp.step()
		var wave_tick: int = sp.state.tick
		var core_hits := [0.0]
		var turret_shots := [0]
		var meter := func(kind, target, amount):
			if kind == "organ_hit" and target == core:
				core_hits[0] += float(amount)
			if kind == "turret_shot" and target in turret_cells:
				turret_shots[0] += 1
		sp.state.fx.connect(meter)
		sp.invasions.start_wave()
		for _i in 2400:
			if sp.state.phase != "wave":
				break
			reader.story(sp)
			if turret_first and wave >= 3 and _i % 20 == 0:
				for uid in turrets:
					if sp.state.organs.has(uid) and not sp.state.organs[uid]["connected"]:
						sp.organs.join_structure(uid)
			sp.step()
		sp.state.fx.disconnect(meter)
		if int(sp.state.stats.get("waves_cleared", 0)) < wave:
			print("  seed=%d %s wave=%d %s shots=%d last=%s" % [seed, style, wave, sp.state.phase, turret_shots[0], sp.state.combat_log.slice(-3)])
			break
		var kills: Array = sp.state.combat_log.filter(func(e): return e["team"] == "order" and int(e["t"]) >= encounter_tick)
		var ally_kills := kills.filter(func(e): return str(e["by"]).begins_with("species.")).size()
		var working_turrets := turrets.filter(func(uid): return sp.state.organs.has(uid) and sp.economy.is_working(uid)).size()
		var allies: int = sp.creatures.team_units("abyss").size()
		var core_hp := float(sp.state.organs.get(core, {}).get("hp", 0.0))
		var strength: bool = turret_shots[0] > 0 and (allies == 0 or (full_run and wave == wave_limit and allies <= 3)) if turret_first else ally_kills > 0 and turret_shots[0] == 0 and allies > 0
		_check(strength and core_hp > 0.0, "seed %d %s: wave %d won by the intended defence" % [seed, style, wave])
		var report: Dictionary = sp.state.wave_report
		var damage: Dictionary = report.get("defence", {})
		var reported_core_damage := 0.0
		for amount in report.get("core_hits", {}).values():
			reported_core_damage += float(amount)
		var matched_defence: bool = float(damage.get(TURRET, 0.0)) > 0.0 and (wave > 2 or not report.get("turret_runes", {}).is_empty()) if turret_first else \
			float(damage.get("species.bone_crawler", 0.0)) + float(damage.get("species.blood_tick", 0.0)) > 0.0 and not damage.has(TURRET)
		_check(matched_defence and is_equal_approx(reported_core_damage, float(core_hits[0])),
			"seed %d %s: wave %d report matches the live attacks" % [seed, style, wave])
		var enemies := kills.map(func(e): return str(e["victim"]))
		enemies.sort()
		defeated.append(enemies)
		encounter_tick = sp.state.tick + 1
		print("  seed=%d %s wave=%d core=%.0f damage=%.1f kills=%d ally_kills=%d turret_shots=%d allies=%d essence=%.0f seconds=%.1f" %
			[seed, style, wave, core_hp, core_hits[0], kills.size(), ally_kills, turret_shots[0], allies, sp.economy.amount("resource.biomass"), (sp.state.tick - wave_tick) * 0.1])
		if full_run:
			var ally_damage := 0.0
			for source in damage:
				if str(source).begins_with("species."):
					ally_damage += float(damage[source])
			total_moves += moves
			total_refits += rebuilt
			if wave > 2:
				late_ally_damage += ally_damage
				late_turret_damage += float(damage.get(TURRET, 0.0))
			print("    moved_posts=%d retired_turrets=%d working_turrets=%d prep_essence_before=%.0f ally_damage=%.0f turret_damage=%.0f" %
				[moves, rebuilt, working_turrets, spend_before, ally_damage, float(damage.get(TURRET, 0.0))])
	var won: bool = sp.state.phase == "won" and int(sp.state.stats.get("bosses_slain", 0)) > 0
	if full_run:
		var born := int(sp.state.stats.get("creatures_born", 0))
		var distinct: bool = total_refits > 0 and born <= 3 and late_turret_damage > late_ally_damage if turret_first else \
			total_moves > 0 and late_ally_damage > 0.0 and late_turret_damage == 0.0
		_check(distinct, "seed %d %s: defence adapted without turning into the other build" % [seed, style])
		print("    %s final=%s bosses=%d moved=%d refits=%d born=%d late_ally=%.0f late_turret=%.0f" %
			[style, sp.state.phase, int(sp.state.stats.get("bosses_slain", 0)), total_moves, total_refits, born, late_ally_damage, late_turret_damage])
	sp.queue_free()
	return {"plan": plan, "defeated": defeated, "won": won}


func _queue_and_wait(sp, gate: int, species: String) -> void:
	if not sp.creatures.queue_breed(gate, species):
		return
	for _i in 140:
		if sp.state.phase != "prep" or float(sp.state.phase_t) <= 0.4 or (sp.state.breeding.get(gate, {}).get("queue", []) as Array).is_empty():
			break
		sp.step()


func _entry_cells(sp) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for row in sp.invasions.planned_queue():
		var entry := Vector2i(int(row["cell"][0]), int(row["cell"][1]))
		if not entry in out:
			out.append(entry)
	return out


func _army_gates(sp, first: int, builder) -> Array:
	var gates: Array = []
	if sp.state.organs.has(first):
		gates.append(first)
	for uid in sp.state.organs:
		if int(uid) != first and sp.state.organs[uid]["def"] == "organ.incubator":
			gates.append(int(uid))
	if gates.size() < 2:
		builder.beat = 10
		var extra: int = builder._place_smart(sp, "organ.incubator")
		if extra >= 0:
			gates.append(extra)
	return gates


func _post_garrison(sp, split := false) -> int:
	var core: int = sp.state.grid.heart_room
	var order: Array = []
	var lanes: Array = []
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	for entry in _entry_cells(sp):
		var route: Array = sp.creatures.paths.path_to_any(entry, stand)
		route.reverse()
		var lane: Array = []
		for c in route:
			var hall: int = sp.creatures.hall_at(c)
			if hall >= 0 and hall != core and not hall in order:
				order.append(hall)
			if hall >= 0 and hall != core and not hall in lane:
				lane.append(hall)
		lane.append(core)
		lanes.append(lane)
	# Put two layers in the incoming route, not in unrelated halls.
	order.append(core)
	var ids: Array = sp.creatures.team_units("abyss")
	var before := {}
	var moved := 0
	for uid in ids:
		before[uid] = int(sp.state.units[uid].get("hall", -1))
		sp.creatures.unassign(uid)
	for i in ids.size():
		var uid: int = ids[i]
		var preferred: Array = order
		if split and lanes.size() > 1:
			# One golem/ooze pair per approach; keep a pair near the Core rather than piling into lane 1.
			preferred = [core] + order if i < 2 else lanes[floori(float(i - 2) / 2.0) % lanes.size()] + order
		for hall in preferred:
			if sp.creatures.assignment_preview(uid, hall).get("ok", false):
				sp.creatures.assign(uid, hall)
				moved += int(before[uid] != hall)
				break
	return moved


func _roads(sp) -> Array:
	var core: int = sp.organs.heart_uid()
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(core))
	var roads: Array = []
	for entrance in _entry_cells(sp):
		var route: Array = sp.creatures.paths.path_to_any(entrance, stand)
		if not route.is_empty():
			roads.append(route.slice(maxi(0, route.size() - 15)))
	return roads


static func _coverage(p: Vector2i, roads: Array) -> int:
	var n := 0
	for road in roads:
		for c in road:
			if p.distance_to(c) <= 4.0:
				n += 1
	return n


func _build_turret(sp, existing: Array[int]) -> int:
	var g = sp.state.grid
	var roads := _roads(sp)
	var path_cells := {}
	for road in roads:
		for cell in road:
			path_cells[cell] = true
	var balance := full_run and int(sp.state.wave) >= 2 and roads.size() > 1
	var lane_weights: Array[float] = []
	if balance:
		for road in roads:
			var supporting := 0
			for uid in existing:
				if _coverage(sp.organs.cells_of(uid)[0], [road]) >= 3:
					supporting += 1
			lane_weights.append(1.0 / float(1 + supporting * 2))
	var cells: Array = []
	for y in g.h:
		for x in g.w:
			var p := Vector2i(x, y)
			var hall: int = sp.creatures.hall_at(p)
			if not g.walkable(p) or path_cells.has(p) or (hall >= 0 and sp.halls.kind(hall) in ["vault", "shrine"]):
				continue
			var coverage := float(_coverage(p, roads))
			if coverage <= 0.0:
				continue
			if balance:
				# Don't pile all the turrets onto one approach if a second route has no cover.
				for i in roads.size():
					var hits := _coverage(p, [roads[i]])
					coverage += float(hits) * lane_weights[i]
			else:
				# A second turret should overlap enough to finish what the first starts.
				for other in existing:
					var pos: Vector2i = sp.organs.cells_of(other)[0]
					coverage -= maxf(0.0, p.distance_to(pos) - 7.0) * 0.4
			cells.append([p, coverage])
	cells.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and g.idx(a[0]) < g.idx(b[0])))
	for candidate in cells:
		var p: Vector2i = candidate[0]
		if not sp.organs.can_place(TURRET, p).get("ok", false):
			continue
		var join: Dictionary = sp.organs.join_info(TURRET, p)
		if not join["reachable"]:
			continue
		var essence := float(Defs.ORGANS[TURRET]["cost"].get("resource.biomass", 0.0))
		essence += float(sp.organs.route_cost(join["route"]).get("resource.biomass", 0.0))
		if sp.economy.amount("resource.biomass") < essence:
			continue
		return sp.organs.place_joined(TURRET, p)
	return -1


func _check(ok: bool, label: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + label)
	if not ok:
		fails += 1
