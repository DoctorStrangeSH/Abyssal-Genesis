extends Node
## Plays whole runs with a simple policy to see if the slice is winnable and to tune the numbers.
## godot --headless res://tests/ag/run_bot.tscn -- --runs=20 [--policy=greedy|idle] [--biome=biome.roots]
## Policy "greedy": Gate + Altar + Tower near the Core, summons while it can pay, sets runes
## (Gate first), merges pairs, picks runes from a preference list. "idle" builds nothing (a floor).

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")



func _ready() -> void:
	var n := 20
	var policy := "greedy"
	var biome := "biome.catacombs"
	var seed0 := 5000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			n = int(a.substr(7))
		elif a.begins_with("--policy="):
			policy = a.substr(9)
		elif a.begins_with("--biome="):
			biome = a.substr(8)
		elif a.begins_with("--seed="):
			seed0 = int(a.substr(7))
	var won := 0
	var reached := {}
	var ticks_total := 0
	var t0 := Time.get_ticks_msec()
	var recipes := {}
	for i in n:
		var sp = SproutRoot.new()
		add_child(sp)
		sp.start_run(seed0 + i, biome)
		var ap = AutoPlayer.new()
		ap.last_choice = OS.get_cmdline_user_args().has("--choice=last")
		for t in 20000:
			if sp.invasions.is_over():
				break
			if sp.state.phase == "reward":
				ap.pick(sp, policy)
			if sp.state.phase == "wave" and sp.state.phase_t <= 0.0 and sp.state.spawn_queue.size() == sp.state.next_wave.get("queue", []).size() and OS.get_cmdline_user_args().has("--why"):
				print("  run %d wave %d: creatures %d, essence %d, mana %d (net %.1f/s), structures %d, runes set %d" % [i, sp.state.wave,
					sp.creatures.team_units("abyss").size(), sp.economy.amount("resource.biomass"), sp.economy.amount("resource.energy"),
					sp.economy.net("resource.energy"), sp.state.organs.size(), sp.state.runes.size() - sp.runes.free_runes().size()])
			if policy == "greedy" and t % 10 == 0:
				ap.play(sp)
			if OS.get_cmdline_user_args().has("--boss") and t % 50 == 0:
				for b in sp.bosses.bosses():
					var bu: Dictionary = sp.state.units[b]
					print("  run %d t %d boss hp %d/%d phase %d state %s structures %d creatures %d target %s %s pos %s path %d stuck %s" % [i, t, bu["hp"], bu["max_hp"], bu["phase"], bu["state"], sp.state.organs.size(), sp.creatures.team_units("abyss").size(), bu["target_kind"], bu["target"], sp.creatures.pos_of(bu), (bu["path"] as Array).size(), bu.get("still_t", 0)])
					var stc := {}
					for cu in sp.creatures.team_units("abyss"):
						var key := "%s/h%d" % [sp.state.units[cu]["state"], int(sp.state.units[cu].get("hall", -1))]
						stc[key] = int(stc.get(key, 0)) + 1
					print("    rally %s creatures %s" % [str(sp.state.mods.get("rally", false)), str(stc)])
					if str(bu["target_kind"]) == "organ" and sp.state.organs.has(int(bu["target"])):
						print("    organ %s cells %s stand %s walk(24,13)=%s" % [sp.state.organs[int(bu["target"])]["def"], sp.organs.cells_of(int(bu["target"])), sp.creatures.paths.stand_cells(sp.organs.cells_of(int(bu["target"]))), sp.state.grid.walkable(Vector2i(24, 13))])
			sp.step()
			ticks_total += 1
		if sp.state.phase == "won":
			won += 1
		elif OS.get_cmdline_user_args().has("--why"):
			var cause := "timeout" if not sp.invasions.is_over() else "lost"
			print("  run %d %s at wave %d (t %d): invaders left %d, creatures %d, structures %d" % [i, cause, sp.state.wave, sp.state.tick,
				sp.creatures.team_units("order").size(), sp.creatures.team_units("abyss").size(), sp.state.organs.size()])
			var who := {}
			for e in sp.creatures.team_units("order"):
				var dn := str(sp.state.units[e]["def"])
				who[dn] = int(who.get(dn, 0)) + 1
			print("    still standing: %s" % str(who))
			var log: Array = sp.state.combat_log
			for k in range(maxi(0, log.size() - 4), log.size()):
				print("    %s" % str(log[k]))
		reached[sp.state.wave] = int(reached.get(sp.state.wave, 0)) + 1
		for r in sp.state.book:
			recipes[r] = int(recipes.get(r, 0)) + 1
		sp.queue_free()
		await get_tree().process_frame
	print("RUNS: %d policy=%s won %d (%.0f%%)" % [n, policy, won, 100.0 * won / n])
	print("LAST WAVE REACHED: %s" % str(reached))
	print("RECIPES SEEN: %s" % str(recipes))
	print("TIME: %d ms, avg run %.1f min of game time" % [Time.get_ticks_msec() - t0, ticks_total / 10.0 / 60.0 / n])
	get_tree().quit()


