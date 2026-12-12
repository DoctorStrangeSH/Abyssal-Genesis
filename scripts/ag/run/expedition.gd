extends RefCounted
## Versioned expedition. Only explicit permanent data may cross the Rift.
const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const MapGen = preload("res://scripts/ag/systems/map_gen.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Creatures = preload("res://scripts/ag/systems/creature_system.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

const ROUTE := ["biome.catacombs", "biome.mines"]
const ACT_III := ["biome.labs", "biome.ash"]
const UNIT_FIELDS := ["wolf_rank", "chime_name", "chime_power", "chime_hits", "level", "xp", "kills", "evolution", "quirks", "items", "traits", "mutations", "defects",
	"bonus_hp", "bonus_atk", "gorge", "damage", "hybrid", "hybrid_of", "wades", "fireproof", "shock_stun", "cleave", "reach"]
const CARGO := {"resource.biomass": 55.0, "resource.ore": 25.0, "resource.genome": 25.0}

static func new_state(seed_value: int) -> Dictionary:
	return {"version": 1, "seed": seed_value, "act": 0, "landing": -1}

static func destinations(s) -> Array:
	if int(s.expedition.get("version", 0)) != 1 or s.phase != "won" or s.lost:
		return []
	var act := int(s.expedition.get("act", -1))
	if act == 0 and s.biome_id == ROUTE[0]:
		return [ROUTE[1]]
	if act == 1 and s.biome_id == ROUTE[1]:
		return ACT_III.duplicate()
	return []


static func can_cross(s) -> bool:
	return not destinations(s).is_empty()


static func room_options(sp) -> Dictionary:
	var counts := {}
	for uid in sp.state.organs:
		if int(uid) == sp.organs.heart_uid():
			continue
		var ri := room_of(sp, int(uid))
		if ri >= 0:
			counts[ri] = int(counts.get(ri, 0)) + 1
	return counts

## Old saves and a first visit have no hall choice. An explicit Core-only choice or an invalid
## saved hall should never silently start towing a different building.
static func pending_hall(sp) -> int:
	var options := room_options(sp)
	if not sp.state.expedition.has("rift_hall"):
		var sorted := options.keys()
		sorted.sort()
		return int(sorted[0]) if not sorted.is_empty() else -1
	var stored = sp.state.expedition["rift_hall"]
	if stored is not int and stored is not float:
		return -1
	var hall := int(stored)
	return hall if options.has(hall) else -1


static func pending_cargo(s) -> String:
	var cargo := str(s.expedition.get("rift_cargo", "resource.biomass"))
	return cargo if CARGO.has(cargo) else "resource.biomass"


static func room_of(sp, uid: int) -> int:
	var first := -1
	for c in sp.organs.cells_of(uid):
		var r: int = sp.state.grid.room[sp.state.grid.idx(c)]
		if first < 0:
			first = r
		if r < 0 or r != first:
			return -1
	return first

static func _copy(value):
	return value.duplicate(true) if value is Dictionary or value is Array else value

static func _structure(sp, uid: int, relative: Vector2i) -> Dictionary:
	var o: Dictionary = sp.state.organs[uid]
	var stones: Array = []
	for id in o.get("runes", []):
		if sp.state.runes.has(int(id)):
			stones.append(sp.state.runes[int(id)].duplicate(true))
	var out := {"def": o["def"], "source_uid": uid, "offset": relative, "level": int(o.get("level", 1)),
		"hp": float(o["hp"]), "max_hp": float(o["max_hp"]), "priority": int(o["priority"]),
		"mutations": _copy(o.get("mutations", [])), "dormant": bool(o.get("dormant", false)),
		"runes": stones}
	# Orders have already been paid. Tie them to this building, not to the
	# species roster or the free replacement Gate.
	if bool(Reg.get_def(str(o["def"])).get("summoner", false)):
		var data: Dictionary = sp.state.breeding.get(uid, {})
		var queue = data.get("queue", [])
		if queue is Array and not queue.is_empty():
			var valid := _summoning_orders(queue, str(o["def"]))
			if not valid.is_empty():
				var progress: float = sp.creatures.breed_progress(uid) if valid[0] == queue[0] else 0.0
				out["breeding"] = {"queue": valid, "fraction": progress}
				if valid == queue and data.get("paid") is Array and data.paid.size() == valid.size():
					out.breeding.paid = data.paid.duplicate(true)
	return out

static func _summoning_orders(entries: Array, host: String) -> Array:
	var orders := []
	for id in entries:
		if id is not String:
			continue
		if Reg.get_def(id).has("breed") and Creatures.summons_here(host, id):
			orders.append(id)
	return orders

## Only reward-bearing stats cross acts. The active act keeps its own counters
## for objectives and boss logic; preparing or previewing a Rift never mutates them.
static func progress_stats(s) -> Dictionary:
	var before: Dictionary = s.expedition.get("previous_stats", {})
	var totals := {}
	for key in ["waves_cleared", "tasks_done", "bosses_slain"]:
		totals[key] = maxi(0, int(before.get(key, 0))) + maxi(0, int(s.stats.get(key, 0)))
	return totals


static func manifest(sp, hall: int, cargo: String) -> Dictionary:
	if not can_cross(sp.state) or (hall != -1 and not room_options(sp).has(hall)) or not CARGO.has(cargo):
		return {}
	var s = sp.state
	var buildings: Array = []
	var room := Rect2i()
	if hall >= 0:
		room = s.grid.rooms[hall]
	for uid in s.organs:
		if int(uid) == sp.organs.heart_uid() or hall < 0 or room_of(sp, int(uid)) != hall:
			continue
		buildings.append(_structure(sp, int(uid), Vector2i(sp.organs.cells_of(int(uid))[0]) - room.position))
	var people: Array = []
	for uid in s.units:
		var u: Dictionary = s.units[uid]
		# Charm changes current team, never the creature's allegiance.
		if str(u.get("orig_team", u.get("team", ""))) != "abyss" or float(u["hp"]) <= 0.0:
			continue
		var person := {"uid": int(uid), "def": u["def"], "birth_structure": int(u.get("gate", -1)),
			"health": float(u["hp"]) / maxf(float(u["max_hp"]), 1.0)}
		for key in UNIT_FIELDS:
			if u.has(key):
				person[key] = _copy(u[key])
		people.append(person)
	var bag: Array = []
	for id in sp.runes.free_runes():
		bag.append(s.runes[id].duplicate(true))
	var res := {"kind": cargo, "amount": minf(float(s.resources.get(cargo, 0.0)), float(CARGO[cargo]))}
	return {"expedition": s.expedition.duplicate(true), "uid_floor": int(s.next_uid),
		"campaign": Campaign.from_dict(sp.campaign.to_dict()), "hall": hall, "size": room.size,
		"core": _structure(sp, sp.organs.heart_uid(), Vector2i.ZERO), "organs": buildings, "units": people,
		"items": s.items.duplicate(), "runes": bag, "relics": s.relics.duplicate(), "book": s.book.duplicate(),
		"strains": s.strains.duplicate(true), "branches": s.branches.duplicate(), "recipes": s.recipes.duplicate(),
		"kills": s.line_kills.duplicate(), "cargo": res, "elapsed": float(s.live_seconds),
		"zero_dead": bool(s.zero_dead), "previous_stats": progress_stats(s)}

## Generate a true new map, reserving overflow space for the transplanted structure layout.
## All original biome rooms, resource tiles, hazards and entrances remain intact.
static func attach_annex(grid, extent: Vector2i) -> Dictionary:
	if extent.x < 1:
		return {}
	var occupied := {}
	for i in grid.rooms.size():
		var rect: Rect2i = grid.rooms[i]
		var slot := Vector2i(rect.position.x / MapGen.SLOT.x, rect.position.y / MapGen.SLOT.y)
		occupied[slot] = i
	var best: Dictionary = {}
	var distance := 999
	var hc: Vector2i = grid.room_center(grid.heart_room)
	for y in range(MapGen.ROWS):
		for x in range(MapGen.COLS):
			var slot := Vector2i(x, y)
			if occupied.has(slot):
				continue
			for dir in Grid.DIRS:
				var entry := slot + dir
				if not occupied.has(entry):
					continue
				var center := slot * MapGen.SLOT + Vector2i(5, 5)
				var d := absi(center.x - hc.x) + absi(center.y - hc.y)
				if d < distance:
					distance = d
					best = {"slot": slot, "neighbour": occupied[entry], "edge": dir}
	if best.is_empty():
		return {}
	var origin: Vector2i = best["slot"] * MapGen.SLOT + Vector2i(1, 1)
	var size := Vector2i(9, 8)
	var id: int = grid.rooms.size()
	var room := Rect2i(origin, size)
	grid.rooms.append(room)
	grid.room_kind.append("plain")
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var c := Vector2i(x, y)
			# Keep already generated shaft tiles unowned.
			if not grid.is_floor(c):
				MapGen._carve(grid, c, id)
	var from := origin + Vector2i(4, 4)
	var toward: Vector2i = grid.room_center(int(best["neighbour"]))
	var dir: Vector2i = best["edge"]
	# The procedural generator uses the slot median for its doors.
	var lateral := Vector2i(dir.y, dir.x)
	var steps := absi(toward.x - from.x) if dir.x != 0 else absi(toward.y - from.y)
	for n in range(steps + 1):
		for k in [-1, 0, 1]:
			MapGen._carve(grid, from + dir * n + lateral * k)
	return {"hall": id, "origin": origin + (size - extent) / 2}

static func _apply_structure(sp, uid: int, src: Dictionary) -> void:
	var o: Dictionary = sp.state.organs[uid]
	for k in ["level", "hp", "max_hp", "priority", "mutations", "dormant"]:
		o[k] = _copy(src[k])
	for data in src["runes"]:
		var id: int = sp.runes.add_rune(str(data["rune"]), int(data["level"]))
		if id >= 0 and not sp.runes.socket(id, uid):
			# Fail closed into the rune bag if a later definition changes slot compatibility.
			continue

static func restore(sp, draft: Dictionary, annex: Dictionary) -> bool:
	var s = sp.state
	var core: int = sp.organs.heart_uid()
	s.next_uid = maxi(int(draft["uid_floor"]), int(s.next_uid))
	s.book = draft["book"].duplicate()
	s.recipes = draft["recipes"].duplicate()
	s.items = draft["items"].duplicate()
	s.relics = draft["relics"].duplicate()
	s.strains = draft["strains"].duplicate(true)
	s.branches = draft["branches"].duplicate()
	s.line_kills = draft["kills"].duplicate()
	s.zero_dead = bool(draft["zero_dead"])
	s.live_seconds = maxf(0.0, float(draft["elapsed"]))
	# Retain durable counters, but events/plans/hazards belong to a single act.
	s.expedition["previous_stats"] = draft["previous_stats"].duplicate(true)
	_apply_structure(sp, core, draft["core"])
	var birth_structures := {}
	var pending_breeding := {}
	for src in draft["organs"]:
		if annex.is_empty():
			return false
		var at: Vector2i = annex["origin"] + src["offset"]
		var def_id := str(src["def"])
		if def_id == "organ.ore_drill":
			# The machine travels; the old exhausted seam does not. This pocket is finite and small.
			s.grid.tissue[s.grid.idx(at)] = Grid.T_ORE
			s.ore_left["%d,%d" % [at.x, at.y]] = float(Defs.ORE["stock"]) * 0.25
		var before: Dictionary = s.resources.duplicate()
		for r in Reg.get_def(def_id).get("cost", {}):
			s.resources[r] = maxf(float(s.resources.get(r, 0.0)), float(Reg.get_def(def_id)["cost"][r]))
		var ledger: Dictionary = s.ledger.duplicate(true)
		var uid: int = sp.organs.place(def_id, at)
		s.resources = before
		s.ledger = ledger
		if uid < 0:
			return false
		_apply_structure(sp, uid, src)
		var old_id := int(src.get("source_uid", -1))
		if old_id >= 0 and bool(Reg.get_def(def_id).get("summoner", false)):
			birth_structures[old_id] = uid
			var paid = src.get("breeding", {})
			if paid is Dictionary and not paid.is_empty():
				pending_breeding[uid] = paid
	# Join the laid-out machines with fresh tendrils, not the old dungeon's network.
	for uid in s.organs:
		if int(uid) == core:
			continue
		for c in sp.organs.channel_route(sp.organs.cells_of(int(uid))[0]):
			if s.grid.organ_at(c) < 0:
				s.grid.channel[s.grid.idx(c)] = 1
		sp.organs.recompute(true)
	# Rebase the displayed completion on this act's duration after reconnecting
	# machines. A lost Furnace cannot erase work; a ready blocked brood stays ready.
	for uid in pending_breeding:
		var paid: Dictionary = pending_breeding[uid]
		var queue = paid.get("queue", [])
		if queue is not Array:
			continue
		var orders := _summoning_orders(queue, str(s.organs[uid]["def"]))
		if orders.is_empty():
			continue
		var fraction := float(paid.get("fraction", 0.0)) if orders[0] == queue[0] else 0.0
		fraction = clampf(fraction, 0.0, 1.0) if is_finite(fraction) else 0.0
		s.breeding[uid] = {"queue": orders, "progress": fraction * sp.creatures.breed_time(orders[0])}
		if orders == queue and paid.get("paid") is Array and paid.paid.size() == orders.size():
			s.breeding[uid].paid = paid.paid.duplicate(true)
	for data in draft["runes"]:
		sp.runes.add_rune(str(data["rune"]), int(data["level"]))
	var landing: int = int(annex.get("hall", s.grid.heart_room))
	var rect: Rect2i = s.grid.rooms[landing]
	var places: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := Vector2i(x, y)
			if s.grid.walkable(c):
				places.append(c)
	if places.is_empty():
		return false
	# Keep old unit identities, rebuild transient fields and paths; no birth roll or summon event.
	for i in draft["units"].size():
		var p: Dictionary = draft["units"][i]
		var uid: int = sp.creatures._new_unit(str(p["def"]), "abyss", places[i % places.size()], Reg.get_def(str(p["def"])))
		var u: Dictionary = s.units[uid]
		s.units.erase(uid)
		u["uid"] = int(p["uid"])
		for key in UNIT_FIELDS:
			if p.has(key):
				u[key] = _copy(p[key])
		# Only the same transported Gate/nest restores its remote aura; never bind to a reused ID.
		u["gate"] = int(birth_structures.get(int(p.get("birth_structure", -1)), -1))
		sp.genetics.recompute_unit(u)
		u["hp"] = clampf(float(u["max_hp"]) * float(p["health"]), 1.0, float(u["max_hp"]))
		s.units[u["uid"]] = u
	var cargo: Dictionary = draft["cargo"]
	sp.economy.apply(str(cargo["kind"]), float(cargo["amount"]), "Rift cargo")
	s.expedition["landing"] = landing
	s.expedition["annex_room"] = int(annex.get("hall", -1))
	# Real installed footprint, not the larger receiving chamber. Store it for
	# the cinematic and the in-game stone joint, including after a reload.
	if not annex.is_empty():
		s.expedition["annex_footprint"] = Rect2i(annex["origin"], draft["size"])
	s.stats["organs_built"] = 0
	return true

static func prepare_leg(sp, hall: int, cargo: String, destination: String = ""):
	var draft := manifest(sp, hall, cargo)
	if draft.is_empty():
		return null
	var options := destinations(sp.state)
	if options.size() == 1 and destination.is_empty():
		destination = str(options[0])
	if not options.has(destination):
		return null
	draft["destination"] = destination
	var next = load("res://scripts/ag/run/sprout.gd").new()
	var salt: int = {"biome.mines": 0x4ab79d, "biome.labs": 0x37a11b, "biome.ash": 0x73c2ef}[destination]
	var seed_value := int(draft["expedition"]["seed"]) ^ salt
	next.start_rift_arrival(seed_value, draft)
	if next.state == null or not bool(next.state.expedition.get("ready", false)):
		next.free()
		return null
	var result = next.state
	next.free()
	return result
