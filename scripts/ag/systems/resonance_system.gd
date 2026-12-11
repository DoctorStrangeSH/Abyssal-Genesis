extends Node
## Crystal Caves rule (Narrative Bible 9: "resonance distorts structures and mutations"). Singing crystals
## (T_SING) sing during waves, every few seconds after a telegraph. Within their radius:
## - invaders are lulled (stunned) unless deaf (Pure Flame zealots stop their ears);
## - your structures with runes are tuned: their rune aura grows (rune_system.aura_radius reads tuned_t);
## - your structures without runes fall asleep for a while (economy.is_working reads lull_t).
## Your creatures belong to the deep: the song does not touch them.
## The decision: rune the structures near crystals, build bare ones away, and fight near the crystals.
## One of the seven notes of the lullaby (T_NOTE) lies in each map: clicking it keeps it (campaign flags).

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var organs
var creatures
var runes = null


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "resonance"


func k(key: String) -> float:
	return float(Defs.RESONANCE[key])


func crystals() -> Array:
	var out: Array = []
	var g = s.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_SING:
			out.append(Vector2i(i % g.w, i / g.w))
	return out


func near_crystal(p: Vector2, cs: Array) -> bool:
	for c in cs:
		if Vector2(c).distance_to(p) <= k("radius"):
			return true
	return false


func tick(dt: float) -> void:
	# timers on structures run in every biome (the Guardian's lullaby too)
	for o in s.organs:
		var od: Dictionary = s.organs[o]
		if float(od.get("lull_t", 0.0)) > 0.0:
			od["lull_t"] = maxf(0.0, float(od["lull_t"]) - dt)
		if float(od.get("tuned_t", 0.0)) > 0.0:
			od["tuned_t"] = maxf(0.0, float(od["tuned_t"]) - dt)
			if float(od["tuned_t"]) <= 0.0 and runes != null:
				runes.mark_dirty()
	if not active():
		return
	if str(s.phase) != "wave":
		s.song_t = 0.0
		s.song_warn = false
		return
	s.song_t = float(s.song_t) + dt
	if not bool(s.song_warn) and s.song_t >= k("period") - k("telegraph"):
		s.song_warn = true
		s.fx.emit("song_warn", -1, 0.0)
	if s.song_t >= k("period"):
		s.song_t = 0.0
		s.song_warn = false
		sing(crystals(), k("radius"))


## The song reaches everything within `radius` of the given cells.
func sing(cells: Array, radius: float) -> Dictionary:
	var res := {"lulled": 0, "tuned": 0, "asleep": 0}
	var keys: Array = s.units.keys()
	keys.sort()
	for uid in keys:
		var u: Dictionary = s.units[uid]
		if str(u["team"]) != "order" or bool(Reg.get_def(str(u["def"])).get("deaf", false)):
			continue
		if _within(creatures.pos_of(u), cells, radius):
			u["stun_t"] = maxf(float(u.get("stun_t", 0.0)), k("lull"))
			res["lulled"] += 1
	var effects := structure_effects(cells, radius)
	for o in effects:
		var od: Dictionary = s.organs[o]
		if effects[o] == "tuned":
			od["tuned_t"] = k("tune")
			res["tuned"] += 1
		else:
			od["lull_t"] = k("sleep")
			res["asleep"] += 1
	if runes != null:
		runes.mark_dirty()
	s.fx.emit("song", -1, float(res["lulled"]))
	return res


## Exact structures affected by this song, including parts of multi-cell installations.
func structure_effects(cells: Array, radius: float) -> Dictionary:
	var out := {}
	var keys: Array = s.organs.keys()
	keys.sort()
	var heart: int = organs.heart_uid()
	for o in keys:
		if o == heart:
			continue
		for c in organs.cells_of(int(o)):
			if _within(Vector2(c), cells, radius):
				out[o] = "tuned" if not (s.organs[o].get("runes", []) as Array).is_empty() else "asleep"
				break
	return out


func _within(p: Vector2, cells: Array, radius: float) -> bool:
	for c in cells:
		if Vector2(c).distance_to(p) <= radius:
			return true
	return false


## How many notes of the lullaby the campaign holds.
static func notes_found(c) -> int:
	var n := 0
	for i in int(Defs.RESONANCE["notes"]):
		if c.flags.has("note_%d" % (i + 1)):
			n += 1
	return n
