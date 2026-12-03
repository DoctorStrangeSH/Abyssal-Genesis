extends Node
## Ash Depths rule (Narrative Bible 9: "fire spreads, quench it"). grid.fire holds the seconds of fire left on a cell.
## - Fire spreads to its neighbours once a second (faster over ash heaps) and burns out after a while.
## - Everyone standing in fire burns (not the fireproof: Brood, the Colossus, Burner Priests); structures on
##   burning cells burn too. So fire is a weapon and a danger at once.
## - Sources: ember vents flare up during waves (telegraphed), Burner Priests light the floor as they walk,
##   Brood burst into flame when they fall, the Colossus burns the floor and erupts.
## - Answers: click a burning cell to quench it for mana; a structure with an Ice rune quenches fire in its aura.
## Randomness: "events" stream, only in a biome with rule "fire".

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var organs
var creatures
var economy
var runes = null
var _acc := 0.0


func setup(state, organ_system, creature_system, economy_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system
	economy = economy_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "fire"


func k(key: String) -> float:
	return float(Defs.FIRE[key])


func fireproof(u: Dictionary) -> bool:
	return bool(Reg.get_def(str(u["def"])).get("fireproof", false)) or bool(u.get("fireproof", false)) or str(u["def"]) == "enemy.burner"


func _can_burn(c: Vector2i) -> bool:
	var g = s.grid
	return g.in_bounds(c) and g.is_floor(c) and not g.is_sealed(c) and g.tissue_at(c) != Grid.T_WATER


## Exact geometry shared by the vent preview and ignition; no forecast uses RNG.
func ignition_cells(c: Vector2i, radius: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			var q := Vector2i(x, y)
			if absi(q.x - c.x) + absi(q.y - c.y) <= radius + (1 if radius > 0 else 0) and _can_burn(q):
				cells.append(q)
	return cells


func ignite(c: Vector2i, radius: int = 0) -> int:
	var g = s.grid
	var n := 0
	for q in ignition_cells(c, radius):
		var t := k("ash_burn_time") if g.tissue_at(q) == Grid.T_ASH else k("burn_time")
		if g.fire[g.idx(q)] < t:
			g.fire[g.idx(q)] = t
			n += 1
	return n


func quench(c: Vector2i, radius: int) -> int:
	var g = s.grid
	var n := 0
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			var q := Vector2i(x, y)
			if g.in_bounds(q) and g.fire[g.idx(q)] > 0.0:
				g.fire[g.idx(q)] = 0.0
				n += 1
	return n


## The player's answer: pay mana, put out the fire around a cell. Returns "" or a reason (Loc key).
func player_quench(c: Vector2i) -> String:
	if not s.grid.on_fire(c):
		return "Nothing burns here."
	var cost := {"resource.energy": k("quench_cost")}
	if economy.missing(cost) != "":
		return "Not enough mana to quench."
	economy.pay(cost, "Quenching")
	var n := quench(c, int(k("quench_radius")))
	s.count("quenched", n)
	s.fx.emit("quenched", c, float(n))
	return ""


func vents() -> Array:
	var out: Array = []
	var g = s.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_EMBER:
			out.append(Vector2i(i % g.w, i / g.w))
	return out


func burning_count() -> int:
	var n := 0
	for v in s.grid.fire:
		if v > 0.0:
			n += 1
	return n


func tick(dt: float) -> void:
	if not active():
		return
	var g = s.grid
	# ember vents flare up during waves (telegraph first)
	if str(s.phase) == "wave":
		s.vent_t = float(s.vent_t) + dt
		if not bool(s.vent_warn) and s.vent_t >= k("vent_period") - k("vent_telegraph"):
			s.vent_warn = true
			s.fx.emit("vent_warn", -1, 0.0)
		if s.vent_t >= k("vent_period"):
			s.vent_t = 0.0
			s.vent_warn = false
			for v in vents():
				ignite(v, int(k("vent_radius")))
				s.fx.emit("vent_flare", v, 0.0)
	else:
		s.vent_t = 0.0
		s.vent_warn = false
	# damage every tick
	var keys: Array = s.units.keys()
	keys.sort()
	for uid in keys:
		if not s.units.has(uid):
			continue
		var u: Dictionary = s.units[uid]
		var c: Vector2i = creatures.cell_of(u)
		if str(u["team"]) == "order" and str(u["def"]) == "enemy.burner":
			var last: Array = u.get("fire_last", [c.x, c.y])
			if absi(int(last[0]) - c.x) + absi(int(last[1]) - c.y) >= int(k("burner_every")):
				ignite(c)
				u["fire_last"] = [c.x, c.y]
			elif not u.has("fire_last"):
				u["fire_last"] = [c.x, c.y]
		if g.on_fire(c) and not fireproof(u):
			creatures.hurt(-1, int(uid), k("unit_dps") * dt, "fire on the floor", "fire", "Fire")
	var oks: Array = s.organs.keys()
	oks.sort()
	for o in oks:
		if not s.organs.has(o):
			continue
		for c in organs.cells_of(int(o)):
			if g.on_fire(c):
				organs.damage(int(o), k("organ_dps") * dt, "fire", "Fire")
				break
	# spread and burn out once a second
	_acc += dt
	if _acc < 1.0:
		return
	_acc -= 1.0
	_ice_auras()
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var spread: Array = []
	for i in g.fire.size():
		if g.fire[i] <= 0.0:
			continue
		var c := Vector2i(i % g.w, i / g.w)
		for n in g.neighbors(c):
			if g.fire[g.idx(n)] <= 0.0 and _can_burn(n):
				var chance := k("ash_spread_chance") if g.tissue_at(n) == Grid.T_ASH else k("spread_chance")
				if r.randf() < chance:
					spread.append(n)
	for i in g.fire.size():
		if g.fire[i] > 0.0:
			g.fire[i] = maxf(0.0, g.fire[i] - 1.0)
	for c in spread:
		ignite(c)


## A structure with an active Ice rune puts out the fire in its aura (once a second).
func _ice_auras() -> void:
	if runes == null:
		return
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		var has_ice := false
		for rid in runes.socketed(int(o)):
			if str(s.runes[rid]["rune"]) == "rune.ice" and bool(s.runes[rid]["active"]):
				has_ice = true
		if not has_ice:
			continue
		var rad: float = runes.aura_radius(int(o))
		var cc: Vector2 = Vector2(organs.cells_of(int(o))[0])
		var g = s.grid
		for y in range(int(cc.y - rad), int(cc.y + rad) + 1):
			for x in range(int(cc.x - rad), int(cc.x + rad) + 1):
				var q := Vector2i(x, y)
				if g.in_bounds(q) and Vector2(q).distance_to(cc) <= rad and g.fire[g.idx(q)] > 0.0:
					g.fire[g.idx(q)] = 0.0


## Called by creature_system when a unit dies (before it is removed): Brood burst into flame.
func on_death(u: Dictionary) -> void:
	if not active():
		return
	if bool(Reg.get_def(str(u["def"])).get("ignite_on_death", false)):
		ignite(creatures.cell_of(u))
