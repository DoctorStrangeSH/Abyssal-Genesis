extends "res://tests/ag/unit_case.gd"

const Run = preload("res://scripts/ag/run/sprout.gd")
const BUCKLER := "item.bone_buckler"
const MOSS := "item.healing_moss"
const AXE := "item.executioner_axe"


func _fixture() -> Array:
	var run = Run.new()
	run.start_run(41839, "biome.catacombs")
	run.state.phase = "sandbox"
	var home: Vector2i = run.creatures.spawn_cell_near(run.organs.heart_uid())
	var wearer: int = run.creatures.spawn_creature("species.bone_crawler", home)
	var raider: int = run.creatures.spawn_enemy("enemy.knight", home)
	var effects := {}
	run.state.fx.connect(func(kind, target, amount):
		if kind == "gear_effect":
			effects[str(target["item"])] = amount)
	run.state.phase = "wave"
	return [run, wearer, raider, effects]


func test_armor_and_strength_marks_follow_real_combat_rolls() -> void:
	var fixture := _fixture()
	var run = fixture[0]
	var wearer: int = fixture[1]
	var raider: int = fixture[2]
	var effects: Dictionary = fixture[3]
	var a: Dictionary = run.state.units[wearer]
	var d: Dictionary = run.state.units[raider]
	run.creatures._strike_unit(raider, wearer)
	check(effects.is_empty(), "ordinary hits don't show a gear mark")
	for item in [BUCKLER, AXE]:
		run.state.items.append(item)
		check(run.creatures.equip(run.state.items.size() - 1, wearer), "equips " + item)
	d["atk"] = 12.0
	a["hp"] = a["max_hp"]
	run.creatures._strike_unit(raider, wearer)
	check(is_equal_approx(float(effects.get(BUCKLER, 0.0)), 2.0), "the buckler really removes two from the roll")
	effects.clear()
	a["corrosion_t"] = 10.0
	a["corrosion_strip"] = 100.0
	run.creatures._strike_unit(raider, wearer)
	check(effects.is_empty(), "corrosion stripping all armour leaves no buckler mark")
	d["hp"] = 100.0
	d["max_hp"] = 100.0
	d["armor"] = 0.0
	a["first_strike_ready"] = true
	run.creatures._strike_unit(wearer, raider)
	check(float(effects.get(AXE, 0.0)) > 0.0, "an axe boost even on an already-revealed first strike")
	effects.clear()
	d["armor"] = 1000.0
	run.creatures._strike_unit(wearer, raider)
	check(effects.is_empty(), "a damage floor hiding the axe bonus doesn't trigger the mark")
	run.free()


func test_moss_shows_only_when_it_adds_health_in_a_wave() -> void:
	var fixture := _fixture()
	var run = fixture[0]
	var wearer: int = fixture[1]
	var effects: Dictionary = fixture[3]
	var u: Dictionary = run.state.units[wearer]
	run.state.items.append(MOSS)
	check(run.creatures.equip(run.state.items.size() - 1, wearer), "equips moss")
	run.creatures._timers(u, 1.0)
	check(effects.is_empty(), "full health does not flash")
	u["hp"] = float(u["max_hp"]) - 5.0
	run.creatures._timers(u, 1.0)
	check(is_equal_approx(float(effects.get(MOSS, 0.0)), 0.8), "one second of actual healing is credited")
	effects.clear()
	u["hp"] = float(u["max_hp"]) - 0.25
	u["regen"] = 0.1
	run.creatures._timers(u, 1.0)
	check(effects.is_empty(), "other regeneration reaches full health without help")
	u["hp"] = float(u["max_hp"]) - 5.0
	run.state.phase = "prep"
	run.creatures._timers(u, 1.0)
	check(effects.is_empty(), "no combat indicator in planning")
	run.free()
