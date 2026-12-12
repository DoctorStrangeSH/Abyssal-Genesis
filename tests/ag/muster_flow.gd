extends Node
## godot --headless res://tests/ag/muster_flow.tscn -- --seed=1271
## UI integration fixture: grant resources here, never in the paired run benchmark.
const Rift = preload("res://scripts/ag/run/expedition.gd")
const Player = preload("res://scripts/ag/tools/auto_player.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const SPECIES := "species.blood_tick"
var failed := 0


func _ready() -> void:
	exercise.call_deferred()


func _check(condition: bool, label: String) -> void:
	if not condition:
		print("FAIL ", label)
		failed += 1


func _site(sp, kind: String, hall: int, seam: bool = false) -> int:
	var grid = sp.state.grid
	var room: Rect2i = grid.rooms[hall]
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var c := Vector2i(x, y)
			if seam and grid.tissue_at(c) != Grid.T_ORE:
				continue
			var id: int = sp.organs.place_joined(kind, c)
			if id >= 0:
				return id
	return -1


func exercise() -> void:
	Meta.no_save = true
	Achievements.disabled = true
	Saves.dir = "user://muster-%s/" % str(Time.get_ticks_usec())
	Loc.set_language("ru", false)
	Saves.next_run = "expedition"
	var game := preload("res://scenes/ag/run.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	var sp = game.sp
	sp.set_process(false)
	var s = sp.state
	var player := Player.new()
	player.story(sp)
	if s.phase == "reward":
		sp.invasions.choose(-1)
	_check(sp.invasions.is_boss_wave(7), "boss day")
	s.resources["resource.biomass"] = 500.0
	s.resources["resource.ore"] = 60.0
	var gate: int = player._has(sp, "organ.incubator")
	var other := -1
	for ri in sp.creatures.route_halls():
		other = _site(sp, "organ.incubator", ri)
		if other >= 0:
			break
	var drill := -1
	for ri in s.grid.rooms.size():
		drill = _site(sp, "organ.ore_drill", ri, true)
		if drill >= 0:
			break
	if mini(gate, mini(other, drill)) < 0:
		print("FAIL missing two gates and drill ", gate, " ", other, " ", drill)
		get_tree().quit(1)
		return
	var hall := Rift.room_of(sp, drill)
	var base: float = sp.creatures.summon_seconds(gate, SPECIES)
	var base_other: float = sp.creatures.summon_seconds(other, SPECIES)
	for i in 4:
		sp.creatures.spawn_creature(SPECIES, sp.creatures.spawn_cell_near(other))
	var guard: int = sp.creatures.spawn_creature(SPECIES, sp.creatures.spawn_cell_near(drill))
	_check(is_equal_approx(sp.creatures.summon_seconds(gate, SPECIES), base * 1.5), "sixth slows")
	_check(is_equal_approx(sp.creatures.summon_seconds(other, SPECIES), base_other * 1.5), "second gate cannot reset load")
	_check(sp.creatures.queue_breed(gate, SPECIES), "real paid order")
	var old: float = sp.economy.amount("resource.biomass")
	sp.creatures._tick_breeding(1.0)
	_check(is_equal_approx(sp.creatures.breed_progress(gate), 1.0 / (base * 1.5)), "actual queue matches ETA")
	game._open_structure(gate)
	_check("5/5" in game.summon_eta.text, "load visible in Gate")
	_check(sp.creatures.assign(guard, hall)["ok"], "guard deployed")
	_check(is_equal_approx(sp.creatures.summon_seconds(gate, SPECIES), base), "guard on site")
	game._refresh_summon_eta()
	_check("5/7" in game.summon_eta.text, "live capacity")
	sp.creatures._tick_breeding(1.0)
	_check(is_equal_approx(sp.creatures.breed_progress(gate), (1.0 / 1.5 + 1.0) / base), "no discarded progress")
	_check(is_equal_approx(old, sp.economy.amount("resource.biomass")), "no recharge")
	s.organs[drill]["connected"] = false
	_check(sp.creatures.muster(gate)["limit"] == 5, "severed")
	s.organs[drill]["connected"] = true
	s.ore_left[sp.economy.seam_key(drill)] = 0.0
	_check(sp.creatures.muster(gate)["limit"] == 5, "empty")
	_check(sp.organs.upgrade(gate) and sp.creatures.muster(gate)["limit"] == 7, "upgrade")
	_check(sp.creatures.muster(other)["limit"] == 5, "upgrade is local")
	s.expedition["act"] = 1
	_check(sp.creatures.muster(other).is_empty(), "later act")
	s.expedition.clear()
	_check(is_equal_approx(sp.creatures.summon_seconds(other, SPECIES), base_other), "campaign unaffected")
	print("MUSTER FLOW failures=", failed)
	get_tree().quit(1 if failed else 0)
