extends "res://tests/ag/outpost_economy.gd"
## Real Expedition opening, no admin grants, no wave skips.
## godot --headless res://tests/ag/first_act_paths.tscn [-- --one 1271]
## 0: Core defence; 1: drill + Gate II; 2: same, but commit a guard to the mine.
const Expedition = preload("res://scripts/ag/run/expedition.gd")
const SEEDS := [1271, 5000, 41839, 5001, 5002, 5003]


func _ready() -> void:
	var wins := [0, 0, 0]
	var valid := true
	for seed_value in SEEDS:
		if "--one" in OS.get_cmdline_user_args() and seed_value != int(OS.get_cmdline_user_args()[-1]):
			continue
		for mode in 3:
			var row := _play(seed_value, mode)
			print("PATH ", seed_value, " ", mode, " ", JSON.stringify(row))
			if row["boss"] != 7 or (row["won"] and row["wave"] != 7):
				valid = false
			if mode > 0 and row["won"] and (row["drill"] < 0 or row["gate"] < 0):
				valid = false
			if mode == 2 and row["won"] and row["duty"] == 0:
				valid = false
			if row["won"]:
				wins[mode] += 1
			await get_tree().process_frame
	print("WINS ", wins)
	get_tree().quit(0 if valid and wins.min() > 0 else 1)


func _play(seed_value: int, mode: int) -> Dictionary:
	var sp := Sprout.new()
	add_child(sp)
	sp.start_run(seed_value, Expedition.ROUTE[0], Campaign.new(), 0, Expedition.new_state(seed_value))
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var player := AutoPlayer.new()
	player.expand_ore = false
	player.core_ring = true
	var drill := -1
	var hall := -1
	var guard := -1
	var upgraded := -1
	var duty := 0
	var s = sp.state
	for t in 15000:
		player.story(sp)
		if sp.invasions.is_over():
			break
		if s.phase == "reward":
			if mode and s.wave == 2:
				sp.invasions.choose(-1)
			else:
				player.pick(sp)
		if t % 10 == 0:
			if mode and s.phase == "prep" and s.wave >= 2 and drill < 0:
				var plan := _place_drill(sp)
				if plan.has("uid"):
					drill = plan["uid"]
					hall = sp.creatures.hall_at(plan["cell"])
			if drill >= 0 and upgraded < 0 and s.phase == "prep":
				var gate := player._has(sp, "organ.incubator")
				if gate >= 0 and sp.organs.upgrade(gate):
					upgraded = t
			if not (mode and drill < 0 and s.phase == "prep" and s.wave >= 2):
				player.play(sp)
			if mode == 2 and s.organs.has(drill) and s.wave < 6:
				if not s.units.has(guard):
					for uid in sp.creatures.team_units("abyss"):
						if s.units[uid]["def"] != "species.zero":
							guard = uid
							break
				if s.units.has(guard):
					sp.creatures.assign(guard, hall)
					if sp.creatures._at_home(s.units[guard]):
						duty += 1
		sp.step()
	var result := {"won": s.phase == "won", "wave": s.wave, "boss": sp.invasions.total_waves(),
		"drill": drill, "duty": duty, "gate": upgraded, "ore": int(sp.economy.amount(ORE)),
		"losses": int(s.stats.get("creatures_lost", 0)), "army": sp.creatures.team_units("abyss").size(),
		"hp": int(s.organs.get(sp.organs.heart_uid(), {}).get("hp", 0))}
	sp.queue_free()
	return result
