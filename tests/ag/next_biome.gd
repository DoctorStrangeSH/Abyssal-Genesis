extends Node
## Compares a working Catacombs kit and a route-aware kit after first victory.
## godot --headless res://tests/ag/next_biome.tscn -- [--seed=41839] [--survey] [--war-relics]

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const ECONOMY_KIT := ["organ.mana_crystal", "organ.ore_drill", "organ.bone_turret", "organ.rune_forge", "organ.sensor"]
const WAR_RELICS := ["relic.iron_will", "relic.glass_rune", "relic.grave_bell"]
const ROOT_KIT := ["organ.mana_crystal", "organ.nerve_node", "organ.hunter_nest", "organ.guard_post", "organ.ore_drill"]


func _ready() -> void:
	var seed := 41839
	var args := OS.get_cmdline_user_args()
	var survey := "--survey" in args
	var war_relics := "--war-relics" in args
	for arg in args:
		if arg.begins_with("--seed="):
			seed = int(arg.trim_prefix("--seed="))
	var catacombs := _run(seed, "biome.catacombs", false, war_relics)
	await get_tree().process_frame
	var carryover := _run(seed, "biome.roots", false, war_relics)
	await get_tree().process_frame
	var changed := _run(seed, "biome.roots", true, war_relics)
	var ok: bool = catacombs["waves_total"] == 7 and carryover["waves_total"] == 7 and changed["waves_total"] == 7 \
		and catacombs["roots_moved"] == 0 and carryover["roots_moved"] > 0 and changed["roots_moved"] > 0 \
		and not carryover["initial_kit"].has("organ.nerve_node") and changed["built_kit"].has("organ.nerve_node") \
		and catacombs["phase"] == "won" and carryover["phase"] == "won" and changed["phase"] == "won"
	if not survey:
		# The specific reward drops were observed on 41839, not promised on all maps.
		ok = ok and changed["runes"].has("rune.ice") and changed["branches"].values().has("branch.swift") \
			and carryover["branches"].values().has("branch.fury") and catacombs["blueprints"] >= 1
	print("NEXT BIOME seed=%d %s" % [seed, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)

func _run(seed: int, biome: String, adapted: bool, war_relics: bool) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	var cp := Campaign.new()
	cp.flags["gated"] = true
	cp.flags["prologue"] = true
	cp.sprouts = 1
	cp.sprouts_rooted = 1
	if war_relics:
		cp.memory = int(Defs.GRIMOIRE["grim.relics_war"]["cost"])
		assert(cp.buy_grimoire("grim.relics_war"))
	cp.rooted = ["biome.catacombs"]
	cp.loadout = ROOT_KIT.duplicate() if adapted else ECONOMY_KIT.duplicate()
	sp.start_run(seed, biome, cp)
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var player := AutoPlayer.new()
	if adapted:
		player.prefer_reward_rune = "rune.ice"
		player.defence_branch = "branch.swift"
		player.offence_branch = "branch.swift"
	var towers: Array[String] = []
	var picked: Array[String] = []
	var relic_rewards: Array = []
	var protected_cells := 0
	var route_changes := 0
	var seen_boss := ""
	var last_wave := -1
	var core := sp.organs.heart_uid()
	for i in 20000:
		player.story(sp)
		if sp.invasions.is_over():
			break
		if sp.state.phase == "reward":
			var before: Array = sp.state.runes.keys()
			var picked_war := false
			# When the new Grimoire entry actually turns up, take it over the other options.
			if war_relics:
				var options: Array = sp.state.reward.get("options", [])
				for j in options.size():
					var rid := str(options[j].get("relic", ""))
					if WAR_RELICS.has(rid) and sp.invasions.choose(j):
						relic_rewards.append({"after": int(sp.state.wave), "id": rid})
						picked_war = true
						break
			if not picked_war:
				player.pick(sp)
			for rid in sp.state.runes:
				if not before.has(rid):
					picked.append(str(sp.state.runes[rid]["rune"]))
		if i % 10 == 0:
			player.play(sp)
			for uid in sp.state.organs:
				var def_id := str(sp.state.organs[uid]["def"])
				if not towers.has(def_id):
					towers.append(def_id)
		if biome == "biome.roots" and sp.state.phase == "prep" and int(sp.state.wave) != last_wave:
			last_wave = int(sp.state.wave)
			if adapted:
				protected_cells += _pin_approach(sp)
			if _route_changed(sp):
				route_changes += 1
		sp.step()
		for uid in sp.bosses.bosses():
			seen_boss = str(sp.state.units[uid]["def"])
	var result := {
		"biome": biome, "adapted": adapted, "initial_kit": cp.active_loadout(),
		"built_kit": towers, "runes": picked,
		"branches": sp.state.branches.duplicate(), "relics": sp.state.relics.duplicate(),
		"war_rewards_taken": relic_rewards, "omen": str(sp.state.omen),
		"roots_moved": int(sp.state.stats.get("roots_grown", 0)) + int(sp.state.stats.get("roots_withered", 0)),
		"protected_cells": protected_cells, "projected_route_changes": route_changes, "boss": seen_boss, "waves": int(sp.state.stats.get("waves_cleared", 0)),
		"waves_total": sp.invasions.total_waves(), "phase": str(sp.state.phase),
		"core_hp": roundi(float(sp.state.organs.get(core, {}).get("hp", 0.0))),
		"core_max": roundi(float(sp.state.organs.get(core, {}).get("max_hp", 0.0))),
		"blueprints": int(sp.state.stats.get("blueprints", 0)),
	}
	print(JSON.stringify(result))
	sp.queue_free()
	return result


func _route_changed(sp) -> bool:
	var pathing = sp.roots.forecast_paths(sp.roots.forecast_key())
	var cells: Array = sp.organs.cells_of(sp.organs.heart_uid())
	var before: Array = sp.creatures.paths.stand_cells(cells)
	var after: Array = pathing.stand_cells(cells)
	for e in sp.invasions.planned_queue():
		var entry := Vector2i(e["cell"][0], e["cell"][1])
		if sp.creatures.paths.path_to_any(entry, before) != pathing.path_to_any(entry, after):
			return true
	return false


## Spend one channel cell on a currently useful threatened passage, not every marked tile.
func _pin_approach(sp) -> int:
	var seen := {}
	var approaches: Array = []
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	for e in sp.invasions.planned_queue():
		var entry := Vector2i(e["cell"][0], e["cell"][1])
		if not seen.has(entry):
			seen[entry] = true
			approaches.append_array(sp.creatures.paths.path_to_any(entry, stand))
	for entry in sp.state.roots_plan.get("grow", []):
		var cell := Vector2i(entry[0], entry[1])
		if approaches.has(cell) and sp.organs.lay_channel(cell):
			return 1
	return 0
