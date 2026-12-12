extends Node
## Waves of the Order (ROADMAP 08). Phases:
##   prep   - the player builds; the next wave is already planned and forecast (Seer's Orb shows it fully);
##   wave   - the squad comes down from its entrances one by one;
##   reward - time stops; choose 1 of 3 runes or a bundle of essence;
##   won / lost - the sprout is rooted after the last wave, or its Core shattered.
## Everything random uses the "events" stream, so a seed and the same choices replay the same run.

const Chime = preload("res://scripts/ag/systems/second_chime.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const DAWN_TRIAL_ELITE_HP := 1.75
const STARTER_FUSIONS := ["recipe.plasma", "recipe.static_frost", "recipe.rift"]

var relics = null   # RelicSystem (Design 4.4): relic rewards, omens, Lantern Eye, Glass Rune
var s
var organs
var creatures
var runes
var economy
var bosses = null
var roots = null    # RootSystem (Root Passages rule)
var spores = null   # SporeSystem (Mushroom Depths rule)
var water = null    # WaterSystem (Flooded Mines rule)
var quarantine = null   # QuarantineSystem (White Labs rule)
var drill = null    # DrillSystem (Dawn's Drill rule)
var _trial_version := -1
var _trial_entry := Vector2i(-1, -1)
var _trial_post := -1
var _trial_initial_entry := Vector2i(-1, -1)
var _trial_core := -1
var _escort_flank_key := ""
var _escort_flank_cell := Vector2i(-1, -1)
var _escort_flank_hall := -1


func setup(state, organ_system, creature_system, rune_system, economy_system) -> void:
	s = state
	_trial_version = -1
	_escort_flank_key = ""
	organs = organ_system
	creatures = creature_system
	runes = rune_system
	economy = economy_system


## Wave numbers: Defs.WAVES, overridden per biome (BIOMES[...]["waves"]); the boss is the biome's boss.
func w(key: String):
	var b: Dictionary = Defs.BIOMES.get(str(s.biome_id), {})
	if key == "boss" and b.has("boss_id"):
		return str(b["boss_id"]) if Defs.BOSSES.has(str(b["boss_id"])) else ""
	var o: Dictionary = b.get("waves", {})
	return o[key] if o.has(key) else Defs.WAVES[key]


## Begins the run: the first decision is a starting rune (1 of 3), then the first preparation.
func begin() -> void:
	s.wave = 0
	_plan_next()
	_offer_reward()


func begin_arrival() -> void:
	s.wave = 0
	_plan_next()
	_prepare_next_day()


## The waves of the run plus the boss wave at the end.
func total_waves() -> int:
	var n := int(w("count"))
	if int(s.mods.get("tutorial", 0)) > 0:
		n = mini(n, int(Defs.WAVES["tutorial_waves"]))
	return n + (1 if str(w("boss")) != "" else 0)


func is_boss_wave(n: int) -> bool:
	return str(w("boss")) != "" and n == total_waves()


# ------------------------------------------------------------------ planning

func _plan_next() -> void:
	var n: int = s.wave + 1
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	if is_boss_wave(n):
		var boss := str(w("boss"))
		var ents2: Array = s.grid.entrances.duplicate()
		var e0: Vector2i = ents2[r.randi_range(0, ents2.size() - 1)]
		var q2: Array = []
		for esc in Reg.get_def(boss).get("escort", []):
			var who := str(esc)
			if int(s.mods.get("spore_ally", 0)) > 0 and str(Defs.ENEMIES.get(who, {}).get("faction", "")) == "faction.spore":
				who = "enemy.burner"   # Ivara's people do not march with the bloom; the Order comes to burn it all
			q2.append({"enemy": who, "cell": [e0.x, e0.y]})
		# Each rung bell calls its own specialist before the boss. Never reroll on load.
		var guards := bell_guards()
		for slot in guards.size():
			q2.append({"enemy": guards[slot], "cell": [e0.x, e0.y], "elite": BELL_HP, "bell": true, "bell_slot": slot})
		q2.append({"enemy": boss, "cell": [e0.x, e0.y]})
		if int(s.mods.get("voss_reborn", 0)) > 0:   # the abandoned Voss comes back in a grown body (Bible 14.2)
			q2.append({"enemy": "boss.voss_reborn", "cell": [e0.x, e0.y]})
		if int(s.mods.get("void_king", 0)) > 0:   # Ren as a rival comes for the Heart too (Bible 7, Act V)
			q2.append({"enemy": "boss.void_king", "cell": [e0.x, e0.y]})
		s.next_wave = {"number": n, "queue": q2, "boss": boss}
		return
	var ramp: Array = w("early_ramp")
	var growth := float(ramp[n - 1]) if n - 1 < ramp.size() else 1.0
	var budget := float(w("budget_base")) + float(w("budget_per_wave")) * float(n - 1) * growth
	if relics != null:
		budget *= relics.budget_mult()   # the omen over this sprout
	budget *= 1.0 + float(s.mods.get("echo_budget_pct", 0)) / 100.0   # Echoes of Genesis
	if int(s.mods.get("tutorial", 0)) > 0:
		budget *= float(Defs.WAVES["tutorial_budget"])
	var raid: Array = raiders(n)   # Design 5.7: the far halls draw their own attackers
	for e in raid:
		budget -= float(Defs.RAIDS[e]["cost"])
	var pool: Array = []
	for e in _sorted(w("cost")):
		if int(w("from_wave")[e]) <= n and not (e == "enemy.seeker" and int(s.mods.get("no_seekers", 0)) > 0) \
				and not (int(s.mods.get("spore_ally", 0)) > 0 and str(Defs.ENEMIES.get(e, {}).get("faction", "")) == "faction.spore"):
			pool.append(e)
	var squad: Array = []
	var guard := 0
	var cheapest := 1e9
	for e in pool:
		cheapest = minf(cheapest, float(w("cost")[e]))
	while budget >= cheapest and guard < 64:
		guard += 1
		var affordable: Array = pool.filter(func(e): return float(w("cost")[e]) <= budget)
		if affordable.is_empty():
			break
		var pick: String = affordable[r.randi_range(0, affordable.size() - 1)]
		squad.append(pick)
		budget -= float(w("cost")[pick])
	var ents: Array = []
	var all: Array = s.grid.entrances.duplicate()
	var want := mini(int(w("entrances_per_wave")[mini(n - 1, w("entrances_per_wave").size() - 1)]), all.size())
	while ents.size() < want:
		var e: Vector2i = all[r.randi_range(0, all.size() - 1)]
		if not ents.has(e):
			ents.append(e)
	for i in int(s.mods.get("extra_burners", 0)):   # the Order purges the heretics you shelter
		squad.append("enemy.burner")
	squad.append_array(raid)
	var queue: Array = []
	for i in squad.size():
		var e: Vector2i = ents[i % ents.size()]
		queue.append({"enemy": squad[i], "cell": [e.x, e.y]})
	s.next_wave = {"number": n, "queue": queue}


## Design 5.7: sappers come once your channels reach out of the Core's hall, raiders once structures stand there.
func raiders(n: int) -> Array:
	if OS.get_cmdline_user_args().has("--noraids"):
		return []   # balance bots: measure without the raids
	var g = s.grid
	var far_channel := false
	for i in g.channel.size():
		if g.channel[i] != 0 and g.room[i] != g.heart_room:
			far_channel = true
			break
	var outposts := 0
	for uid in s.organs:
		if str(s.organs[uid]["def"]) == "organ.heart":
			continue
		var c: Vector2i = organs.cells_of(int(uid))[0]
		if g.room[g.idx(c)] != g.heart_room:
			outposts += 1
	var out: Array = []
	for e in _sorted(Defs.RAIDS):
		var rd: Dictionary = Defs.RAIDS[e]
		if n < int(rd["from_wave"]):
			continue
		if str(rd["needs"]) == "channel" and far_channel:
			out.append(str(e))
		elif str(rd["needs"]) == "outpost" and outposts >= 2:
			out.append(str(e))
	return out


static func _sorted(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


func has_detailed_forecast() -> bool:
	for uid in s.organs:
		if str(s.organs[uid]["def"]) == "organ.sensor" and economy.is_working(int(uid)):
			return true
	return relics != null and relics.has("relic.lantern_eye")


## What the player is told about the next wave: everything with a working Seer's Orb, a rough size without.
func forecast() -> Dictionary:
	var q := planned_queue()
	var seer := has_detailed_forecast()
	var counts := {}
	var ents := {}
	for item in q:
		counts[item["enemy"]] = int(counts.get(item["enemy"], 0)) + 1
		ents[Vector2i(int(item["cell"][0]), int(item["cell"][1]))] = true
	return {"number": int(s.next_wave.get("number", 0)), "size": q.size(), "full": seer, "boss": str(s.next_wave.get("boss", "")),
		"counts": counts if seer else {}, "entrances": ents.keys() if seer else [], "approach_count": ents.size()}


# ------------------------------------------------------------------ flow

func tick(dt: float) -> void:
	match str(s.phase):
		"prep":
			s.phase_t = float(s.phase_t) - dt
			if float(s.phase_t) <= 0.0:
				start_wave()
		"wave":
			s.phase_t = float(s.phase_t) - dt
			if not s.spawn_queue.is_empty() and float(s.phase_t) <= 0.0:
				var item: Dictionary = s.spawn_queue.pop_front()
				var cell := Vector2i(int(item["cell"][0]), int(item["cell"][1]))
				if Reg.kind_of(str(item["enemy"])) == "boss" and bosses != null:
					bosses.spawn(str(item["enemy"]), cell)
					if str(item["enemy"]) == "boss.keeper" and s.wave_report.has("keeper_post"):
						s.wave_report["keeper_rally_end"] = int(s.tick) + creatures.KEEPER_FLANK_TICKS
				else:
					var eu: int = creatures.spawn_enemy(str(item["enemy"]), cell)
					var flank: Array = s.wave_report.get("keeper_escort_entry", [])
					if eu >= 0 and flank.size() == 2 and cell == Vector2i(int(flank[0]), int(flank[1])):
						(s.wave_report["keeper_escort_units"] as Array).append(eu)
					if eu >= 0 and float(item.get("elite", 0.0)) > 0.0:   # Design 5.12: the void answers the Void Engine
						var e: Dictionary = s.units[eu]
						e["max_hp"] = float(e["max_hp"]) * float(item["elite"])
						e["hp"] = float(e["max_hp"])
						e["elite"] = true
						if item.get("chime_shadow", false):
							e["chime_shadow"] = true
							var pact: Dictionary = s.story.chime
							pact["arrived"] = true
							e["rival_rank"] = int(pact.get("record", {}).get("rank", 0))
							e.shield = float(Chime.ward(e.rival_rank))
						if item.has("bell_slot"):
							e["bell_slot"] = int(item["bell_slot"])
				s.phase_t = float(w("spawn_gap"))
			if s.spawn_queue.is_empty() and creatures.team_units("order").is_empty():
				_wave_cleared()
	if s.lost and str(s.phase) != "lost":
		s.phase = "lost"
		s.fx.emit("sprout_lost", -1, 0.0)


## Optional risk on the first approach. The intent is saved with the pending wave.
func can_choose_dawn_trial() -> bool:
	return (str(s.phase) == "prep" and int(s.wave) == 0 and not s.lost
		and int(s.next_wave.get("number", 0)) == 1 and str(s.next_wave.get("boss", "")) == ""
		and not (s.next_wave.get("queue", []) as Array).is_empty())


func dawn_trial_selected() -> bool:
	return bool(s.next_wave.get("dawn_trial", false))


func set_dawn_trial(enabled: bool) -> bool:
	if not can_choose_dawn_trial():
		return false
	if enabled:
		s.next_wave["dawn_trial"] = true
	else:
		s.next_wave.erase("dawn_trial")
	return true


static func _entry(item: Dictionary) -> Vector2i:
	return Vector2i(int(item["cell"][0]), int(item["cell"][1]))


func _first_post(entry: Vector2i, route: Array) -> int:
	for i in range(-1, route.size()):
		var cell: Vector2i = entry if i < 0 else route[i]
		var ri: int = creatures.hall_at(cell)
		if ri == int(s.grid.heart_room):
			break
		if ri >= 0:
			return ri
	return -1


## The elite uses a viable second approach with its own garrison post when a map supports it.
## This is derived, not saved or randomized, so the preview matches a continued save.
func _refresh_trial_route() -> void:
	var base: Array = s.next_wave.get("queue", [])
	if base.is_empty():
		_trial_entry = Vector2i(-1, -1)
		_trial_post = -1
		return
	var first := _entry(base[0])
	var core: int = organs.heart_uid()
	if _trial_version == int(s.grid_version) and _trial_initial_entry == first and _trial_core == core:
		return
	_trial_initial_entry = first
	_trial_version = int(s.grid_version)
	_trial_core = core
	_trial_entry = first
	_trial_post = -1
	if core < 0:
		return
	creatures.paths.ensure()
	var goals: Array = creatures.paths.stand_cells(organs.cells_of(core))
	var used_entries := {}
	var used_posts := {}
	for item in base:
		var from := _entry(item)
		if used_entries.has(from):
			continue
		used_entries[from] = true
		var route: Array = creatures.paths.path_to_any(from, goals)
		var post := _first_post(from, route)
		if from == first:
			_trial_post = post
		if post >= 0:
			used_posts[post] = true
	# One attacker cannot form a flank alongside a main force.
	if base.size() < 2:
		return
	var entrances: Array = s.grid.entrances.duplicate()
	entrances.sort()
	var best_distance := 1000000
	for from in entrances:
		if used_entries.has(from):
			continue
		var route: Array = creatures.paths.path_to_any(from, goals)
		if route.is_empty():
			continue
		var post := _first_post(from, route)
		if post < 0 or used_posts.has(post) or route.size() >= best_distance:
			continue
		best_distance = route.size()
		_trial_entry = from
		_trial_post = post


func dawn_trial_entry() -> Vector2i:
	if not can_choose_dawn_trial():
		return Vector2i(-1, -1)
	_refresh_trial_route()
	return _trial_entry


func dawn_trial_post() -> int:
	if not can_choose_dawn_trial():
		return -1
	_refresh_trial_route()
	return _trial_post


func dawn_trial_flanks() -> bool:
	if not can_choose_dawn_trial():
		return false
	return dawn_trial_entry() != _entry(s.next_wave["queue"][0])


## The actual planned entrance, not a random entrance or the first escort.
func boss_approach() -> Vector2i:
	if str(s.phase) != "prep":
		return Vector2i(-1, -1)
	var boss := str(s.next_wave.get("boss", ""))
	if not boss.is_empty():
		for item in planned_queue():
			if str(item["enemy"]) == boss:
				return _entry(item)
	return Vector2i(-1, -1)


## Late bosses divide their existing escort only when a distinct outer hall can intercept it.
## The circuit's own drill diversion has priority. No new enemies or stat modifiers.
func boss_escort_flank() -> Vector2i:
	var none := Vector2i(-1, -1)
	if str(s.phase) != "prep" or str(s.next_wave.get("boss", "")).is_empty():
		return none
	var biome: String = str(s.biome_id)
	var expedition_mines := biome == "biome.mines" and int(s.expedition.get("act", -1)) == 1
	if biome == "biome.drill" or (int(Defs.BIOMES.get(biome, {}).get("act", 0)) < 3 and not expedition_mines):
		return none
	var base: Array = s.next_wave.get("queue", [])
	if base.size() < 5 or not str(base[1]["enemy"]).begins_with("enemy.") or not str(base[3]["enemy"]).begins_with("enemy."):
		return none
	var primary := _entry(base[0])
	var core: int = organs.heart_uid()
	if core < 0:
		return none
	var key := "%s:%s:%s" % [s.grid_version, core, primary]
	if key == _escort_flank_key:
		return _escort_flank_cell
	_escort_flank_key = key
	_escort_flank_cell = none
	_escort_flank_hall = -1
	var pathing = creatures.paths
	var goals: Array = pathing.stand_cells(organs.cells_of(core))
	var main_path: Array = pathing.path_to_any(primary, goals)
	var main_post := _first_post(primary, main_path)
	if main_path.is_empty() or main_post < 0:
		return none
	# Don't announce a "flank" that funnels into any outer hall on the boss route.
	var primary_halls := {}
	for cell in [primary] + main_path:
		var hall: int = creatures.hall_at(cell)
		if hall >= 0:
			primary_halls[hall] = true
	var entrants: Array = s.grid.entrances.duplicate()
	entrants.sort()
	var best_length := 1000000
	for entry in entrants:
		if entry == primary:
			continue
		var route: Array = pathing.path_to_any(entry, goals)
		if route.is_empty() or route.size() >= best_length:
			continue
		var first_hall := _first_post(entry, route)
		if first_hall < 0 or primary_halls.has(first_hall):
			continue
		best_length = route.size()
		_escort_flank_cell = entry
		_escort_flank_hall = first_hall
	return _escort_flank_cell


## The Mines escort's interception post, derived from the same route as the forecast.
func keeper_flank_hall() -> int:
	if str(s.next_wave.get("boss", "")) != "boss.keeper":
		return -1
	return _escort_flank_hall if boss_escort_flank().x >= 0 else -1


func _apply_boss_escort_flank(queue: Array, entry: Vector2i) -> void:
	if entry.x < 0:
		return
	for i in [1, 3]:
		var escort: Dictionary = queue[i].duplicate()
		escort["cell"] = [entry.x, entry.y]
		queue[i] = escort


## Shared by the map forecast and the actual wave. Never mutates the saved base plan.
func planned_queue() -> Array:
	var base: Array = s.next_wave.get("queue", [])
	var escort_flank := boss_escort_flank()
	var trial := dawn_trial_selected() and can_choose_dawn_trial()
	if not trial and escort_flank.x < 0:
		return base
	var queue := base.duplicate()
	if trial:
		_apply_trial_leader(queue, dawn_trial_entry())
	_apply_boss_escort_flank(queue, escort_flank)
	return queue


func _apply_trial_leader(queue: Array, breach: Vector2i) -> void:
	if queue.is_empty():
		return
	var captain: Dictionary = queue[0].duplicate()
	if breach.x >= 0:
		captain["cell"] = [breach.x, breach.y]
	captain["elite"] = maxf(float(captain.get("elite", 0.0)), 1.0) * DAWN_TRIAL_ELITE_HP
	queue[0] = captain


## Dawn may be called immediately or arrive on the normal timer.
## Only genuinely new approach cells. An old save has no previous approach to compare.
func new_wave_entries() -> Array[Vector2i]:
	var added: Array[Vector2i] = []
	if str(s.phase) != "prep":
		return added
	var previous: Array = s.wave_report.get("entries", [])
	if previous.is_empty():
		return added
	for xy in _entry_pairs(planned_queue()):
		if not previous.has(xy):
			added.append(Vector2i(xy[0], xy[1]))
	return added


func _entry_pairs(queue: Array) -> Array:
	var entries: Array = []
	for row in queue:
		var cell: Array = row["cell"]
		var xy := [int(cell[0]), int(cell[1])]
		if not entries.has(xy):
			entries.append(xy)
	return entries


func start_wave() -> void:
	if str(s.phase) != "prep":
		return
	# Snapshot the displayed flank before terrain edits. The rest of the queue must still
	# be read after those edits: e.g. a drill can reroute half the regular invaders at dawn.
	var trial := can_choose_dawn_trial() and dawn_trial_selected()
	var flank := dawn_trial_entry() if trial and dawn_trial_flanks() else Vector2i(-1, -1)
	var escort_flank := boss_escort_flank()
	var keeper_post := keeper_flank_hall()
	s.wave = int(s.next_wave["number"])
	if roots != null:
		roots.apply()
	if spores != null:
		spores.apply()
	if water != null:
		water.apply()
	if quarantine != null:
		quarantine.apply()
	if drill != null:
		drill.apply()
	s.spawn_queue = (s.next_wave["queue"] as Array).duplicate(true)
	if trial:
		_apply_trial_leader(s.spawn_queue, flank)
	_apply_boss_escort_flank(s.spawn_queue, escort_flank)
	s.stats["wave_size"] = s.spawn_queue.size()   # Design 6.2: the day dial counts down from it
	creatures.void_pull(s.wave)
	var el := int(s.mods.get("echo_elites", 0))
	if el > 0 and not s.spawn_queue.is_empty():   # Echoes of Genesis: knights of the echo
		var ec: Array = s.spawn_queue[0]["cell"]
		for i in el:
			s.spawn_queue.append({"enemy": "enemy.knight", "cell": [int(ec[0]), int(ec[1])], "elite": 1.5})
	organs.symbiont_bite()
	s.phase = "wave"
	Chime.dawn(s)
	s.wave_report = {"wave": s.wave, "entries": _entry_pairs(s.spawn_queue)}
	if escort_flank.x >= 0:
		s.wave_report["escort_flank"] = true
	if keeper_post >= 0:
		s.wave_report["keeper_post"] = keeper_post
		s.wave_report["keeper_escort_entry"] = [escort_flank.x, escort_flank.y]
		s.wave_report["keeper_escort_units"] = []
	s.phase_t = 0.0
	s.count("waves_started")
	s.fx.emit("wave_started", -1, float(s.wave))


func _wave_cleared() -> void:
	Chime.resolve(s)
	s.count("waves_cleared")
	s.fx.emit("wave_cleared", -1, float(s.wave))
	if s.wave >= total_waves():
		s.phase = "won"
		s.fx.emit("sprout_rooted", -1, 0.0)
		return
	_offer_reward()


func _offer_reward() -> void:
	if s.wave == 0 and int(s.mods.get("tutorial", 0)) > 0:
		var starters: Array = []
		var level := int(s.mods.get("first_rune_level", 1))
		for recipe in STARTER_FUSIONS:
			starters.append({"recipe": recipe, "rune": Defs.RECIPES[recipe]["runes"][0], "level": level})
		s.reward = {"options": starters, "essence": float(w("reward_essence"))}
		s.phase = "reward"
		return
	var trial := int(s.wave) == 1 and dawn_trial_selected()
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var weights := {}
	for id in _sorted(Defs.RUNES):
		weights[id] = float(w("rune_weight").get(str(Defs.RUNES[id]["category"]), 1.0))
	var options: Array = []
	var guard := 0
	while options.size() < maxi(1, int(w("reward_runes")) + int(s.mods.get("reward_extra", 0))) and guard < 50:
		guard += 1
		var pick = s.rng.weighted("events", weights)
		var already := false
		for o in options:
			if o["rune"] == pick:
				already = true
		if already:
			continue
		var level := 2 if r.randf() < float(w("level2_chance_per_wave")) * float(s.wave) else 1
		if s.wave == 0:
			level = maxi(level, int(s.mods.get("first_rune_level", 1)))
		if int(s.mods.get("voss_recipes", 0)) > 0:   # Voss's laboratory: every rune comes a level higher
			level = mini(level + 1, 3)
		if relics != null and relics.has("relic.glass_rune"):
			level = mini(level + 1, 3)
		if trial:
			level = mini(level + 1, 3)
		options.append({"rune": str(pick), "level": level})
	if relics != null and Defs.RELIC_WAVES.has(int(s.wave)):   # Design 4.4: a relic among the choices
		var rel: String = relics.roll()
		if rel != "":
			options.append({"relic": rel})
	var bench: Array = s.mods.get("benched", [])
	if Defs.LOADOUT["blueprint_waves"].has(int(s.wave)) and not bench.is_empty():   # Design 5.5: a blueprint
		var pick_bp: String = str(bench[s.rng.get_rng("events").randi_range(0, bench.size() - 1)])
		options.append({"blueprint": pick_bp})
	s.reward = {"options": options, "essence": float(w("reward_essence"))}
	if trial:
		s.reward["dawn_trial"] = true
	s.phase = "reward"


## Design 5.5: a blueprint brings a machine left out of the set into this sprout.
func learn_blueprint(id: String) -> void:
	(s.mods.get("closed", []) as Array).erase(id)
	(s.mods.get("benched", []) as Array).erase(id)
	s.count("blueprints")
	s.fx.emit("blueprint", -1, 0.0)


const BELL_LIMIT := 3
const BELL_HP := 1.75
const BELL_GUARDS := ["enemy.knight", "enemy.raider", "enemy.sapper", "enemy.zealot"]


func bell_guards() -> Array:
	var guards: Array = []
	for id in s.mods.get("bell_guards", []):
		if id in BELL_GUARDS and guards.size() < BELL_LIMIT:
			guards.append(id)
	return guards


## One slot per deal, including repeated enemies. Derive positions from the actual
## wave instead of matching species or assuming that all guards use the boss gate.
func bell_targets() -> Dictionary:
	var targets := {}
	if s.phase == "prep" and not str(s.next_wave.get("boss", "")).is_empty():
		for item in planned_queue():
			if item.has("bell_slot"):
				targets[int(item.bell_slot)] = {"cell": _entry(item)}
	elif s.phase == "wave" and is_boss_wave(s.wave):
		for item in s.spawn_queue:
			if item.has("bell_slot"):
				targets[int(item.bell_slot)] = {"cell": _entry(item)}
		for unit in s.units.values():
			if unit.has("bell_slot"):
				targets[int(unit.bell_slot)] = {"cell": creatures.cell_of(unit), "uid": unit.uid}
	return targets


func bell_price(index: int) -> String:
	if s.phase != "reward" or s.wave < 1 or s.wave >= total_waves() or str(w("boss")).is_empty():
		return ""
	var opts: Array = s.reward.get("options", [])
	if index < 0 or index >= opts.size() or bell_guards().size() >= BELL_LIMIT:
		return ""
	if not opts[index].has("rune") or opts[index].has("recipe"):
		return ""
	return BELL_GUARDS[(s.wave - 1 + index) % BELL_GUARDS.size()]


func ring_bell(index: int) -> bool:
	var price := bell_price(index)
	if price.is_empty():
		return false
	var option: Dictionary = s.reward["options"][index]
	var guards := bell_guards()
	guards.append(price)
	s.mods["bell_guards"] = guards
	runes.add_rune(str(option["rune"]), int(option["level"]))
	s.count("rewards_runes")
	return choose(index)


## A non-negative index picks an offer. -1 takes essence instead.
func choose(index: int) -> bool:
	if str(s.phase) != "reward":
		return false
	var opts: Array = s.reward["options"]
	if index >= 0 and index < opts.size() and (opts[index] as Dictionary).has("blueprint"):
		learn_blueprint(str(opts[index]["blueprint"]))
	elif index >= 0 and index < opts.size() and (opts[index] as Dictionary).has("relic"):
		relics.add(str(opts[index]["relic"]))
	elif index >= 0 and index < opts.size():
		var option: Dictionary = opts[index]
		var recipe := str(option.get("recipe", ""))
		var granted: Array = Defs.RECIPES[recipe]["runes"] if recipe != "" else [option["rune"]]
		for rune in granted:
			runes.add_rune(str(rune), int(option["level"]))
			s.count("rewards_runes")
	elif index == -1:
		economy.apply("resource.biomass", float(s.reward["essence"]), "Reward")
		s.count("rewards_essence")
	else:
		return false
	s.reward = {}
	_prepare_next_day()
	return true


func _prepare_next_day() -> void:
	s.phase = "prep"
	if s.wave == 0:
		s.phase_t = float(w("first_prep"))   # the first wave is already planned
	else:
		s.phase_t = float(w("prep"))
		_plan_next()
	Chime.plan(s)
	if roots != null:
		roots.plan()
	if spores != null:
		spores.plan()
	if water != null:
		water.plan()
	if quarantine != null:
		quarantine.plan()
	if drill != null:
		drill.plan()


func is_over() -> bool:
	return str(s.phase) == "won" or str(s.phase) == "lost"
