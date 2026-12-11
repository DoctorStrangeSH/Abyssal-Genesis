extends RefCounted
## Grid generator for a sprout (GDD 4, Design 4.0). Deterministic: uses only the "map" RNG stream.
## A floor plan like a roguelike's: halls sit in a lattice of slots (5 x 3), the Core's hall in the middle.
## Halls grow outwards from the Core by a random walk, are joined by short straight doorways, get a shape
## from a few templates (plain, pillars, colonnade), and the farthest halls on the edge open to the surface.
## Bump SproutState.GEN_VERSION whenever the output for a given seed changes.

const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

const W := 56
const H := 30
const COLS := 5
const ROWS := 3
const SLOT := Vector2i(11, 10)
const MIN_ROOMS := 10
const MAX_ROOMS := 12
const ENTRANCES := 3
const DIRS4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func generate(rng, biome_id: String = "biome.catacombs", w: int = W, h: int = H):
	var g = Grid.new(w, h)
	var r: RandomNumberGenerator = rng.get_rng("map")
	var plan := _floor_plan(r)
	var slot_room := _place_rooms(g, r, plan["slots"])
	_connect_rooms(g, r, plan["links"], slot_room, 0.0 if biome_id == "biome.roots" else 0.4)   # the Roots need narrow passages to grow over
	_add_entrances(g, r, plan["slots"], slot_room)
	_hall_kinds(g, r)
	_decorate(g, r, biome_id)
	_ore_seams(g, r)
	return g


## Design 5.2: seams of deep ore in the halls farthest from the Core, two cells along a wall face each,
## so the richest resource always asks the player to reach out across the dungeon.
static func _ore_seams(g, r: RandomNumberGenerator) -> void:
	var hc: Vector2 = Rect2(g.rooms[g.heart_room]).get_center()
	var order: Array = []
	for i in g.rooms.size():
		if i == g.heart_room:
			continue
		var dist: float = Rect2(g.rooms[i]).get_center().distance_to(hc)
		if dist >= float(Defs.ORE["min_distance"]):
			order.append([dist, i])
	order.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var placed := 0
	for e in order:
		if placed >= int(Defs.ORE["seams"]):
			break
		var rect: Rect2i = g.rooms[int(e[1])]
		for attempt in 40:
			var c := Vector2i(r.randi_range(rect.position.x, rect.end.x - 2), r.randi_range(rect.position.y, rect.end.y - 1))
			var pair := [c, c + Vector2i(1, 0)]
			var good := true
			for q in pair:
				if not g.is_floor(q) or g.tissue_at(q) != Grid.T_FLESH or g.room[g.idx(q)] != int(e[1]) or g.is_floor(q + Vector2i(0, -1)):
					good = false
			if good:
				for q in pair:
					g.tissue[g.idx(q)] = Grid.T_ORE
				placed += 1
				break


static func _carve(g, c: Vector2i, room_id: int = -1) -> void:
	if not g.in_bounds(c):
		return
	var i: int = g.idx(c)
	g.floor[i] = Grid.FLOOR
	if room_id >= 0:
		g.room[i] = room_id


## Which lattice slots hold a hall and which neighbours are joined: a random walk out of the middle slot,
## then one or two extra doorways so invaders have more than one route.
static func _floor_plan(r: RandomNumberGenerator) -> Dictionary:
	var start := Vector2i(COLS / 2, ROWS / 2)
	var slots: Array = [start]
	var links: Array = []
	var want := r.randi_range(MIN_ROOMS, MAX_ROOMS)
	# three arms reach the far edges first, so every entrance is at least two halls away from the Core
	var far: Array = [Vector2i(0, 0), Vector2i(COLS - 1, 0), Vector2i(0, ROWS - 1), Vector2i(COLS - 1, ROWS - 1), Vector2i(0, ROWS / 2), Vector2i(COLS - 1, ROWS / 2)]
	for i in range(far.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = far[i]
		far[i] = far[j]
		far[j] = tmp
	for arm in 3:
		var goal: Vector2i = far[arm]
		var cur := start
		var x_first := r.randf() < 0.5
		while cur != goal:
			var step := Vector2i(signi(goal.x - cur.x), 0) if (x_first and cur.x != goal.x) or cur.y == goal.y else Vector2i(0, signi(goal.y - cur.y))
			var nxt: Vector2i = cur + step
			if not slots.has(nxt):
				slots.append(nxt)
			if not _linked(links, cur, nxt):
				links.append([cur, nxt])
			cur = nxt
	var guard := 0
	while slots.size() < want and guard < 500:
		guard += 1
		var from: Vector2i = slots[r.randi_range(0, slots.size() - 1)]
		var d: Vector2i = DIRS4[r.randi_range(0, 3)]
		var to: Vector2i = from + d
		if to.x < 0 or to.y < 0 or to.x >= COLS or to.y >= ROWS or slots.has(to):
			continue
		# keep the plan airy: a new hall touches at most two halls already there
		var touching := 0
		for d2 in DIRS4:
			if slots.has(to + d2):
				touching += 1
		if touching > 2:
			continue
		slots.append(to)
		links.append([from, to])
	var extra := 0
	for a in slots:
		for d3 in [Vector2i(1, 0), Vector2i(0, 1)]:
			var b: Vector2i = a + d3
			if extra >= 2 or not slots.has(b) or _linked(links, a, b):
				continue
			if r.randf() < 0.35:
				links.append([a, b])
				extra += 1
	return {"slots": slots, "links": links}


static func _linked(links: Array, a: Vector2i, b: Vector2i) -> bool:
	for l in links:
		if (l[0] == a and l[1] == b) or (l[0] == b and l[1] == a):
			return true
	return false


## Halls: the Core's is the biggest; others vary in size and take a shape. Returns slot -> room index.
static func _place_rooms(g, r: RandomNumberGenerator, slots: Array) -> Dictionary:
	var slot_room := {}
	for si in slots.size():
		var sl: Vector2i = slots[si]
		var core := si == 0
		var rw := 9 if core else r.randi_range(6, 9)
		var rh := 8 if core else r.randi_range(5, 8)
		var o := Vector2i(sl.x * SLOT.x, sl.y * SLOT.y)
		# centred in its slot, so doorways along the slot's middle line always meet the hall
		var pos := o + Vector2i(1 + (9 - rw + 1) / 2, 1 + (8 - rh + 1) / 2)
		var rect := Rect2i(pos, Vector2i(rw, rh))
		var ri: int = g.rooms.size()
		g.rooms.append(rect)
		slot_room[sl] = ri
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				_carve(g, Vector2i(x, y), ri)
		if not core:
			_shape(g, r, rect)
	g.heart_room = 0
	return slot_room


## Pillars inside a hall (never on its edges, corners, middle lines or centre: doorways and finds stay free).
static func _shape(g, r: RandomNumberGenerator, rect: Rect2i) -> void:
	var kind := r.randi_range(0, 3)   # 0 plain, 1 four pillars, 2 colonnade, 3 plain
	var pillars: Array = []
	if kind == 1 and rect.size.x >= 7 and rect.size.y >= 6:
		var x1 := rect.position.x + 2
		var x2 := rect.end.x - 3
		var y1 := rect.position.y + 2
		var y2 := rect.end.y - 3
		pillars = [Vector2i(x1, y1), Vector2i(x2, y1), Vector2i(x1, y2), Vector2i(x2, y2)]
	elif kind == 2 and rect.size.x >= 8 and rect.size.y >= 6:
		for x in range(rect.position.x + 2, rect.end.x - 2, 2):
			if x != rect.position.x + rect.size.x / 2:
				pillars.append(Vector2i(x, rect.position.y + 2))
	var mid := rect.position + rect.size / 2
	for p in pillars:
		if p.x == mid.x or p.y == mid.y:
			continue
		var i: int = g.idx(p)
		g.floor[i] = Grid.ROCK
		g.room[i] = -1


## Straight doorways along the slots' middle lines, 1 or 3 cells wide.
static func _connect_rooms(g, r: RandomNumberGenerator, links: Array, slot_room: Dictionary, wide_chance: float) -> void:
	for l in links:
		var a: Vector2i = l[0]
		var b: Vector2i = l[1]
		var ra: Rect2i = g.rooms[slot_room[a]]
		var rb: Rect2i = g.rooms[slot_room[b]]
		var wide := r.randf() < wide_chance
		if a.y == b.y:
			var left: Rect2i = ra if a.x < b.x else rb
			var right: Rect2i = rb if a.x < b.x else ra
			var y := mini(a.y, b.y) * SLOT.y + 1 + 4
			for x in range(left.end.x, right.position.x):
				for k in ([-1, 0, 1] if wide else [0]):
					_carve(g, Vector2i(x, y + k))
		else:
			var top: Rect2i = ra if a.y < b.y else rb
			var bottom: Rect2i = rb if a.y < b.y else ra
			var x2 := a.x * SLOT.x + 1 + 4
			for y2 in range(top.end.y, bottom.position.y):
				for k in ([-1, 0, 1] if wide else [0]):
					_carve(g, Vector2i(x2 + k, y2))


## Design 4.3: every hall gets a kind. The halls with entrances stay plain (the invaders' doorstep).
static func _hall_kinds(g, r: RandomNumberGenerator) -> void:
	g.room_kind = []
	for i in g.rooms.size():
		g.room_kind.append("core" if i == g.heart_room else "plain")
	var free: Array = []
	for i in g.rooms.size():
		if i == g.heart_room:
			continue
		var has_door := false
		for e in g.entrances:
			var rect: Rect2i = g.rooms[i]
			if rect.grow(4).has_point(e):
				has_door = true
		if not has_door:
			free.append(i)
	for i in range(free.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = free[i]
		free[i] = free[j]
		free[j] = tmp
	var kinds := ["vein", "vault", "shrine", "crypt", "trap", "vein", "trap"]
	for n in mini(kinds.size(), free.size()):
		g.room_kind[free[n]] = kinds[n]


## The surface reaches down into the halls on the edge of the plan that lie farthest from the Core,
## each through a short shaft from the map border, on different sides where possible.
static func _add_entrances(g, r: RandomNumberGenerator, slots: Array, slot_room: Dictionary) -> void:
	var core: Vector2i = slots[0]
	var cands: Array = []
	for sl in slots:
		if sl == core:
			continue
		var sides: Array = []
		if sl.x == 0:
			sides.append("left")
		if sl.x == COLS - 1:
			sides.append("right")
		if sl.y == 0:
			sides.append("top")
		if sl.y == ROWS - 1:
			sides.append("bottom")
		var dist := absi(sl.x - core.x) + absi(sl.y - core.y)
		if dist < 2:
			continue   # never a shaft straight into a hall next to the Core
		for sd in sides:
			cands.append([dist, sl, sd])
	cands.sort_custom(func(x, y): return int(x[0]) > int(y[0]) or (int(x[0]) == int(y[0]) and str(x[1]) + str(x[2]) < str(y[1]) + str(y[2])))
	var used_sides := {}
	var used_slots := {}
	for pass_i in 2:
		for cd in cands:
			if g.entrances.size() >= ENTRANCES:
				break
			var sl: Vector2i = cd[1]
			var sd: String = cd[2]
			if used_slots.has(sl) or (pass_i == 0 and used_sides.has(sd)):
				continue
			var rect: Rect2i = g.rooms[slot_room[sl]]
			var mx := sl.x * SLOT.x + 1 + 4
			var my := sl.y * SLOT.y + 1 + 4
			var target := Vector2i.ZERO
			match sd:
				"left":
					target = Vector2i(0, my)
					for x in range(0, rect.position.x):
						_carve(g, Vector2i(x, my))
				"right":
					target = Vector2i(g.w - 1, my)
					for x in range(rect.end.x, g.w):
						_carve(g, Vector2i(x, my))
				"top":
					target = Vector2i(mx, 0)
					for y in range(0, rect.position.y):
						_carve(g, Vector2i(mx, y))
				"bottom":
					target = Vector2i(mx, g.h - 1)
					for y in range(rect.end.y, g.h):
						_carve(g, Vector2i(mx, y))
			g.entrances.append(target)
			used_sides[sd] = true
			used_slots[sl] = true


static func _decorate(g, r: RandomNumberGenerator, biome_id: String) -> void:
	if biome_id == "biome.roots":
		_decorate_roots(g, r)
		return
	if biome_id == "biome.fungal":
		_decorate_fungal(g, r)
		return
	if biome_id == "biome.mines":
		_decorate_mines(g, r)
		return
	if biome_id == "biome.labs":
		_decorate_labs(g, r)
		return
	if biome_id == "biome.ash":
		_decorate_ash(g, r)
		return
	if biome_id == "biome.core":
		_decorate_core(g, r)
		return
	if biome_id == "biome.drill":
		_decorate_drill(g, r)
		return
	if biome_id == "biome.nerve":
		_decorate_nerve(g, r)
		return
	if biome_id == "biome.crystal":
		_decorate_crystal(g, r)
		return
	# Forgotten Catacombs: bone deposits in a few rooms, one flooded room, one EDEN ruin
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 3:
			for c in r.randi_range(2, 4):
				var p := Vector2i(r.randi_range(rect.position.x, rect.end.x - 1), r.randi_range(rect.position.y, rect.end.y - 1))
				for q in [p, p + Vector2i(1, 0), p + Vector2i(0, 1)]:
					if g.is_floor(q) and g.room[g.idx(q)] == ri:
						g.tissue[g.idx(q)] = Grid.T_BONE
		elif k == 3:
			var pool := Rect2i(rect.position + Vector2i(1, 1), Vector2i(maxi(1, rect.size.x / 2), maxi(1, rect.size.y / 2)))
			for y in range(pool.position.y, pool.end.y):
				for x in range(pool.position.x, pool.end.x):
					g.tissue[g.idx(Vector2i(x, y))] = Grid.T_WATER
		elif k == 4:
			for y in range(rect.position.y, rect.end.y):
				for x in range(rect.position.x, rect.end.x):
					g.tissue[g.idx(Vector2i(x, y))] = Grid.T_RUIN
		k += 1


## Root Passages: essence veins in four rooms (pairs of cells, so a two-cell Altar fits), one flooded hollow.
static func _decorate_roots(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 4:
			for c in r.randi_range(1, 2):
				var p := Vector2i(r.randi_range(rect.position.x, rect.end.x - 2), r.randi_range(rect.position.y, rect.end.y - 1))
				for q in [p, p + Vector2i(1, 0)]:
					if g.is_floor(q) and g.room[g.idx(q)] == ri:
						g.tissue[g.idx(q)] = Grid.T_VEIN
		elif k == 5:
			g.tissue[g.idx(g.room_center(ri))] = Grid.T_RELIC
		elif k == 4:
			var pool := Rect2i(rect.position + Vector2i(1, 1), Vector2i(maxi(1, rect.size.x / 3), maxi(1, rect.size.y / 2)))
			for y in range(pool.position.y, pool.end.y):
				for x in range(pool.position.x, pool.end.x):
					g.tissue[g.idx(Vector2i(x, y))] = Grid.T_WATER
		k += 1


## Mushroom Depths: spore caps in four rooms (pairs, so a two-cell Gate fits), one glowing pool.
static func _decorate_fungal(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 4:
			var p := Vector2i(r.randi_range(rect.position.x, rect.end.x - 2), r.randi_range(rect.position.y, rect.end.y - 1))
			for q in [p, p + Vector2i(1, 0)]:
				if g.is_floor(q) and g.room[g.idx(q)] == ri:
					g.tissue[g.idx(q)] = Grid.T_CAP
		elif k == 4:
			var pool := Rect2i(rect.position + Vector2i(1, 1), Vector2i(maxi(1, rect.size.x / 2), maxi(1, rect.size.y / 3)))
			for y in range(pool.position.y, pool.end.y):
				for x in range(pool.position.x, pool.end.x):
					g.tissue[g.idx(Vector2i(x, y))] = Grid.T_WATER
		k += 1


## Flooded Mines: three flooded rooms, each with a Protocol pump on its dry edge; a row of EDEN capsules.
static func _decorate_mines(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 3 and rect.size.x >= 3 and rect.size.y >= 3:
			# water fills the lower part of the room; the pump stands on the first dry row above it
			var top := rect.position.y + maxi(1, rect.size.y / 2)
			for y in range(top, rect.end.y):
				for x in range(rect.position.x, rect.end.x):
					g.tissue[g.idx(Vector2i(x, y))] = Grid.T_WATER
			var px := r.randi_range(rect.position.x, rect.end.x - 1)
			g.tissue[g.idx(Vector2i(px, top - 1))] = Grid.T_PUMP
			k += 1
		elif k == 3:
			var c: Vector2i = g.room_center(ri)
			for dx in [-1, 0, 1]:
				var q := c + Vector2i(dx, 0)
				if g.is_floor(q) and g.room[g.idx(q)] == ri:
					g.tissue[g.idx(q)] = Grid.T_CAPSULE
			k += 1


## White Labs: old batteries in three halls (pairs), two quarantine terminals by the walls, one staff photograph.
static func _decorate_labs(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 3:
			var p := Vector2i(r.randi_range(rect.position.x, rect.end.x - 2), r.randi_range(rect.position.y, rect.end.y - 1))
			for q in [p, p + Vector2i(1, 0)]:
				if g.is_floor(q) and g.room[g.idx(q)] == ri:
					g.tissue[g.idx(q)] = Grid.T_BATTERY
		elif k < 5:
			var tq := Vector2i(r.randi_range(rect.position.x, rect.end.x - 1), rect.position.y)
			g.tissue[g.idx(tq)] = Grid.T_TERMINAL
		elif k == 5:
			g.tissue[g.idx(g.room_center(ri))] = Grid.T_PHOTO
		k += 1


## Ash Depths: ash heaps in four halls, an ember vent in three, one scorched note.
static func _decorate_ash(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 4:
			for n in r.randi_range(3, 6):
				var p := Vector2i(r.randi_range(rect.position.x, rect.end.x - 1), r.randi_range(rect.position.y, rect.end.y - 1))
				if g.room[g.idx(p)] == ri:
					g.tissue[g.idx(p)] = Grid.T_ASH
		if k >= 1 and k < 4:
			var v: Vector2i = g.room_center(ri)
			g.tissue[g.idx(v)] = Grid.T_EMBER
		elif k == 4:
			g.tissue[g.idx(g.room_center(ri))] = Grid.T_LETTER
		k += 1


## Crystal Caves: singing crystal clusters in four halls, one note of the lullaby in another.
static func _decorate_crystal(g, r: RandomNumberGenerator) -> void:
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 4:
			var c: Vector2i = g.room_center(ri)
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = c + d
				if g.in_bounds(q) and g.room[g.idx(q)] == ri:
					g.tissue[g.idx(q)] = Grid.T_SING
		elif k == 4:
			var nc: Vector2i = Vector2i(rect.position.x, rect.end.y - 1)
			g.tissue[g.idx(nc)] = Grid.T_NOTE
		k += 1


## Nerve Labyrinth: living threads of memory cross five halls (one row or column through the middle),
## the wall of names stands in a corner of another.
static func _decorate_nerve(g, r: RandomNumberGenerator) -> void:
	# one thread runs along the far wall of the Core's own hall: the choice starts at home
	var hr: Rect2i = g.rooms[g.heart_room]
	for x in range(hr.position.x, hr.end.x):
		var q0 := Vector2i(x, hr.end.y - 1)
		if g.room[g.idx(q0)] == g.heart_room and g.tissue[g.idx(q0)] == 0 and not g.is_entrance(q0):
			g.tissue[g.idx(q0)] = Grid.T_THREAD
	var others: Array = range(1, g.rooms.size())
	for i in range(others.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var k := 0
	for ri in others:
		var rect: Rect2i = g.rooms[ri]
		if k < 5:
			var c: Vector2i = g.room_center(ri)
			var across := r.randf() < 0.5
			var n: int = rect.size.x if across else rect.size.y
			for t in n:
				var q: Vector2i = Vector2i(rect.position.x + t, c.y) if across else Vector2i(c.x, rect.position.y + t)
				if g.in_bounds(q) and g.room[g.idx(q)] == ri and g.tissue[g.idx(q)] == 0 and not g.is_entrance(q):
					g.tissue[g.idx(q)] = Grid.T_THREAD
		elif k == 5:
			var nc: Vector2i = Vector2i(rect.end.x - 1, rect.position.y)
			g.tissue[g.idx(nc)] = Grid.T_NAMES
		k += 1


## Dawn's Drill: one shard of dawnstone, fallen from a broken drill head, lies in a corner of a far hall.
static func _decorate_drill(g, r: RandomNumberGenerator) -> void:
	if g.rooms.size() < 2:
		return
	var ri: int = r.randi_range(1, g.rooms.size() - 1)
	var rect: Rect2i = g.rooms[ri]
	g.tissue[g.idx(Vector2i(rect.position.x, rect.position.y))] = Grid.T_DAWN


## Primordial Core: a patch of starlit roots in every hall (two small ones in the Core's own hall).
static func _decorate_core(g, r: RandomNumberGenerator) -> void:
	for ri in g.rooms.size():
		var rect: Rect2i = g.rooms[ri]
		var spots := 2 if ri == g.heart_room else 1
		for k in spots:
			var c := Vector2i(r.randi_range(rect.position.x, rect.end.x - 1), r.randi_range(rect.position.y, rect.end.y - 1))
			if ri == g.heart_room:
				c = Vector2i(rect.position.x + 1, rect.position.y + 1) if k == 0 else Vector2i(rect.end.x - 2, rect.end.y - 2)
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = c + d
				if g.in_bounds(q) and g.room[g.idx(q)] == ri and g.tissue[g.idx(q)] == 0 and not g.is_entrance(q):
					g.tissue[g.idx(q)] = Grid.T_STAR


## Stable fingerprint of a generated map (determinism tests).
static func map_hash(g) -> int:
	return hash(JSON.stringify(g.to_dict(), "", true))
