extends "res://tests/ag/unit_case.gd"

const Chime = preload("res://scripts/ag/systems/second_chime.gd")
const Run = preload("res://scripts/ag/run/sprout.gd")
const State = preload("res://scripts/ag/run/sprout_state.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")


func _loss(enemy := "enemy.knight"):
	var sp := Run.new()
	sp.start_run(41839)
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	var cell: Vector2i = sp.state.grid.entrances[0]
	var hero := sp.creatures.spawn_creature("species.bone_crawler", cell)
	var foe := sp.creatures.spawn_enemy(enemy, cell)
	sp.state.units[hero].xp = 12
	sp.state.units[hero].kills = 3
	sp.state.units[hero].items = ["item.bone_buckler"]
	sp.creatures.hurt(foe, hero, 5000.0, "test")
	sp.creatures.hurt(-1, foe, 5000.0, "test")
	sp.state.spawn_queue.clear()
	sp.invasions._wave_cleared()
	return sp


func test_chime_save_and_clear() -> void:
	var sp = _loss()
	var record := Chime.offer(sp.state)
	eq(record.hunter, "enemy.knight", "hunter from recorded blow")
	var draft: Dictionary = sp.state.reward.duplicate(true)
	check(Chime.recall(sp.invasions), "return the fallen")
	check(not Chime.recall(sp.invasions), "double press ignored")
	eq(sp.state.reward, draft, "draft untouched")
	var uid := int(sp.state.story.chime.hero)
	eq(sp.state.units[uid].xp, 12, "experience restored")
	eq(sp.state.units[uid].level, 3, "level restored")
	eq(sp.state.units[uid].kills, 3, "kills restored")
	eq(sp.state.items.count("item.bone_buckler"), 1, "gear stays in bag")
	check(sp.state.units[uid].get("items", []).is_empty(), "no second buckler")
	var saved = State.unpack(sp.state.pack())
	sp.free()
	sp = Run.new()
	sp.resume(saved)
	check(sp.invasions.ring_bell(0), "works alongside Bell")
	eq(sp.state.next_wave.queue.filter(func(x): return x.get("chime_shadow", false)).size(), 1, "exactly one hunter")
	sp.invasions.start_wave()
	for i in 60:
		if sp.state.spawn_queue.is_empty():
			break
		sp.invasions.tick(10.0)
	var shadows := 0
	for id in sp.creatures.team_units("order"):
		if sp.state.units[id].get("chime_shadow", false):
			shadows += 1
			eq(sp.state.units[id].max_hp, 220.0, "knight has double hp")
		sp.creatures.hurt(-1, id, 10000.0, "test")
	eq(shadows, 1, "hunter reaches the field")
	sp.invasions.tick(0.1)
	eq(sp.state.story.chime.status, "won", "survived")
	eq(sp.state.units[uid].get("chime_power", ""), "iron", "earned shield")
	sp.state.units[uid].shield = 0.0
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	eq(sp.state.units[uid].shield, 30.0, "shield refreshes")
	sp.free()


func test_loss_handoff_and_failure() -> void:
	var sp = _loss("enemy.burner")
	sp.state.phase = "lost"
	sp.story._end_sprout(false)
	var cp = Campaign.from_dict(JSON.parse_string(JSON.stringify(sp.campaign.to_dict())))
	sp.free()
	sp = Run.new()
	sp.start_run(733, "biome.catacombs", cp)
	eq(Chime.offer(sp.state).get("hunter", ""), "enemy.burner", "offer at next opening draft")
	check(Chime.recall(sp.invasions), "recall in opening")
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	var uid := int(sp.state.story.chime.hero)
	sp.creatures.hurt(-1, uid, 10000.0, "test")
	sp.state.spawn_queue.clear()
	sp.invasions._wave_cleared()
	eq(sp.state.story.chime.status, "failed", "death breaks oath")
	check(Chime.offer(sp.state).is_empty(), "cannot repeat")
	sp.free()


func test_chime_powers_and_legacy_saves() -> void:
	check(Campaign.from_dict({}).last_fallen.is_empty(), "old profile")
	check(Chime.clean({"species": "species.zero", "hunter": "enemy.knight"}).is_empty(), "Ren has his own story")
	var sp = _loss("enemy.pilgrim")
	check(Chime.recall(sp.invasions), "return golem")
	var uid := int(sp.state.story.chime.hero)
	var u: Dictionary = sp.state.units[uid]
	var cell: Vector2i = sp.creatures.cell_of(u)
	u.chime_power = "mercy"
	u.hp = 5.0
	var foe: int = sp.creatures.spawn_enemy("enemy.knight", cell)
	sp.state.units[foe]["chime_shadow"] = true
	sp.creatures._think_invader(sp.state.units[foe])
	eq(sp.state.units[foe].target, uid, "hunter pursues the marked ally")
	sp.creatures.hurt(uid, foe, 5000.0, "test")
	check(u.hp >= 25.0, "kill restores health")
	u.chime_power = "fire"
	foe = sp.creatures.spawn_enemy("enemy.knight", cell)
	var victim: Dictionary = sp.state.units[foe]
	var hits := []
	for i in 3:
		var before := float(victim.hp)
		sp.creatures._strike_unit(uid, foe)
		hits.append(before - float(victim.hp))
	check(hits[0] > 0.0 and is_equal_approx(hits[0], hits[1]) and is_equal_approx(hits[2], 2.0 * hits[0]), "every third strike doubles")
	sp.free()


func _rival_run(rank: int):
	var cp := Campaign.new()
	cp.last_fallen = Chime.clean({"species": "species.bone_crawler", "name": "Flint", "hunter": "enemy.knight", "rank": rank})
	var sp := Run.new()
	sp.start_run(733, "biome.catacombs", cp)
	return sp


func test_rival_memory_and_rematch() -> void:
	var sp = _loss()
	check(not Chime.recall(sp.invasions, true), "cannot tame a first shadow")
	Chime.recall(sp.invasions)
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	eq(Chime.legacy(sp.state, false).rank, 0, "no promotion before arrival")
	sp.creatures.hurt(-1, int(sp.state.story.chime.hero), 10000.0, "test")
	for i in 60:
		if sp.state.spawn_queue.is_empty():
			break
		sp.invasions.tick(10.0)
	sp.story._end_sprout(false)
	var cp = Campaign.from_dict(JSON.parse_string(JSON.stringify(sp.campaign.to_dict())))
	eq(cp.last_fallen.rank, 1, "failed hunt creates a rival")
	sp.free()
	sp = Run.new()
	sp.start_run(733, "biome.catacombs", cp)
	var record := Chime.offer(sp.state)
	eq(Chime.wolf(record), "Varg", "same hunter")
	eq(Chime.legacy(sp.state, true), record, "postponement keeps the feud")
	check(Chime.recall(sp.invasions), "choose the duel")
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	for i in 60:
		if sp.state.spawn_queue.is_empty():
			break
		sp.invasions.tick(10.0)
	eq(Chime.legacy(sp.state, false).rank, 2, "another defeat promotes the rival")
	var count := 0
	for id in sp.creatures.team_units("order"):
		if sp.state.units[id].get("chime_shadow", false):
			count += 1
			eq(sp.state.units[id].shield, 15.0, "rival carries its ward")
		sp.creatures.hurt(-1, id, 10000.0, "test")
	eq(count, 1, "one rival")
	sp.invasions.tick(0.1)
	eq(sp.state.story.chime.status, "won", "revenge won")
	check(Chime.legacy(sp.state, false).is_empty(), "rival gone even if Core later falls")
	sp.free()


func test_bind_wolf_roundtrip() -> void:
	var sp = _rival_run(99)
	eq(Chime.offer(sp.state).rank, 3, "rank capped")
	var draft: Dictionary = sp.state.reward.duplicate(true)
	check(Chime.recall(sp.invasions, true), "pact accepted")
	check(not Chime.recall(sp.invasions, true), "no duplicate")
	eq(sp.state.reward, draft, "runes remain")
	var saved = State.unpack(sp.state.pack())
	var cp = sp.campaign
	sp.free()
	sp = Run.new()
	sp.resume(saved, cp)
	var u: Dictionary = sp.state.units[int(sp.state.story.chime.hero)]
	eq(u.team, "abyss", "wolf fights for us")
	eq(u.chime_name, "Varg", "wolf keeps name")
	u.shield = 0.0
	sp.invasions.choose(0)
	sp.invasions.start_wave()
	eq(u.shield, 45.0, "ward restored at dawn")
	check(sp.state.spawn_queue.all(func(x): return not x.get("chime_shadow", false)), "no hostile copy")
	sp.story._end_sprout(false)
	check(cp.last_fallen.is_empty(), "released hero stays gone")
	sp.free()
