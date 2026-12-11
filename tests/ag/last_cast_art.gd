extends "res://tests/ag/allied_roles_art.gd"
## Runs the original ability resolution before checking its presentation.


func _test() -> void:
	Saves.dir = "user://ag_last_cast_art_%d/" % OS.get_process_id()
	var campaign = Campaign.new()
	campaign.rooted = Defs.BIOMES.keys()
	campaign.sprouts = 6
	campaign.sprouts_rooted = 6
	for f in ["gated", "prologue", "first_steps", "roots_arrive", "mines_arrive", "labs_arrive"]:
		campaign.flags[f] = true
	_check(Saves.save_campaign(campaign), "isolated art fixture")
	var schedule := [[Art.PUFFCAP, "biome.fungal"], [Art.SALAMANDER, "biome.ash"],
		[Art.CRYSTAL_GUARD, "biome.crystal"], [Art.ECHO_KIN, "biome.nerve"]]
	for entry in schedule:
		await _open(str(entry[1]), 31)
		sp.set_process(false)
		_atlas(str(entry[0]))
		await _last_skill(str(entry[0]))
		run.queue_free()
		await get_tree().process_frame
	print("LAST CAST ART: %d failed" % failures)
	get_tree().quit(1 if failures else 0)


func _place(uid: int, p: Vector2) -> void:
	sp.state.units[uid]["pos"] = [p.x, p.y]


func _last_skill(id: String) -> void:
	var stand: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	_check(not stand.is_empty(), "walkable fixture")
	if stand.is_empty():
		return
	var at := Vector2i(stand[0])
	var aside := at + Vector2i(-1, -1)
	if sp.state.grid.walkable(aside):
		at = aside
	var source := Vector2(at)
	var a: int = sp.creatures.spawn_creature(id, at)
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", at)
	var near_foe: int = sp.creatures.spawn_enemy("enemy.knight", at)
	var far_foe: int = sp.creatures.spawn_enemy("enemy.knight", at)
	var friend: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var far_friend: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var stronger: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var ids := [a, foe, near_foe, far_foe, friend, far_friend, stronger]
	_check(not ids.has(-1), "real allied creatures and enemies")
	if ids.has(-1):
		return
	_place(foe, source + Vector2(1, 0))
	_place(near_foe, source + Vector2(1, 1))
	_place(far_foe, source + Vector2(1, 2.3))
	_place(friend, source + Vector2(-1, 1))
	_place(far_friend, source + Vector2(-2, 1.5))
	_place(stronger, source + Vector2(0, -1))
	var u: Dictionary = sp.state.units[a]
	var sk: Dictionary = Defs.SKILLS[id]
	var kind := str(sk["kind"])
	var near_unit: Dictionary = sp.state.units[friend]
	var far_unit: Dictionary = sp.state.units[far_friend]
	var stronger_unit: Dictionary = sp.state.units[stronger]
	near_unit["hp"] = 10.0
	far_unit["hp"] = 10.0
	stronger_unit["shield"] = 35.0
	u["target_kind"] = "unit"
	u["target"] = foe
	u["skill_cd"] = 0.0
	var old_hp: Array[float] = []
	for enemy in [foe, near_foe, far_foe]:
		old_hp.append(float(sp.state.units[enemy]["hp"]))
	_focus(at)
	await get_tree().process_frame
	if id == Art.ECHO_KIN:
		_check(bool(u["hidden"]), "Echo starts hidden")
		await _shot("echo-hidden")
		u["hidden"] = false
		u["first_strike_ready"] = false
		await _shot("echo-visible")
	_check(sp.creatures.use_skill(u), "real skill: " + kind)
	var beat: Dictionary = run.view._role_beats.get(a, {})
	if id == Art.ECHO_KIN:
		_check(bool(u["hidden"]) and bool(u["first_strike_ready"]) and beat.is_empty(),
			"Fade preserves stealth without giving it a visible radius")
	else:
		var exact := source + Vector2(1, 0) if id == Art.SALAMANDER else source
		_check(beat.get("at") == exact and beat.get("from") == source
			and beat.get("kind") == kind and beat.get("radius") == sk["radius"], "true skill anchor and radius")
		match kind:
			"spore":
				_check(float(near_unit["hp"]) > 10.0 and float(far_unit["hp"]) == 10.0, "heal only within range")
				_check(sp.state.units[foe].get("infect_by", "") == id
					and sp.state.units[near_foe].get("infect_by", "") == id
					and sp.state.units[far_foe].get("infect_by", "") != id, "infect only within range")
			"breath":
				_check(bool(Defs.SPECIES[id]["fireproof"]), "fireproof trait retained")
				var i := 0
				for enemy in [foe, near_foe, far_foe]:
					_check((float(sp.state.units[enemy]["hp"]) < old_hp[i]) == (i < 2), "breath hit only within range")
					i += 1
			"ward":
				_check(float(near_unit.get("shield", 0.0)) == float(sk["amount"])
					and float(far_unit.get("shield", 0.0)) == 0.0
					and float(stronger_unit["shield"]) == 35.0, "ward only within range, stronger shield retained")
	var before: int = sp.state.state_hash()
	await _shot(kind)
	_check(before == sp.state.state_hash(), "visual frames do not change simulation")
	var last: Dictionary = run.view._role_beats.duplicate(true)
	_check(not sp.creatures.use_skill(u) and run.view._role_beats == last, "cooldown creates no false cast")
	run.view._process(Roles.LENGTH)
	_check(run.view._role_beats.is_empty(), "temporary FX expired")
