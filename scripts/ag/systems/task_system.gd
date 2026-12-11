extends Node
## Design 6.7: tasks of the day. Every night brings one task for the night and one for the coming day; each
## pays a small reward the moment it is done. They point at what the game wants you to try (garrisons,
## runes, abilities, keeping the Core whole) without forcing it. Deterministic: picked from the seed and the day.

const Defs = preload("res://scripts/ag/data/defs.gd")

var s
var economy
var runes
var organs


func setup(state, economy_system, rune_system, organ_system) -> void:
	s = state
	economy = economy_system
	runes = rune_system
	organs = organ_system


func tick(_dt: float) -> void:
	if s.phase == "sandbox" or int(s.tick) % 5 != 0:
		return
	var day := int(s.next_wave.get("number", 0))
	if s.phase == "prep" and day > 0 and int(s.task_day) != day:
		_roll(day)
	_track_core()
	for t in s.tasks:
		if bool(t["done"]) or bool(t["failed"]):
			continue
		_check(t)


func _roll(day: int) -> void:
	s.task_day = day
	s.tasks = []
	var td: Dictionary = Defs.TASKS
	var night: Array = (td["night"] as Dictionary).keys()
	var dayp: Array = (td["day"] as Dictionary).keys()
	night.sort()
	dayp.sort()
	var seed_v := absi(int(s.seed_value))
	var n_id: String = night[(seed_v + day * 7) % night.size()]
	var d_id: String = dayp[(seed_v / 3 + day * 5) % dayp.size()]
	for pair in [[n_id, "night"], [d_id, "day"]]:
		var def: Dictionary = td[pair[1]][pair[0]]
		var need := int(def.get("need", 1)) + int(def.get("per_day", 0)) * (day - 1)
		var base := int(s.stats.get(str(def.get("stat", "")), 0))
		s.tasks.append({"id": pair[0], "when": pair[1], "day": day, "need": need, "base": base, "done": false, "failed": false})
	s.task_core_min = 1.0
	s.fx.emit("tasks_new", -1, float(day))


func def_of(t: Dictionary) -> Dictionary:
	return Defs.TASKS[str(t["when"])][str(t["id"])]


## How far a task has come: [have, need].
func progress(t: Dictionary) -> Array:
	var d := def_of(t)
	match str(d["kind"]):
		"count":
			return [int(s.stats.get(str(d["stat"]), 0)) - int(t["base"]), int(t["need"])]
		"no_loss":
			return [int(s.stats.get("creatures_lost", 0)) - int(t["base"]), 0]
		"core":
			return [roundi(float(s.task_core_min) * 100.0), int(t["need"])]
	return [0, 1]


func _track_core() -> void:
	if s.phase != "wave":
		return
	var hu: int = organs.heart_uid()
	if hu < 0:
		return
	var o: Dictionary = s.organs[hu]
	s.task_core_min = minf(float(s.task_core_min), float(o["hp"]) / maxf(1.0, float(o["max_hp"])))


func _check(t: Dictionary) -> void:
	var d := def_of(t)
	var day := int(t["day"])
	var over_night: bool = str(t["when"]) == "night" and (s.phase != "prep" or int(s.next_wave.get("number", 0)) != day)
	var day_over: bool = int(s.stats.get("waves_cleared", 0)) >= day or s.phase == "won"
	if str(t["when"]) == "day" and s.lost:
		t["failed"] = true
		return
	match str(d["kind"]):
		"count":
			var p := progress(t)
			if int(p[0]) >= int(p[1]):
				_complete(t)
			elif over_night or (str(t["when"]) == "day" and day_over):
				t["failed"] = true
		"no_loss":
			if int(progress(t)[0]) > 0:
				t["failed"] = true
			elif day_over:
				_complete(t)
		"core":
			if float(s.task_core_min) * 100.0 < float(t["need"]):
				t["failed"] = true
			elif day_over:
				_complete(t)


func _complete(t: Dictionary) -> void:
	t["done"] = true
	var rw: Dictionary = def_of(t).get("reward", {})
	for r in rw:
		if str(r) == "rune":
			var pool: Array = (Defs.RUNE_SOCKETS["war"] as Array).duplicate()
			runes.add_rune(str(pool[(int(t["day"]) * 3 + absi(int(s.seed_value))) % pool.size()]), 1)
		else:
			economy.apply(str(r), float(rw[r]), "Task of the day")
	s.count("tasks_done")
	s.fx.emit("task_done", -1, float(int(t["day"])))
