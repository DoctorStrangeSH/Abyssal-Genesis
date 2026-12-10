extends Node
## Flooded Mines rule (Narrative Bible 9: "water conducts current, routes flood"). Water is the T_WATER tissue.
## - Between waves the water spreads from the flooded halls (the plan is drawn in preparation and happens
##   when the wave starts). Structures, channels, seals and EDEN machinery dam it: you choose what floods.
## - Water slows everyone who wades (not the Protocol's Wardens, not Soul Wisps).
## - Protocol pumps (T_PUMP) send current through their connected water every few seconds of a wave
##   (telegraphed): everyone in that water is shocked and stunned. A pump next to one of your working
##   structures is seized: its current strikes only invaders, and harder.
## - Lightning runes arc through water to other invaders standing in the same water.
## Randomness: "events" stream, only in a biome with rule "water".

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var organs
var creatures
var _mine := {}   # pump cell -> seized last tick (for the "pump_seized" event)


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "water"


func k(key: String) -> float:
	return float(Defs.WATER[key])


func in_water(c: Vector2i) -> bool:
	var g = s.grid
	return g.in_bounds(c) and g.is_floor(c) and g.tissue_at(c) == Grid.T_WATER


func wades(u: Dictionary) -> bool:
	var d := Reg.get_def(str(u["def"]))
	return bool(d.get("wades", false)) or bool(u.get("wades", false)) or str(u["def"]) == "species.lymphatic"


## Movement multiplier for a unit standing at its cell (creature_system reads it every step).
func speed_mult(u: Dictionary) -> float:
	if not active() or wades(u) or not in_water(creatures.cell_of(u)):
		return 1.0
	return k("slow")


func pumps() -> Array:
	var out: Array = []
	var g = s.grid
	for y in g.h:
		for x in g.w:
			if g.tissue[y * g.w + x] == Grid.T_PUMP:
				out.append(Vector2i(x, y))
	return out


## A pump is yours while one of your working structures stands next to it (8 neighbours).
func seized(p: Vector2i) -> bool:
	var g = s.grid
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q: Vector2i = p + Vector2i(dx, dy)
			if g.in_bounds(q) and g.organ_at(q) >= 0 and organs.state_of(g.organ_at(q)) == "normal":
				return true
	return false


func seized_count() -> int:
	var n := 0
	for p in pumps():
		if seized(p):
			n += 1
	return n


## All water cells connected (4 neighbours) to the given cells.
## Local combat currents may additionally respect new barriers without changing pumps.
func body_from(starts: Array, projected := {}, respect_barriers := false) -> Dictionary:
	var g = s.grid
	var seen := {}
	var stack: Array = []
	for c in starts:
		if (in_water(c) or projected.has(c)) and not seen.has(c) and (not respect_barriers or g.walkable(c)):
			seen[c] = true
			stack.append(c)
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for n in g.neighbors(c):
			if not seen.has(n) and (in_water(n) or projected.has(n)) and (not respect_barriers or g.walkable(n)):
				seen[n] = true
				stack.append(n)
	return seen


func pump_body(p: Vector2i) -> Dictionary:
	return body_from(s.grid.neighbors(p))


## Water cells that will carry current at the next pulse (for the warning glow).
func charged_cells() -> Dictionary:
	var out := {}
	for p in pumps():
		out.merge(pump_body(p))
	return out


# ------------------------------------------------------------------ spreading

func can_flood(c: Vector2i) -> bool:
	var g = s.grid
	return g.in_bounds(c) and g.is_floor(c) and g.tissue_at(c) == Grid.T_FLESH and g.organ_at(c) < 0 \
		and not g.has_channel(c) and not g.is_sealed(c) and not g.is_entrance(c)


## The spread planned for the next wave (dry cells next to water, nothing you built).
func plan() -> void:
	s.water_plan = []
	if not active():
		return
	var g = s.grid
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var front: Array = []
	var seen := {}
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if not in_water(c):
				continue
			for n in g.neighbors(c):
				if not seen.has(n) and can_flood(n):
					seen[n] = true
					front.append(n)
	for i in range(front.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = front[i]
		front[i] = front[j]
		front[j] = tmp
	var n_spread := int(k("spread_base") + k("spread_per_wave") * float(s.wave))
	for c in front.slice(0, n_spread):
		s.water_plan.append([c.x, c.y])


func apply() -> void:
	if not active():
		return
	var n := 0
	for p in s.water_plan:
		var c := Vector2i(int(p[0]), int(p[1]))
		if can_flood(c):
			s.grid.tissue[s.grid.idx(c)] = Grid.T_WATER
			n += 1
	s.water_plan = []
	if n > 0:
		s.grid_version += 1
		s.fx.emit("water_spread", -1, float(n))


## Exact flood footprint, also used for the Keeper's player-facing warning.
func flood_cells(c: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			var q := Vector2i(x, y)
			if absi(q.x - c.x) + absi(q.y - c.y) <= radius + 1 and can_flood(q):
				out.append(q)
	return out


## Floods the cells around c (the Keeper's quarantine). Returns how many cells turned to water.
func flood(c: Vector2i, radius: int) -> int:
	var cells := flood_cells(c, radius)
	for q in cells:
		s.grid.tissue[s.grid.idx(q)] = Grid.T_WATER
	if not cells.is_empty():
		s.grid_version += 1
		s.fx.emit("flooded", c, float(cells.size()))
	return cells.size()


# ------------------------------------------------------------------ current

func tick(dt: float) -> void:
	if not active():
		return
	if s.tick % 5 == 0:
		for p in pumps():
			var now := seized(p)
			if now and not bool(_mine.get(p, true)):
				s.fx.emit("pump_seized", p, 0.0)
			_mine[p] = now
	if str(s.phase) != "wave":
		s.water_t = 0.0
		s.water_warn = false
		return
	s.water_t = float(s.water_t) + dt
	if not s.water_warn and s.water_t >= k("pulse_period") - k("telegraph"):
		s.water_warn = true
		s.fx.emit("water_warn", -1, 0.0)
	if s.water_t >= k("pulse_period"):
		s.water_t = 0.0
		s.water_warn = false
		for p in pumps():
			pulse(p)


## One pump sends its current: everyone in its water is shocked (only invaders if the pump is yours).
func pulse(p: Vector2i) -> void:
	var body := pump_body(p)
	if body.is_empty():
		return
	var mine := seized(p)
	var dmg := k("pulse_damage") * (k("seized_mult") if mine else 1.0)
	var keys: Array = s.units.keys()
	keys.sort()
	var hit := 0
	for uid in keys:
		if not s.units.has(uid):
			continue
		var u: Dictionary = s.units[uid]
		if not body.has(creatures.cell_of(u)) or bool(Reg.get_def(str(u["def"])).get("wades", false)):
			continue
		if mine and str(u["team"]) == "abyss":
			continue
		u["stun_t"] = maxf(float(u.get("stun_t", 0.0)), k("pulse_stun"))
		creatures.hurt(-1, int(uid), dmg, "the pump's current" if not mine else "your pump's current", "lightning", "Protocol pump")
		hit += 1
	s.count("pump_pulses")
	s.fx.emit("water_pulse", p, float(hit))


## A lightning strike on an invader standing in water arcs to other invaders in the same water.
func arc(att_uid: int, victim: int, dealt: float, by: String) -> void:
	if not active() or not s.units.has(victim):
		return
	var vu: Dictionary = s.units[victim]
	var vc: Vector2i = creatures.cell_of(vu)
	if not in_water(vc):
		return
	var body := body_from([vc])
	var vp: Vector2 = creatures.pos_of(vu)
	var n := 0
	for uid in creatures.team_units(str(vu["team"])):
		if uid == victim or n >= int(k("arc_max")):
			continue
		var u: Dictionary = s.units[uid]
		if body.has(creatures.cell_of(u)) and creatures.pos_of(u).distance_to(vp) <= k("arc_range"):
			creatures.hurt(att_uid, int(uid), maxf(1.0, dealt * k("arc_share")), "current through the water", "lightning", by)
			s.fx.emit("lightning", int(uid), 0.0)
			n += 1
	if n > 0:
		s.count("water_arcs", n)


## A Sentinel's blow stuns a target standing in water.
func on_strike(attacker: Dictionary, target_uid: int) -> void:
	if not active() or not s.units.has(target_uid):
		return
	var st := maxf(float(Reg.get_def(str(attacker["def"])).get("shock_stun", 0.0)), float(attacker.get("shock_stun", 0.0)))
	if st > 0.0 and in_water(creatures.cell_of(s.units[target_uid])):
		s.units[target_uid]["stun_t"] = maxf(float(s.units[target_uid].get("stun_t", 0.0)), st)
