extends "res://tests/ag/unit_case.gd"
## Design 5.6: role synergies (pack, shield wall, sap) and the Sleep gift "A Wider Set".

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var sp = SproutRoot.new()
	sp.start_run(5, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	return sp


## Cells around the Core, nearest to the first one first (so the first three stand close together).
func _cells(sp) -> Array:
	var c: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	var first: Vector2i = c[0]
	c.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(first)) < Vector2(b).distance_to(Vector2(first)))
	return c


func test_hunters_fight_as_a_pack() -> void:
	var sp = _run()
	var c: Array = _cells(sp)
	var h1: int = sp.creatures.spawn_creature("species.devourer", c[0])
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", c[1])
	var alone: float = sp.creatures.synergy_mult(sp.state.units[h1], sp.state.units[e])
	sp.creatures.spawn_creature("species.devourer", c[2])
	var pack: float = sp.creatures.synergy_mult(sp.state.units[h1], sp.state.units[e])
	eq(alone, 1.0, "a lone hunter")
	check(pack > 1.1, "a pack strikes harder")
	sp.free()


func test_a_defender_shields_those_beside_it() -> void:
	var sp = _run()
	var c: Array = _cells(sp)
	var w: int = sp.creatures.spawn_creature("species.lymphatic", c[0])
	var e: int = sp.creatures.spawn_enemy("enemy.knight", c[1])
	var bare: float = sp.creatures.synergy_mult(sp.state.units[e], sp.state.units[w])
	sp.creatures.spawn_creature("species.bone_crawler", c[2])
	var shielded: float = sp.creatures.synergy_mult(sp.state.units[e], sp.state.units[w])
	eq(bare, 1.0, "no defender near")
	check(shielded < 0.9, "a golem beside it takes part of the blow")
	sp.free()


func test_a_parasite_saps_its_prey() -> void:
	var sp = _run()
	var c: Array = _cells(sp)
	var p: int = sp.creatures.spawn_creature("species.blood_tick", c[0])
	var e: int = sp.creatures.spawn_enemy("enemy.pilgrim", c[1])
	sp.creatures.synergy_mult(sp.state.units[p], sp.state.units[e])
	check(float(sp.state.units[e].get("sapped_t", 0.0)) > 0.0, "the prey is sapped")
	var golem: int = sp.creatures.spawn_creature("species.bone_crawler", c[2])
	check(sp.creatures.synergy_mult(sp.state.units[golem], sp.state.units[e]) > 1.1, "and everyone hits it harder")
	sp.free()


func test_a_wider_set_adds_a_slot() -> void:
	var c = Campaign.new()
	c.flags["gated"] = true
	var base: int = c.loadout_slots()
	c.gifts["sleep.wide_set"] = 1
	eq(c.loadout_slots(), base + 1, "one more machine")
