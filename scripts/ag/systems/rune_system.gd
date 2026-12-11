extends Node
## Rune Fusion (docs/RUNES.md; owner's Rune System Bible RF-01..RF-10 in slice scope).
## - Runes live in the sprout's inventory (s.runes) and sit in structure sockets (organ["runes"]).
## - A working structure projects its runes over an aura; Gate runes follow the Gate's summons.
## - Each socketed rune costs mana; on a deficit runes fall dormant before structures do.
## - Two runes active on one creature can fuse into a recipe (s.recipes remembers discoveries).
## - Event runes run through chains with an id, a depth limit and a per-tick budget.

const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

var s
var organs
var economy
var creatures
var bosses = null   # BossSystem: Dampening silences runes near the boss
var water = null    # WaterSystem: lightning arcs through water
var _dirty := true
var _chain_id := 0


func setup(state, organ_system, economy_system, creature_system) -> void:
	s = state
	organs = organ_system
	economy = economy_system
	creatures = creature_system
	_dirty = true


static func rules(key: String):
	return Defs.RUNE_RULES[key]


static func lv(rune_id: String, level: int) -> float:
	var a: Array = Reg.get_def(rune_id).get("lv", [0.0])
	return float(a[clampi(level, 1, a.size()) - 1])


# ------------------------------------------------------------------ inventory

func add_rune(rune_id: String, level: int = 1) -> int:
	if Reg.get_def(rune_id).is_empty():
		return -1
	s.next_rune += 1
	s.runes[s.next_rune] = {"id": s.next_rune, "rune": rune_id, "level": clampi(level, 1, int(rules("max_level"))), "host": -1, "active": true}
	s.fx.emit("rune_gained", rune_id, float(level))
	return s.next_rune


func free_runes() -> Array:
	var out: Array = []
	var keys: Array = s.runes.keys()
	keys.sort()
	for rid in keys:
		if int(s.runes[rid]["host"]) < 0:
			out.append(int(rid))
	return out


func slots(organ_uid: int) -> int:
	if not s.organs.has(organ_uid):
		return 0
	var n := int(Reg.get_def(str(s.organs[organ_uid]["def"])).get("rune_slots", 0))
	if str(s.organs[organ_uid]["def"]) == "organ.heart" and int(s.mods.get("core_socket", 0)) > 0:
		n += 1   # Sleep gift "Third Socket"
	return n


func socketed(organ_uid: int) -> Array:
	if not s.organs.has(organ_uid):
		return []
	return s.organs[organ_uid].get("runes", [])


## {"ok", "reason", "warn"?}
func can_socket(rid: int, organ_uid: int) -> Dictionary:
	if not s.runes.has(rid):
		return {"ok": false, "reason": "Unknown rune."}
	if not s.organs.has(organ_uid):
		return {"ok": false, "reason": "Choose a structure."}
	if int(s.runes[rid]["host"]) >= 0:
		return {"ok": false, "reason": "This rune is already set in a structure."}
	if socketed(organ_uid).size() >= slots(organ_uid):
		return {"ok": false, "reason": "No free rune socket here."}
	var rune := str(s.runes[rid]["rune"])
	var kind := socket_kind(organ_uid)
	if not (Defs.RUNE_SOCKETS[kind] as Array).has(rune):   # Design 6.6: a rune only goes where it works
		return {"ok": false, "reason": "This rune does not work here. It fits %s.", "arg": fits_text(rune)}
	for other in socketed(organ_uid):
		if str(s.runes[other]["rune"]) == rune:
			return {"ok": false, "reason": "Identical runes do not stack in one structure: merge them instead."}
	var r := {"ok": true, "reason": ""}
	if rune == "rune.mirror" and socketed(organ_uid).is_empty():
		r["warn"] = "The Mirror has nothing to copy here yet."
	elif rune == "rune.resonance" and socketed(organ_uid).is_empty():
		r["warn"] = "Resonance strengthens the other runes of this structure; add one next to it."
	return r


func socket(rid: int, organ_uid: int) -> bool:
	if not can_socket(rid, organ_uid)["ok"]:
		return false
	if not s.organs[organ_uid].has("runes"):
		s.organs[organ_uid]["runes"] = []
	(s.organs[organ_uid]["runes"] as Array).append(rid)
	s.runes[rid]["host"] = organ_uid
	s.runes[rid]["active"] = true
	_dirty = true
	s.count("runes_socketed")
	s.fx.emit("rune_socketed", organ_uid, 0.0)
	return true


func unsocket(rid: int) -> bool:
	if not s.runes.has(rid):
		return false
	var host := int(s.runes[rid]["host"])
	if host >= 0 and s.organs.has(host):
		(s.organs[host]["runes"] as Array).erase(rid)
	s.runes[rid]["host"] = -1
	_dirty = true
	return true


## Two identical free runes of the same level become one of the next level.
func can_merge(a: int, b: int) -> Dictionary:
	if a == b or not s.runes.has(a) or not s.runes.has(b):
		return {"ok": false, "reason": "Choose two runes."}
	var ra: Dictionary = s.runes[a]
	var rb: Dictionary = s.runes[b]
	if str(ra["rune"]) != str(rb["rune"]) or int(ra["level"]) != int(rb["level"]):
		return {"ok": false, "reason": "Only two identical runes of the same level merge."}
	if int(ra["level"]) >= int(rules("max_level")):
		return {"ok": false, "reason": "This rune is already at its highest level."}
	return {"ok": true, "reason": ""}


func merge(a: int, b: int) -> int:
	if not can_merge(a, b)["ok"]:
		return -1
	var rune := str(s.runes[a]["rune"])
	var level := int(s.runes[a]["level"]) + 1
	unsocket(a)
	unsocket(b)
	s.runes.erase(a)
	s.runes.erase(b)
	s.count("runes_merged")
	return add_rune(rune, level)


# ------------------------------------------------------------------ mana

## Mana per second of one socketed rune (by its own level; Resonance bonuses are free).
static func rune_mana(rune_id: String, level: int) -> float:
	return float(Reg.get_def(rune_id).get("mana", 0.0)) * float(level)


func mana_rate() -> float:
	var total := 0.0
	for rid in _sorted_keys(s.runes):
		var r: Dictionary = s.runes[rid]
		var host := int(r["host"])
		if host >= 0 and bool(r["active"]) and s.organs.has(host) and economy.is_working(host):
			total += rune_mana(str(r["rune"]), int(r["level"]))
	return total


## Lowest priority host first, then the most expensive rune, then the newest.
func sleep_candidate() -> int:
	var best := -1
	var best_key := []
	for rid in _sorted_keys(s.runes):
		var r: Dictionary = s.runes[rid]
		var host := int(r["host"])
		if host < 0 or not bool(r["active"]) or not s.organs.has(host) or not economy.is_working(host):
			continue
		var key := [int(s.organs[host].get("priority", 1)), -rune_mana(str(r["rune"]), int(r["level"])), -int(rid)]
		if best < 0 or key < best_key:
			best = int(rid)
			best_key = key
	return best


func set_active(rid: int, on: bool) -> void:
	if s.runes.has(rid) and bool(s.runes[rid]["active"]) != on:
		s.runes[rid]["active"] = on
		_dirty = true
		s.fx.emit("rune_wake" if on else "rune_sleep", int(s.runes[rid]["host"]), 0.0)


func sleeping() -> Array:
	var out: Array = []
	for rid in _sorted_keys(s.runes):
		if int(s.runes[rid]["host"]) >= 0 and not bool(s.runes[rid]["active"]):
			out.append(int(rid))
	return out


# ------------------------------------------------------------------ effective runes

static func _sorted_keys(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


## {rune id: level} a working structure projects, after Resonance and Mirror.
## Transform runes (Resonance, Mirror) are listed with their own level for display only.
func structure_runes(organ_uid: int) -> Dictionary:
	var out := {}
	if not s.organs.has(organ_uid) or not economy.is_working(organ_uid):
		return out
	var raw := _raw_runes(organ_uid)
	var bonus := 1 if raw.has("rune.resonance") else 0
	for rune in raw:
		if not TRANSFORM.has(rune):
			out[rune] = int(raw[rune]) + bonus
	if raw.has("rune.mirror"):
		var src := mirror_source(organ_uid)
		if src.size() == 2:
			var level := maxi(1, int(src[1]) - 1) + bonus
			out[src[0]] = maxi(int(out.get(src[0], 0)), level)
	for rune in raw:
		if TRANSFORM.has(rune):
			out[rune] = int(raw[rune])
	return out


const TRANSFORM := ["rune.resonance", "rune.mirror"]


func _raw_runes(organ_uid: int) -> Dictionary:
	var raw := {}
	for rid in socketed(organ_uid):
		var r: Dictionary = s.runes[rid]
		if bool(r["active"]):
			raw[str(r["rune"])] = maxi(int(raw.get(str(r["rune"]), 0)), int(r["level"]))
	return raw


## [rune id, level] the Mirror in `organ_uid` copies: the strongest rune of the nearest working
## structure within reach (never another Mirror, so mirrors cannot loop), or [] if none.
func mirror_source(organ_uid: int) -> Array:
	var raw := _raw_runes(organ_uid)
	if not raw.has("rune.mirror"):
		return []
	var reach := lv("rune.mirror", int(raw["rune.mirror"]))
	var here: Vector2 = Vector2(organs.cells_of(organ_uid)[0])
	var best: Array = []
	var best_d := INF
	for uid in _sorted_keys(s.organs):
		if int(uid) == organ_uid or not economy.is_working(int(uid)):
			continue
		var d := Vector2(organs.cells_of(int(uid))[0]).distance_to(here)
		if d > reach or d >= best_d:
			continue
		var other := _raw_runes(int(uid))
		var pick: Array = []
		for rune in _sorted_keys(other):
			if TRANSFORM.has(rune):
				continue
			if pick.is_empty() or int(other[rune]) > int(pick[1]):
				pick = [rune, int(other[rune])]
		if not pick.is_empty():
			best = pick
			best_d = d
	return best


func mark_dirty() -> void:
	_dirty = true


func aura_radius(organ_uid: int) -> float:
	var aura: Dictionary = rules("aura")
	var def_id := str(s.organs[organ_uid]["def"])
	var r := float(aura.get(def_id, aura["default"]))
	for rid in socketed(organ_uid):
		if str(s.runes[rid]["rune"]) == "rune.resonance" and bool(s.runes[rid]["active"]):
			r += float(rules("resonance_aura"))
	if float(s.organs[organ_uid].get("tuned_t", 0.0)) > 0.0:
		r += float(Defs.RESONANCE["tune_aura"])   # Crystal Caves: the song widens a runed structure's aura
	return r


## Effective runes on a creature: its Gate's runes wherever it is, plus auras it stands in.
func creature_runes(u: Dictionary) -> Dictionary:
	var out := {}
	var me: Vector2 = creatures.pos_of(u)
	for uid in _sorted_keys(s.organs):
		if socketed(int(uid)).is_empty():
			continue
		var follows := int(u.get("gate", -1)) == int(uid)
		if not follows:
			var near := false
			var rad := aura_radius(int(uid))
			for c in organs.cells_of(int(uid)):
				if Vector2(c).distance_to(me) <= rad:
					near = true
					break
			if not near:
				continue
		var sr := structure_runes(int(uid))
		for rune in sr:
			if TRANSFORM.has(rune) or rune == "rune.summon" or str(Defs.RUNES[rune]["category"]) == "craft":
				continue
			out[rune] = maxi(int(out.get(rune, 0)), int(sr[rune]))
	return out


static func recipes_for(runes: Dictionary) -> Array:
	var out: Array = []
	for rid in _sorted_keys(Defs.RECIPES):
		var ok := true
		for r in Defs.RECIPES[rid]["runes"]:
			if not runes.has(r):
				ok = false
		if ok:
			out.append(rid)
	return out


func refresh_auras() -> void:
	for uid in _sorted_keys(s.units):
		var u: Dictionary = s.units[uid]
		if str(u["team"]) != "abyss":
			continue
		var rn := creature_runes(u)
		var damp := false
		if bosses != null and not bool(u.get("insulated", false)):
			for dz in bosses.dampers():
				if creatures.pos_of(u).distance_to(dz[0]) <= float(dz[1]):
					damp = not rn.is_empty()
					rn = {}
					break
		u["dampened"] = damp
		var rc := recipes_for(rn)
		u["runes"] = rn
		u["recipes"] = rc
		u["rune_atk"] = 1.0 + lv("rune.might", int(rn["rune.might"])) / 100.0 if rn.has("rune.might") else 1.0
		u["rune_speed"] = 1.0 + lv("rune.haste", int(rn["rune.haste"])) / 100.0 if rn.has("rune.haste") else 1.0
		u["rune_armor"] = lv("rune.ward", int(rn["rune.ward"])) if rn.has("rune.ward") else 0.0
		u["rune_regen"] = lv("rune.mending", int(rn["rune.mending"])) / 100.0 if rn.has("rune.mending") else 0.0
		for r in rc:
			if not s.book.has(r):
				s.book[r] = s.tick
				s.count("recipes_found")
				s.fx.emit("recipe_discovered", int(uid), 0.0)
	_dirty = false


## Recipes that would wake up for creatures in this structure's reach if `rid` were set there.
func preview(rid: int, organ_uid: int) -> Dictionary:
	if not s.runes.has(rid) or not s.organs.has(organ_uid):
		return {"recipes": [], "creatures": 0}
	var rune := str(s.runes[rid]["rune"])
	var found := {}
	var n := 0
	var rad := aura_radius(organ_uid) + (float(rules("resonance_aura")) if rune == "rune.resonance" else 0.0)
	for uid in _sorted_keys(s.units):
		var u: Dictionary = s.units[uid]
		if str(u["team"]) != "abyss":
			continue
		var near := int(u.get("gate", -1)) == organ_uid
		for c in organs.cells_of(organ_uid):
			if Vector2(c).distance_to(creatures.pos_of(u)) <= rad:
				near = true
		if not near:
			continue
		n += 1
		var have: Dictionary = (u.get("runes", {}) as Dictionary).duplicate()
		var before := recipes_for(have)
		have[rune] = 1
		if rune == "rune.resonance":
			for other in structure_runes(organ_uid):
				if not TRANSFORM.has(other):
					have[other] = 1
		if rune == "rune.mirror":
			var tmp: Dictionary = {}
			for r2 in socketed(organ_uid):
				tmp[r2] = true
			var src := _mirror_probe(organ_uid)
			if src != "":
				have[src] = 1
		for r in recipes_for(have):
			if not before.has(r):
				found[r] = true
	# recipes inside the structure itself, for creatures that will come
	var own := structure_runes(organ_uid)
	own[rune] = 1
	if rune == "rune.mirror":
		var src2 := _mirror_probe(organ_uid)
		if src2 != "":
			own[src2] = 1
	for r in recipes_for(own):
		found[r] = true
	var keys: Array = found.keys()
	keys.sort()
	return {"recipes": keys, "creatures": n}


## What a Mirror set in `organ_uid` would copy (for the preview).
func _mirror_probe(organ_uid: int) -> String:
	var here: Vector2 = Vector2(organs.cells_of(organ_uid)[0])
	var best := ""
	var best_lv := 0
	var best_d := INF
	for uid in _sorted_keys(s.organs):
		if int(uid) == organ_uid or not economy.is_working(int(uid)):
			continue
		var d := Vector2(organs.cells_of(int(uid))[0]).distance_to(here)
		if d > lv("rune.mirror", 1) or d >= best_d:
			continue
		var other := _raw_runes(int(uid))
		var pick := ""
		var plv := 0
		for r in _sorted_keys(other):
			if not TRANSFORM.has(r) and int(other[r]) > plv:
				pick = r
				plv = int(other[r])
		if pick != "":
			best = pick
			best_lv = plv
			best_d = d
	return best


# ------------------------------------------------------------------ tick

func tick(dt: float) -> void:
	s.trig_budget = int(rules("tick_budget"))
	if _dirty or s.tick % 5 == 0 or (bosses != null and not bosses.bosses().is_empty()):
		refresh_auras()
	_summons(dt)
	_rebirths(dt)


func _summons(dt: float) -> void:
	for uid in _sorted_keys(s.organs):
		var sr := structure_runes(int(uid))
		if not sr.has("rune.summon"):
			s.rune_timers.erase(str(uid))
			continue
		var level := int(sr["rune.summon"])
		var key := str(uid)
		var tleft := float(s.rune_timers.get(key, lv("rune.summon", level))) - dt
		if tleft <= 0.0:
			tleft = lv("rune.summon", level)
			var alive := 0
			for u in s.units.values():
				if int(u.get("summoned_by", -1)) == int(uid):
					alive += 1
			if alive < level:
				var c: Vector2i = creatures.spawn_cell_near(int(uid))
				if c.x >= 0:
					var nu: int = creatures.spawn_creature(str(rules("summon_species")), c)
					if nu >= 0:
						s.units[nu]["summoned_by"] = int(uid)
						s.units[nu]["gate"] = int(uid)
						s.count("rune_summons")
						_dirty = true
		s.rune_timers[key] = tleft


func _rebirths(dt: float) -> void:
	for p in s.rebirths.duplicate():
		p["t"] = float(p["t"]) - dt
		if float(p["t"]) > 0.0:
			continue
		s.rebirths.erase(p)
		var u: Dictionary = (p["unit"] as Dictionary).duplicate(true)
		u["hp"] = float(u["max_hp"]) * 0.5
		u["reborn"] = true
		u["state"] = "idle"
		u["target"] = -1
		u["target_kind"] = ""
		u["path"] = []
		u["last_hit"] = {}
		u["burn_t"] = 0.0
		u["infect_t"] = 0.0
		s.units[int(u["uid"])] = u
		if str(u["def"]) == "species.zero":
			s.zero_dead = false
		s.count("rebirths")
		s.fx.emit("rebirth", int(u["uid"]), 0.0)
		if (u.get("recipes", []) as Array).has("recipe.phoenix"):
			_burn_around(creatures.pos_of(u), 2.0, int(u["runes"].get("rune.fire", 1)), str(u["def"]))
			s.fx.emit("phoenix", int(u["uid"]), 0.0)
		_dirty = true


# ------------------------------------------------------------------ triggers

func _spend() -> bool:
	if s.trig_budget <= 0:
		s.count("trigger_budget_hit")
		return false
	s.trig_budget -= 1
	return true


func _new_chain() -> Dictionary:
	_chain_id += 1
	return {"id": _chain_id, "depth": 0, "hit": {}}


func _enemies_near(p: Vector2, radius: float, team: String) -> Array:
	var out: Array = []
	for uid in _sorted_keys(s.units):
		var e: Dictionary = s.units[uid]
		if str(e["team"]) == team and creatures.pos_of(e).distance_to(p) <= radius:
			out.append(int(uid))
	return out


func ignite(target: int, level: int, by: String) -> void:
	if not s.units.has(target):
		return
	var e: Dictionary = s.units[target]
	e["burn_t"] = 3.0
	e["burn_dps"] = maxf(float(e.get("burn_dps", 0.0)), lv("rune.fire", level))
	e["burn_by"] = by


func chill(target: int, level: int) -> void:
	if not s.units.has(target):
		return
	s.units[target]["slow_t"] = maxf(float(s.units[target].get("slow_t", 0.0)), lv("rune.ice", level))


func _burn_around(p: Vector2, radius: float, level: int, by: String) -> void:
	for e in _enemies_near(p, radius, "order"):
		ignite(e, level, by)


## A creature of the Abyss landed a hit. `dealt` is the damage after armour.
func on_hit(att_uid: int, def_uid: int, dealt: float, victim_pos: Vector2) -> void:
	if not s.units.has(att_uid):
		return
	var a: Dictionary = s.units[att_uid]
	var rn: Dictionary = a.get("runes", {})
	if rn.is_empty():
		return
	var rc: Array = a.get("recipes", [])
	var by := str(a["def"])
	if rn.has("rune.fire") and _spend():
		ignite(def_uid, int(rn["rune.fire"]), by)
	if rn.has("rune.ice") and _spend():
		chill(def_uid, int(rn["rune.ice"]))
	if rn.has("rune.spread") and _spend():
		var n := int(lv("rune.spread", int(rn["rune.spread"])))
		for e in _enemies_near(victim_pos, 1.6, "order"):
			if n <= 0:
				break
			if e == def_uid:
				continue
			if rn.has("rune.fire"):
				ignite(e, int(rn["rune.fire"]), by)
			if rn.has("rune.ice"):
				chill(e, int(rn["rune.ice"]))
			if Reg.get_def(by).get("traits", []).has("trait.infect"):
				s.units[e]["infect_t"] = float(Defs.AI["infect_time"])
				s.units[e]["infect_by"] = by
			n -= 1
	if rn.has("rune.lightning"):
		_lightning(att_uid, def_uid, dealt, victim_pos, int(rn["rune.lightning"]), rc)


func _lightning(att_uid: int, first: int, dealt: float, from: Vector2, level: int, rc: Array) -> void:
	var chain := _new_chain()
	chain["hit"][first] = true
	var jumps := int(lv("rune.lightning", level))
	var mult := 0.4
	if rc.has("recipe.static_frost"):
		jumps += 1
	if rc.has("recipe.discharge"):
		jumps += 1
		mult = 0.6
	var p := from
	var by := str(s.units[att_uid]["def"]) if s.units.has(att_uid) else ""
	if water != null:
		water.arc(att_uid, first, dealt, by)
	for j in jumps:
		if chain["depth"] >= int(rules("chain_depth")) * 2 or not _spend():
			break
		var best := -1
		var bd := 3.01
		for e in _enemies_near(p, 3.0, "order"):
			if chain["hit"].has(e):
				continue
			var d: float = creatures.pos_of(s.units[e]).distance_to(p)
			if d < bd:
				bd = d
				best = e
		if best < 0:
			break
		chain["hit"][best] = true
		chain["depth"] = int(chain["depth"]) + 1
		var next_pos: Vector2 = creatures.pos_of(s.units[best])
		var recipe := "recipe.plasma" if rc.has("recipe.plasma") else ("recipe.static_frost" if rc.has("recipe.static_frost") else "")
		for used_recipe in ["recipe.plasma", "recipe.static_frost", "recipe.discharge"]:
			if rc.has(used_recipe):
				s.note_wave("recipes", used_recipe, 1.0)
		s.fx.emit("lightning_link", {"from": p, "to": next_pos, "recipe": recipe}, 0.0)
		p = next_pos
		s.fx.emit("lightning", best, 0.0)
		if rc.has("recipe.plasma"):
			ignite(best, 1, by)
		if rc.has("recipe.static_frost"):
			chill(best, 1)
		creatures.hurt(att_uid, best, maxf(1.0, dealt * mult), "chain lightning", "lightning", by)
		s.count("lightning_jumps")


## Rift: +50% against enemies that are both burning and slowed.
func damage_mult(a: Dictionary, d: Dictionary) -> float:
	if (a.get("recipes", []) as Array).has("recipe.rift") and float(d.get("burn_t", 0.0)) > 0.0 and float(d.get("slow_t", 0.0)) > 0.0:
		return 1.5
	return 1.0


## A unit is about to die: Accumulation, Wildfire, Sacrifice, Rebirth.
func on_death(u: Dictionary, killer: int) -> void:
	var team := str(u["team"])
	if team == "order":
		# killer's Accumulation; Wildfire spreads from burning invaders
		if s.units.has(killer):
			var k: Dictionary = s.units[killer]
			var krn: Dictionary = k.get("runes", {})
			if krn.has("rune.accumulation") and _spend():
				economy.apply("resource.energy", lv("rune.accumulation", int(krn["rune.accumulation"])), "Accumulation")
		if float(u.get("burn_t", 0.0)) > 0.0:
			var src := _wildfire_source()
			if src >= 0 and _spend():
				_burn_around(creatures.pos_of(u), 1.6, int(s.units[src]["runes"].get("rune.fire", 1)), str(s.units[src]["def"]))
				s.fx.emit("wildfire", creatures.cell_of(u), 0.0)
		return
	var rn: Dictionary = u.get("runes", {})
	var rc: Array = u.get("recipes", [])
	if rn.has("rune.sacrifice") and _spend():
		var dmg := lv("rune.sacrifice", int(rn["rune.sacrifice"]))
		if rc.has("recipe.last_blow"):
			dmg *= 2.0
		if rc.has("recipe.bone_legion") or (int(u.get("summoned_by", -1)) >= 0 and _structure_has_recipe(int(u["summoned_by"]), "recipe.bone_legion")):
			dmg *= 2.0
		var p: Vector2 = creatures.pos_of(u)
		s.fx.emit("sacrifice", creatures.cell_of(u), dmg)
		for e in _enemies_near(p, 1.6, "order"):
			if rc.has("recipe.last_blow") and s.units.has(e):
				s.units[e]["stun_t"] = 1.0
			creatures.hurt(-1, e, dmg, "sacrifice", "magic", str(u["def"]))
	if rn.has("rune.rebirth") and not bool(u.get("reborn", false)):
		var free := rc.has("recipe.undying")
		var cost: float = 0.0 if free else float(rules("rebirth_cost"))
		if economy.amount("resource.energy") >= cost and _spend():
			if cost > 0.0:
				economy.apply("resource.energy", -cost, "Rebirth")
			s.rebirths.append({"t": float(rules("rebirth_delay")), "unit": u.duplicate(true)})
			s.fx.emit("rebirth_pending", creatures.cell_of(u), 0.0)


func _wildfire_source() -> int:
	for uid in _sorted_keys(s.units):
		var u: Dictionary = s.units[uid]
		if str(u["team"]) == "abyss" and (u.get("recipes", []) as Array).has("recipe.wildfire"):
			return int(uid)
	return -1


func _structure_has_recipe(organ_uid: int, recipe: String) -> bool:
	var sr := structure_runes(organ_uid)
	for r in Defs.RECIPES[recipe]["runes"]:
		if not sr.has(r):
			return false
	return true


# ------------------------------------------------------------------ Design 6.6: sockets by machine

## The kind of socket a structure has: "war" (Gates and nests), "guard" (Core and defences), "craft" (economy).
func socket_kind(organ_uid: int) -> String:
	if not s.organs.has(organ_uid):
		return "guard"
	return kind_of_def(str(s.organs[organ_uid]["def"]))


static func kind_of_def(def_id: String) -> String:
	var d := Reg.get_def(def_id)
	if d.has("socket"):
		return str(d["socket"])
	return "war" if bool(d.get("summoner", false)) else "guard"


## "Gates and nests, the Core and defences" — where a rune can go (English, translated piece by piece).
static func fits_text(rune: String) -> String:
	var parts: Array = []
	for k in ["war", "guard", "craft"]:
		if (Defs.RUNE_SOCKETS[k] as Array).has(rune):
			parts.append(Loc.t(str(Defs.SOCKET_NAMES[k])))
	return ", ".join(parts)


## Level of an active economy rune in a working structure (0 if none). Resonance and Mirror count too.
func craft_level(organ_uid: int, rune: String) -> int:
	if not s.organs.has(organ_uid) or socketed(organ_uid).is_empty():
		return 0
	return int(structure_runes(organ_uid).get(rune, 0))


func craft_value(organ_uid: int, rune: String) -> float:
	var lv := craft_level(organ_uid, rune)
	return 0.0 if lv <= 0 else float(Defs.RUNES[rune]["lv"][clampi(lv, 1, 3) - 1])

