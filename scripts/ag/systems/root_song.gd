extends Node
## Primordial Core rule (Narrative Bible 9: "the song of the Root: everything alive is slower"). During waves the
## Root sings in verses (telegraphed): while a verse lasts, invaders move and strike at half speed and your creatures
## at three quarters (the Root knows its own), except whoever stands in starlight (T_STAR, roots that glow with old starlight).
## The Archon's stone keeps him awake ("radiant" defs are never slowed).
## The decision: build Gates and fight by the starlight, and draw the invaders through the dark between.

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

var s
var creatures
var _stars: Array = []
var _stars_v := -1


func setup(state, creature_system) -> void:
	s = state
	creatures = creature_system


func active() -> bool:
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "root_song"


func k(key: String) -> float:
	return float(Defs.ROOT_SONG[key])


func stars() -> Array:
	if _stars_v != int(s.grid_version) or _stars.is_empty():
		_stars = []
		var g = s.grid
		for i in g.tissue.size():
			if g.tissue[i] == Grid.T_STAR:
				_stars.append(Vector2i(i % g.w, i / g.w))
		_stars_v = int(s.grid_version)
	return _stars


func in_starlight(p: Vector2) -> bool:
	for c in stars():
		if Vector2(c).distance_to(p) <= k("light"):
			return true
	return false


func singing() -> bool:
	return active() and float(s.verse_t) > 0.0


## Speed of movement and of attacks for a unit right now (read by creature_system).
func mult(u: Dictionary) -> float:
	if not singing():
		return 1.0
	if bool(Reg.get_def(str(u["def"])).get("radiant", false)):
		return 1.0
	if in_starlight(creatures.pos_of(u)):
		return 1.0
	return k("slow_own") if str(u["team"]) == "abyss" else k("slow")


func tick(dt: float) -> void:
	if not active():
		return
	if str(s.phase) != "wave":
		s.verse_t = 0.0
		s.root_t = 0.0
		s.root_warn = false
		return
	if float(s.verse_t) > 0.0:
		s.verse_t = maxf(0.0, float(s.verse_t) - dt)
		if float(s.verse_t) <= 0.0:
			s.fx.emit("verse_end", -1, 0.0)
		return
	s.root_t = float(s.root_t) + dt
	if not bool(s.root_warn) and s.root_t >= k("period") - k("telegraph"):
		s.root_warn = true
		s.fx.emit("verse_warn", -1, 0.0)
	if s.root_t >= k("period"):
		s.root_t = 0.0
		s.root_warn = false
		s.verse_t = k("verse")
		s.count("verses")
		s.fx.emit("verse", -1, 0.0)
