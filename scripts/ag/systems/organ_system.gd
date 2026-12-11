extends Node
## Organs and living channels (GDD 4.1, TECH_SPEC AG-03).
## An organ works only while a chain of channels and organs links it to the Heart Bud.
## Organs relay the connection: an organ touching a connected organ is connected too.
## Gets `s` (SproutState) injected. Never preloads the sprout root.

const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

const RECOVER_TIME := 3.0   # seconds an organ needs to wake up after being reconnected

signal organ_changed(uid: int)
signal heart_destroyed

const Defs = preload("res://scripts/ag/data/defs.gd")
const PRIORITY_NAMES := ["Low priority", "Normal priority", "High priority"]

var relics = null   # RelicSystem (Design 4.4): Thick Moss
var s   # SproutState
var economy = null   # EconomySystem; when set, organs and channels cost resources
var genetics = null  # GeneticsSystem: line mutations on new organs, organ stats
var evolution = null # EvolutionSystem: threat log
var runes = null     # RuneSystem: the Vigil rune (Design 6.6)


func setup(state) -> void:
	s = state


# ------------------------------------------------------------------ queries

func def_of(uid: int) -> Dictionary:
	var o: Dictionary = s.organs.get(uid, {})
	return Reg.get_def(str(o.get("def", "")))


func cells_of(uid: int) -> Array:
	var o: Dictionary = s.organs.get(uid, {})
	if o.is_empty():
		return []
	return footprint_cells(str(o["def"]), Vector2i(int(o["cell"][0]), int(o["cell"][1])))


static func footprint_cells(def_id: String, at: Vector2i) -> Array:
	var out: Array = []
	for off in Reg.get_def(def_id).get("footprint", [Vector2i.ZERO]):
		out.append(at + (off as Vector2i))
	return out


func heart_uid() -> int:
	for uid in s.organs:
		if str(s.organs[uid]["def"]) == "organ.heart":
			return int(uid)
	return -1


## {"ok": bool, "reason": String (English Loc key)}
func can_place(def_id: String, at: Vector2i) -> Dictionary:
	var d := Reg.get_def(def_id)
	if d.is_empty() or Reg.kind_of(def_id) != "organ":
		return {"ok": false, "reason": "Unknown structure."}
	if def_id == "organ.heart" and heart_uid() >= 0:
		return {"ok": false, "reason": "A sprout has only one Core."}
	if (s.mods.get("closed", []) as Array).has(def_id) and s.phase != "sandbox":
		return {"ok": false, "reason": "Not opened yet."}
	var g = s.grid
	for c in footprint_cells(def_id, at):
		if not g.in_bounds(c):
			return {"ok": false, "reason": "Out of bounds."}
		if not g.is_floor(c):
			return {"ok": false, "reason": "Solid rock. Structures stand only in halls and corridors."}
		if g.organ_at(c) >= 0:
			return {"ok": false, "reason": "Another structure already stands here."}
		if g.tissue_at(c) == Grid.T_STAR:
			return {"ok": false, "reason": "Starlit roots grow here. Build beside them."}
		if g.tissue_at(c) == Grid.T_THREAD:
			return {"ok": false, "reason": "A living thread of memory runs here. Build beside it."}
		if g.tissue_at(c) == Grid.T_WATER:
			return {"ok": false, "reason": "Structures cannot stand in water."}
		if g.tissue_at(c) in [Grid.T_PUMP, Grid.T_CAPSULE, Grid.T_TERMINAL, Grid.T_PHOTO, Grid.T_EMBER, Grid.T_LETTER, Grid.T_SING, Grid.T_NOTE, Grid.T_NAMES, Grid.T_DAWN]:
			return {"ok": false, "reason": "Old EDEN machinery stands here. Build next to it."}
		if g.is_entrance(c):
			return {"ok": false, "reason": "Entrances cannot be blocked by structures."}
		if _invader_at(c):
			return {"ok": false, "reason": "An invader stands there."}
	if s.phase != "sandbox" and blocks_passage(footprint_cells(def_id, at)):
		return {"ok": false, "reason": "It would wall off a passage. Structures must leave a way through; seals close passages for a while."}
	if s.phase != "sandbox" and bool(d.get("summoner", false)) and in_core_hall(def_id, at):
		return {"ok": false, "reason": "Gates and nests cannot stand in the Core's hall. Build them in the halls the Order must cross."}
	if s.phase != "sandbox" and def_id != "organ.voss_shard" and in_core_hall(def_id, at) and core_hall_count() >= core_hall_cap():
		return {"ok": false, "reason": "The Core's hall is full. Build in the other halls: a rune channel carries the network there."}
	if d.has("requires_tissue"):   # the Deep Drill stands only on a seam of deep ore
		var on := false
		for c in footprint_cells(def_id, at):
			on = on or g.tissue_at(c) == int(d["requires_tissue"])
		if not on:
			return {"ok": false, "reason": "A Deep Drill stands only on a seam of deep ore. Seams lie in the far halls: look for them on the floor plan."}
	return _afford(d.get("cost", {}))


func _unit_cell(u: Dictionary) -> Vector2i:
	return Vector2i(roundi(float(u["pos"][0])), roundi(float(u["pos"][1])))


func _invader_at(c: Vector2i) -> bool:
	for uid in s.units:
		var u: Dictionary = s.units[uid]
		if str(u["team"]) != "abyss" and _unit_cell(u) == c:
			return true
	return false


## Own creatures step aside when a structure grows where they stand (never left inside a wall).
func _push_aside(cells: Array) -> void:
	var keys: Array = s.units.keys()
	keys.sort()
	for uid in keys:
		var u: Dictionary = s.units[uid]
		var c := _unit_cell(u)
		if not cells.has(c):
			continue
		var best := c
		var queue: Array = [c]
		var seen := {c: true}
		while not queue.is_empty():
			var q: Vector2i = queue.pop_front()
			if s.grid.walkable(q):
				best = q
				break
			for n in s.grid.neighbors(q):
				if not seen.has(n) and s.grid.is_floor(n):
					seen[n] = true
					queue.append(n)
		u["pos"] = [float(best.x), float(best.y)]
		u["path"] = []


func _afford(cost: Dictionary) -> Dictionary:
	if economy != null:
		var m: String = economy.missing(cost)
		if m != "":
			return {"ok": false, "reason": "Not enough %s.", "arg": str(Reg.get_def(m).get("name", m))}
	return {"ok": true, "reason": ""}


func can_lay_channel(c: Vector2i) -> Dictionary:
	var g = s.grid
	if not g.is_floor(c):
		return {"ok": false, "reason": "Rune channels run only along the floor."}
	if g.organ_at(c) >= 0:
		return {"ok": false, "reason": "A structure is already here."}
	if g.has_channel(c):
		return {"ok": false, "reason": "There is already a channel here."}
	if g.is_entrance(c):
		return {"ok": false, "reason": "Entrances cannot be blocked by structures."}
	return _afford(Defs.ECONOMY["channel_cost"])


## True when structures on `cells` would cut the walkable floor around them in two (a corridor or a doorway
## sealed shut). Only cells in narrow spots are checked; the search around is bounded, a long way round counts
## as a way round.
func blocks_passage(cells: Array) -> bool:
	var g = s.grid
	var block := {}
	for c in cells:
		block[c] = true
	var around: Array = []
	var narrow := false
	for c in cells:
		var open_n := 0
		for n in g.neighbors(c):
			if not block.has(n) and g.walkable(n):
				open_n += 1
				if not around.has(n):
					around.append(n)
		var ns: bool = g.walkable(c + Vector2i(0, -1)) and g.walkable(c + Vector2i(0, 1))
		var ew: bool = g.walkable(c + Vector2i(-1, 0)) and g.walkable(c + Vector2i(1, 0))
		var wall_ns: bool = not g.is_floor(c + Vector2i(0, -1)) or not g.is_floor(c + Vector2i(0, 1))
		var wall_ew: bool = not g.is_floor(c + Vector2i(-1, 0)) or not g.is_floor(c + Vector2i(1, 0))
		if (ns and wall_ew) or (ew and wall_ns) or open_n <= 2:
			narrow = true
	if not narrow or around.size() < 2:
		return false
	# can every open neighbour reach the first one without crossing the new structure?
	var seen := {around[0]: true}
	var queue: Array = [around[0]]
	var left := around.size() - 1
	var steps := 0
	while not queue.is_empty() and steps < 600:
		var cur: Vector2i = queue.pop_front()
		steps += 1
		for n in g.neighbors(cur):
			if seen.has(n) or block.has(n) or not g.walkable(n):
				continue
			seen[n] = true
			if around.has(n):
				left -= 1
				if left <= 0:
					return false
			queue.append(n)
	return queue.is_empty() and left > 0


## Design 5.3: the Core's hall has room for only a few structures, so the dungeon around it gets used.
func core_hall_cap() -> int:
	return int(Defs.ECONOMY["core_hall_cap"])


func in_core_hall(def_id: String, at: Vector2i) -> bool:
	var g = s.grid
	for c in footprint_cells(def_id, at):
		if g.in_bounds(c) and g.room[g.idx(c)] == g.heart_room:
			return true
	return false


## Structures (other than the Core and story stones) standing in the Core's hall.
func core_hall_count() -> int:
	var g = s.grid
	var n := 0
	for uid in s.organs:
		var def_id := str(s.organs[uid]["def"])
		if def_id == "organ.heart" or def_id == "organ.voss_shard":
			continue
		for c in cells_of(int(uid)):
			if g.room[g.idx(c)] == g.heart_room:
				n += 1
				break
	return n


## Design 5.2: strengthening a structure with deep ore (levels 1..3). {"ok", "cost", "reason"}.
func can_upgrade(uid: int) -> Dictionary:
	if not s.organs.has(uid):
		return {"ok": false, "cost": {}, "reason": "none"}
	var lv: int = int(s.organs[uid].get("level", 1))
	if lv >= 3:
		return {"ok": false, "cost": {}, "reason": "max"}
	var cost: Dictionary = Defs.ORE["upgrade"][lv]
	if not economy.can_afford(cost):
		return {"ok": false, "cost": cost, "reason": "cost"}
	return {"ok": true, "cost": cost, "reason": ""}


func upgrade(uid: int) -> bool:
	var chk := can_upgrade(uid)
	if not bool(chk["ok"]):
		return false
	for r in chk["cost"]:
		economy.apply(str(r), -float(chk["cost"][r]), "Strengthening")
	var o: Dictionary = s.organs[uid]
	var lv: int = int(o.get("level", 1)) + 1
	var hp_k: float = float(Defs.ORE["level_hp"][lv - 1]) / float(Defs.ORE["level_hp"][lv - 2])
	o["level"] = lv
	o["max_hp"] = float(o["max_hp"]) * hp_k
	o["hp"] = float(o["hp"]) * hp_k
	s.fx.emit("organ_upgraded", uid, float(lv))
	return true


## Building clarity (owner feedback 30.11: "built it here and it works, built it there and it doesn't"):
## would a structure at `at` join the Core's network? {"joined": bool, "route": channel cells it still needs,
## "reachable": false when no floor path leads to the network}.
func join_info(def_id: String, at: Vector2i) -> Dictionary:
	var d := Reg.get_def(def_id)
	if not bool(d.get("needs_channel", true)):
		return {"joined": true, "route": [], "reachable": true}
	var cells: Array = footprint_cells(def_id, at)
	for c in cells:
		for n in s.grid.neighbors(c):
			if s.network.has(n):
				return {"joined": true, "route": [], "reachable": true}
	var best: Array = []
	var found := false
	for c in cells:
		var r: Array = channel_route(c)
		found = found or not r.is_empty()
		var trimmed: Array = []
		for p in r:
			if not cells.has(p) and not s.grid.has_channel(p):
				trimmed.append(p)
		if not trimmed.is_empty() and (best.is_empty() or trimmed.size() < best.size()):
			best = trimmed
	return {"joined": false, "route": best, "reachable": found}


## Total price of the channel cells in a route.
func route_cost(route: Array) -> Dictionary:
	var cost := {}
	for res in Defs.ECONOMY["channel_cost"]:
		cost[res] = float(Defs.ECONOMY["channel_cost"][res]) * route.size()
	return cost


## Price of a joined placement, including the floor cells that need new channels.
func joined_cost(def_id: String, route: Array) -> Dictionary:
	var total: Dictionary = Reg.get_def(def_id).get("cost", {}).duplicate()
	var link := route_cost(route)
	for r in link:
		total[r] = float(total.get(r, 0.0)) + float(link[r])
	return total


func can_place_joined(def_id: String, at: Vector2i) -> Dictionary:
	var place_check := can_place(def_id, at)
	if not place_check["ok"]:
		return place_check
	var info := join_info(def_id, at)
	if not info["reachable"]:
		return {"ok": false, "reason": "No floor path leads to the Core's network from here: the structure would stand asleep."}
	var route: Array = info["route"]
	var price_check := _afford(joined_cost(def_id, route))
	if not price_check["ok"]:
		return price_check
	# All route cells are outside the future footprint. Validate them before either
	# the structure or any channel is bought.
	for cell in route:
		var link_check := can_lay_channel(cell)
		if not link_check["ok"]:
			return link_check
	return {"ok": true, "route": route}


## Build and connect in one action. Unpowered placement is not an implicit fallback.
func place_joined(def_id: String, at: Vector2i) -> int:
	var quote := can_place_joined(def_id, at)
	if not quote["ok"]:
		return -1
	var uid := place(def_id, at)
	if uid < 0:
		return -1
	for cell in quote["route"]:
		lay_channel(cell)
	return uid


## Carves the shortest channel from a structure that stands apart to the network.
func join_structure(uid: int) -> bool:
	if not s.organs.has(uid) or bool(s.organs[uid]["connected"]):
		return false
	var best: Array = []
	for c in cells_of(uid):
		var r: Array = channel_route(c)
		var trimmed: Array = []
		for p in r:
			if s.grid.organ_at(p) < 0 and not s.grid.has_channel(p):
				trimmed.append(p)
		if not trimmed.is_empty() and (best.is_empty() or trimmed.size() < best.size()):
			best = trimmed
	if best.is_empty():
		return false
	for p in best:
		if not lay_channel(p):
			return false
	return true


## Sleep gift "Stone Memory": structures grow tougher (stored in gift_hp so genetics keeps it).
func apply_gift_hp(uid: int) -> void:
	var pct := int(s.mods.get("structure_hp_pct", 0))
	if pct <= 0 or not s.organs.has(uid) or s.organs[uid].has("stone_memory"):
		return
	var o: Dictionary = s.organs[uid]
	var mult := 1.0 + float(pct) / 100.0
	o["stone_memory"] = true
	o["gift_hp"] = float(o.get("gift_hp", 1.0)) * mult
	o["max_hp"] = float(o["max_hp"]) * mult
	o["hp"] = float(o["hp"]) * mult


func state_of(uid: int) -> String:
	return str(s.organs.get(uid, {}).get("state", "destroyed"))


# ------------------------------------------------------------------ changes

## Returns the new uid, or -1 when the spot is not allowed.
func place(def_id: String, at: Vector2i) -> int:
	if not can_place(def_id, at)["ok"]:
		return -1
	var d := Reg.get_def(def_id)
	if economy != null and not economy.pay(d.get("cost", {}), "Construction"):
		return -1
	var uid: int = s.next_uid
	s.next_uid += 1
	var hp := float(d.get("hp", 100))
	s.organs[uid] = {
		"uid": uid, "def": def_id, "cell": [at.x, at.y], "hp": hp, "max_hp": hp,
		"state": "normal", "connected": false, "recover": 0.0, "mutations": [],
		"priority": 1, "dormant": false, "asleep": false, "runes": [],
	}
	apply_gift_hp(uid)
	if relics != null:
		relics.structure_bonus(uid)
	for c in footprint_cells(def_id, at):
		var i: int = s.grid.idx(c)
		s.grid.organ[i] = uid
		s.grid.channel[i] = 0   # the organ itself carries the signal now
	_push_aside(footprint_cells(def_id, at))
	s.grid_version += 1
	if genetics != null:
		genetics.on_organ_placed(uid)
	recompute(true)
	s.count("organs_built")
	s.fx.emit("organ_grow", uid, 0.0)
	return uid


func lay_channel(c: Vector2i) -> bool:
	if not can_lay_channel(c)["ok"]:
		return false
	if economy != null and not economy.pay(Defs.ECONOMY["channel_cost"], "Channels"):
		return false
	s.grid.channel[s.grid.idx(c)] = 1
	recompute()
	s.fx.emit("channel_grow", c, 0.0)
	return true


## Cuts a channel cell (player removal or enemy action).
func cut_channel(c: Vector2i) -> bool:
	if not s.grid.has_channel(c):
		return false
	s.grid.channel[s.grid.idx(c)] = 0
	recompute()
	s.fx.emit("channel_cut", c, 0.0)
	return true


## Applies damage with resistances and weaknesses. Returns the damage actually dealt.
func damage(uid: int, amount: float, kind: String = "physical", attacker_def: String = "") -> float:
	if not s.organs.has(uid):
		return 0.0
	var d := def_of(uid)
	var o: Dictionary = s.organs[uid]
	var mult := 1.0 - float((d.get("resist", {}) as Dictionary).get(kind, 0.0)) \
		- float((o.get("resist", {}) as Dictionary).get(kind, 0.0)) + float((d.get("weak", {}) as Dictionary).get(kind, 0.0))
	if runes != null and runes.craft_level(uid, "rune.vigil") > 0:
		mult *= 0.75   # Design 6.6: Vigil
	var dealt := maxf(0.0, amount * maxf(0.0, mult))
	if evolution != null:
		evolution.record(kind, dealt, attacker_def, str(o["def"]))
	var note := ""
	if mult < 1.0:
		note = kind + " resisted"
	elif mult > 1.0:
		note = kind + " weakness"
	o["last_hit"] = {"by": attacker_def, "reason": note, "kind": kind}
	if str(o["def"]) == "organ.heart":
		var lost_hp := minf(dealt, float(o["hp"]))
		var source := attacker_def if not attacker_def.is_empty() else "unknown"
		s.note_wave("core_hits", source, lost_hp)
		if mult > 1.0:
			s.note_wave("core_weakness", kind, lost_hp)
	o["hp"] = maxf(0.0, float(o["hp"]) - dealt)
	_bus("organ_damaged", [uid, dealt, kind])
	s.alerts[uid] = float(Defs.AI["alert_time"])
	s.fx.emit("organ_hit", uid, dealt)
	if float(o["hp"]) <= 0.0:
		destroy(uid)
	else:
		refresh(uid)
	return dealt


func heal(uid: int, amount: float) -> void:
	if not s.organs.has(uid):
		return
	var o: Dictionary = s.organs[uid]
	o["hp"] = minf(float(o["max_hp"]), float(o["hp"]) + amount * float(o.get("heal_mult", 1.0)))
	refresh(uid)


func destroy(uid: int) -> void:
	if not s.organs.has(uid):
		return
	_release_runes(uid)
	var is_heart := str(s.organs[uid]["def"]) == "organ.heart"
	var lh: Dictionary = s.organs[uid].get("last_hit", {})
	s.log_death({"victim": str(s.organs[uid]["def"]), "team": "organ", "by": str(lh.get("by", "")),
		"reason": str(lh.get("reason", "")), "kind": str(lh.get("kind", ""))})
	for c in cells_of(uid):
		var i: int = s.grid.idx(c)
		s.grid.organ[i] = -1
		s.grid.scar[i] = 1.0
	s.grid_version += 1
	s.organs.erase(uid)
	_bus("organ_state_changed", [uid, "destroyed"])
	s.fx.emit("organ_destroyed", uid, 0.0)
	organ_changed.emit(uid)
	if is_heart:
		s.lost = true
		heart_destroyed.emit()
	recompute()


## Player takes an organ back into the body: part of its cost returns, no scar is left.
func reabsorb(uid: int) -> bool:
	if not s.organs.has(uid) or str(s.organs[uid]["def"]) == "organ.heart":
		return false
	var cost: Dictionary = def_of(uid).get("cost", {})
	_release_runes(uid)
	for c in cells_of(uid):
		s.grid.organ[s.grid.idx(c)] = -1
	s.grid_version += 1
	s.organs.erase(uid)
	if economy != null:
		var keys: Array = cost.keys()
		keys.sort()
		for r in keys:
			economy.apply(str(r), float(cost[r]) * float(Defs.ECONOMY["reabsorb_refund"]), "Dismantled structures")
	_bus("organ_state_changed", [uid, "destroyed"])
	s.fx.emit("organ_reabsorb", uid, 0.0)
	organ_changed.emit(uid)
	recompute()
	return true


## Runes of a structure that falls or is dismantled go back to the inventory.
func _release_runes(uid: int) -> void:
	for rid in s.organs[uid].get("runes", []):
		if s.runes.has(rid):
			s.runes[rid]["host"] = -1
			s.runes[rid]["active"] = true
	s.organs[uid]["runes"] = []


## Manual sleep: the organ stops working and stops costing upkeep.
func set_dormant(uid: int, on: bool) -> void:
	if not s.organs.has(uid) or str(s.organs[uid]["def"]) == "organ.heart":
		return
	s.organs[uid]["dormant"] = on
	refresh(uid)


func cycle_priority(uid: int) -> int:
	if not s.organs.has(uid):
		return 1
	var p := (int(s.organs[uid].get("priority", 1)) + 1) % 3
	s.organs[uid]["priority"] = p
	return p


func tick(delta: float) -> void:
	for uid in s.organs:
		var o: Dictionary = s.organs[uid]
		if float(o.get("regen", 0.0)) > 0.0 and float(o["hp"]) < float(o["max_hp"]):
			heal(int(uid), float(o["regen"]) * float(o["max_hp"]) * delta)
		if runes != null and float(o["hp"]) < float(o["max_hp"]):
			var vg: float = runes.craft_value(int(uid), "rune.vigil")
			if vg > 0.0:
				heal(int(uid), vg * delta)
		if float(o["recover"]) > 0.0:
			o["recover"] = maxf(0.0, float(o["recover"]) - delta)
			if float(o["recover"]) == 0.0:
				refresh(int(uid))


## Shortest route of free floor cells from `from` to the nearest cell next to the network.
## Used by "auto-route" (Shift+click) and by tests. Empty when unreachable.
func channel_route(from: Vector2i) -> Array:
	var g = s.grid
	if s.network.has(from):
		return []
	var prev := {from: from}
	var queue: Array = [from]
	var goal := Vector2i(-1, -1)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var touches := false
		for n in g.neighbors(c):
			if s.network.has(n):
				touches = true
		if touches:
			goal = c
			break
		for n in g.neighbors(c):
			if not prev.has(n) and g.is_floor(n) and g.organ_at(n) < 0 and not g.is_entrance(n):
				prev[n] = c
				queue.append(n)
	if goal.x < 0:
		return []
	var path: Array = []
	var c: Vector2i = goal
	while true:
		path.push_front(c)
		if c == from:
			break
		c = prev[c]
	return path


# ------------------------------------------------------------------ connectivity

## Flood from the Heart through channels and organs; updates every organ's "connected" flag.
## `fresh` organs that connect immediately (just placed) skip the wake-up delay.
func recompute(fresh: bool = false) -> void:
	var g = s.grid
	var reached := {}
	var hu := heart_uid()
	var queue: Array = []
	if hu >= 0:
		for c in cells_of(hu):
			reached[c] = true
			queue.append(c)
	var linked := {}
	if hu >= 0:
		linked[hu] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for n in g.neighbors(c):
			if reached.has(n):
				continue
			var ou: int = g.organ_at(n)
			if ou >= 0:
				linked[ou] = true
				for oc in cells_of(ou):
					if not reached.has(oc):
						reached[oc] = true
						queue.append(oc)
			elif g.has_channel(n):
				reached[n] = true
				queue.append(n)
	s.network = reached
	for uid in s.organs:
		var o: Dictionary = s.organs[uid]
		var d := Reg.get_def(str(o["def"]))
		var now: bool = linked.has(uid) or not bool(d.get("needs_channel", true))
		var was: bool = bool(o["connected"])
		if now != was:
			o["connected"] = now
			if now and not fresh:
				o["recover"] = RECOVER_TIME
			refresh(int(uid))
		elif fresh and str(o["state"]) == "normal" and not now:
			refresh(int(uid))


func refresh(uid: int) -> void:
	var o: Dictionary = s.organs[uid]
	var st := "normal"
	var ratio := float(o["hp"]) / maxf(1.0, float(o["max_hp"]))
	if not bool(o["connected"]):
		st = "disabled"
	elif bool(o.get("dormant", false)):
		st = "dormant"
	elif bool(o.get("asleep", false)):
		st = "asleep"
	elif float(o["recover"]) > 0.0:
		st = "recovering"
	elif ratio < 0.25:
		st = "critical"
	elif ratio < 0.6:
		st = "damaged"
	if st != str(o["state"]):
		o["state"] = st
		_bus("organ_state_changed", [uid, st])
		organ_changed.emit(uid)


func _bus(sig: String, args: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var bus = tree.root.get_node_or_null("Bus") if tree else null
	if bus:
		bus.callv("emit_signal", [sig] + args)


## Design 5.12: at the start of a wave every working Ancient Symbiont feeds on one structure touching it.
func symbiont_bite() -> void:
	for uid in s.organs.keys():
		var sy: Dictionary = def_of(int(uid)).get("symbiont", {})
		if sy.is_empty() or economy == null or not economy.is_working(int(uid)):
			continue
		var prey: Array = []
		for n in economy.neighbours(int(uid)):
			if str(s.organs[n]["def"]) != "organ.heart" and def_of(n).get("symbiont", {}).is_empty():
				prey.append(n)
		if prey.is_empty():
			continue
		prey.sort()
		var n: int = prey[s.rng.get_rng("events").randi_range(0, prey.size() - 1)]
		var o: Dictionary = s.organs[n]
		var bite := float(o["max_hp"]) * float(sy["bite"])
		o["hp"] = maxf(1.0, float(o["hp"]) - bite)
		o["last_hit"] = {"by": "organ.symbiont", "reason": "fed the Ancient Symbiont", "kind": "magic"}
		s.fx.emit("symbiont_bite", n, bite)
		refresh(n)

