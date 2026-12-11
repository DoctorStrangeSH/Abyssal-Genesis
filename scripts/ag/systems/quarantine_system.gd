extends Node
## White Labs rule (Narrative Bible 9: "quarantine seals sectors"). Halls are sectors; their doorways are
## the corridor cells that touch the hall. Between waves the old quarantine plans which halls it will seal
## when the next wave starts (drawn in preparation). Sealed bulkheads (grid.bulkhead) block everyone until
## the wave is over. A plan never cuts an entrance off the Core.
## Quarantine terminals (T_TERMINAL) next to one of your working structures let you rewrite the plan in
## preparation: click a hall's doorway to seal it or to keep it open (the number of sealed halls stays).
## The Collector seals the hall where your creatures gather (lockdown()).
## Randomness: "events" stream, only in a biome with rule "quarantine".

const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var organs


func setup(state, organ_system) -> void:
	s = state
	organs = organ_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "quarantine"


## Doorway cells of a hall: walkable corridor cells next to it.
func doors(room: int) -> Array:
	var g = s.grid
	var rect: Rect2i = g.rooms[room]
	var out: Array = []
	for y in range(rect.position.y - 1, rect.end.y + 1):
		for x in range(rect.position.x - 1, rect.end.x + 1):
			var c := Vector2i(x, y)
			if not g.in_bounds(c) or not g.is_floor(c) or g.room[g.idx(c)] >= 0 or g.is_entrance(c):
				continue
			for n in g.neighbors(c):
				if g.in_bounds(n) and g.room[g.idx(n)] == room:
					out.append(c)
					break
	return out


## The hall a doorway belongs to (-1 if c is not a doorway).
func room_of_door(c: Vector2i) -> int:
	var g = s.grid
	if not g.in_bounds(c) or not g.is_floor(c) or g.room[g.idx(c)] >= 0:
		return -1
	for n in g.neighbors(c):
		if g.in_bounds(n) and g.room[g.idx(n)] >= 0 and g.room[g.idx(n)] != g.heart_room:
			return g.room[g.idx(n)]
	return -1


func terminals() -> Array:
	var out: Array = []
	var g = s.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_TERMINAL:
			out.append(Vector2i(i % g.w, i / g.w))
	return out


func seized(t: Vector2i) -> bool:
	var g = s.grid
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q: Vector2i = t + Vector2i(dx, dy)
			if g.in_bounds(q) and g.organ_at(q) >= 0 and organs.state_of(g.organ_at(q)) == "normal":
				return true
	return false


func seized_count() -> int:
	var n := 0
	for t in terminals():
		if seized(t):
			n += 1
	return n


func planned_rooms() -> Array:
	return (s.quarantine_plan as Array).duplicate()


## Every entrance still reaches the Core if these extra cells were sealed.
func _keeps_paths(extra: Dictionary) -> bool:
	var g = s.grid
	var hu: int = organs.heart_uid()
	if hu < 0:
		return true
	var start: Vector2i = g.room_center(g.heart_room)
	var seen := {start: true}
	var stack: Array = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for n in g.neighbors(c):
			if seen.has(n) or not g.is_floor(n) or g.is_sealed(n) or g.bulkhead[g.idx(n)] == 1 or extra.has(n):
				continue
			seen[n] = true
			stack.append(n)
	for e in g.entrances:
		if not seen.has(e):
			return false
	return true


func _cells_of(rooms: Array) -> Dictionary:
	var out := {}
	for ri in rooms:
		for c in doors(int(ri)):
			out[c] = true
	return out


## Which halls the quarantine will seal at the next wave.
func plan() -> void:
	s.quarantine_plan = []
	if not active():
		return
	var g = s.grid
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var want := mini(int(float(Defs.QUARANTINE["halls_base"]) + float(Defs.QUARANTINE["halls_per_wave"]) * float(s.wave)), int(Defs.QUARANTINE["halls_max"]))
	var rooms: Array = range(g.rooms.size())
	rooms.erase(g.heart_room)
	for i in range(rooms.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = rooms[i]
		rooms[i] = rooms[j]
		rooms[j] = tmp
	var chosen: Array = []
	for ri in rooms:
		if chosen.size() >= want:
			break
		if doors(int(ri)).is_empty():
			continue
		var test: Array = chosen.duplicate()
		test.append(int(ri))
		if _keeps_paths(_cells_of(test)):
			chosen.append(int(ri))
	s.quarantine_plan = chosen


## A seized terminal rewrites the plan: toggle a hall (keeps the number of sealed halls when adding).
## Returns "" on success or a reason (Loc key).
func toggle(room: int) -> String:
	if not active() or str(s.phase) != "prep":
		return "Only between waves."
	if seized_count() == 0:
		return "Seize a quarantine terminal first: build next to it."
	if room < 0 or room == s.grid.heart_room:
		return "That is not a hall's doorway."
	var p: Array = s.quarantine_plan
	if p.has(room):
		p.erase(room)
		s.fx.emit("quarantine_changed", -1, 0.0)
		return ""
	var test: Array = p.duplicate()
	test.append(room)
	if not _keeps_paths(_cells_of(test)):
		return "Sealing it would cut an entrance off the Core."
	p.append(room)
	s.fx.emit("quarantine_changed", -1, 1.0)
	return ""


## Exact doors that the current plan can close. Installed structures exclude the cell.
func dawn_doors() -> Dictionary:
	var out := {}
	if not active():
		return out
	for c in _cells_of(s.quarantine_plan):
		if s.grid.organ_at(c) < 0:
			out[c] = true
	return out


func apply() -> void:
	if not active():
		return
	var g = s.grid
	var cells := dawn_doors()
	for c in cells:
		g.bulkhead[g.idx(c)] = 1
	if not cells.is_empty():
		s.grid_version += 1
		s.fx.emit("bulkheads_closed", -1, float(cells.size()))


## Opens every bulkhead (the wave is over, or a lockdown ends).
func open_all() -> void:
	var g = s.grid
	if g.bulkhead.count(1) == 0:
		return
	g.bulkhead.fill(0)
	s.grid_version += 1
	s.fx.emit("bulkheads_opened", -1, 0.0)


## The Collector: seal the doorways of a hall for a while (if it keeps the entrances open). Returns sealed cells.
func lockdown(room: int, time: float) -> int:
	if room < 0 or room == s.grid.heart_room:
		return 0
	var cells := _cells_of([room])
	if cells.is_empty() or not _keeps_paths(cells):
		return 0
	var g = s.grid
	s.lockdown_cells = []
	for c in cells:
		if g.bulkhead[g.idx(c)] == 0 and g.organ_at(c) < 0:
			g.bulkhead[g.idx(c)] = 1
			s.lockdown_cells.append([c.x, c.y])
	s.lockdown_t = time
	s.grid_version += 1
	s.fx.emit("bulkheads_closed", -1, float(cells.size()))
	return cells.size()


func tick(dt: float) -> void:
	if float(s.lockdown_t) > 0.0:
		s.lockdown_t = maxf(0.0, float(s.lockdown_t) - dt)
		if s.lockdown_t <= 0.0:
			var g = s.grid
			for p in s.lockdown_cells:
				g.bulkhead[g.idx(Vector2i(int(p[0]), int(p[1])))] = 0
			s.lockdown_cells = []
			s.grid_version += 1
			s.fx.emit("bulkheads_opened", -1, 0.0)
	if str(s.phase) != "wave" and s.grid.bulkhead.count(1) > 0:
		s.lockdown_t = 0.0
		s.lockdown_cells = []
		open_all()
