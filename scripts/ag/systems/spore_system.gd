extends Node
## Mushroom Depths rule (Narrative Bible 9: "spores spread, symbiosis"). A spore layer on the grid (grid.spore).
## - The map starts with a few patches; between waves they spread (the plan is drawn in preparation,
##   it happens when the wave starts), Spore Bearers plant them as they walk, Spore Children burst into them.
## - On spores invaders are poisoned and slowed; creatures of the Abyss are poisoned too, unless the
##   campaign sheltered Ivara's people in this sprout (s.mods.spore_ally): then spores heal them.
## - Burner Priests burn the spores where they walk. An invader that dies on spores feeds you shards.
## Randomness: "events" stream, only in a biome with rule "spores".

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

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
	return str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "spores"


func k(key: String) -> float:
	return float(Defs.SPORES[key])


func on_spore(c: Vector2i) -> bool:
	var g = s.grid
	return g.in_bounds(c) and g.spore.size() == g.w * g.h and g.spore[g.idx(c)] == 1


func count() -> int:
	var n := 0
	for v in s.grid.spore:
		n += int(v)
	return n


## First patches, in rooms away from the Core (called once when the run starts).
func seed_patches() -> void:
	if not active():
		return
	var g = s.grid
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var rooms: Array = range(g.rooms.size())
	rooms.erase(g.heart_room)
	for i in range(rooms.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = rooms[i]
		rooms[i] = rooms[j]
		rooms[j] = tmp
	for ri in rooms.slice(0, int(k("seed_patches"))):
		plant(g.room_center(int(ri)), 1)


func plant(c: Vector2i, radius: int) -> void:
	var g = s.grid
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			var q := Vector2i(x, y)
			if g.in_bounds(q) and g.is_floor(q) and absi(q.x - c.x) + absi(q.y - c.y) <= radius + 1:
				g.spore[g.idx(q)] = 1


func burn(c: Vector2i, radius: int) -> bool:
	var g = s.grid
	var any := false
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			var q := Vector2i(x, y)
			if g.in_bounds(q) and g.spore[g.idx(q)] == 1:
				g.spore[g.idx(q)] = 0
				any = true
	return any


## The spread planned for the next wave (frontier cells next to spores).
func plan() -> void:
	s.spores_plan = []
	if not active():
		return
	var g = s.grid
	var r: RandomNumberGenerator = s.rng.get_rng("events")
	var front: Array = []
	var seen := {}
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if not on_spore(c):
				continue
			for n in g.neighbors(c):
				if not seen.has(n) and g.is_floor(n) and not on_spore(n) and not g.is_entrance(n):
					seen[n] = true
					front.append(n)
	for i in range(front.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = front[i]
		front[i] = front[j]
		front[j] = tmp
	var n_spread := int(k("spread_base") + k("spread_per_wave") * float(s.wave))
	for c in front.slice(0, n_spread):
		s.spores_plan.append([c.x, c.y])


func apply() -> void:
	if not active():
		return
	var n := 0
	for p in s.spores_plan:
		var c := Vector2i(int(p[0]), int(p[1]))
		if s.grid.is_floor(c) and not on_spore(c):
			s.grid.spore[s.grid.idx(c)] = 1
			n += 1
	s.spores_plan = []
	if n > 0:
		s.fx.emit("spores_spread", -1, float(n))


func tick(dt: float) -> void:
	if not active():
		return
	var ally: bool = int(s.mods.get("spore_ally", 0)) > 0
	var keys: Array = s.units.keys()
	keys.sort()
	for uid in keys:
		if not s.units.has(uid):
			continue
		var u: Dictionary = s.units[uid]
		var c: Vector2i = creatures.cell_of(u)
		var d := Reg.get_def(str(u["def"]))
		# Burner Priests burn spores as they walk; Spore Bearers plant them
		if str(u["team"]) == "order":
			if str(u["def"]) == "enemy.burner" and burn(c, int(k("burn_radius"))):
				s.fx.emit("spores_burned", c, 0.0)
			if d.has("plants_spores"):
				var last: Array = u.get("plant_last", [c.x, c.y])
				var moved := absi(int(last[0]) - c.x) + absi(int(last[1]) - c.y)
				if moved >= int(d["plants_spores"]):
					plant(c, 0)
					u["plant_last"] = [c.x, c.y]
				elif not u.has("plant_last"):
					u["plant_last"] = [c.x, c.y]
		if not on_spore(c) or str(d.get("faction", "")) == "faction.spore":
			continue
		if str(u["team"]) == "order":
			u["slow_t"] = maxf(float(u.get("slow_t", 0.0)), 0.3)
			creatures.hurt(-1, uid, k("order_dps") * dt, "spores", "poison", "Spores")
		elif ally:
			creatures.heal(u, k("ally_heal") * dt)
		elif int(s.mods.get("spore_immune", 0)) > 0:
			pass   # Ivara's samples taught your creatures to bear the spores
		else:
			creatures.hurt(-1, uid, k("abyss_dps") * dt, "spores", "poison", "Spores")


## Called by creature_system when a unit dies (before it is removed).
func on_death(u: Dictionary) -> void:
	if not active():
		return
	var c: Vector2i = creatures.cell_of(u)
	if str(u["team"]) == "order" and on_spore(c):
		economy.apply("resource.genome", k("death_shards"), "Spores")
	var d := Reg.get_def(str(u["def"]))
	if d.has("burst_spores"):
		plant(c, int(d["burst_spores"]))
