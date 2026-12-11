extends Node
## Dawn's Drill rule (Narrative Bible 9: "siege: the Great Drill bores new passages"). During preparation the Order's
## drills choose where they will break through: a straight tunnel from the edge of the map to the first hall it meets
## (the breach), drawn on the map. When the wave starts the tunnel opens, becomes a new entrance, and half of the
## wave comes down through it.
## The decision: plug the breach (any structure within one cell of it jams the drill head; that structure takes a
## heavy blow and the tunnel stays shut) or let it open and defend the new route.
## Allies from earlier acts stand with you here (decisions IV, E1, CH, E2), see story_system._siege_allies().
## Randomness: the "events" stream, only in Dawn's Drill.

const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var organs
var creatures
var economy


func setup(state, organ_system, creature_system, economy_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system
	economy = economy_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "drill"


func k(key: String) -> float:
	return float(Defs.DRILL[key])


func _heart_cell() -> Vector2i:
	var hu: int = organs.heart_uid()
	return organs.cells_of(hu)[0] if hu >= 0 else s.grid.room_center(s.grid.heart_room)


## {"cells": [[x, y]...] rock cells to carve from the edge inwards, "breach": [x, y] first floor cell} or {}.
func plan() -> void:
	s.drill_plan = {}
	if not active() or int(s.wave) < 1:
		return   # the first wave comes the old way: the drills are still on their way
	var g = s.grid
	var heart := _heart_cell()
	var cand: Array = []
	var starts: Array = []
	for x in range(1, g.w - 1):
		starts.append([Vector2i(x, 0), Vector2i(0, 1)])
		starts.append([Vector2i(x, g.h - 1), Vector2i(0, -1)])
	for y in range(1, g.h - 1):
		starts.append([Vector2i(0, y), Vector2i(1, 0)])
		starts.append([Vector2i(g.w - 1, y), Vector2i(-1, 0)])
	for st in starts:
		var c: Vector2i = st[0]
		var d: Vector2i = st[1]
		if g.is_floor(c) or _near_entrance(c):
			continue
		var cells: Array = []
		var q := c
		while g.in_bounds(q) and not g.is_floor(q) and cells.size() <= int(k("max_len")):
			cells.append(q)
			q += d
		if not g.is_floor(q) or cells.size() < 2 or cells.size() > int(k("max_len")):
			continue
		# the drills aim for the Core: rank by how close the breach is to it
		cand.append([absi(q.x - heart.x) + absi(q.y - heart.y), cells, q])
	if cand.is_empty():
		return
	cand.sort_custom(func(a, b): return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and str(a[2]) < str(b[2])))
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var pick: Array = cand[r.randi_range(0, mini(int(k("choices")), cand.size()) - 1)]
	var packed: Array = []
	for c2 in pick[1]:
		packed.append([c2.x, c2.y])
	s.drill_plan = {"cells": packed, "breach": [pick[2].x, pick[2].y]}
	s.fx.emit("drill_planned", pick[2], 0.0)


func _near_entrance(c: Vector2i) -> bool:
	for e in s.grid.entrances:
		if absi(c.x - e.x) + absi(c.y - e.y) <= 3:
			return true
	return false


func breach() -> Vector2i:
	if (s.drill_plan as Dictionary).is_empty():
		return Vector2i(-1, -1)
	var b: Array = s.drill_plan["breach"]
	return Vector2i(int(b[0]), int(b[1]))


## Structures within one cell of the breach: they would jam the drill head.
func pluggers() -> Array:
	var b := breach()
	var out: Array = []
	if b.x < 0:
		return out
	for o in s.organs.keys():
		if int(o) == organs.heart_uid():
			continue
		for c in organs.cells_of(int(o)):
			if absi(c.x - b.x) <= 1 and absi(c.y - b.y) <= 1:
				out.append(int(o))
				break
	out.sort()
	return out


func planned_cell(c: Vector2i) -> bool:
	for p in s.drill_plan.get("cells", []):
		if int(p[0]) == c.x and int(p[1]) == c.y:
			return true
	return false


## The wave starts: the drill breaks through, or jams on a structure at the breach.
func apply() -> void:
	if not active():
		return
	if int(s.mods.get("ally_brann", 0)) > 0:
		economy.apply("resource.biomass", k("brann_essence"), "Brann's Seekers")
	if (s.drill_plan as Dictionary).is_empty():
		return
	var g = s.grid
	var cells: Array = []
	for p in s.drill_plan["cells"]:
		cells.append(Vector2i(int(p[0]), int(p[1])))
	var plug := pluggers()
	if not plug.is_empty():
		cells.pop_back()   # the head stops one cell short of the hall
		for o in plug:
			var od: Dictionary = s.organs[o]
			var dmg := float(od["max_hp"]) * k("jam_damage")
			od["hp"] = maxf(1.0, float(od["hp"]) - dmg)
			od["last_hit"] = {"by": "", "reason": "jammed the drill", "kind": "physical"}
			s.fx.emit("organ_hit", o, dmg)
	for c in cells:
		g.floor[g.idx(c)] = Grid.FLOOR
		g.tissue[g.idx(c)] = Grid.T_BORE
		g.room[g.idx(c)] = -1
	if plug.is_empty():
		var e: Vector2i = cells[0]
		g.entrances.append(e)
		# half of the wave comes down the new tunnel
		var q: Array = s.next_wave.get("queue", [])
		for i in q.size():
			if i % 2 == 1 and str(q[i]["enemy"]).begins_with("enemy."):
				q[i]["cell"] = [e.x, e.y]
		s.count("drill_breaches")
		s.fx.emit("drill_breach", breach(), float(cells.size()))
	else:
		s.count("drill_jams")
		s.fx.emit("drill_jammed", breach(), float(plug.size()))
	s.drill_plan = {}
	s.grid_version += 1


func tick(dt: float) -> void:
	if not active() or str(s.phase) != "wave" or int(s.mods.get("ally_chorus", 0)) == 0:
		return
	# the named Chorus holds the strongest invader still for a moment, now and then
	s.drill_t = float(s.drill_t) + dt
	if s.drill_t < k("chorus_period"):
		return
	s.drill_t = 0.0
	var best := -1
	var bh := -1.0
	var keys: Array = creatures.team_units("order")
	for uid in keys:
		var mh := float(s.units[uid]["max_hp"])
		if mh > bh:
			bh = mh
			best = int(uid)
	if best >= 0:
		s.units[best]["stun_t"] = maxf(float(s.units[best].get("stun_t", 0.0)), k("chorus_stun"))
		s.fx.emit("chorus_hold", best, 0.0)


## Boss: bore a straight tunnel of up to `n` rock cells from `from` towards the Core.
func bore_cells(from: Vector2i, n: int) -> Array:
	var heart := _heart_cell()
	var diff := heart - from
	var first := Vector2i(signi(diff.x), 0) if absi(diff.x) >= absi(diff.y) else Vector2i(0, signi(diff.y))
	var second := Vector2i(0, signi(diff.y)) if absi(diff.x) >= absi(diff.y) else Vector2i(signi(diff.x), 0)
	var cells := _bore_line(from, first, n)
	if cells.is_empty() and second != Vector2i.ZERO:
		cells = _bore_line(from, second, n)
	return cells


func carve_boss_tunnel(cells: Array) -> int:
	var g = s.grid
	var carved := 0
	for p in cells:
		var q := Vector2i(int(p[0]), int(p[1]))
		if not g.in_bounds(q) or g.is_floor(q):
			continue
		g.floor[g.idx(q)] = Grid.FLOOR
		g.tissue[g.idx(q)] = Grid.T_BORE
		g.room[g.idx(q)] = -1
		carved += 1
	if carved > 0:
		s.grid_version += 1
	return carved


func _bore_line(from: Vector2i, d: Vector2i, n: int) -> Array:
	var g = s.grid
	var cells: Array = []
	if d == Vector2i.ZERO:
		return cells
	var q := from + d
	var guard := 0
	while g.in_bounds(q) and cells.size() < n and guard < 40:
		guard += 1
		if q.x <= 0 or q.y <= 0 or q.x >= g.w - 1 or q.y >= g.h - 1:
			break
		if not g.is_floor(q):
			cells.append([q.x, q.y])
		elif not cells.is_empty():
			break
		q += d
	return cells
