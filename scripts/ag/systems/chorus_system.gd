extends Node
## Nerve Labyrinth rule (Narrative Bible 9 + 16.9: "minds from the Archive seize organs"). Living threads of
## memory (T_THREAD) run through the floor. During waves the Chorus of the six hundred reaches up through them:
## every few seconds, after a telegraph, it seizes one structure standing near a thread (seized_t): the structure
## stops working until it lets go, or until you name the voice inside it (click it: costs mana).
## Invaders walking on a thread are held back by it (slower); your creatures belong to the deep and walk freely.
## The decision: build near the threads and fight on them (invaders are slow there), or build away from them.
## Memory echoes (enemy.echo, "haunt") seize the nearest structure when they die. The decision CH (Nora Kane)
## changes the rule for the rest of the campaign: voice = shorter seizures, free naming, a mana line;
## suppress = rarer seizures, but the Chorus boss is stronger.

const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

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
	return s != null and str(Defs.BIOMES.get(str(s.biome_id), {}).get("rule", "")) == "chorus"


func k(key: String) -> float:
	return float(Defs.CHORUS[key])


func voiced() -> bool:
	return int(s.mods.get("chorus_voice", 0)) > 0


func suppressed() -> bool:
	return int(s.mods.get("chorus_suppressed", 0)) > 0


func period() -> float:
	return k("period") * (k("suppress_period") if suppressed() else 1.0)


func hold() -> float:
	return k("hold") * (k("voice_hold") if voiced() else 1.0)


func name_cost() -> float:
	return 0.0 if voiced() else k("name_cost")


func threads() -> Array:
	var out: Array = []
	var g = s.grid
	for i in g.tissue.size():
		if g.tissue[i] == Grid.T_THREAD:
			out.append(Vector2i(i % g.w, i / g.w))
	return out


## Invaders on a thread are slowed; read by creature movement.
func speed_mult(u: Dictionary) -> float:
	if str(u["team"]) != "order" or not active():
		return 1.0
	return k("slow") if s.grid.tissue_at(creatures.cell_of(u)) == Grid.T_THREAD else 1.0


func is_seized(uid: int) -> bool:
	return s.organs.has(uid) and float(s.organs[uid].get("seized_t", 0.0)) > 0.0


## Structures (not the Core) the Chorus can reach: any cell within `reach` of a thread.
func candidates() -> Array:
	var ts := threads()
	var out: Array = []
	var hu: int = organs.heart_uid()
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		if int(o) == hu or is_seized(int(o)):
			continue
		var near := false
		for c in organs.cells_of(int(o)):
			for t in ts:
				if Vector2(c).distance_to(Vector2(t)) <= k("reach"):
					near = true
					break
			if near:
				break
		if near:
			out.append(int(o))
	return out


func tick(dt: float) -> void:
	# seizures wear off in every biome (the Chorus boss seizes too)
	for o in s.organs:
		var od: Dictionary = s.organs[o]
		if float(od.get("seized_t", 0.0)) > 0.0:
			od["seized_t"] = maxf(0.0, float(od["seized_t"]) - dt)
			if float(od["seized_t"]) <= 0.0:
				s.fx.emit("released", int(o), 0.0)
	if not active():
		return
	if str(s.phase) != "wave":
		s.chorus_t = 0.0
		s.chorus_target = -1
		return
	s.chorus_t = float(s.chorus_t) + dt
	if int(s.chorus_target) < 0 and s.chorus_t >= period() - k("telegraph"):
		var cs := candidates()
		if not cs.is_empty():
			var r: RandomNumberGenerator = s.rng.get_rng("events")
			s.chorus_target = int(cs[r.randi_range(0, cs.size() - 1)])
			s.fx.emit("chorus_warn", int(s.chorus_target), 0.0)
		else:
			s.chorus_t = 0.0   # nothing within reach: the Chorus waits for you to build near it
	if s.chorus_t >= period():
		s.chorus_t = 0.0
		var t := int(s.chorus_target)
		s.chorus_target = -1
		if s.organs.has(t):
			seize(t, hold())


## A voice from the Archive takes the structure over for `time` seconds.
func seize(uid: int, time: float) -> bool:
	if not s.organs.has(uid) or uid == organs.heart_uid():
		return false
	var od: Dictionary = s.organs[uid]
	od["seized_t"] = maxf(float(od.get("seized_t", 0.0)), time)
	s.count("seizures")
	s.fx.emit("seized", uid, time)
	return true


## The player names the voice in a seized structure: it lets go at once. Costs mana unless the Chorus has a voice.
func name_voice(uid: int) -> bool:
	if not is_seized(uid):
		return false
	var cost := name_cost()
	if cost > 0.0:
		if economy.amount("resource.energy") < cost:
			return false
		economy.apply("resource.energy", -cost, "Names for the Chorus")
	s.organs[uid]["seized_t"] = 0.0
	s.count("names")
	s.fx.emit("named", uid, cost)
	return true


## Memory echoes cling to the nearest structure when they fade.
func on_death(u: Dictionary) -> void:
	var d := Reg.get_def(str(u["def"]))
	if not d.has("haunt"):
		return
	var me: Vector2 = creatures.pos_of(u)
	var best := -1
	var bd := float(d["haunt"]["range"]) + 0.01
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		if int(o) == organs.heart_uid():
			continue
		for c in organs.cells_of(int(o)):
			var dd := Vector2(c).distance_to(me)
			if dd < bd:
				bd = dd
				best = int(o)
	if best >= 0 and seize(best, float(d["haunt"]["time"])):
		s.fx.emit("echo_haunt", {"from": me, "to": best}, 0.0)


## The structures nearest to `p` (not the Core, not seized), by distance then uid.
func nearest(p: Vector2, n: int, max_range: float) -> Array:
	var cand: Array = []
	var hu: int = organs.heart_uid()
	for o in s.organs.keys():
		if int(o) == hu or is_seized(int(o)):
			continue
		var bd := 9999.0
		for c in organs.cells_of(int(o)):
			bd = minf(bd, Vector2(c).distance_to(p))
		if bd <= max_range:
			cand.append([bd, int(o)])
	cand.sort()
	var out: Array = []
	for i in mini(n, cand.size()):
		out.append(int(cand[i][1]))
	return out


func seized_count() -> int:
	var n := 0
	for o in s.organs:
		if float(s.organs[o].get("seized_t", 0.0)) > 0.0:
			n += 1
	return n
