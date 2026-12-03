extends Node
## Compares a working Deep Drill against keeping the essence at the Core in a real first run.
## godot --headless res://tests/ag/outpost_economy.tscn -- [--seed=41839]

const Sprout = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const DRILL := "organ.ore_drill"
const ORE := "resource.ore"
const ESSENCE := "resource.biomass"


func _ready() -> void:
	var seed := 41839
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed = int(arg.trim_prefix("--seed="))
	var control := _run(seed, false)
	await get_tree().process_frame
	var outpost := _run(seed, true)
	var ok: bool = control["won"] and outpost["won"] and control["ore_peak"] < 20.0 \
		and outpost["connected"] and outpost["upgrade_tick"] > outpost["built_tick"] \
		and outpost["upgrade_wave"] < outpost["boss_wave"] and outpost["core_max"] > control["core_max"]
	print("OUTPOST ECONOMY seed=%d %s" % [seed, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)


func _run(seed: int, invest: bool) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	var cp := Campaign.new()
	cp.flags["gated"] = true
	sp.start_run(seed, "biome.catacombs", cp)
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var player := AutoPlayer.new()
	player.expand_ore = false
	var drill := -1
	var build := {}
	var built_tick := -1
	var upgrade_tick := -1
	var upgrade_wave := -1
	var ore_peak := 0.0
	var heart := sp.organs.heart_uid()
	for i in 12000:
		player.story(sp)
		if sp.invasions.is_over():
			break
		if sp.state.phase == "reward":
			if invest and int(sp.state.wave) == 2:
				sp.invasions.choose(-1)   # trade the rune for funds; the control keeps the normal reward policy
			else:
				player.pick(sp)
		if i % 10 == 0:
			var saving: bool = invest and sp.state.phase == "prep" and int(sp.state.wave) == 2 and drill < 0
			if saving:
				build = _place_drill(sp)
				drill = int(build.get("uid", -1))
				if drill >= 0:
					built_tick = int(sp.state.tick)
			if invest and drill >= 0 and upgrade_tick < 0 and sp.state.phase == "prep" and sp.organs.upgrade(heart):
				upgrade_tick = int(sp.state.tick)
				upgrade_wave = int(sp.state.wave)
			if not saving or drill >= 0:
				player.play(sp)
			else:
				player._garrisons(sp)   # defend with existing troops while keeping the money for the drill
		sp.step()
		ore_peak = maxf(ore_peak, sp.economy.amount(ORE))
	var result := {
		"won": sp.state.phase == "won",
		"connected": bool(build.get("connected", false)),
		"cell": str(build.get("cell", "")),
		"distance": float(build.get("distance", 0.0)),
		"channel_cells": int(build.get("channel_cells", 0)),
		"cost": float(build.get("cost", 0.0)),
		"built_tick": built_tick, "upgrade_tick": upgrade_tick, "upgrade_wave": upgrade_wave,
		"boss_wave": sp.invasions.total_waves(),
		"ore_peak": ore_peak,
		"core_max": float(sp.state.organs.get(heart, {}).get("max_hp", 0.0)),
		"core_hp": float(sp.state.organs.get(heart, {}).get("hp", 0.0)),
	}
	print(("OUTPOST " if invest else "CORE ONLY ") + JSON.stringify(result))
	sp.queue_free()
	return result


func _place_drill(sp) -> Dictionary:
	var g = sp.state.grid
	var core := Vector2(g.room_center(g.heart_room))
	var eligible: Array = []
	for y in g.h:
		for x in g.w:
			var p := Vector2i(x, y)
			if g.tissue_at(p) != Grid.T_ORE:
				continue
			var check: Dictionary = sp.organs.can_place(DRILL, p)
			if not check.get("ok", false):
				continue
			var join: Dictionary = sp.organs.join_info(DRILL, p)
			if not join.get("reachable", false):
				continue
			var route: Array = join["route"]
			var cost := float(Defs.ORGANS[DRILL]["cost"][ESSENCE]) + float(sp.organs.route_cost(route).get(ESSENCE, 0.0))
			# Leave working capital for the same basic combat policy.
			if sp.economy.amount(ESSENCE) >= cost + 55.0:
				eligible.append({"cell": p, "distance": Vector2(p).distance_to(core), "channel_cells": route.size(), "cost": cost})
	if eligible.is_empty():
		return {}
	eligible.sort_custom(func(a, b): return a["cost"] < b["cost"])
	var chosen: Dictionary = eligible[0]
	var before: float = sp.economy.amount(ESSENCE)
	var uid: int = sp.organs.place_joined(DRILL, chosen["cell"])
	if uid < 0:
		return {}
	chosen["uid"] = uid
	chosen["connected"] = bool(sp.state.organs[uid]["connected"])
	chosen["cost"] = before - sp.economy.amount(ESSENCE)
	return chosen
