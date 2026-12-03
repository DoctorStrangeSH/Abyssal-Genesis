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
const MIN_SHORTCUT_SAVING := 5
const MAX_SHORTCUT_CELLS := 3

var s
var organs
var creatures
var _preview_key := ""
var _preview_paths: Pathing
var _terrain_key := ""
var _terrain := {}


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system
	_preview_key = ""
	_preview_paths = null
	_terrain_key = ""
	_terrain = {}


func active() -> bool:
	return str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "roots"


func planned() -> Dictionary:
	return s.roots_plan


## Mark the opening in both map views without storing extra runtime state.
func tactical_opening() -> Array:
	if str(s.phase) != "prep":
		return []
	if s.roots_plan.has("ore_trial"):
		return s.roots_plan["ore_trial"]["cells"] if ore_trial_selected() else []
	return s.roots_plan.get("turn", s.roots_plan.get("shortcut", []))


func ore_trial() -> Dictionary:
	return s.roots_plan.get("ore_trial", {}) if str(s.phase) == "prep" else {}


func ore_trial_selected() -> bool:
	return bool(s.roots_plan.get("ore_selected", false))


func select_ore_trial(selected: bool) -> bool:
	if ore_trial().is_empty():
		return false
	s.roots_plan["ore_selected"] = selected
	return true


func plan() -> void:
	s.roots_plan = {}
	if not active():
		return
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var g = s.grid
	var heart := _heart_cell()
	var incoming := int(s.next_wave.get("number", 0))
	if bool(s.mods.get("ore_tradeoff_trial", false)) and not bool(s.mods.get("ore_trial_seen", false)) \
			and incoming >= 2 and not s.next_wave.has("boss"):
		var trial := {"search_ore": true}
		var gap := _tactical_shortcut(heart, {}, trial)
		if not gap.is_empty():
			trial.erase("search_ore")
			trial["cells"] = _pack(gap)
			trial["layout_version"] = int(s.grid_version)
			s.roots_plan = {"grow": [], "wither": [], "wave": incoming, "ore_trial": trial, "ore_selected": false}
			return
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
	# Keep the introductory wave and the boss approach readable. On waves 2, 4 and 6,
	# reserve an opening for a shortcut that affects an entrance actually in use.
	var wave := int(s.next_wave.get("number", 0))
	var shortcut: Array = []
	if wave >= 2 and wave % 2 == 0 and not s.next_wave.has("boss"):
		shortcut = _tactical_shortcut(heart, closed)
	# On the fourth wave, a direct route may leave nothing to shorten. Move one
	# corridor sideways instead: a channel can keep the earlier, shorter passage open.
	if wave == 4 and shortcut.is_empty() and not s.next_wave.has("boss"):
		var turn := _corridor_turn(heart)
		if not turn.is_empty():
			s.roots_plan = {"grow": _pack([turn["close"]]), "wither": _pack(turn["open"]),
				"turn": _pack(turn["open"]), "wave": wave}
			return
	var wither: Array = shortcut.duplicate()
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
	if not shortcut.is_empty():
		s.roots_plan["shortcut"] = _pack(shortcut)


## Rank straight breaks through one to three wall cells by the steps they save
## between an active entrance and the Core. Use the same walkability as Pathing.
## A rank must still beat the current, pre-shift route after all scheduled closures.
func _tactical_shortcut(heart: Vector2i, closed: Dictionary, trial := {}) -> Array:
	var g = s.grid
	var core_cells: Array = organs.cells_of(organs.heart_uid())
	var goals: Array = creatures.paths.stand_cells(core_cells)
	var to_core := _walk_field(goals, closed)
	var old_to_core := to_core if closed.is_empty() else _walk_field(goals, {})
	var lanes := {}
	for enemy in s.next_wave.get("queue", []):
		var entry := Vector2i(enemy["cell"][0], enemy["cell"][1])
		if not lanes.has(entry) and old_to_core.has(entry):
			lanes[entry] = _walk_field([entry], closed)
	var ore_fields := {}
	if trial.get("search_ore", false):
		for y in range(1, g.h - 1):
			for x in range(1, g.w - 1):
				var seam := Vector2i(x, y)
				if g.tissue_at(seam) == Grid.T_ORE and g.walkable(seam) and to_core.has(seam):
					ore_fields[seam] = _walk_field([seam], closed)
		if ore_fields.is_empty():
			return []
	var best: Array = []
	var saving := MIN_SHORTCUT_SAVING - 1
	for y in range(1, g.h - 1):
		for x in range(1, g.w - 1):
			var a := Vector2i(x, y)
			if not g.walkable(a) or closed.has(a) or g.is_entrance(a):
				continue
			for axis in [Vector2i.RIGHT, Vector2i.DOWN]:
				var gap: Array = []
				var b: Vector2i = a + axis
				while gap.size() < MAX_SHORTCUT_CELLS and b.x > 0 and b.y > 0 and b.x < g.w - 1 and b.y < g.h - 1 and not g.is_floor(b):
					if absi(b.x - heart.x) + absi(b.y - heart.y) <= 5 or g.is_sealed(b) or g.bulkhead[g.idx(b)] != 0:
						break
					gap.append(b)
					b += axis
				if gap.is_empty() or not g.walkable(b) or closed.has(b) or g.is_entrance(b):
					continue
				for e in lanes:
					var d: Dictionary = lanes[e]
					var link := gap.size() + 1
					var via_ab := int(d.get(a, 100000)) + link + int(to_core.get(b, 100000))
					var via_ba := int(d.get(b, 100000)) + link + int(to_core.get(a, 100000))
					var delta := int(old_to_core[e]) - mini(via_ab, via_ba)
					if delta > saving or (delta == saving and not best.is_empty() and gap.size() < best.size()):
						if trial.get("search_ore", false):
							var seam_best := Vector2i(-1, -1)
							var crew_saving := 2
							for seam in ore_fields:
								var from_ore: Dictionary = ore_fields[seam]
								var to_seam := mini(int(to_core.get(a, 100000)) + link + int(from_ore.get(b, 100000)),
									int(to_core.get(b, 100000)) + link + int(from_ore.get(a, 100000)))
								var benefit := int(to_core[seam]) - to_seam
								if benefit > crew_saving:
									crew_saving = benefit
									seam_best = seam
							if seam_best.x < 0:
								continue
							trial["ore"] = [seam_best.x, seam_best.y]
							trial["ally_steps"] = crew_saving
							trial["enemy_steps"] = delta
							trial["entry"] = [e.x, e.y]
						best = gap
						saving = delta
	return best


## A small, readable detour next to a straight section of the current invasion route.
## Check both player choices against actual path distances before suggesting it.
func _corridor_turn(heart: Vector2i) -> Dictionary:
	var g = s.grid
	var core_cells: Array = organs.cells_of(organs.heart_uid())
	var goals: Array = creatures.paths.stand_cells(core_cells)
	var visited := {}
	for enemy in s.next_wave.get("queue", []):
		var entry := Vector2i(enemy["cell"][0], enemy["cell"][1])
		if visited.has(entry):
			continue
		visited[entry] = true
		var route: Array = creatures.paths.path_to_any(entry, goals)
		for i in range(1, route.size() - 1):
			var c: Vector2i = route[i]
			if not _can_grow(c, heart) or not g.walkable(c):
				continue
			var axis: Vector2i = c - route[i - 1]
			if c + axis != route[i + 1]:
				continue
			var right := Vector2i(-axis.y, axis.x)
			for side in [right, -right]:
				var gap := [c + side - axis, c + side, c + side + axis]
				var clear := true
				for d in gap:
					var inside: bool = d.x > 0 and d.y > 0 and d.x < g.w - 1 and d.y < g.h - 1
					if not inside or g.is_floor(d) or g.is_sealed(d) or g.bulkhead[g.idx(d)] != 0:
						clear = false
						break
				if not clear:
					continue
				var projected = Grid.from_dict(g.to_dict())
				_open_cells(projected, _pack(gap))
				var open_distance := _walk_field(goals, {}, projected)
				if int(open_distance.get(entry, -1)) != route.size():
					continue
				var diverted := _walk_field(goals, {c: true}, projected)
				if int(diverted.get(entry, -1)) == route.size() + 2 and _all_connected(heart, {c: true}, projected):
					return {"close": c, "open": gap}
	return {}


func _walk_field(starts: Array, closed: Dictionary, grid_override = null) -> Dictionary:
	var g = s.grid if grid_override == null else grid_override
	var dist := {}
	var active_cells: Array = []
	for c in starts:
		if g.walkable(c) and not closed.has(c) and not dist.has(c):
			dist[c] = 0
			active_cells.append(c)
	var i := 0
	while i < active_cells.size():
		var c: Vector2i = active_cells[i]
		i += 1
		var distance := int(dist[c]) + 1
		for n in g.neighbors(c):
			if not dist.has(n) and not closed.has(n) and g.walkable(n):
				dist[n] = distance
				active_cells.append(n)
	return dist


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


## Exact terrain deltas from the same private grid used for the invasion route.
## A prepared channel is called out separately; an occupied but unprotected
## tile simply loses its warning while the creature is standing on it.
func terrain_preview() -> Dictionary:
	var key := forecast_key()
	if key.is_empty():
		return {}
	if key == _terrain_key:
		return _terrain
	var current = s.grid
	var projected = forecast_paths(key).s.grid
	var out := {"open": [], "close": [], "held": []}
	var opening: Array = tactical_opening().duplicate()
	if not s.roots_plan.has("ore_trial"):
		opening.append_array(s.roots_plan.get("wither", []))
	for p in opening:
		var c := Vector2i(p[0], p[1])
		if not current.is_floor(c) and projected.is_floor(c) and not out["open"].has(c):
			out["open"].append(c)
	for p in s.roots_plan.get("grow", []):
		var c := Vector2i(p[0], p[1])
		if current.is_floor(c):
			if not projected.is_floor(c):
				out["close"].append(c)
			elif current.has_channel(c):
				out["held"].append(c)
	_terrain_key = key
	_terrain = out
	return out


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
	if s.roots_plan.has("ore_trial"):
		s.mods["ore_trial_seen"] = true
		s.count("ore_trial_opened" if change.y > 0 else "ore_trial_declined")
	s.roots_plan = {}
	if change.x + change.y > 0:
		s.grid_version += 1
		s.count("roots_grown", change.x)
		s.count("roots_withered", change.y)
		s.fx.emit("roots_shift", -1, float(change.x + change.y))


func _apply_to(g, busy: Dictionary) -> Vector2i:
	if s.roots_plan.has("ore_trial"):
		return Vector2i(0, _open_cells(g, s.roots_plan["ore_trial"]["cells"]) if ore_trial_selected() else 0)
	var heart := _heart_cell()
	# The replacement route must exist before testing a paired closure. Old save
	# plans without "turn" retain their original order and applied terrain.
	var turn: Array = s.roots_plan.get("turn", [])
	var turn_cell := Vector2i(-1, -1)
	if not turn.is_empty() and not s.roots_plan["grow"].is_empty():
		var p: Array = s.roots_plan["grow"][0]
		var c := Vector2i(p[0], p[1])
		if not busy.has(c) and _can_grow(c, heart, g):
			turn_cell = c
	var opened := _open_cells(g, turn)
	var closed := {}
	var grown := 0
	for p in s.roots_plan["grow"]:
		var c := Vector2i(int(p[0]), int(p[1]))
		if c != turn_cell and (not turn.is_empty() or busy.has(c) or not _can_grow(c, heart, g)):
			continue
		closed[c] = true
		if not _all_connected(heart, closed, g) or (c == turn_cell and not _turn_keeps_walkways(g, closed)):
			closed.erase(c)
			continue
		g.floor[g.idx(c)] = Grid.ROCK
		g.tissue[g.idx(c)] = Grid.T_ROOT
		grown += 1
	opened += _open_cells(g, s.roots_plan["wither"])
	return Vector2i(grown, opened)


## Prep can change after the preview (e.g. a seal on the new corridor's mouth).
## Do not remove any still-walkable route to the Core with this paired shift.
func _turn_keeps_walkways(g, closed: Dictionary) -> bool:
	var goals: Array = creatures.paths.stand_cells(organs.cells_of(organs.heart_uid()))
	var before := _walk_field(goals, {}, g)
	var after := _walk_field(goals, closed, g)
	for e in g.entrances:
		if before.has(e) and not after.has(e):
			return false
	return true


func _open_cells(g, packed: Array) -> int:
	var opened := 0
	for p in packed:
		var c := Vector2i(int(p[0]), int(p[1]))
		if g.is_floor(c):
			continue
		g.floor[g.idx(c)] = Grid.FLOOR
		g.tissue[g.idx(c)] = Grid.T_FLESH
		g.room[g.idx(c)] = -1
		opened += 1
	return opened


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
