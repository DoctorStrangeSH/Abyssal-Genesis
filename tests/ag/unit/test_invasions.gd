extends "res://tests/ag/unit_case.gd"

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Sprout = preload("res://scripts/ag/run/sprout_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")


func _run_sprout(seed_value: int = 2):
	var sp = SproutRoot.new()
	sp.start_run(seed_value)
	return sp


func _steps(sp, n: int) -> void:
	for i in n:
		sp.step()


func _kill_all(sp) -> void:
	for uid in sp.creatures.team_units("order"):
		sp.state.units[uid]["hp"] = 0.0


func test_starts_with_a_rune_choice_then_preparation() -> void:
	var sp = _run_sprout(3)
	eq(sp.state.phase, "reward", "first decision: a starting rune")
	eq((sp.state.reward["options"] as Array).size(), 3, "three runes offered")
	check(sp.state.time_stopped(), "time stands while choosing")
	var rune: String = str(sp.state.reward["options"][1]["rune"])
	check(sp.invasions.choose(1), "chosen")
	var found := false
	for rid in sp.state.runes:
		if str(sp.state.runes[rid]["rune"]) == rune:
			found = true
	check(found, "the rune is in the bag")
	eq(sp.state.phase, "prep", "preparation")
	eq(float(sp.state.phase_t), 45.0, "45 s to prepare the first wave")
	sp.free()


func test_first_campaign_can_summon_each_starter_fusion() -> void:
	for i in 3:
		var campaign = Campaign.new()
		campaign.flags["gated"] = true
		var sp = SproutRoot.new()
		sp.start_run(3, "biome.catacombs", campaign)
		var recipe: String = sp.state.reward["options"][i]["recipe"]
		check(sp.invasions.choose(i), "the starting pair is selectable")
		eq(sp.runes.free_runes().size(), 2, "the chosen reward grants both runes")
		var gate := -1
		for uid in sp.state.organs:
			if sp.state.organs[uid]["def"] == "organ.incubator":
				gate = uid
				break
		for rid in sp.runes.free_runes():
			check(sp.runes.socket(rid, gate), "each rune fits the starting gate")
		check(sp.creatures.queue_breed(gate, "species.bone_crawler"), "the golem can be summoned")
		_steps(sp, 240)
		var allies: Array = sp.creatures.team_units("abyss")
		eq(allies.size(), 1, "a golem has joined the defence")
		if not allies.is_empty():
			check(sp.state.units[allies[0]]["recipes"].has(recipe), "the summoned golem inherits the combo")
		sp.free()


func test_forecast_matches_the_wave_and_needs_the_seer() -> void:
	var sp = _run_sprout(4)
	sp.invasions.choose(0)
	var f: Dictionary = sp.invasions.forecast()
	check(not f["full"], "no Seer's Orb: only the size")
	check(int(f["size"]) > 0, "a wave is planned")
	var g = sp.state.grid
	var placed := -1
	for y in g.h:
		for x in g.w:
			if placed < 0:
				var c := Vector2i(x, y)
				if sp.organs.can_place("organ.sensor", c)["ok"]:
					for n in g.neighbors(c):
						if sp.state.network.has(n) and placed < 0:
							placed = sp.organs.place("organ.sensor", c)
	_steps(sp, 40)
	f = sp.invasions.forecast()
	check(f["full"], "the Orb shows everything")
	var planned: Dictionary = f["counts"]
	sp.invasions.start_wave()
	var seen := {}
	for t in 300:
		sp.step()
	for e in sp.state.combat_log:
		pass
	for uid in sp.state.units:
		var u: Dictionary = sp.state.units[uid]
		if str(u["team"]) == "order":
			seen[u["def"]] = int(seen.get(u["def"], 0)) + 1
	var total_seen := 0
	for k in seen:
		total_seen += int(seen[k])
	total_seen += int(sp.state.stats.get("invaders_killed", 0))
	eq(total_seen, int(f["size"]), "exactly the forecast number came")
	eq(int(sp.state.stats.get("invaders", 0)), int(f["size"]), "all of them spawned")
	check(not planned.is_empty(), "composition known")
	sp.free()


func test_waves_rewards_and_rooting() -> void:
	var sp = _run_sprout(5)
	sp.invasions.choose(-1)
	for wave in sp.invasions.total_waves():
		sp.invasions.start_wave()
		for chunk in 60:
			_steps(sp, 10)
			_kill_all(sp)
			if sp.state.phase != "wave":
				break
		_steps(sp, 3)
		if wave < sp.invasions.total_waves() - 1:
			eq(sp.state.phase, "reward", "reward after wave %d" % (wave + 1))
			var e0: float = float(sp.state.ledger["resource.biomass"].get("Reward", 0.0))
			check(sp.invasions.choose(-1), "took essence")
			eq(float(sp.state.ledger["resource.biomass"]["Reward"]) - e0, 35.0, "essence reward recorded")
	eq(sp.state.phase, "won", "rooted after the last wave")
	check(sp.state.time_stopped(), "the run is over")
	sp.free()


func test_core_death_loses() -> void:
	var sp = _run_sprout(6)
	sp.invasions.choose(0)
	sp.organs.damage(sp.organs.heart_uid(), 99999.0)
	sp.invasions.tick(0.1)
	eq(sp.state.phase, "lost", "lost")
	sp.free()


func test_waves_grow() -> void:
	var sp = _run_sprout(7)
	sp.invasions.choose(0)
	var first: int = (sp.state.next_wave["queue"] as Array).size()
	sp.state.wave = 5
	sp.invasions._plan_next()
	var sixth: int = (sp.state.next_wave["queue"] as Array).size()
	check(sixth > first, "wave 6 is bigger than wave 1 (%d > %d)" % [sixth, first])
	var kinds := {}
	for q in sp.state.next_wave["queue"]:
		kinds[q["enemy"]] = true
	check(kinds.size() >= 2, "and more varied")
	sp.free()


func test_same_seed_same_waves_and_rewards() -> void:
	var a = _run_sprout(8)
	var b = _run_sprout(8)
	eq(a.state.reward, b.state.reward, "same starting offer")
	a.invasions.choose(2)
	b.invasions.choose(2)
	eq(a.state.next_wave, b.state.next_wave, "same first wave")
	a.free()
	b.free()


func test_saved_mid_wave() -> void:
	var a = _run_sprout(9)
	a.invasions.choose(0)
	a.invasions.start_wave()
	_steps(a, 40)
	var b = SproutRoot.new()
	b.resume(Sprout.unpack(a.state.pack()))
	eq(b.state.phase, "wave", "phase restored")
	_steps(a, 200)
	_steps(b, 200)
	eq(b.state.state_hash(), a.state.state_hash(), "identical")
	a.free()
	b.free()


func test_dawn_trial_is_opt_in_and_cancellable() -> void:
	var sp = _run_sprout(31)
	check(not sp.invasions.set_dawn_trial(true), "not on the starter screen")
	sp.invasions.choose(0)
	check(sp.invasions.can_choose_dawn_trial(), "first preparation offers a trial")
	check(not sp.invasions.dawn_trial_selected(), "normal wave is the default")
	check(sp.invasions.set_dawn_trial(true), "opt in")
	var loaded = Sprout.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict(), "", true, true)))
	check(bool(loaded.next_wave.get("dawn_trial", false)), "choice round-trips through save")
	check(sp.invasions.set_dawn_trial(false), "can cancel until dawn")
	sp.invasions.start_wave()
	check(not sp.state.spawn_queue[0].has("elite"), "no tougher invader after cancellation")
	check(not sp.invasions.set_dawn_trial(true), "cannot turn on mid-wave")
	sp.free()


func test_dawn_trial_upgrades_only_the_first_wave() -> void:
	var trial = _run_sprout(32)
	var regular = _run_sprout(32)
	trial.invasions.choose(0)
	regular.invasions.choose(0)
	trial.invasions.set_dawn_trial(true)
	trial.invasions.start_wave()
	regular.invasions.start_wave()
	eq(trial.state.spawn_queue.size(), regular.state.spawn_queue.size(), "same number of enemies")
	eq(trial.state.spawn_queue.slice(1), regular.state.spawn_queue.slice(1), "only the first enemy changes")
	trial.invasions.tick(0.1)
	regular.invasions.tick(0.1)
	var enemy = trial.state.units[trial.creatures.team_units("order")[0]]
	var base = regular.state.units[regular.creatures.team_units("order")[0]]
	check(is_equal_approx(float(enemy["max_hp"]), float(base["max_hp"]) * 1.75), "actual spawned leader has stronger health")
	check(bool(enemy.get("elite", false)), "leader uses the elite marker")
	trial.invasions._wave_cleared()
	regular.invasions._wave_cleared()
	check(bool(trial.state.reward.get("dawn_trial", false)), "reward screen recognizes success")
	eq(trial.state.reward["essence"], regular.state.reward["essence"], "essence alternative is unchanged")
	for i in regular.state.reward["options"].size():
		var before: Dictionary = regular.state.reward["options"][i]
		var after: Dictionary = trial.state.reward["options"][i]
		if before.has("rune"):
			eq(after["rune"], before["rune"], "same draft with the same seed")
			eq(int(after["level"]), mini(int(before["level"]) + 1, 3), "one extra level, max III")
	trial.invasions.choose(0)
	check(not trial.invasions.can_choose_dawn_trial() and not trial.invasions.dawn_trial_selected(), "trial does not carry into the next day")
	trial.free()
	regular.free()


func test_dawn_trial_adds_a_forecast_flank_without_mutating_the_squad() -> void:
	var sp = _run_sprout(32)
	sp.invasions.choose(0)
	var baseline: Array = sp.invasions.planned_queue().duplicate(true)
	var original := Vector2i(int(baseline[0]["cell"][0]), int(baseline[0]["cell"][1]))
	check(sp.invasions.dawn_trial_flanks(), "test seed has a reachable second post off the main approach")
	var breach: Vector2i = sp.invasions.dawn_trial_entry()
	check(breach != original and sp.state.grid.entrances.has(breach), "the trial previews a different real entrance")
	var post: int = sp.invasions.dawn_trial_post()
	check(post >= 0 and post != sp.state.grid.heart_room, "the player can intercept the trial outside the Core hall")
	sp.invasions.set_dawn_trial(true)
	var preview: Array = sp.invasions.planned_queue().duplicate(true)
	eq(preview[0]["cell"], [breach.x, breach.y], "preview marks the actual elite entrance")
	eq(preview.slice(1), baseline.slice(1), "the remaining attackers keep their original approaches")
	eq(sp.state.next_wave["queue"], baseline, "opt-in never rewrites the saved schedule")
	var copy = Sprout.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict(), "", true, true)))
	var restored = SproutRoot.new()
	restored.resume(copy, sp.campaign)
	eq(restored.invasions.dawn_trial_entry(), breach, "save and continue preserve the route")
	sp.invasions.start_wave()
	eq(sp.state.spawn_queue, preview, "actual wave matches the pre-dawn forecast")
	restored.free()
	sp.free()


func test_dawn_trial_keeps_primary_route_if_there_is_no_flank() -> void:
	var sp = _run_sprout(32)
	sp.invasions.choose(0)
	var base: Array = sp.state.next_wave["queue"]
	var entry := Vector2i(int(base[0]["cell"][0]), int(base[0]["cell"][1]))
	sp.state.grid.entrances.clear()
	sp.state.grid.entrances.append(entry)
	check(sp.invasions.set_dawn_trial(true), "single-entrance floors still offer the elite challenge")
	check(not sp.invasions.dawn_trial_flanks(), "single entrance does not promise another route")
	eq(sp.invasions.planned_queue()[0]["cell"], [entry.x, entry.y], "the elite falls back to the original entrance")
	eq(sp.invasions.planned_queue()[0]["elite"], 1.75, "unchanged risk and reward in the fallback")
	sp.free()

func test_wave_report_attributes_core_damage_and_survives_reload() -> void:
	var sp = _run_sprout(3)
	var Debrief = preload("res://scripts/ag/ui/wave_debrief.gd")
	var core: int = sp.organs.heart_uid()
	eq(Debrief.lines(sp.state.wave_report), [], "no invented data on the starter screen")
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	eq(Debrief.lines(sp.state.wave_report), [Loc.t("The Core took no damage this wave.")], "an observed wave can report zero damage")
	sp.organs.damage(core, 12.0, "holy", "enemy.knight")
	sp.organs.damage(core, 7.0, "physical", "enemy.pilgrim")
	sp.organs.heal(core, 5.0)
	var report: Dictionary = sp.state.wave_report
	eq(float(report["core_hits"]["enemy.knight"]), 15.0, "counts the actual damage after weakness")
	eq(float(report["core_hits"]["enemy.pilgrim"]), 7.0, "does not lose an earlier contributor")
	eq(float(report["core_weakness"]["holy"]), 15.0, "the Core was hit with a weakness")
	var back = Sprout.unpack(sp.state.pack())
	var damage_line := str(Debrief.lines(back.wave_report)[0])
	check(damage_line.contains("22") and damage_line.contains(Loc.t("Knight")), "the recovered report shows gross damage and an actual source")
	check(not " ".join(Debrief.lines(back.wave_report)).contains(Loc.t("Next choice: %s").split("%s")[0]),
		"battle report does not pick the next purchase")
	sp.invasions._wave_cleared()
	sp.invasions.choose(-1)
	sp.invasions.start_wave()
	eq(int(sp.state.wave_report.get("wave", 0)), 2, "the report knows the active wave")
	check(not sp.state.wave_report.has("core_hits") and not sp.state.wave_report.has("defence"), "the next wave starts with clean combat counters")
	var old: Dictionary = sp.state.to_dict()
	old.erase("wave_report")
	check(Sprout.from_dict(old).wave_report.is_empty(), "old saves stay readable and do not claim a clean wave")
	sp.free()

func test_new_route_marks_only_added_entrances_and_survives_reload() -> void:
	var sp = _run_sprout(4)
	sp.invasions.choose(0)
	check(sp.invasions.new_wave_entries().is_empty(), "first dawn does not claim that its route changed")
	sp.invasions.start_wave()
	var first: Array = sp.state.wave_report.get("entries", [])
	check(not first.is_empty(), "the report remembers entrances actually used")
	sp.invasions._wave_cleared()
	sp.invasions.choose(-1)
	var next := Vector2i(-1, -1)
	for cell in sp.state.grid.entrances:
		if not first.has([cell.x, cell.y]):
			next = cell
			break
	check(next.x >= 0, "another entrance is available")
	if next.x >= 0:
		var row := {"enemy": "enemy.pilgrim", "cell": [next.x, next.y]}
		sp.state.next_wave["queue"] = [row, {"enemy": "enemy.pilgrim", "cell": first[0]}, row]
		eq(sp.invasions.new_wave_entries(), [next], "only the newly used entrance is marked, exactly once")
		var back := SproutRoot.new()
		back.resume(Sprout.unpack(sp.state.pack()), sp.campaign)
		eq(back.invasions.new_wave_entries(), [next], "the changed entrance remains marked after resume")
		back.state.next_wave["queue"] = [{"enemy": "enemy.pilgrim", "cell": first[0]}]
		check(back.invasions.new_wave_entries().is_empty(), "no alert when the previous entrance repeats")
		back.state.wave_report.clear()
		check(back.invasions.new_wave_entries().is_empty(), "old saves do not invent a changed route")
		back.free()
	sp.free()


func test_bell_doubles_only_the_selected_rune_and_persists_the_escort() -> void:
	var sp = _run_sprout(41839)
	check(not sp.invasions.ring_bell(0), "opening draft cannot charge the bell")
	sp.invasions.choose(0)
	var expected := []
	for day in [1, 2, 3]:
		sp.state.wave = day
		sp.invasions._offer_reward()
		var before: int = sp.state.next_rune
		var option: Dictionary = sp.state.reward.options[0]
		expected.append(sp.invasions.bell_price(0))
		check(not sp.invasions.ring_bell(-1), "essence is never doubled")
		check(sp.invasions.ring_bell(0), "ring once")
		check(not sp.invasions.ring_bell(0), "second click ignored")
		eq(sp.state.next_rune, before + 2, "two copies")
		for rid in [before + 1, before + 2]:
			eq(sp.state.runes[rid].rune, option.rune, "selected rune")
			eq(sp.state.runes[rid].level, option.level, "same level")
	var saved = Sprout.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict())))
	sp.free()
	sp = SproutRoot.new()
	sp.resume(saved)
	eq(sp.invasions.bell_guards(), expected, "save keeps contract order")
	sp.state.wave = sp.invasions.total_waves() - 1
	sp.invasions._offer_reward()
	check(not sp.invasions.ring_bell(0), "limit is three")
	sp.invasions.choose(-1)
	var paid := []
	for item in sp.invasions.planned_queue():
		if item.get("bell", false):
			paid.append(item.enemy)
			eq(item.elite, 1.75, "elite multiplier")
	eq(paid, expected, "boss escort matches previews")
	sp.invasions.start_wave()
	var actual := []
	for item in sp.state.spawn_queue:
		if item.get("bell", false):
			actual.append(item.enemy)
	eq(actual, expected, "actual queue contains each guard exactly once")
	sp.free()


func test_bell_twins_track_separate_slots_after_mid_wave_save() -> void:
	var sp = _run_sprout(31)
	sp.state.mods["bell_guards"] = ["enemy.knight", "enemy.knight", "enemy.sapper"]
	sp.state.wave = sp.invasions.total_waves() - 1
	sp.invasions.choose(0)
	var gates: Dictionary = sp.invasions.bell_targets()
	eq(gates.size(), 3, "three distinct planned slots")
	sp.invasions.start_wave()
	for i in 30:
		if sp.state.spawn_queue.is_empty():
			break
		sp.invasions.tick(10.0)
	var saved = Sprout.from_dict(JSON.parse_string(JSON.stringify(sp.state.to_dict())))
	sp.free()
	sp = SproutRoot.new()
	sp.resume(saved)
	var live: Dictionary = sp.invasions.bell_targets()
	eq(live.size(), 3, "slots survive a JSON round trip")
	if live.size() == 3:
		check(live[0].uid != live[1].uid, "same species has different identifiers")
		for slot in 3:
			eq(live[slot].cell, gates[slot].cell, "guard spawns at advertised gate")
		sp.state.units.erase(live[1].uid)
		var left: Dictionary = sp.invasions.bell_targets()
		check(left.has(0) and left.has(2) and not left.has(1), "only defeated slot disappears")
	sp.free()


func test_guard_sprite_frames() -> void:
	var view = preload("res://scripts/ag/ui/anatomy_view.gd")
	eq(view.GUARD_ATLAS.get_size(), Vector2(256, 256), "four rows by four poses")
	for i in 4:
		eq(view.guard_frame("move", i * 4.0, 0), [0, 1, 0, 2][i], "feet alternate")
		for frame in 4:
			var tile: Image = view.GUARD_ATLAS.get_image().get_region(Rect2i(frame * 64, i * 64, 64, 64))
			var bounds := tile.get_used_rect()
			check(bounds.size.y >= 40 and bounds.end.y == 64, "full height with aligned feet")
	eq(view.guard_frame("attack", 0, 0.5), 3, "strike")
	eq(view.guard_frame("work", 0, 0.5), 3, "cut channel")
	eq(view.guard_frame("attack", 0, 0.95), 0, "recover")
