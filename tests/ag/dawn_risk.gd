extends Node
## Paired first runs: same map, construction policy and story choices, optional elite toggled.
## godot --headless res://tests/ag/dawn_risk.tscn -- --seed=41839 [--sparse]

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Bot = preload("res://scripts/ag/tools/auto_player.gd")

var sparse := false


func _ready() -> void:
	sparse = OS.get_cmdline_user_args().has("--sparse")
	var seed := 41839
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed = int(arg.trim_prefix("--seed="))
	var control := _run(seed, false)
	await get_tree().process_frame
	var risk := _run(seed, true)
	var ok: bool = control["phase"] == "won" and control["waves"] == 5 and control["boss_matches"] \
		and control["draft"] == risk["draft"] and control["leader"] == risk["leader"] \
		and risk["first_wave_size"] == control["first_wave_size"] and risk["flank"] != control["first_entry"] \
		and risk["leader_matches"] and control["leader_matches"] and not control["trial_reward"] \
		and is_equal_approx(float(risk["first_hp"]), float(control["first_hp"]) * 1.75)
	var compared := 0
	if sparse:
		ok = ok and risk["phase"] == "lost" and risk["waves"] == 0 and not risk["trial_reward"] \
			and control["first_defenders"].is_empty() and risk["first_defenders"].is_empty()
	else:
		ok = ok and risk["phase"] == "won" and risk["waves"] == 5 and risk["trial_reward"] and risk["boss_matches"]
		for rune in control["runes"]:
			if risk["runes"].has(rune):
				compared += 1
				ok = ok and risk["runes"][rune] == mini(3, int(control["runes"][rune]) + 1)
		ok = ok and compared > 0
	print("DAWN RISK seed=%d sparse=%s matched_runes=%d %s" % [seed, sparse, compared, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)


func _run(seed: int, trial: bool) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	var cp := Campaign.new()
	cp.flags["gated"] = true
	sp.start_run(seed, "biome.catacombs", cp)
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var player := Bot.new()
	var result := {"trial": trial, "draft": [], "first_entry": [], "flank": [], "leader": "", "first_hp": 0.0, "leader_matches": false,
		"first_wave_size": 0, "first_defenders": [], "first_ticks": 0, "first_damage": 0.0, "trial_reward": false, "runes": {},
		"boss_entry": [], "boss_matches": false, "boss_phase_seen": 0}
	var first_start := -1
	var core := sp.organs.heart_uid()
	for i in 20000:
		player.story(sp)
		if sp.invasions.is_over():
			break
		if sp.state.phase == "reward":
			if sp.state.wave == 0:
				result["draft"] = sp.state.reward.get("options", []).duplicate(true)
			if sp.state.wave == 1:
				result["trial_reward"] = bool(sp.state.reward.get("dawn_trial", false))
				for o in sp.state.reward.get("options", []):
					if o.has("rune"):
						result["runes"][o["rune"]] = int(o["level"])
				for source in sp.state.wave_report.get("core_hits", {}).values():
					result["first_damage"] += float(source)
				result["first_ticks"] = int(sp.state.tick) - first_start
			player.pick(sp)
			if sp.state.wave == 0:
				if trial:
					sp.invasions.set_dawn_trial(true)
				if sparse:
					_prepare_sparse(sp)
		if sp.state.phase == "prep" and sp.state.wave == 4 and result["boss_entry"].is_empty():
			var entry: Vector2i = sp.invasions.boss_approach()
			if entry.x >= 0:
				result["boss_entry"] = [entry.x, entry.y]
		if i % 10 == 0 and (not sparse or int(sp.state.wave) > 1 or (sp.state.wave == 1 and sp.state.phase == "prep")):
			player.play(sp)
		if sp.state.phase == "prep" and sp.state.wave == 0:
			var q: Array = sp.invasions.planned_queue()
			result["first_entry"] = sp.state.next_wave["queue"][0]["cell"].duplicate()
			result["flank"] = q[0]["cell"].duplicate()
			result["leader"] = str(q[0]["enemy"])
			result["first_wave_size"] = q.size()
		var awaiting_leader: bool = sp.state.phase == "wave" and sp.state.wave == 1 and float(result["first_hp"]) <= 0.0
		var queue_size: int = sp.state.spawn_queue.size() if awaiting_leader else 0
		var units_before: Array = sp.state.units.keys() if awaiting_leader else []
		sp.step()
		if sp.state.phase == "wave" and sp.state.wave == 1 and first_start < 0:
			first_start = int(sp.state.tick)
			for uid in sp.creatures.team_units("abyss"):
				result["first_defenders"].append(str(sp.state.units[uid]["def"]))
		if awaiting_leader and sp.state.spawn_queue.size() < queue_size:
			for uid in sp.creatures.team_units("order"):
				if units_before.has(uid):
					continue
				var unit: Dictionary = sp.state.units[uid]
				var at: Vector2i = sp.creatures.cell_of(unit)
				result["first_hp"] = float(unit["max_hp"])
				result["leader_matches"] = str(unit["def"]) == result["leader"] and [at.x, at.y] == result["flank"] and bool(unit.get("elite", false)) == trial
				break

		for uid in sp.bosses.bosses():
			var unit: Dictionary = sp.state.units[uid]
			if int(result["boss_phase_seen"]) == 0:
				var at: Vector2i = sp.creatures.cell_of(unit)
				result["boss_matches"] = unit["def"] == "boss.iron_executioner" and result["boss_entry"] == [at.x, at.y]
			result["boss_phase_seen"] = maxi(int(result["boss_phase_seen"]), int(unit["phase"]))
	if sp.state.phase == "lost" and sp.state.wave == 1:
		for source in sp.state.wave_report.get("core_hits", {}).values():
			result["first_damage"] += float(source)
		result["first_ticks"] = int(sp.state.tick) - first_start

	result["phase"] = str(sp.state.phase)
	result["waves"] = int(sp.state.stats.get("waves_cleared", 0))
	result["core_hp"] = float(sp.state.organs.get(core, {}).get("hp", 0.0))
	print(JSON.stringify(result))
	sp.queue_free()
	return result


func _prepare_sparse(sp) -> void:
	var gates: Array = sp.state.organs.keys().filter(func(uid): return sp.state.organs[uid]["def"] == "organ.incubator")
	if gates.is_empty():
		return
	var gate: int = gates[0]
	for rid in sp.runes.free_runes():
		if sp.runes.can_socket(rid, gate)["ok"]:
			sp.runes.socket(rid, gate)
	sp.creatures.queue_breed(gate, "species.bone_crawler")
