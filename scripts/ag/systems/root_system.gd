extends Node
## Root Passages rule (Narrative Bible 9: "the walls grow, passages slowly change by themselves").
## During preparation the plan for the next wave is known and drawn on the map:
##   grow   - straight corridor cells that roots will close (never cutting an entrance off from the Core);
##   wither - root walls between two far-apart passages that will open into a shortcut.
## It happens when the wave starts. The player decides where to build, seal and stand knowing the new routes.
## Randomness: the "events" stream, only in the Root Passages (other biomes are untouched).

const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Pathing = preload("res://scripts/ag/systems/pathing.gd")

var s
var organs
var creatures
var _preview_key := ""
var _preview_paths: Pathing


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system
	_preview_key = ""
	_preview_paths = null


func active() -> bool:
	return str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "roots"


func planned() -> Dictionary:
	return s.roots_plan


func plan() -> void:
	s.roots_plan = {}
	if not active():
		return
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var g = s.grid
	var heart := _heart_cell()
	var n_grow := int(Defs.ROOTS["grow_base"]) + int(float(s.wave) * float(Defs.ROOTS["grow_per_wave"]))
	var cand: Array = []
	for y in range(1, g.h - 1):
		for x in range(1, g.w - 1):
			var c := Vector2i(x, y)
			if _can_grow(c, heart):
				cand.append(c)
	_shuffle(cand, r)
	var grow: Array = []
	var closed := {}
	for c in cand:
		if grow.size() >= n_grow:
			break
		closed[c] = true
		if _all_connected(heart, closed):
			grow.append(c)
		else:
			closed.erase(c)
	var wcand: Array = []
	for y in range(1, g.h - 1):
		for x in range(1, g.w - 1):
			var c := Vector2i(x, y)
			if not g.is_floor(c) and _shortcut(c):
				wcand.append(c)
	_shuffle(wcand, r)
	var wither: Array = []
	for c in wcand:
		if wither.size() >= int(Defs.ROOTS["wither"]):
			break
		var near := false
		for o in wither:
			if (o as Vector2i).distance_squared_to(c) < 25:
				near = true
		if not near:
			wither.append(c)
	s.roots_plan = {"grow": _pack(grow), "wither": _pack(wither), "wave": s.wave + 1}


## Invalidate only when something can change the pending roots of this night.
func forecast_key() -> String:
	if not active() or s.roots_plan.is_empty() or str(s.phase) != "prep":
		return ""
	var g = s.grid
	var watched := {}
	for p in s.roots_plan["grow"]:
		var c := Vector2i(p[0], p[1])
		watched[c] = int(g.has_channel(c))
	var busy := _busy_cells()
	var stamp: Array = []
	for c in watched:
		stamp.append(int(watched[c]) + (2 if busy.has(c) else 0))
	return "%s:%s:%s" % [s.grid_version, s.roots_plan.hash(), stamp]


## Walk predictions use the very same terrain changes as dawn, on a private grid.
## No path lookup changes the real terrain, RNG, resources or idle creatures.
func forecast_paths(key: String) -> Pathing:
	if key.is_empty():
		return creatures.paths
	if key != _preview_key or _preview_paths == null:
		var projected = Grid.from_dict(s.grid.to_dict())
		_apply_to(projected, _busy_cells())
		_preview_paths = Pathing.new()
		_preview_paths.setup({"grid": projected, "grid_version": s.grid_version})
		_preview_key = key
	return _preview_paths


func _busy_cells() -> Dictionary:
	var busy := {}
	for uid in s.units:
		busy[creatures.cell_of(s.units[uid])] = true
	return busy


## The wave starts: the roots move. Cells that became busy meanwhile are spared.
func apply() -> void:
	if not active() or (s.roots_plan as Dictionary).is_empty():
		return
	var change := _apply_to(s.grid, _busy_cells())
	s.roots_plan = {}
	if change.x + change.y > 0:
		s.grid_version += 1
		s.count("roots_grown", change.x)
		s.count("roots_withered", change.y)
		s.fx.emit("roots_shift", -1, float(change.x + change.y))


func _apply_to(g, busy: Dictionary) -> Vector2i:
	var heart := _heart_cell()
	var closed := {}
	var grown := 0
	for p in s.roots_plan["grow"]:
		var c := Vector2i(int(p[0]), int(p[1]))
		if busy.has(c) or not _can_grow(c, heart, g):
			continue
		closed[c] = true
		if not _all_connected(heart, closed, g):
			closed.erase(c)
			continue
		g.floor[g.idx(c)] = Grid.ROCK
		g.tissue[g.idx(c)] = Grid.T_ROOT
		grown += 1
	var opened := 0
	for p in s.roots_plan["wither"]:
		var c := Vector2i(int(p[0]), int(p[1]))
		if g.is_floor(c):
			continue
		g.floor[g.idx(c)] = Grid.FLOOR
		g.tissue[g.idx(c)] = Grid.T_FLESH
		g.room[g.idx(c)] = -1
		opened += 1
	return Vector2i(grown, opened)


func _heart_cell() -> Vector2i:
	var hu: int = organs.heart_uid()
	return organs.cells_of(hu)[0] if hu >= 0 else s.grid.room_center(s.grid.heart_room)


## A straight corridor cell, free of everything, not by an entrance or the Core's room.
func _can_grow(c: Vector2i, heart: Vector2i, grid_override = null) -> bool:
	var g = s.grid if grid_override == null else grid_override
	if not g.is_floor(c) or g.room[g.idx(c)] >= 0 or g.is_entrance(c):
		return false
	if g.organ[g.idx(c)] != -1 or g.has_channel(c) or g.is_sealed(c) or g.tissue_at(c) == Grid.T_WATER:
		return false
	if absi(c.x - heart.x) + absi(c.y - heart.y) <= 5:
		return false
	for e in g.entrances:
		if absi(c.x - e.x) + absi(c.y - e.y) <= 2:
			return false
	var h_line: bool = g.is_floor(c + Vector2i(1, 0)) and g.is_floor(c + Vector2i(-1, 0)) and not g.is_floor(c + Vector2i(0, 1)) and not g.is_floor(c + Vector2i(0, -1))
	var v_line: bool = g.is_floor(c + Vector2i(0, 1)) and g.is_floor(c + Vector2i(0, -1)) and not g.is_floor(c + Vector2i(1, 0)) and not g.is_floor(c + Vector2i(-1, 0))
	return h_line or v_line


## A wall with floor on two opposite sides that are far apart by walking: opening it makes a shortcut.
func _shortcut(c: Vector2i) -> bool:
	var g = s.grid
	for pair in [[Vector2i(1, 0), Vector2i(-1, 0)], [Vector2i(0, 1), Vector2i(0, -1)]]:
		var a: Vector2i = c + pair[0]
		var b: Vector2i = c + pair[1]
		if g.is_floor(a) and g.is_floor(b) and not g.is_entrance(a) and not g.is_entrance(b) \
				and g.organ[g.idx(a)] == -1 and g.organ[g.idx(b)] == -1 and _walk_dist(a, b, 12) >= 12:
			return true
	return false


## Every entrance and every structure still reaches the Core with `closed` cells blocked
## (nothing is ever sealed off: an invader can always reach its goal, a creature its home).
func _all_connected(heart: Vector2i, closed: Dictionary, grid_override = null) -> bool:
	var g = s.grid if grid_override == null else grid_override
	var seen := {heart: true}
	var queue: Array = [heart]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for n in g.neighbors(c):
			if not seen.has(n) and g.is_floor(n) and not closed.has(n):
				seen[n] = true
				queue.append(n)
	for e in g.entrances:
		if not seen.has(e):
			return false
	for uid in s.organs:
		var touch := false
		for c in organs.cells_of(uid):
			if seen.has(c):
				touch = true
				break
			for n in g.neighbors(c):
				if seen.has(n):
					touch = true
					break
		if not touch:
			return false
	return true


func _walk_dist(a: Vector2i, b: Vector2i, cap: int) -> int:
	var g = s.grid
	var dist := {a: 0}
	var queue: Array = [a]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var dc: int = dist[c]
		if c == b:
			return dc
		if dc >= cap:
			continue
		for n in g.neighbors(c):
			if not dist.has(n) and g.is_floor(n):
				dist[n] = dc + 1
				queue.append(n)
	return cap


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


static func _pack(cells: Array) -> Array:
	var out: Array = []
	for c in cells:
		out.append([c.x, c.y])
	return out
