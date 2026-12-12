extends Node
## A paired five-day playtest. Same draft policy, map and build orders.
const Sprout = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Bot = preload("res://scripts/ag/tools/auto_player.gd")


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			var seed_id := int(arg.trim_prefix("--map="))
			var core := OS.get_cmdline_user_args().has("--core")
			for limit in [0, 1, 3]:
				var row := _run(limit, seed_id, core)
				if row.phase not in ["won", "lost"]:
					get_tree().quit(1)
					return
				await get_tree().process_frame
			get_tree().quit()
			return
	var baseline := _run(0)
	await get_tree().process_frame
	var contract := _run(3)
	var ok: bool = baseline.guards.is_empty() and contract.guards.size() == 3 and contract.guards == contract.arrived
	ok = ok and baseline.boss and contract.boss and baseline.phase == "won" and contract.phase in ["won", "lost"]
	print("BELL RUN ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _run(limit: int, seed_id := 41839, core := false) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	var cp := Campaign.new()
	cp.flags["gated"] = true
	sp.start_run(seed_id, "biome.catacombs", cp)
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var player := Bot.new()
	player.core_ring = core
	player.army_limit = 6 if core else -1
	var result := {"map": seed_id, "core": core, "limit": limit, "boss": false, "arrived": []}
	var seen := {}
	for i in 20000:
		player.story(sp)
		if sp.invasions.is_over():
			break
		if sp.state.phase == "reward":
			if sp.invasions.bell_guards().size() >= limit or not sp.invasions.ring_bell(0):
				sp.invasions.choose(0)
		if i % 10 == 0:
			player.play(sp)
		sp.step()
		if sp.invasions.is_boss_wave(sp.state.wave):
			for uid in sp.creatures.team_units("order"):
				if seen.has(uid):
					continue
				seen[uid] = true
				var unit: Dictionary = sp.state.units[uid]
				if unit.has("bell_slot") and unit.get("elite", false):
					result.arrived.append(unit.def)
				if unit.get("boss", false):
					result.boss = true
	result["guards"] = sp.invasions.bell_guards()
	result["phase"] = sp.state.phase
	result["losses"] = sp.state.stats.get("creatures_lost", 0)
	result["ticks"] = sp.state.tick
	result["hp"] = sp.state.organs.get(sp.organs.heart_uid(), {}).get("hp", 0)
	print(JSON.stringify(result))
	sp.queue_free()
	return result
