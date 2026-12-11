extends "res://tests/ag/unit_case.gd"
## Design 5.7: sappers and raiders come for the far halls; Guard Posts keep creatures there.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


func _run():
	var sp = SproutRoot.new()
	sp.give_first_gate = false   # Design 6.3: these tests start from an empty dungeon
	sp.start_run(5, "biome.catacombs")
	for i in 3:
		sp.story.poll()
		sp.story.skip()
	sp.invasions.choose(-1)
	sp.economy.apply("resource.biomass", 280.0, "test")
	sp.economy.apply("resource.energy", 90.0, "test")
	return sp


## A Mana Crystal in the nearest other hall, joined by a channel. Returns its uid.
func _outpost(sp) -> int:
	var g = sp.state.grid
	var hc: Vector2 = Rect2(g.rooms[g.heart_room]).get_center()
	var best := -1
	var bd := INF
	for ri in g.rooms.size():
		if ri == g.heart_room:
			continue
		var dd: float = Rect2(g.rooms[ri]).get_center().distance_to(hc)
		if dd < bd:
			bd = dd
			best = ri
	var rect: Rect2i = g.rooms[best]
	for y in range(rect.position.y + 1, rect.end.y - 1):
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var uid: int = sp.organs.place_joined("organ.mana_crystal", Vector2i(x, y))
			if uid >= 0:
				return uid
	return -1


func test_raids_come_only_for_far_halls() -> void:
	var sp = _run()
	eq(sp.invasions.raiders(5).size(), 0, "nothing outside the Core's hall: no raids")
	var o := _outpost(sp)
	check(o >= 0 and bool(sp.state.organs[o]["connected"]), "an outpost with a channel")
	check(sp.invasions.raiders(3).is_empty(), "not in the first waves")
	check(sp.invasions.raiders(4).has("enemy.sapper"), "sappers come for the channel")
	sp.free()


func test_a_sapper_cuts_a_far_channel() -> void:
	var sp = _run()
	var o := _outpost(sp)
	var g = sp.state.grid
	var target := Vector2i(-1, -1)
	for i in g.channel.size():
		if g.channel[i] != 0 and g.room[i] != g.heart_room:
			target = Vector2i(i % g.w, i / g.w)
			break
	check(target.x >= 0, "a channel out there")
	sp.state.phase = "wave"
	var e: int = sp.creatures.spawn_enemy("enemy.sapper", target)
	check(e >= 0, "a sapper on it")
	for i in 40:
		sp.creatures.tick(0.1)
	check(not g.has_channel(target), "the channel is cut")
	check(not bool(sp.state.organs[o]["connected"]) or not g.has_channel(target), "the outpost may fall asleep")
	sp.free()


func test_a_raider_skips_the_core() -> void:
	var sp = _run()
	var o := _outpost(sp)
	var hc: Vector2i = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))[0]
	var e: int = sp.creatures.spawn_enemy("enemy.raider", hc)
	eq(sp.creatures._invader_goal(sp.state.units[e]), o, "the raider goes for the outpost, even standing by the Core")
	sp.free()


func test_a_guard_post_keeps_three_creatures() -> void:
	var sp = _run()
	var o := _outpost(sp)
	var rc: Vector2i = sp.organs.cells_of(o)[0]
	var post := -1
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		post = sp.organs.place_joined("organ.guard_post", rc + d)
		if post >= 0:
			break
	check(post >= 0 and bool(sp.state.organs[post]["connected"]), "a joined Guard Post")
	var cells: Array = sp.creatures.paths.stand_cells(sp.organs.cells_of(sp.organs.heart_uid()))
	for i in 4:
		sp.creatures.spawn_creature("species.bone_crawler", cells[i])
	sp.state.tick = 10
	sp.creatures._posts()
	var guards := 0
	for uid in sp.state.units:
		if int(sp.state.units[uid].get("post", -1)) == post:
			guards += 1
	eq(guards, 3, "three creatures stand guard")
	sp.free()


func test_guard_posts_do_not_steal_manual_garrisons_even_after_reload() -> void:
	var sp = _run()
	var out := _outpost(sp)
	var g = sp.state.grid
	var rc: Vector2i = sp.organs.cells_of(out)[0]
	var post := -1
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		post = sp.organs.place_joined("organ.guard_post", rc + d)
		if post >= 0:
			break
	check(post >= 0, "joined post")
	if post < 0:
		sp.free()
		return
	var at: Vector2i = sp.creatures.spawn_cell_near(sp.organs.heart_uid())
	var veteran: int = sp.creatures.spawn_creature("species.bone_crawler", at)
	var reserve: int = sp.creatures.spawn_creature("species.blood_tick", at)
	eq(bool(sp.creatures.assign(veteran, g.heart_room)["ok"]), true, "player assigns the veteran")
	sp.state.tick = 10
	sp.creatures._posts()
	eq(int(sp.state.units[veteran]["hall"]), int(g.heart_room), "the post cannot override a manual assignment")
	eq(int(sp.state.units[reserve].get("post", -1)), post, "a free reserve can still be recruited")
	var ri: int = sp.state.units[reserve]["hall"]
	check(sp.creatures.assign(reserve, ri)["ok"], "confirming the current hall gives it a manual order")
	check(bool(sp.state.units[reserve].get("hall_manual", false)) and not sp.state.units[reserve].has("post"), "confirmed order no longer depends on the recruiting building")
	var State = preload("res://scripts/ag/run/sprout_state.gd")
	var loaded = State.unpack(sp.state.pack())
	sp.resume(loaded)
	sp.state.tick = 20
	sp.creatures._posts()
	eq(int(sp.state.units[veteran]["hall"]), int(g.heart_room), "manual assignment persists across ordinary save/load")
	eq(int(sp.state.units[reserve]["hall"]), ri, "same-hall confirmation persists")
	sp.free()
