extends Node
## Design 4.3: halls with a purpose. Every hall of the floor plan has a kind (grid.room_kind, set by map_gen):
## a hall is yours ("claimed") while one of your structures stands in it, joined to the Core by rune channels. A claimed hall gives what its kind
## promises, so the big dungeon is worth spreading into:
##   vein   - essence seeps out of old veins (a rate line "Halls: veins")
##   crypt  - an Altar standing in a crypt transmutes faster (old bones)
##   shrine - the first time you claim it, it gives you a rune of level 2
##   trap   - EDEN machinery wakes up: invaders inside take damage every few seconds
##   vault  - a relic (Design 4.4); claiming it wakes the elite who guarded it
##   plain  - nothing; the Core's hall is "core"
## The decision: where to spread, what to protect, which halls the invaders should walk through.

const Defs = preload("res://scripts/ag/data/defs.gd")

var s
var organs
var creatures
var runes
var invasions = null   # InvasionSystem: blueprints from vaults (Design 5.5)
var relics = null   # RelicSystem: Machine Oil, Vein Compass, Shrine Key, Vault halls
var _claimed: Array = []
var _claimed_tick := -1


func setup(state, organ_system, creature_system, rune_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system
	runes = rune_system


func k(key: String):
	return Defs.HALLS[key]


func kind(ri: int) -> String:
	var g = s.grid
	return str(g.room_kind[ri]) if ri >= 0 and ri < g.room_kind.size() else "plain"


## Halls with at least one of your structures in them (the Core's hall always).
func claimed() -> Array:
	if _claimed_tick == int(s.tick):
		return _claimed
	var out: Array = [s.grid.heart_room]
	for o in s.organs:
		if not bool(s.organs[o].get("connected", false)):
			continue   # a structure cut off from the Core holds nothing
		for c in organs.cells_of(int(o)):
			var ri: int = s.grid.room[s.grid.idx(c)]
			if ri >= 0 and not out.has(ri):
				out.append(ri)
	out.sort()
	_claimed = out
	_claimed_tick = int(s.tick)
	return out


func is_claimed(ri: int) -> bool:
	return claimed().has(ri)


func claimed_of(kind_id: String) -> Array:
	var out: Array = []
	for ri in claimed():
		if kind(int(ri)) == kind_id:
			out.append(int(ri))
	return out


## Highest active post level in a hall. The planner can also inspect idle posts
## without treating them as combat cover.
func fortification_level(ri: int, working_only := true) -> int:
	if ri < 0 or ri >= s.grid.rooms.size() or ri == s.grid.heart_room or s.phase == "sandbox":
		return 1
	var level := 1
	for uid in s.organs:
		var o: Dictionary = s.organs[uid]
		if str(o["def"]) != "organ.guard_post":
			continue
		if working_only and (not bool(o["connected"]) or not organs.economy.is_working(int(uid))):
			continue
		var cell: Vector2i = organs.cells_of(int(uid))[0]
		if int(s.grid.room[s.grid.idx(cell)]) == ri:
			level = maxi(level, clampi(int(o.get("level", 1)), 1, 3))
	return level


const SALVAGE_PER_INVADER := 2.0
const SALVAGE_PER_WAVE := 6.0


func salvage_enabled() -> bool:
	return int(s.expedition.get("version", 0)) == 1 and int(s.expedition.get("act", 0)) >= 1


## Only a fighter whose manual order actually held the fortified hall can collect scrap.
## Normal loot, XP and the body still resolve through the combat system.
func collect_salvage(fighter: Dictionary, invader: Dictionary) -> void:
	if not salvage_enabled() or str(s.phase) != "wave" or int(s.wave_report.get("wave", -1)) != int(s.wave):
		return
	if str(fighter.get("orig_team", fighter.get("team", ""))) != "abyss" or not fighter.get("hall_manual", false) or not creatures._at_home(fighter):
		return
	if bool(invader.get("boss", false)) or not str(invader.get("def", "")).begins_with("enemy."):
		return
	var hall := int(fighter["hall"])
	if creatures.hall_at(creatures.cell_of(invader)) != hall or fortification_level(hall) < 2:
		return
	var used := float(s.wave_report.get("spoils", {}).get("outpost_ore", 0.0))
	var eco = organs.economy
	var stock: float = eco.amount("resource.ore")
	var award := floorf(minf(SALVAGE_PER_INVADER, minf(SALVAGE_PER_WAVE - used, float(eco.cap("resource.ore")) - stock)))
	if award <= 0.0:
		return
	eco.apply("resource.ore", award, "Outpost salvage")
	s.note_wave("spoils", "outpost_ore", award)


## Read by economy.rates(): essence from claimed vein halls.
func vein_rate() -> float:
	return float(claimed_of("vein").size()) * float(k("vein_rate")) * (2.0 if relics != null and relics.has("relic.vein_compass") else 1.0)


## Read by economy digestion: an Altar in a claimed crypt works faster.
func digest_mult(organ_uid: int) -> float:
	for c in organs.cells_of(organ_uid):
		var ri: int = s.grid.room[s.grid.idx(c)]
		if ri >= 0 and kind(ri) == "crypt":
			return float(k("crypt_digest"))
	return 1.0


func tick(dt: float) -> void:
	# shrines: a rune the first time they are claimed
	for ri in claimed_of("shrine"):
		var key := str(ri)
		if not s.halls_used.has(key):
			s.halls_used[key] = true
			var pool: Array = Defs.RUNES.keys()
			pool.sort()
			var r: RandomNumberGenerator = s.rng.get_rng("events")
			var rid: String = str(pool[r.randi_range(0, pool.size() - 1)])
			runes.add_rune(rid, 3 if relics != null and relics.has("relic.shrine_key") else int(k("shrine_level")))
			s.count("shrines")
			s.fx.emit("shrine", s.grid.room_center(ri), 0.0)
	# vaults: a relic, and the guardian who kept it wakes up
	for ri in claimed_of("vault"):
		var vkey := "v" + str(ri)
		if not s.halls_used.has(vkey) and relics != null:
			s.halls_used[vkey] = true
			relics.add(relics.roll())
			var bench: Array = s.mods.get("benched", [])
			if not bench.is_empty() and invasions != null:   # Design 5.5: a vault also keeps a blueprint
				invasions.learn_blueprint(str(bench[s.rng.get_rng("events").randi_range(0, bench.size() - 1)]))
			var g_id: int = creatures.spawn_enemy("enemy.knight", s.grid.room_center(ri))
			if s.units.has(g_id):
				var gu: Dictionary = s.units[g_id]
				gu["max_hp"] = float(gu["max_hp"]) * float(k("vault_guard_hp"))
				gu["hp"] = float(gu["max_hp"])
				gu["elite"] = true
			s.fx.emit("vault", s.grid.room_center(ri), 0.0)
	# traps: old machinery bites invaders in claimed trap halls
	if str(s.phase) != "wave":
		return
	s.trap_t = float(s.trap_t) + dt
	if s.trap_t < float(k("trap_period")):
		return
	s.trap_t = 0.0
	var traps := claimed_of("trap")
	if traps.is_empty():
		return
	for e in creatures.team_units("order"):
		if not s.units.has(e):
			continue
		var ri: int = s.grid.room[s.grid.idx(creatures.cell_of(s.units[e]))]
		if ri >= 0 and traps.has(ri):
			creatures.hurt(-1, int(e), float(k("trap_damage")) * (2.0 if relics != null and relics.has("relic.trap_oil") else 1.0), "EDEN machinery", "physical", "")
			s.fx.emit("trap", int(e), 0.0)
