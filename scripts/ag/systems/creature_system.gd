extends Node
## Creatures of the Abyss, Zero, and (until stage 08) the simple behaviour of invaders (GDD 6, TECH_SPEC AG-05).
## Behaviour is a small state machine per unit:
##   idle -> engage (attack / move to target) -> retreat -> recover -> idle,
##   protect (go to an organ under attack), return (go back home), heal (support).
## Every decision is deterministic (sorted ids, no randomness), so a seed replays the same fight.

const Chime = preload("res://scripts/ag/systems/second_chime.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Rules = preload("res://scripts/ag/systems/combat_rules.gd")
const Pathing = preload("res://scripts/ag/systems/pathing.gd")

const ABYSS := "abyss"
const ORDER := "order"

signal unit_died(uid: int, def_id: String, team: String)

var s
var organs
var economy
var paths := Pathing.new()
var genetics = null   # GeneticsSystem
var evolution = null  # EvolutionSystem
var minds = null      # MindSystem
var runes = null      # RuneSystem
var story = null      # StorySystem (the boss mind becomes a scene)
var spores = null     # SporeSystem (Mushroom Depths)
var water = null      # WaterSystem (Flooded Mines)
var fire = null       # FireSpread (Ash Depths)
var relics = null     # RelicSystem: Grave Bell
var root_song = null  # RootSong (Primordial Core): verses slow everyone outside the starlight
var chorus = null     # ChorusSystem (Nerve Labyrinth): threads slow invaders, echoes haunt structures


func setup(state, organ_system, economy_system) -> void:
	s = state
	organs = organ_system
	economy = economy_system
	paths.setup(state)


static func ai(key: String) -> float:
	return float(Defs.AI[key])


# ------------------------------------------------------------------ helpers

static func pos_of(u: Dictionary) -> Vector2:
	return Vector2(float(u["pos"][0]), float(u["pos"][1]))


static func cell_of(u: Dictionary) -> Vector2i:
	var p := pos_of(u)
	return Vector2i(roundi(p.x), roundi(p.y))


static func home_of(u: Dictionary) -> Vector2i:
	return Vector2i(int(u["home"][0]), int(u["home"][1]))


func _uids() -> Array:
	var out: Array = s.units.keys()
	out.sort()
	return out


func team_units(team: String) -> Array:
	var out: Array = []
	for uid in _uids():
		if str(s.units[uid]["team"]) == team:
			out.append(uid)
	return out


func zero_uid() -> int:
	for uid in _uids():
		if str(s.units[uid]["def"]) == "species.zero":
			return int(uid)
	return -1


## Free floor next to an organ (or the organ cell's neighbours), nearest to its first cell.
func spawn_cell_near(uid: int) -> Vector2i:
	var cells: Array = organs.cells_of(uid)
	var stand: Array = paths.stand_cells(cells)
	if stand.is_empty():
		return Vector2i(-1, -1)
	stand.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return stand[0]


func _new_unit(def_id: String, team: String, cell: Vector2i, d: Dictionary) -> int:
	var st: Dictionary = d.get("stats", {})
	var uid: int = s.next_uid
	s.next_uid += 1
	var hp := float(st.get("hp", 50))
	s.units[uid] = {
		"uid": uid, "def": def_id, "team": team, "pos": [float(cell.x), float(cell.y)], "home": [cell.x, cell.y],
		"hp": hp, "max_hp": hp, "atk": float(st.get("atk", 5)), "armor": float(st.get("armor", 0)),
		"speed": float(st.get("speed", 1.0)), "sight": float(st.get("sight", 5.0)),
		"traits": (d.get("traits", []) as Array).duplicate(), "role": str(d.get("role", "invader")),
		"damage": str(d.get("damage", "physical")),
		"state": "idle", "target": -1, "target_kind": "", "path": [], "path_t": 0.0, "cd": 0.0,
		"hidden": Rules.has_trait({"traits": d.get("traits", [])}, "trait.stealth"), "hide_t": 0.0,
		"first_strike_ready": Rules.has_trait({"traits": d.get("traits", [])}, "trait.first_strike"),
		"infect_t": 0.0, "still_t": 0.0, "last_cell": [cell.x, cell.y], "resets": 0,
		"aggro": -1, "aggro_t": 0.0, "kills": 0, "xp": 0, "level": 1, "storm_cd": 0.0,
		"sees_hidden": bool(d.get("sees_hidden", false)),
		"mutations": [], "defects": [], "bonus_hp": 0.0, "bonus_atk": 0.0, "resist": {}, "weak": (d.get("weak", {}) as Dictionary).duplicate(),
		"heal_mult": 1.0, "thorns": 0.0, "regen": 0.0, "regen_flat": 0.0, "upkeep_extra": 0.0, "spores": false, "predator": 0.0,
		"ignores_alarm": false, "impulse_cost": 0, "insulated": false, "slow_t": 0.0,
		"order": "", "order_target": -1, "order_t": 0.0, "last_hit": {}, "infect_by": "",
		"runes": {}, "recipes": [], "rune_atk": 1.0, "rune_speed": 1.0, "rune_armor": 0.0, "rune_regen": 0.0,
		"burn_t": 0.0, "burn_dps": 0.0, "burn_by": "", "stun_t": 0.0, "shield": 0.0, "gate": -1, "summoned_by": -1, "reborn": false,
		"reach": float(d.get("range", ai("attack_range"))), "cleave": float(d.get("cleave", 0.0)),
	}
	return uid


## How far a unit strikes from (ranged creatures shoot from afar; everyone else is in melee).
func reach(u: Dictionary) -> float:
	return float(u.get("reach", ai("attack_range")))


func spawn_creature(species_id: String, cell: Vector2i) -> int:
	var d := Reg.get_def(species_id)
	if d.is_empty() or not s.grid.walkable(cell):
		return -1
	var uid := _new_unit(species_id, ABYSS, cell, d)
	if species_id != "species.zero" and s.phase != "sandbox" and int(s.mods.get("no_quirks", 0)) == 0:
		_roll_quirks(s.units[uid])
	if Defs.SKILLS.has(species_id):
		s.units[uid]["skill_cd"] = float(Defs.SKILLS[species_id]["cd"]) * 0.5
	if genetics != null:
		genetics.on_creature_born(s.units[uid])
	var hp_pct := int(s.mods.get("creature_hp_pct", 0))
	if hp_pct > 0 and species_id != "species.zero":   # Sleep gift "Hardy Lines"
		var u: Dictionary = s.units[uid]
		u["bonus_hp"] = float(u["bonus_hp"]) + float(d["stats"]["hp"]) * float(hp_pct) / 100.0
		_restat(u)
		u["hp"] = float(u["max_hp"])
	var zv := int(s.mods.get("zero_voice_hp", 0))
	if zv > 0 and species_id == "species.zero":   # Z2: the Abyss speaks with Ren's voice
		var zu: Dictionary = s.units[uid]
		zu["bonus_hp"] = float(zu["bonus_hp"]) + float(d["stats"]["hp"]) * float(zv) / 100.0
		_restat(zu)
		zu["hp"] = float(zu["max_hp"])
	s.count("creatures_born")
	_bus("creature_born", [uid, species_id])
	s.fx.emit("creature_born", uid, 0.0)
	return uid


func spawn_enemy(enemy_id: String, cell: Vector2i) -> int:
	var d := Reg.get_def(enemy_id)
	if d.is_empty() or not s.grid.walkable(cell):
		return -1
	var uid := _new_unit(enemy_id, ORDER, cell, d)
	var ep := int(s.mods.get("echo_enemy_hp_pct", 0))
	if ep != 0:   # Echoes of Genesis
		var eu: Dictionary = s.units[uid]
		eu["max_hp"] = float(eu["max_hp"]) * (1.0 + float(ep) / 100.0)
		eu["hp"] = float(eu["max_hp"])
	s.count("invaders")
	s.fx.emit("invader_arrives", uid, 0.0)
	return uid


# ------------------------------------------------------------------ breeding

## {"ok", "reason", "arg"?}
func can_breed(incubator_uid: int, species_id: String) -> Dictionary:
	if not s.organs.has(incubator_uid) or not bool(Reg.get_def(str(s.organs[incubator_uid]["def"])).get("summoner", false)):
		return {"ok": false, "reason": "Only a Summoning Gate or a nest can call creatures."}
	var d := Reg.get_def(species_id)
	if d.is_empty() or not d.has("breed"):
		return {"ok": false, "reason": "This creature cannot be summoned."}
	var here := str(s.organs[incubator_uid]["def"])
	if not summons_here(here, species_id):
		if d.has("home"):
			return {"ok": false, "reason": "Only the %s calls this creature.", "arg": str(Reg.get_def(str(d["home"])).get("name", ""))}
		return {"ok": false, "reason": "This nest does not call that creature."}
	if (s.mods.get("closed", []) as Array).has(species_id) and s.phase != "sandbox":
		return {"ok": false, "reason": "Not opened yet."}
	if d.has("unlock") and s.phase != "sandbox" and not (s.mods.get("species", []) as Array).has(species_id):
		return {"ok": false, "reason": "Opens when a sprout takes root in %s.", "arg": str(Reg.get_def(str(d["unlock"])).get("name", ""))}
	var cost: Dictionary = summon_cost(incubator_uid, species_id)
	var m: String = economy.missing(cost)
	if m != "":
		return {"ok": false, "reason": "Not enough %s.", "arg": str(Reg.get_def(m).get("name", m))}
	return {"ok": true, "reason": ""}


## Pays now; the Incubator grows the brood while it works.
func queue_breed(incubator_uid: int, species_id: String) -> bool:
	if not can_breed(incubator_uid, species_id)["ok"]:
		return false
	var paid := summon_cost(incubator_uid, species_id)
	if not economy.pay(paid, "Summoning"):
		return false
	if not s.breeding.has(incubator_uid):
		s.breeding[incubator_uid] = {"queue": [], "progress": 0.0}
	var data: Dictionary = s.breeding[incubator_uid]
	# Old saves lack prices. Do not recalculate those orders using today's mutations.
	if not data.has("paid"):
		data.paid = []
		data.paid.resize(data.queue.size())
	data.queue.append(species_id)
	data.paid.append(paid)
	return true


func summon_refund(gate: int, index: int) -> Dictionary:
	var data: Dictionary = s.breeding.get(gate, {})
	var payments: Array = data.get("paid", [])
	if not s.organs.has(gate) or index < 0 or index >= payments.size() or payments.size() != data.queue.size():
		return {}
	var cost = payments[index]
	if cost is not Dictionary:
		return {}
	var refund := {}
	for resource in cost:
		var amount := float(cost[resource])
		if amount > 0.0 and is_finite(amount):
			refund[resource] = minf(amount, maxf(0.0, economy.cap(resource) - economy.amount(resource)))
	return refund


func cancel_summon(gate: int, index: int) -> bool:
	var data: Dictionary = s.breeding.get(gate, {})
	if not s.organs.has(gate) or index < 0 or index >= data.get("queue", []).size():
		return false
	var refund := summon_refund(gate, index)
	data.queue.remove_at(index)
	if data.has("paid"):
		data.paid.remove_at(index)
	if index == 0:
		data.progress = 0.0
	for resource in refund:
		if refund[resource] > 0.0:
			economy.apply(resource, refund[resource], "Summoning")
	return true


## Design 5.4: which summoner calls which creature. A nest calls only its list; the Gate calls every line that
## has no nest of its own ("home").
static func summons_here(summoner_def: String, species_id: String) -> bool:
	var sd := Reg.get_def(summoner_def)
	if sd.has("nest"):
		return (sd["nest"] as Array).has(species_id)
	return not Reg.get_def(species_id).has("home")


## The price of a call at this summoner: the line's cost plus what the nest asks on top (the Bone Cradle's ore).
func summon_cost(summoner_uid: int, species_id: String) -> Dictionary:
	var cost: Dictionary = breed_cost(species_id).duplicate()
	if s.organs.has(summoner_uid):
		var extra: Dictionary = Reg.get_def(str(s.organs[summoner_uid]["def"])).get("nest_cost", {})
		for r in extra:
			cost[r] = float(cost.get(r, 0.0)) + float(extra[r])
	return cost


func breed_cost(species_id: String) -> Dictionary:
	if genetics != null:
		return genetics.breed_cost(species_id)
	return Reg.get_def(species_id).get("breed", {}).get("cost", {})


func breed_progress(incubator_uid: int) -> float:
	var b: Dictionary = s.breeding.get(incubator_uid, {})
	if b.is_empty() or (b["queue"] as Array).is_empty():
		return 0.0
	var t := breed_time(str(b["queue"][0]))
	return clampf(float(b["progress"]) / t, 0.0, 1.0)


## Summoning time, shortened by the Sleep gift "Open Gates".
func breed_time(species_id: String) -> float:
	var furnace: float = economy.furnace_mult() if economy != null and economy.has_method("furnace_mult") else 1.0
	return float(Reg.get_def(species_id)["breed"]["time"]) * (1.0 - float(s.mods.get("breed_time_pct", 0)) / 100.0) / furnace


## Nominal real seconds at game speed ×1, while this gate is powered and has room.
func summon_seconds(incubator_uid: int, species_id: String) -> float:
	return breed_time(species_id) / _summon_rate(incubator_uid)


## First descent only: a living roster shares one supply line across every
## summoner. Orders are paid once and never cancelled; losses release pressure.
## A higher Gate increases its throughput, not the strength of existing troops.
func muster(gate: int) -> Dictionary:
	if int(s.expedition.get("version", 0)) != 1 or int(s.expedition.get("act", -1)) != 0 \
			or s.biome_id != "biome.catacombs" or s.phase == "sandbox" or not s.organs.has(gate):
		return {}
	var stationed := {}
	var count := 0
	for uid in team_units(ABYSS):
		var u: Dictionary = s.units[uid]
		if str(u["def"]) == "species.zero" or float(u["hp"]) <= 0.0:
			continue
		count += 1
		if _at_home(u):
			stationed[int(u["hall"])] = true
	var posts := {}
	for uid in s.organs:
		var site: Dictionary = s.organs[uid]
		if str(site["def"]) != "organ.ore_drill" or not site["connected"] or not economy.is_working(uid):
			continue
		var hall := hall_at(organs.cells_of(uid)[0])
		if hall >= 0 and hall != s.grid.heart_room and stationed.has(hall) and economy.seam_left(uid) > 0.0:
			posts[hall] = true
	var limit := 5 + 2 * (int(s.organs[gate].get("level", 1)) - 1) + 2 * posts.size()
	var pressure := maxi(0, count - limit + 1)
	return {"count": count, "limit": limit, "posts": posts.size(), "delay": 1.0 + 0.5 * pressure}


func _summon_rate(incubator_uid: int) -> float:
	if not s.organs.has(incubator_uid):
		return 1.0
	var nd := Reg.get_def(str(s.organs[incubator_uid]["def"]))
	var delay := float(muster(incubator_uid).get("delay", 1.0))
	return maxf(0.01, economy.level_mult(incubator_uid) * float(nd.get("nest_speed", 1.0)) / delay)


func _tick_breeding(dt: float) -> void:
	var keys: Array = s.breeding.keys()
	keys.sort()
	for inc in keys:
		if not s.organs.has(inc):
			s.breeding.erase(inc)   # the Incubator died: the brood dies with it
			continue
		var b: Dictionary = s.breeding[inc]
		var q: Array = b["queue"]
		if q.is_empty() or not economy.is_working(int(inc)):
			continue
		var t := breed_time(str(q[0]))
		var nd := Reg.get_def(str(s.organs[inc]["def"]))
		b["progress"] = minf(t, float(b["progress"]) + dt * _summon_rate(int(inc)))   # strengthened / nest summons faster
		if float(b["progress"]) >= t:
			var c := spawn_cell_near(int(inc))
			var born := spawn_creature(str(q[0]), c) if c.x >= 0 else -1
			if born >= 0:
				s.units[born]["gate"] = int(inc)
				_nest_gift(s.units[born], nd)
				_gene_boost(s.units[born], int(inc))
				if s.phase != "sandbox":
					auto_assign(born, hall_at(organs.cells_of(int(inc))[0]))
				q.remove_at(0)
				if b.has("paid"):
					b.paid.remove_at(0)
				b["progress"] = 0.0


## Design 5.6: role synergies. Hunters fight as a pack, defenders shield those beside them, parasites sap
## their prey so everyone hits it harder. Returns the damage multiplier of one blow.
func synergy_mult(a: Dictionary, victim: Dictionary) -> float:
	var m := 1.0
	var rad := float(Defs.SYNERGY["radius"])
	if str(a["team"]) == ABYSS and _role(a) == "hunter" and _ally_with_role(a, "hunter", rad):
		m *= 1.0 + float(Defs.SYNERGY["pack"])
	if str(victim["team"]) == ABYSS and _role(victim) != "defender" and _ally_with_role(victim, "defender", rad):
		m *= 1.0 - float(Defs.SYNERGY["shield_wall"])
	if str(victim["team"]) == ORDER and float(victim.get("sapped_t", 0.0)) > 0.0:
		m *= 1.0 + float(Defs.SYNERGY["sapped"])
	if str(a["team"]) == ABYSS and _role(a) == "parasite":
		victim["sapped_t"] = float(Defs.SYNERGY["sapped_time"])
	if s.phase != "sandbox":   # Design 6.3: home ground — a garrison fights harder in its own hall
		if str(a["team"]) == ABYSS and _at_home(a):
			m *= 1.0 + float(Defs.GARRISON["home_atk"])
		if str(victim["team"]) == ABYSS and _at_home(victim):
			m *= 1.0 - float(Defs.GARRISON["home_guard"])
	return m


## Calculated for each recipient, so a cleave cannot borrow another creature's cover.
func _outpost_strike_mult(attacker: Dictionary, victim: Dictionary) -> float:
	if str(attacker["team"]) != ORDER or str(victim["team"]) != ABYSS or economy == null or economy.halls == null or not _at_home(victim):
		return 1.0
	var tier: int = economy.halls.fortification_level(int(victim["hall"]))
	return 1.0 - float(Defs.OUTPOST_GUARD[tier - 1])


func _at_home(u: Dictionary) -> bool:
	var ri := int(u.get("hall", -1))
	return ri >= 0 and hall_at(cell_of(u)) == ri


func _role(u: Dictionary) -> String:
	return str(Reg.get_def(str(u["def"])).get("role", ""))


func _ally_with_role(u: Dictionary, role: String, rad: float) -> bool:
	var me := pos_of(u)
	for o in team_units(str(u["team"])):
		var ou: Dictionary = s.units[o]
		if int(ou["uid"]) != int(u["uid"]) and _role(ou) == role and pos_of(ou).distance_to(me) <= rad:
			return true
	return false


## Design 5.8: the creature an Altar of Sacrifice would take (the nearest within its radius; never Ren), or -1.
func sacrifice_target(altar: int) -> int:
	if not s.organs.has(altar):
		return -1
	var sd: Dictionary = Reg.get_def(str(s.organs[altar]["def"])).get("sacrifice", {})
	if sd.is_empty():
		return -1
	var at: Vector2 = Vector2(organs.cells_of(altar)[0])
	var best := -1
	var bd := float(sd["radius"]) + 0.01
	for cu in team_units(ABYSS):
		var u: Dictionary = s.units[cu]
		if str(u["def"]) == "species.zero" or bool(u.get("boss", false)):
			continue
		var dd: float = pos_of(u).distance_to(at)
		if dd < bd:
			bd = dd
			best = cu
	return best


## What the sacrifice would return: {res: amount}.
func sacrifice_gain(altar: int, victim: int) -> Dictionary:
	if victim < 0 or not s.units.has(victim):
		return {}
	var sd: Dictionary = Reg.get_def(str(s.organs[altar]["def"]))["sacrifice"]
	var out := {}
	var cost: Dictionary = breed_cost(str(s.units[victim]["def"]))
	for r in cost:
		out[str(r)] = float(cost[r]) * float(sd["mult"])
	out["resource.energy"] = float(out.get("resource.energy", 0.0)) + float(sd["mana"])
	return out


func sacrifice(altar: int) -> bool:
	if not economy.is_working(altar):
		return false
	var v := sacrifice_target(altar)
	if v < 0:
		return false
	var gain := sacrifice_gain(altar, v)
	for r in gain:
		economy.apply(str(r), float(gain[r]), "Altar of Sacrifice")
	var u: Dictionary = s.units[v]
	u["last_hit"] = {"by": "Altar of Sacrifice", "reason": "given to the altar", "kind": "magic"}
	s.fx.emit("sacrifice", v, 0.0)
	s.count("sacrifices")
	_die(v, -1)
	return true


## Design 5.11: a working Genetic Chamber near the summoner makes the newborn stronger.
func _gene_boost(u: Dictionary, summoner: int) -> void:
	var at: Vector2 = Vector2(organs.cells_of(summoner)[0])
	for o in s.organs:
		var gb: Dictionary = Reg.get_def(str(s.organs[o]["def"])).get("gene_boost", {})
		if gb.is_empty() or not economy.is_working(int(o)):
			continue
		if Vector2(organs.cells_of(int(o))[0]).distance_to(at) > float(gb["radius"]):
			continue
		var st: Dictionary = Reg.get_def(str(u["def"])).get("stats", {})
		u["bonus_hp"] = float(u["bonus_hp"]) + float(st.get("hp", 0.0)) * float(gb["mult"])
		u["bonus_atk"] = float(u.get("bonus_atk", 0.0)) + float(st.get("atk", 0.0)) * float(gb["mult"])
		u["gene_boosted"] = true
		_restat(u)
		u["hp"] = float(u["max_hp"])
		s.fx.emit("gene_boost", int(u["uid"]), 0.0)
		return   # one chamber is enough; more do not stack


## A nest's brood is born tougher (Bone Cradle) or fiercer (Hunter's Nest).
func _nest_gift(u: Dictionary, nest_def: Dictionary) -> void:
	var st: Dictionary = Reg.get_def(str(u["def"])).get("stats", {})
	var changed := false
	if float(nest_def.get("born_hp", 0.0)) > 0.0:
		u["bonus_hp"] = float(u["bonus_hp"]) + float(st.get("hp", 0.0)) * float(nest_def["born_hp"])
		changed = true
	if float(nest_def.get("born_atk", 0.0)) > 0.0:
		u["bonus_atk"] = float(u.get("bonus_atk", 0.0)) + float(st.get("atk", 0.0)) * float(nest_def["born_atk"])
		changed = true
	if float(nest_def.get("born_burst", 0.0)) > 0.0:
		u["death_burst"] = float(nest_def["born_burst"])   # the Fungal Womb's brood bursts when it falls
	if changed:
		_restat(u)
		u["hp"] = float(u["max_hp"])


## Design 5.4: Bone Turrets shoot the nearest invader in range (any phase, while working).
func _turrets(dt: float) -> void:
	var ks: Array = s.organs.keys()
	ks.sort()
	for o in ks:
		var od: Dictionary = s.organs[o]
		var tdef: Dictionary = Reg.get_def(str(od["def"])).get("turret", {})
		if tdef.is_empty() or not economy.is_working(int(o)):
			continue
		od["shot_cd"] = float(od.get("shot_cd", 0.0)) - dt
		if float(od["shot_cd"]) > 0.0:
			continue
		var at: Vector2 = Vector2(organs.cells_of(int(o))[0])
		var best := -1
		var bd := float(tdef["range"]) + 0.01
		for e in team_units(ORDER):
			if bool(s.units[e].get("hidden", false)):
				continue
			var dd: float = pos_of(s.units[e]).distance_to(at)
			if dd < bd:
				bd = dd
				best = e
		if best < 0:
			continue
		od["shot_cd"] = float(tdef["period"])
		s.fx.emit("turret_shot", organs.cells_of(int(o))[0], float(best))
		var source := str(od["def"])
		_hurt_unit(-1, best, economy.turret_damage(int(o)),
			"a bone turret" if source == "organ.bone_turret" else "the Core", "physical", source)
		if runes != null and s.units.has(best) and not runes.socketed(int(o)).is_empty():   # Design 6.6: a guard socket arms the shots
			var tr: Dictionary = runes.structure_runes(int(o))
			if int(tr.get("rune.fire", 0)) > 0:
				runes.ignite(best, int(tr["rune.fire"]), source)
				if source == "organ.bone_turret":
					s.note_wave("turret_runes", "rune.fire", 1.0)
			if int(tr.get("rune.ice", 0)) > 0 and s.units.has(best):
				runes.chill(best, int(tr["rune.ice"]))
				if source == "organ.bone_turret":
					s.note_wave("turret_runes", "rune.ice", 1.0)
			if int(tr.get("rune.lightning", 0)) > 0 and s.units.has(best):
				var bp := pos_of(s.units[best])
				var left := int(tr["rune.lightning"])
				for e in team_units(ORDER):
					if left <= 0:
						break
					if e != best and pos_of(s.units[e]).distance_to(bp) <= 2.5:
						_hurt_unit(-1, e, float(tdef["damage"]) * 0.4, "lightning", "lightning", source)
						if source == "organ.bone_turret":
							s.note_wave("turret_runes", "rune.lightning", 1.0)
						left -= 1


# ------------------------------------------------------------------ Zero

func can_embody_zero() -> Dictionary:
	if s.zero_dead:
		return {"ok": false, "reason": "Zero has fallen in this sprout. He will return in the next one."}
	if zero_uid() >= 0:
		return {"ok": false, "reason": "Zero is already here."}
	if organs.heart_uid() < 0:
		return {"ok": false, "reason": "There is no Core to call him from."}
	var m: String = economy.missing(Defs.ZERO["species.zero"]["embody_cost"])
	if m != "":
		return {"ok": false, "reason": "Not enough %s.", "arg": str(Reg.get_def(m).get("name", m))}
	if spawn_cell_near(organs.heart_uid()).x < 0:
		return {"ok": false, "reason": "No room around the Core."}
	return {"ok": true, "reason": ""}


func embody_zero() -> int:
	if not can_embody_zero()["ok"]:
		return -1
	economy.pay(Defs.ZERO["species.zero"]["embody_cost"], "Zero")
	var uid := spawn_creature("species.zero", spawn_cell_near(organs.heart_uid()))
	s.fx.emit("zero_embodied", uid, 0.0)
	return uid


func zero_storm() -> bool:
	var z := zero_uid()
	if z < 0:
		return false
	var u: Dictionary = s.units[z]
	if float(u["storm_cd"]) > 0.0:
		return false
	var form := evolution_of(u)
	if not form.is_empty():
		return _zero_form_skill(u, form["skill"])
	var st: Dictionary = Defs.ZERO["species.zero"]["storm"]
	var hit := false
	for e in team_units(ORDER):
		if s.units.has(e) and pos_of(s.units[e]).distance_to(pos_of(u)) <= float(st["radius"]):
			_hurt_unit(z, e, float(u["atk"]) * float(st["mult"]), "Bone Storm", "physical")
			hit = true
	u["storm_cd"] = float(st["cooldown"])
	s.fx.emit("bone_storm", z, 0.0)
	return hit


## Ren's personal forms replace his manual Q, never cast from the ordinary creature AI.
func zero_form_target(u: Dictionary, sk: Dictionary) -> int:
	if float(u.get("stun_t", 0.0)) > 0.0 or float(u["storm_cd"]) > 0.0:
		return -1
	var uid := int(u["uid"])
	var kind := str(sk["kind"])
	var at := pos_of(u)
	var target := -1
	if kind == "ren_guard":
		var lowest := INF
		for e in _visible_enemies(u, at, float(sk["radius"]) + 2.0):
			var foe: Dictionary = s.units[e]
			var ally := int(foe["target"])
			if str(foe["target_kind"]) != "unit" or str(foe["state"]) == "flee" or ally == uid or not s.units.has(ally):
				continue
			var friend: Dictionary = s.units[ally]
			if str(friend["team"]) != ABYSS or float(friend.get("rampart_t", 0.0)) > 0.0:
				continue
			var spot := pos_of(friend)
			var ratio := float(friend["hp"]) / maxf(1.0, float(friend["max_hp"]))
			if at.distance_to(spot) > float(sk["radius"]) or ratio > lowest or (ratio == lowest and ally >= target) \
					or not _clear_skill_line(at, spot, true) or not _clear_skill_line(spot, pos_of(foe), true):
				continue
			target = ally
			lowest = ratio
	elif kind == "ren_sentence":
		var highest := 0.0
		for e in _visible_enemies(u, at, float(sk["radius"])):
			var foe: Dictionary = s.units[e]
			var hp := float(foe["max_hp"])
			if hp < highest or (hp == highest and int(e) >= target) or not _clear_skill_line(at, pos_of(foe), true):
				continue
			target = int(e)
			highest = hp
	return target


func _zero_form_skill(u: Dictionary, sk: Dictionary) -> bool:
	var target := zero_form_target(u, sk)
	if target < 0:
		return false
	var uid := int(u["uid"])
	var kind := str(sk["kind"])
	var at := pos_of(u)
	var impact := pos_of(s.units[target])
	if kind == "ren_guard":
		s.units[target]["rampart_hp"] = float(sk["amount"])
		s.units[target]["rampart_t"] = float(sk["time"])
	elif kind == "ren_sentence":
		_hurt_unit(uid, target, float(u["atk"]) * float(sk["mult"]), str(sk["name"]), "physical")
	else:
		return false
	u["storm_cd"] = float(sk["cd"])
	s.count("skills_used")
	s.fx.emit("role_skill_impact", {"uid": uid, "kind": kind, "from": at,
		"at": impact, "radius": float(sk["radius"]), "arc_points": PackedVector2Array()}, 0.0)
	s.fx.emit("skill", uid, 0.0)
	return true


## A mind given to Zero: experience and a little healing (GDD 7).
func feed_zero(z: Dictionary, xp: int, heal: float) -> void:
	_gain_xp(z, xp)
	z["hp"] = minf(float(z["max_hp"]), float(z["hp"]) + float(z["max_hp"]) * heal)


func _gain_xp(u: Dictionary, amount: int) -> void:
	if str(u["def"]) != "species.zero":
		_grow(u, amount)
		return
	var z: Dictionary = Defs.ZERO["species.zero"]
	var levels: Array = z["xp_levels"]
	u["xp"] = int(u["xp"]) + amount
	while int(u["level"]) - 1 < levels.size() and int(u["xp"]) >= int(levels[int(u["level"]) - 1]):
		u["level"] = int(u["level"]) + 1
		var lu: Dictionary = z["level_up"]
		u["bonus_hp"] = float(u["bonus_hp"]) + float(z["stats"]["hp"]) * float(lu["hp"])
		u["bonus_atk"] = float(u["bonus_atk"]) + float(lu["atk"])
		_restat(u)
		u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + float(u["max_hp"]) * float(lu["heal"]))
		s.fx.emit("zero_level", int(u["uid"]), float(u["level"]))


## Old saves did not track trophies separately. Count their original kill growth,
## keep the earned HP, and don't let a save/load or crossing reopen the cap.
func trophy_hp(u: Dictionary, old_kills: int = -1) -> float:
	var kills := old_kills if old_kills >= 0 else int(u.get("kills", 0))
	return clampf(float(u.get("gorge", float(kills) * ai("gorge_hp"))), 0.0, ai("gorge_cap"))


func _trophy_on_kill(u: Dictionary, previous_kills: int) -> void:
	var tally := trophy_hp(u, previous_kills)
	var gain := minf(ai("gorge_hp"), ai("gorge_cap") - tally)
	u["gorge"] = tally + gain
	if gain > 0.0:
		u["bonus_hp"] = float(u["bonus_hp"]) + gain
		_restat(u)
	# Keep the finisher's sustain even when permanent growth reaches its ceiling.
	u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + ai("gorge_hp"))


## Recompute stats after a permanent change (level, gorge, mutation).
func _restat(u: Dictionary) -> void:
	if genetics != null:
		genetics.recompute_unit(u)
	else:
		var st: Dictionary = Reg.get_def(str(u["def"]))["stats"]
		var ratio := float(u["hp"]) / maxf(1.0, float(u["max_hp"]))
		u["max_hp"] = float(st["hp"]) + float(u["bonus_hp"])
		u["hp"] = ratio * float(u["max_hp"])
		u["atk"] = float(st["atk"]) + float(u["bonus_atk"])


# ------------------------------------------------------------------ upkeep (read by economy)

func upkeep_rate() -> float:
	var total := 0.0
	for uid in team_units(ABYSS):
		total += float(Reg.get_def(str(s.units[uid]["def"]))["stats"].get("upkeep", 0.0)) + float(s.units[uid].get("upkeep_extra", 0.0))
	return total * (1.0 + float(s.mods.get("echo_creature_upkeep_pct", 0)) / 100.0)


# ------------------------------------------------------------------ tick

func tick(dt: float, prep_dt: float = -1.0) -> void:
	paths.ensure()
	var prep_actions: bool = s.phase == "prep" and prep_dt > dt
	for k in s.alerts.keys():
		s.alerts[k] = float(s.alerts[k]) - dt
		if float(s.alerts[k]) <= 0.0 or not s.organs.has(k):
			s.alerts.erase(k)
	_tick_breeding(prep_dt if prep_actions else dt)
	_turrets(dt)
	_posts()
	_rally()
	if int(s.tick) % 10 == 5 and s.phase != "sandbox":   # Design 6.3: every creature without a place (old saves, odd births) finds one
		for cu in team_units(ABYSS):
			if not s.units[cu].has("hall") and str(s.units[cu]["def"]) != "species.zero":
				auto_assign(cu, hall_at(cell_of(s.units[cu])))
			if not s.units[cu].has("skill_cd") and Defs.SKILLS.has(str(s.units[cu]["def"])):
				s.units[cu]["skill_cd"] = 0.0   # creatures from saves made before Design 6.4
	var peaceful_prep: bool = prep_actions and team_units(ORDER).is_empty()
	for uid in _uids():
		if not s.units.has(uid):
			continue
		var u: Dictionary = s.units[uid]
		_timers(u, dt)
		if not s.units.has(uid):
			continue
		if float(u["hp"]) <= 0.0:
			_die(uid, -1)
			continue
		if float(u.get("stun_t", 0.0)) > 0.0:
			continue
		if str(u["team"]) == ABYSS:
			_think_creature(u, dt)
			if u.has("skill_cd") and s.phase != "sandbox":
				use_skill(u)   # Design 6.4
				if not s.units.has(uid):
					continue
		else:
			_think_invader(u)
		var move_dt := dt
		if peaceful_prep and str(u["team"]) == ABYSS and str(u["state"]) in ["return", "retreat", "protect", "heal"]:
			move_dt = prep_dt
		_act(u, dt, move_dt)
		_watch_stuck(u, move_dt)


func _timers(u: Dictionary, dt: float) -> void:
	if u.has("mimic_lure_t"):
		u["mimic_lure_t"] = maxf(0.0, float(u["mimic_lure_t"]) - dt)
		if float(u["mimic_lure_t"]) == 0.0:
			u.erase("mimic_lure_t")
			u.erase("mimic_lure_uid")
	u["cd"] = maxf(0.0, float(u["cd"]) - dt * (root_song.mult(u) if root_song != null else 1.0))
	u["storm_cd"] = maxf(0.0, float(u["storm_cd"]) - dt)
	u["aggro_t"] = maxf(0.0, float(u["aggro_t"]) - dt)
	if float(u.get("sapped_t", 0.0)) > 0.0:
		u["sapped_t"] = maxf(0.0, float(u["sapped_t"]) - dt)
	if float(u["infect_t"]) > 0.0:
		u["infect_t"] = maxf(0.0, float(u["infect_t"]) - dt)
		var source := str(u.get("infect_by", ""))
		var damage: float = ai("infect_dps") * dt
		_note_defence(u, source, damage)
		u["hp"] = float(u["hp"]) - damage
		u["last_hit"] = {"by": source, "reason": "infection", "kind": "poison"}
	if str(u["team"]) == ABYSS and s.starving:
		u["hp"] = float(u["hp"]) - ai("starve_dps") * s.starve_frac * dt
		u["last_hit"] = {"by": "", "reason": "starvation", "kind": ""}
	if float(u.get("order_t", 0.0)) > 0.0:
		u["order_t"] = maxf(0.0, float(u["order_t"]) - dt)
		if float(u["order_t"]) == 0.0:
			u["order"] = ""
	var regen := _own_regeneration(u)
	if regen > 0.0 and float(u["hp"]) > 0.0:
		var before := float(u["hp"])
		_heal_unit(u, regen * dt)
		if s.phase == "wave" and before < float(u["hp"]):
			var moss := _gear_effect(u, "item.healing_moss", "regen_flat", 0.0)
			if moss > 0.0:
				var without := minf(float(u["max_hp"]), before + (regen - moss) * dt * float(u["heal_mult"]))
				_emit_gear("item.healing_moss", int(u["uid"]), float(u["hp"]) - without)
	if u.has("grave_rally_t"):
		u["grave_rally_t"] = maxf(0.0, float(u["grave_rally_t"]) - dt)
		if float(u["grave_rally_t"]) == 0.0:
			u.erase("grave_rally_t")
			u.erase("grave_rally_bonus")
	if u.has("echo_passage_t"):
		u["echo_passage_t"] = maxf(0.0, float(u["echo_passage_t"]) - dt)
		if float(u["echo_passage_t"]) == 0.0:
			u.erase("echo_passage_t")
	if u.has("lamp_shutter_t"):
		u["lamp_shutter_t"] = maxf(0.0, float(u["lamp_shutter_t"]) - dt)
		if float(u["lamp_shutter_t"]) == 0.0:
			u.erase("lamp_shutter_t")
	if u.has("thrall_anchor_t"):
		u["thrall_anchor_t"] = maxf(0.0, float(u["thrall_anchor_t"]) - dt)
		if float(u["thrall_anchor_t"]) == 0.0:
			u.erase("thrall_anchor_t")
	if u.has("crypt_parry_t"):
		u["crypt_parry_t"] = maxf(0.0, float(u["crypt_parry_t"]) - dt)
		if float(u["crypt_parry_t"]) == 0.0:
			u.erase("crypt_parry_t")
	if u.has("prism_t"):
		u["prism_t"] = maxf(0.0, float(u["prism_t"]) - dt)
		if float(u["prism_t"]) == 0.0:
			u.erase("prism_t")
			u.erase("prism_reduction")
	if u.has("shade_t"):
		u["shade_t"] = maxf(0.0, float(u["shade_t"]) - dt)
		if float(u["shade_t"]) == 0.0:
			u.erase("shade_t")
			u["hidden"] = false
	if u.has("jelly_guard_t"):
		u["jelly_guard_t"] = maxf(0.0, float(u["jelly_guard_t"]) - dt)
		if float(u["jelly_guard_t"]) == 0.0:
			u.erase("jelly_guard_t")
	if u.has("corrosion_t"):
		u["corrosion_t"] = maxf(0.0, float(u["corrosion_t"]) - dt)
		if float(u["corrosion_t"]) == 0.0:
			u.erase("corrosion_t")
			u.erase("corrosion_strip")
	if u.has("rampart_t"):
		u["rampart_t"] = maxf(0.0, float(u["rampart_t"]) - dt)
		if float(u["rampart_t"]) == 0.0:
			u.erase("rampart_t")
			u.erase("rampart_hp")
	u["slow_t"] = maxf(0.0, float(u.get("slow_t", 0.0)) - dt)
	if float(u.get("charmed_t", 0.0)) > 0.0:   # Mother of Plague's spell wears off
		u["charmed_t"] = maxf(0.0, float(u["charmed_t"]) - dt)
		if float(u["charmed_t"]) == 0.0 and u.has("orig_team"):
			u["team"] = str(u["orig_team"])
			u.erase("orig_team")
			_set_target(u, -1, "", "idle")
			s.fx.emit("charm_end", int(u["uid"]), 0.0)
	u["stun_t"] = maxf(0.0, float(u.get("stun_t", 0.0)) - dt)
	if u.has("skill_cd"):
		u["skill_cd"] = maxf(0.0, float(u["skill_cd"]) - dt)
	if float(u.get("burn_t", 0.0)) > 0.0:
		u["burn_t"] = maxf(0.0, float(u["burn_t"]) - dt)
		var source := str(u.get("burn_by", ""))
		var damage := float(u.get("burn_dps", 0.0)) * dt
		_note_defence(u, source, damage)
		u["hp"] = float(u["hp"]) - damage
		u["last_hit"] = {"by": source, "reason": "burning", "kind": "fire"}
		if float(u["burn_t"]) == 0.0:
			u["burn_dps"] = 0.0
	if float(u.get("ember_t", 0.0)) > 0.0 and float(u["hp"]) > 0.0:
		u["ember_t"] = maxf(0.0, float(u["ember_t"]) - dt)
		u["ember_next"] = float(u.get("ember_next", 0.5)) - dt
		if float(u["ember_next"]) <= 0.0001:
			u["ember_next"] = float(u["ember_next"]) + 0.5
			var owner := int(u.get("ember_uid", -1))
			var source_is_ally: bool = s.units.has(owner) and str(s.units[owner]["team"]) == ABYSS
			_hurt_unit(owner if source_is_ally else -1, int(u["uid"]), float(u["ember_damage"]), "Cinder burn", "fire", "species.blood_tick")
			if not s.units.has(int(u["uid"])):
				return
	if str(u["team"]) == ABYSS and int(s.mods.get("ally_ivara", 0)) > 0 and float(u["hp"]) > 0.0:   # Ivara's spores at the siege
		_heal_unit(u, float(Defs.DRILL["ivara_regen"]) * float(u["max_hp"]) * dt)
	if float(u.get("rune_regen", 0.0)) > 0.0 and float(u["hp"]) > 0.0:
		_heal_unit(u, float(u["rune_regen"]) * float(u["max_hp"]) * dt)
	if Rules.has_trait(u, "trait.stealth") and not bool(u["hidden"]):
		u["hide_t"] = float(u["hide_t"]) + dt
		if float(u["hide_t"]) >= ai("rehide_time"):
			u["hidden"] = true
			u["first_strike_ready"] = Rules.has_trait(u, "trait.first_strike")


## Public healing entry for other systems (spores).
func heal(u: Dictionary, amount: float) -> void:
	_heal_unit(u, amount)


func _heal_unit(u: Dictionary, amount: float) -> void:
	var before := float(u["hp"])
	var total := before + amount * float(u.get("heal_mult", 1.0))
	u["hp"] = minf(float(u["max_hp"]), total)
	# Transmutation / Living Bulwark: healing beyond full health becomes a shield
	var over := total - float(u["max_hp"])
	if over > 0.0:
		var transmute_cap := 0.0
		var rn: Dictionary = u.get("runes", {})
		var max_hp := float(u["max_hp"])
		if rn.has("rune.transmute"):
			transmute_cap = max_hp * float(Defs.RUNES["rune.transmute"]["lv"][int(rn["rune.transmute"]) - 1]) / 100.0
		var bulwark_cap := max_hp * 0.25 if (u.get("recipes", []) as Array).has("recipe.bulwark") else 0.0
		var shield := float(u.get("shield", 0.0))
		var gain := minf(over, maxf(0.0, maxf(transmute_cap, bulwark_cap) - shield))
		if gain > 0.0:
			# A weaker conversion never strips a stronger shield from another source.
			u["shield"] = shield + gain
			# Attribute only the part that the fusion alone added, not duplicate Transmutation.
			var bulwark_gain := gain - minf(gain, maxf(0.0, transmute_cap - shield))
			if bulwark_gain > 0.0:
				s.note_wave("build_combos", "bulwark_shield", bulwark_gain)


## Let a Soul Wisp reach the existing evolution choices by doing its job.
## Count only real HP restored, never shields, preparation healing or overheal.
func _heal_with_credit(source: Dictionary, target: Dictionary, amount: float) -> void:
	var before := float(target["hp"])
	var shield := float(target.get("shield", 0.0))
	_heal_unit(target, amount)
	if s.phase != "wave" or str(source["team"]) != ABYSS or str(target["team"]) != ABYSS:
		return
	var actual := float(target["hp"]) - before
	var shield_gain := float(target.get("shield", 0.0)) - shield
	if actual > 0.0:
		s.fx.emit("support_mend", int(target["uid"]), actual)
	if shield_gain > 0.0:
		s.fx.emit("support_ward", int(target["uid"]), shield_gain)
	if str(source["def"]) != "species.lymphatic" or int(source["uid"]) == int(target["uid"]) \
			or int(s.wave_report.get("wave", -1)) != int(s.wave) or actual <= 0.0:
		return
	var cap := ai("wisp_practice_hp")
	if not s.wave_report.has("wisp_practice"):
		s.wave_report["wisp_practice"] = {}
	var progress: Dictionary = s.wave_report["wisp_practice"]
	var key := str(source["uid"])
	var prior := float(progress.get(key, 0.0))
	if prior >= cap:
		return
	var total := minf(cap, prior + actual)
	if is_equal_approx(total, cap):
		total = cap
	progress[key] = total
	if total >= cap:
		_gain_xp(source, int(Defs.GROWTH["xp_per_kill"]))


# ------------------------------------------------------------------ thinking: creatures

func _visible_enemies(u: Dictionary, center: Vector2, radius: float) -> Array:
	var out: Array = []
	for e in team_units(ORDER if str(u["team"]) == ABYSS else ABYSS):
		var eu: Dictionary = s.units[e]
		if bool(eu.get("hidden", false)) and not bool(u.get("sees_hidden", false)):
			continue
		if pos_of(eu).distance_to(center) <= radius:
			out.append(e)
	return out


func _set_target(u: Dictionary, target: int, kind: String, state: String) -> void:
	if int(u["target"]) != target or str(u["target_kind"]) != kind:
		u["path"] = []
		u["resets"] = 0
	u["target"] = target
	u["target_kind"] = kind
	u["state"] = state


func _think_creature(u: Dictionary, dt: float) -> void:
	var role := str(u["role"])
	var me := pos_of(u)
	var ratio := float(u["hp"]) / maxf(1.0, float(u["max_hp"]))
	var st := str(u["state"])
	# retreat when badly hurt (defenders hold their post)
	if role != "defender" and ratio < ai("retreat_hp") and st != "retreat" and st != "recover":
		_set_target(u, -1, "", "retreat")
		st = "retreat"
	if st == "retreat":
		if cell_of(u) == home_of(u):
			u["state"] = "recover"
		return
	# a nerve command overrides the creature's own judgement while it lasts
	if float(u.get("order_t", 0.0)) > 0.0:
		var ot := int(u["order_target"])
		if str(u["order"]) == "focus" and s.units.has(ot):
			_set_target(u, ot, "unit", "engage")
			return
		if str(u["order"]) == "protect" and s.organs.has(ot):
			_set_target(u, ot, "guard", "protect")
			return
		u["order_t"] = 0.0
		u["order"] = ""
	if st == "recover":
		_heal_unit(u, float(u["max_hp"]) * ai("recover_rate") * dt)
		var attacker := int(u["aggro"])
		if float(u["aggro_t"]) > 0.0 and s.units.has(attacker) and pos_of(s.units[attacker]).distance_to(me) <= reach(u):
			_set_target(u, attacker, "unit", "engage")   # cornered: fight back
		elif ratio >= ai("recover_hp"):
			u["state"] = "idle"
		return
	if role == "support":
		var ally := _most_hurt_ally(u)
		if ally >= 0:
			_set_target(u, ally, "ally", "heal")
			return
	var center := me
	var radius := float(u["sight"])
	if role == "defender":
		center = Vector2(home_of(u))
		radius = ai("defender_leash")
	# hysteresis: a target seen at `radius` is only lost beyond 1.5 x radius (no flapping at the edge)
	var cur := int(u["target"])
	if str(u["state"]) == "engage" and str(u["target_kind"]) == "unit" and s.units.has(cur) \
			and not bool(s.units[cur].get("hidden", false)) and pos_of(s.units[cur]).distance_to(center) <= radius * 1.5 \
			and _within_leash(u, s.units[cur], 1.5) and in_my_hall(u, s.units[cur]):
		return
	var enemies: Array = _visible_enemies(u, center, radius)
	enemies = enemies.filter(func(e): return _within_leash(u, s.units[e], 1.0) and in_my_hall(u, s.units[e]))
	var attacker := int(u["aggro"])
	if float(u["aggro_t"]) > 0.0 and s.units.has(attacker) and not bool(s.units[attacker].get("hidden", false)):
		_set_target(u, attacker, "unit", "engage")
		return
	if not enemies.is_empty():
		var best := -1
		var best_key := INF
		for e in enemies:
			var eu: Dictionary = s.units[e]
			var key := pos_of(eu).distance_to(me)
			if role == "hunter":
				key = float(eu["hp"]) / maxf(1.0, float(eu["max_hp"])) * 100.0 + key
			if key < best_key:
				best_key = key
				best = e
		# keep the current target if it is still a candidate (no target flapping)
		if int(u["target"]) in enemies and str(u["target_kind"]) == "unit":
			best = int(u["target"])
		_set_target(u, best, "unit", "engage")
		return
	if rallied() and str(u["def"]) != "species.zero" and role != "support":   # Design 6.3: the last day — hunt
		var prey := -1
		var pd := INF
		for e in team_units(ORDER):
			if bool(s.units[e].get("hidden", false)):
				continue
			var dd := pos_of(s.units[e]).distance_to(me)
			if dd < pd:
				pd = dd
				prey = e
		if prey >= 0:
			_set_target(u, prey, "unit", "engage")
			return
	# no enemy seen: answer an organ under attack
	if role != "ambusher" and role != "support" and not bool(u.get("ignores_alarm", false)):
		var alert := _nearest_alert(me)
		if alert >= 0 and s.phase != "sandbox" and not rallied() and int(u.get("hall", -1)) >= 0 and hall_at(organs.cells_of(alert)[0]) != int(u["hall"]):
			alert = -1   # Design 6.3: a garrison does not leave its hall
		if alert >= 0 and s.phase != "sandbox" and not rallied() and int(u.get("hall", -1)) < 0 and str(u["def"]) != "species.zero":
			alert = -1   # the reserve does not answer alarms
		if alert >= 0:
			_set_target(u, alert, "guard", "protect")
			return
	if cell_of(u) != home_of(u) and me.distance_to(Vector2(home_of(u))) > 0.5:
		_set_target(u, -1, "", "return")
	else:
		_set_target(u, -1, "", "idle")


## Zero keeps close to the Heart (Defs.ZERO leash); other creatures have no leash here.
func _within_leash(u: Dictionary, target: Dictionary, mult: float) -> bool:
	if str(u["role"]) != "avatar":
		return true
	var hu: int = organs.heart_uid()
	if hu < 0:
		return true
	var hc := Vector2(organs.cells_of(hu)[0])
	return pos_of(target).distance_to(hc) <= float(Defs.ZERO["species.zero"]["leash"]) * mult


func _most_hurt_ally(u: Dictionary) -> int:
	var best := -1
	var best_ratio := 0.9
	for a in team_units(ABYSS):
		if a == int(u["uid"]):
			continue
		var au: Dictionary = s.units[a]
		var r := float(au["hp"]) / maxf(1.0, float(au["max_hp"]))
		if r < best_ratio and pos_of(au).distance_to(pos_of(u)) <= float(u["sight"]):
			best_ratio = r
			best = a
	return best


func _nearest_alert(from: Vector2) -> int:
	var best := -1
	var bd := INF
	var keys: Array = s.alerts.keys()
	keys.sort()
	for o in keys:
		if not s.organs.has(o):
			continue
		var d := Vector2(organs.cells_of(o)[0]).distance_to(from)
		if d <= ai("alert_radius") and d < bd:
			bd = d
			best = o
	return best


# ------------------------------------------------------------------ thinking: invaders (stage 05 minimum)

func _think_invader(u: Dictionary) -> void:
	var me := pos_of(u)
	if float(u.get("loot", 0.0)) > 0.0 or (not (u.get("stolen", []) as Array).is_empty() and not bool(u.get("boss", false))):
		u["state"] = "flee"   # a Seeker with essence (an Archivist with a rune) only runs for the exit
		return
	var lure := int(u.get("mimic_lure_uid", -1))
	if float(u.get("mimic_lure_t", 0.0)) > 0.0 and s.units.has(lure):
		var decoy: Dictionary = s.units[lure]
		if not bool(decoy.get("hidden", false)) and pos_of(decoy).distance_to(me) <= 2.0:
			_set_target(u, lure, "unit", "engage")
			return
		u.erase("mimic_lure_t")
		u.erase("mimic_lure_uid")
	var attacker := int(u["aggro"])
	if float(u["aggro_t"]) > 0.0 and s.units.has(attacker) and not bool(s.units[attacker].get("hidden", false)) \
			and pos_of(s.units[attacker]).distance_to(me) <= 2.0:
		_set_target(u, attacker, "unit", "engage")
		return
	if u.get("chime_shadow", false):
		var prey := int(s.story.get("chime", {}).get("hero", -1))
		var marked: Dictionary = s.units.get(prey, {})
		if not marked.is_empty() and marked.team == ABYSS and not marked.get("hidden", false) \
				and pos_of(marked).distance_to(me) <= float(u.sight):
			if cell_of(u) == cell_of(marked) or not paths.path(cell_of(u), cell_of(marked)).is_empty():
				_set_target(u, prey, "unit", "engage")
				return
	if str(Reg.get_def(str(u["def"])).get("goal", "")) == "channel" and not bool(u.get("no_sabotage", false)):
		var tc := _sapper_target(u)   # Design 5.7: a sapper goes for the channels, not for fights
		if tc.x >= 0:
			u["cut_cell"] = [tc.x, tc.y]
			u["state"] = "sabotage"
			return
	# a visible creature in the way
	for e in _visible_enemies(u, me, ai("attack_range")):
		_set_target(u, e, "unit", "engage")
		return
	var keep := int(u["target"])
	if str(u["target_kind"]) == "organ" and s.organs.has(keep):
		u["state"] = "engage"
		return
	var goal := _invader_goal(u)
	if goal >= 0:
		_set_target(u, goal, "organ", "engage")
	else:
		_set_target(u, -1, "", "idle")


func _invader_goal(u: Dictionary) -> int:
	var d := Reg.get_def(str(u["def"]))
	if str(d.get("goal", "organ")) == "heart" or bool(u.get("goal_heart", false)):
		return organs.heart_uid()
	var me := cell_of(u)
	var skip_core: bool = bool(u.get("avoid_core", false)) and s.organs.size() > 1
	if str(d.get("goal", "")) == "outpost":   # Design 5.7: a raider goes for the structures outside the Core's hall
		var ob := -1
		var obd := 1 << 30
		var oks: Array = s.organs.keys()
		oks.sort()
		for o in oks:
			if int(o) == organs.heart_uid() or _unreachable(u, int(o)):
				continue
			var oc: Vector2i = organs.cells_of(o)[0]
			if s.grid.room[s.grid.idx(oc)] == s.grid.heart_room:
				continue
			var odd: int = absi(oc.x - me.x) + absi(oc.y - me.y)
			if odd < obd:
				obd = odd
				ob = int(o)
		if ob >= 0:
			return ob
	if str(d.get("goal", "")) == "loot":
		# the nearest Soul Cauldron, otherwise the Core itself
		var alt := -1
		var ad := 1 << 30
		var ks: Array = s.organs.keys()
		ks.sort()
		for o in ks:
			if str(s.organs[o]["def"]) != "organ.stomach":
				continue
			var cc: Vector2i = organs.cells_of(o)[0]
			var dd2: int = absi(cc.x - me.x) + absi(cc.y - me.y)
			if dd2 < ad:
				ad = dd2
				alt = o
		return alt if alt >= 0 else organs.heart_uid()
	if str(d.get("goal", "")) == "sample" and int(s.mods.get("archivists_sated", 0)) == 0:
		for o in s.organs:   # Voss-beta's fragment comes before any rune (V2)
			if str(s.organs[o]["def"]) == "organ.voss_shard" and not _unreachable(u, int(o)):
				return int(o)
		# The nearest rune is only useful if a recent path attempt did not fail.
		var rs := -1
		var rd := 1 << 30
		var ks2: Array = s.organs.keys()
		ks2.sort()
		for o in ks2:
			if _unreachable(u, int(o)) or (s.organs[o].get("runes", []) as Array).is_empty():
				continue
			var cc2: Vector2i = organs.cells_of(o)[0]
			var dd3: int = absi(cc2.x - me.x) + absi(cc2.y - me.y)
			if dd3 < rd:
				rd = dd3
				rs = o
		if rs >= 0:
			return rs
	var best := -1
	var bd := 1 << 30
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		if skip_core and o == organs.heart_uid():
			continue
		if _unreachable(u, int(o)):
			continue
		var c: Vector2i = organs.cells_of(o)[0]
		var dd: int = absi(c.x - me.x) + absi(c.y - me.y)
		if dd < bd:
			bd = dd
			best = o
	if best < 0 and not skip_core:
		return organs.heart_uid()   # every other goal is out of reach: the Core always has a way to it
	return best


## A sapper's next channel: the one it is cutting, else the nearest channel cell outside the Core's hall.
func _sapper_target(u: Dictionary) -> Vector2i:
	var g = s.grid
	if u.has("cut_cell"):
		var cur := Vector2i(int(u["cut_cell"][0]), int(u["cut_cell"][1]))
		if g.has_channel(cur):
			return cur
	var me := cell_of(u)
	var best := Vector2i(-1, -1)
	var bd := 1 << 30
	for i in g.channel.size():
		if g.channel[i] == 0 or g.room[i] == g.heart_room:
			continue
		var c := Vector2i(i % g.w, i / g.w)
		var dd: int = absi(c.x - me.x) + absi(c.y - me.y)
		if dd < bd:
			bd = dd
			best = c
	return best


## Design 5.7: Guard Posts keep a few creatures at home in their hall (checked once a second).
func _posts() -> void:
	if int(s.tick) % 10 != 0 or rallied():
		return
	var ks: Array = s.organs.keys()
	ks.sort()
	var held := {}
	for uid in _uids():
		var u: Dictionary = s.units[uid]
		if u.has("post"):
			if not s.organs.has(int(u["post"])):
				u.erase("post")
			else:
				held[int(u["post"])] = int(held.get(int(u["post"]), 0)) + 1
	for o in ks:
		var want := int(Reg.get_def(str(s.organs[o]["def"])).get("guards", 0))
		if want <= 0 or not economy.is_working(int(o)):
			continue
		var stand: Array = paths.stand_cells(organs.cells_of(int(o)))
		if stand.is_empty():
			continue
		var cell: Vector2i = organs.cells_of(int(o))[0]
		var at := Vector2(cell)
		var hall := hall_at(cell)
		if hall < 0:
			continue
		while int(held.get(int(o), 0)) < want and garrison(hall).size() < capacity(hall):
			var pick := -1
			var pd := INF
			for cu in team_units(ABYSS):
				var cd: Dictionary = s.units[cu]
				if cd.has("post") or bool(cd.get("hall_manual", false)) or str(cd["def"]) == "species.zero" or str(cd["state"]) == "engage":
					continue
				var dd: float = pos_of(cd).distance_to(at)
				if dd < pd:
					pd = dd
					pick = cu
			if pick < 0:
				break
			var gu: Dictionary = s.units[pick]
			var k: int = int(held.get(int(o), 0))
			var hc: Vector2i = stand[k % stand.size()]
			gu["post"] = int(o)
			gu["hall"] = hall
			gu["home"] = [hc.x, hc.y]
			gu["path"] = []
			if str(gu["state"]) == "idle":
				gu["state"] = "return"
			held[int(o)] = k + 1


## Structures an invader found out of reach are skipped as goals for UNREACHABLE_TICKS (the halls may open again).
const UNREACHABLE_TICKS := 100


func _mark_unreachable(u: Dictionary, o: int) -> void:
	var m: Dictionary = u.get("unreachable", {})
	m[str(o)] = int(s.tick) + UNREACHABLE_TICKS
	u["unreachable"] = m
	s.count("goals_out_of_reach")


func _unreachable(u: Dictionary, o: int) -> bool:
	var m: Dictionary = u.get("unreachable", {})
	return m.has(str(o)) and int(m[str(o)]) > int(s.tick)


# ------------------------------------------------------------------ acting

func _act(u: Dictionary, dt: float, move_dt: float = -1.0) -> void:
	var quick_move := move_dt > dt
	if not quick_move:
		move_dt = dt
	var st := str(u["state"])
	var me := pos_of(u)
	match st:
		"retreat":
			if not _move_to(u, home_of(u), move_dt, quick_move):
				_adopt_home(u)
				u["state"] = "recover"   # cannot get home: rest where it stands
		"return":
			if not _move_to(u, home_of(u), move_dt, quick_move):
				_adopt_home(u)
				u["state"] = "idle"
		"heal":
			var a := int(u["target"])
			if not s.units.has(a):
				u["state"] = "idle"
				return
			if pos_of(s.units[a]).distance_to(me) <= ai("heal_range"):
				_heal_with_credit(u, s.units[a], ai("heal_rate") * dt)
				u["path"] = []
				u["still_t"] = 0.0
			else:
				_move_to(u, cell_of(s.units[a]), move_dt, quick_move)
		"protect":
			var o := int(u["target"])
			if not s.organs.has(o):
				u["state"] = "idle"
				return
			var stand: Array = paths.stand_cells(organs.cells_of(o))
			if stand.has(cell_of(u)):
				u["path"] = []
				u["still_t"] = 0.0
			else:
				_move_to_any(u, stand, move_dt, quick_move)
		"flee":
			var exit := _nearest_entrance(cell_of(u))
			if cell_of(u) == exit:
				if not (u.get("stolen", []) as Array).is_empty():
					s.count("runes_lost", (u["stolen"] as Array).size())
					s.fx.emit("rune_escaped", exit, float((u["stolen"] as Array).size()))
				var loot := float(u.get("loot", 0.0))
				s.count("loot_lost", int(loot))
				s.fx.emit("loot_escaped", exit, loot)
				s.units.erase(int(u["uid"]))
				return
			_move_to(u, exit, dt)
		"sabotage":
			var cc := Vector2i(int(u["cut_cell"][0]), int(u["cut_cell"][1]))
			if not s.grid.has_channel(cc):
				u["state"] = "idle"
				return
			if cell_of(u) != cc:
				if not _move_to(u, cc, dt):
					u["no_sabotage"] = true   # no way to the channels: it fights like anyone else
					u["state"] = "idle"
				return
			u["cut_t"] = float(u.get("cut_t", 0.0)) + dt
			if float(u["cut_t"]) >= float(Defs.RAIDS["enemy.sapper"]["cut_time"]):
				u["cut_t"] = 0.0
				organs.cut_channel(cc)
				s.count("channels_cut")
				s.fx.emit("sabotage", cc, 0.0)
				u["state"] = "idle"
		"engage":
			if str(u["target_kind"]) == "unit":
				var t := int(u["target"])
				if not s.units.has(t):
					u["state"] = "idle"
					return
				if pos_of(s.units[t]).distance_to(me) <= reach(u):
					u["path"] = []
					u["still_t"] = 0.0
					if float(u["cd"]) <= 0.0:
						_strike_unit(int(u["uid"]), t)
				else:
					_move_to(u, cell_of(s.units[t]), dt)
			elif str(u["target_kind"]) == "organ":
				_engage_organ(u, dt)


func _engage_organ(u: Dictionary, dt: float) -> void:
	var o := int(u["target"])
	if not s.organs.has(o):
		u["state"] = "idle"
		return
	var cells: Array = organs.cells_of(o)
	var me := cell_of(u)
	for c in cells:
		if absi(c.x - me.x) + absi(c.y - me.y) == 1 and pos_of(u).distance_to(Vector2(me)) < 0.2:
			u["path"] = []
			u["still_t"] = 0.0
			if float(u["cd"]) <= 0.0:
				_strike_organ(u, o)
			return
	var stand: Array = paths.stand_cells(cells)
	if not _move_to_any(u, stand, dt):
		# walled off by organs: tear through the first organ on the cheapest route
		var bp: Array = paths.breach_path(me, cells[0])
		for c in bp:
			var blocker: int = s.grid.organ_at(c)
			if blocker >= 0:
				if blocker != o:
					_set_target(u, blocker, "organ", "engage")
					s.count("breaches")
				return
		# no structure stands in the way either (a sealed bulkhead, water, a closed hall): this one is out of
		# reach for a while, so pick another goal instead of planning the same dead route every tick
		_mark_unreachable(u, o)
		_set_target(u, -1, "", "idle")


## Follows (or plans) a path to `goal`. Returns false when no path exists.
func _move_to(u: Dictionary, goal: Vector2i, dt: float, quick_move: bool = false) -> bool:
	var me := cell_of(u)
	if me == goal:
		_slide(u, Vector2(goal), dt)
		return true
	var p: Array = u["path"]
	u["path_t"] = float(u["path_t"]) - dt
	var stale := p.is_empty() or float(u["path_t"]) <= 0.0 or Vector2i(int(p[p.size() - 1][0]), int(p[p.size() - 1][1])) != goal
	if stale:
		var np: Array = paths.path(me, goal)
		u["path"] = _pack(np)
		u["path_t"] = ai("repath")
		if np.is_empty():
			return false
	_follow(u, dt, quick_move)
	return true


## Home cell walled off or overgrown: the current cell becomes the new post.
func _adopt_home(u: Dictionary) -> void:
	var c := cell_of(u)
	u["home"] = [c.x, c.y]
	u["path"] = []
	s.count("homes_moved")


func _move_to_any(u: Dictionary, goals: Array, dt: float, quick_move: bool = false) -> bool:
	if goals.is_empty():
		return false
	var me := cell_of(u)
	if goals.has(me):
		_slide(u, Vector2(me), dt)
		return true
	var p: Array = u["path"]
	u["path_t"] = float(u["path_t"]) - dt
	var end_ok := not p.is_empty() and goals.has(Vector2i(int(p[p.size() - 1][0]), int(p[p.size() - 1][1])))
	if not end_ok or float(u["path_t"]) <= 0.0:
		var np: Array = paths.path_to_any(me, goals)
		u["path"] = _pack(np)
		u["path_t"] = ai("repath")
		if np.is_empty():
			return false
	_follow(u, dt, quick_move)
	return true


static func _pack(cells: Array) -> Array:
	var out: Array = []
	for c in cells:
		out.append([c.x, c.y])
	return out


func _follow(u: Dictionary, dt: float, quick_move: bool = false) -> void:
	var p: Array = u["path"]
	if quick_move:
		# Spend a single budget along checked waypoints, not straight toward
		# the destination. A one-cell budget also keeps view interpolation smooth.
		var distance_left := minf(1.0, _move_speed(u) * dt)
		while distance_left > 0.0001 and not p.is_empty():
			var waypoint := Vector2i(int(p[0][0]), int(p[0][1]))
			if not s.grid.walkable(waypoint):
				u["path"] = []
				u["path_t"] = 0.0
				return
			var me := pos_of(u)
			var target := Vector2(waypoint)
			var np := me.move_toward(target, distance_left)
			u["pos"] = [np.x, np.y]
			if np != target:
				return
			distance_left -= me.distance_to(target)
			p.remove_at(0)
		return
	if p.is_empty():
		return
	var next := Vector2i(int(p[0][0]), int(p[0][1]))
	if not s.grid.walkable(next):
		u["path"] = []   # something grew in the way: plan again next tick
		u["path_t"] = 0.0
		return
	var reached := _slide(u, Vector2(next), dt)
	if reached:
		p.remove_at(0)


func _move_speed(u: Dictionary) -> float:
	if bool(u.get("rooted", false)) or float(u.get("thrall_anchor_t", 0.0)) > 0.0:
		return 0.0
	return float(u["speed"]) * float(u.get("rune_speed", 1.0)) * ai("move_speed") * (0.5 if float(u.get("slow_t", 0.0)) > 0.0 else 1.0) \
		* (water.speed_mult(u) if water != null else 1.0) * (chorus.speed_mult(u) if chorus != null else 1.0) \
		* (root_song.mult(u) if root_song != null else 1.0) \
		* (1.4 if float(u.get("echo_passage_t", 0.0)) > 0.0 and str(u["state"]) == "retreat" else 1.0)


## Moves toward `to`; true when arrived.
func _slide(u: Dictionary, to: Vector2, dt: float) -> bool:
	if bool(u.get("rooted", false)):
		return false
	var me := pos_of(u)
	var step := _move_speed(u) * dt
	var d := me.distance_to(to)
	var np := to if d <= step else me + (to - me) / d * step
	u["pos"] = [np.x, np.y]
	return d <= step


func _watch_stuck(u: Dictionary, dt: float) -> void:
	var st := str(u["state"])
	var c := cell_of(u)
	var last := Vector2i(int(u["last_cell"][0]), int(u["last_cell"][1]))
	var moving_states := ["engage", "protect", "return", "retreat", "heal"]
	if c != last or not moving_states.has(st) or (u["path"] as Array).is_empty() and _in_place(u):
		u["still_t"] = 0.0
		u["last_cell"] = [c.x, c.y]
		if c != last:
			u["resets"] = 0
		return
	u["still_t"] = float(u["still_t"]) + dt
	if float(u["still_t"]) >= ai("stuck_time"):
		u["still_t"] = 0.0
		u["path"] = []
		u["path_t"] = 0.0
		u["resets"] = int(u["resets"]) + 1
		s.count("repaths")
		if int(u["resets"]) >= 2:
			s.count("targets_dropped")
			s.count("drop_%s_%s_%s" % [str(u["team"]), st, str(u["target_kind"])])
			if str(u["team"]) == ORDER and str(u["target_kind"]) == "organ":
				_mark_unreachable(u, int(u["target"]))
			_set_target(u, -1, "", "idle")
			u["resets"] = 0


## True while the unit is doing its job without needing to move (attacking, healing, guarding).
func _in_place(u: Dictionary) -> bool:
	var st := str(u["state"])
	if st == "engage" and str(u["target_kind"]) == "unit" and s.units.has(int(u["target"])):
		return pos_of(s.units[int(u["target"])]).distance_to(pos_of(u)) <= reach(u)
	if st == "engage" and str(u["target_kind"]) == "organ" and s.organs.has(int(u["target"])):
		for c in organs.cells_of(int(u["target"])):
			if absi(c.x - cell_of(u).x) + absi(c.y - cell_of(u).y) == 1:
				return true
	if st == "heal" and s.units.has(int(u["target"])):
		return pos_of(s.units[int(u["target"])]).distance_to(pos_of(u)) <= ai("heal_range")
	if st == "protect" and s.organs.has(int(u["target"])):
		return paths.stand_cells(organs.cells_of(int(u["target"]))).has(cell_of(u))
	return false


# ------------------------------------------------------------------ combat

## Presentation-only contribution: remove the equipped modifier from a copy of the
## combat roll. The real damage, regeneration and equipment remain unchanged.
static func _gear_effect(u: Dictionary, item: String, key: String, identity: float) -> float:
	var count: int = (u.get("items", []) as Array).count(item)
	if count == 0:
		return identity
	var value := float(Defs.ITEMS[item]["effect"][key])
	return value * count if identity == 0.0 else pow(value, count)


func _emit_gear(item: String, uid: int, gain: float) -> void:
	if gain > 0.00001:
		s.fx.emit("gear_effect", {"item": item, "uid": uid}, gain)


func _strike_gear_feedback(a: Dictionary, victim: Dictionary, raw: float, dealt: float) -> void:
	if s.phase != "wave" or raw <= 0.0 or dealt <= 0.0:
		return
	var scale := dealt / raw
	var axe := _gear_effect(a, "item.executioner_axe", "atk_mult", 1.0)
	if axe != 1.0:
		var unarmed := a.duplicate()
		unarmed["atk"] = float(a["atk"]) / axe
		_emit_gear("item.executioner_axe", int(a["uid"]), (raw - float(Rules.unit_vs_unit(unarmed, victim)["amount"])) * scale)
	var buckler := _gear_effect(victim, "item.bone_buckler", "armor", 0.0)
	if buckler > 0.0:
		var exposed := victim.duplicate()
		exposed["armor"] = maxf(0.0, float(victim["armor"]) - buckler)
		_emit_gear("item.bone_buckler", int(victim["uid"]), (float(Rules.unit_vs_unit(a, exposed)["amount"]) - raw) * scale)


func _strike_unit(att_uid: int, def_uid: int) -> void:
	var a: Dictionary = s.units[att_uid]
	var victim: Dictionary = s.units[def_uid]
	var r: Dictionary = Rules.unit_vs_unit(a, victim)
	var raw := float(r["amount"])
	var first_strike := bool(a.get("first_strike_ready", false))
	var refraction := _consume_prism(a)
	if refraction < 1.0:
		r["amount"] = float(r["amount"]) * refraction
		r["reason"] = "Prism refraction"
	a["cd"] = ai("attack_period") / float(a.get("rune_speed", 1.0))
	_reveal(a)
	if runes != null:
		var combo_mult: float = runes.damage_mult(a, victim)
		if combo_mult > 1.0 and str(a["team"]) == ABYSS and str(victim["team"]) == ORDER:
			s.note_wave("recipes", "recipe.rift", 1.0)
		r["amount"] = float(r["amount"]) * combo_mult
	r["amount"] = float(r["amount"]) * synergy_mult(a, victim)
	if float(a.get("grave_rally_t", 0.0)) > 0.0:
		r["amount"] = float(r["amount"]) * (1.0 + float(a.get("grave_rally_bonus", 0.0)))
		r["reason"] = "Rallied strike"
		a.erase("grave_rally_t")
		a.erase("grave_rally_bonus")
	if a.get("chime_power") == "fire" and a.team == ABYSS:
		a["chime_hits"] = (int(a.get("chime_hits", 0)) + 1) % 3
		if a.chime_hits == 0:
			r.amount = float(r.amount) * 2.0
			s.fx.emit("chime_strike", att_uid, 0.0)
	var strike_damage := float(r["amount"]) * _outpost_strike_mult(a, victim)
	if s.phase == "wave" and ((a.get("items", []) as Array).has("item.executioner_axe") \
			or (victim.get("items", []) as Array).has("item.bone_buckler")):
		var roll_attacker := a.duplicate()
		roll_attacker["first_strike_ready"] = first_strike
		_strike_gear_feedback(roll_attacker, victim, raw, strike_damage)
	var victim_pos := pos_of(victim)
	var ranged := reach(a) > ai("attack_range") + 0.1
	s.fx.emit("strike_unit", {"uid": att_uid, "target": def_uid, "ranged": ranged}, 0.0)
	if ranged:
		s.fx.emit("shot", att_uid, float(def_uid))   # a ranged creature: the view draws the bolt
	if str(victim["team"]) == ABYSS and evolution != null:
		evolution.record(str(r["kind"]), strike_damage, str(a["def"]), str(victim["def"]))
	var thorns := float(victim.get("thorns", 0.0))
	var victim_def := str(victim["def"])
	_hurt_unit(att_uid, def_uid, strike_damage, str(r["reason"]), str(r["kind"]))
	if water != null:
		water.on_strike(a, def_uid)
	if float(a.get("cleave", 0.0)) > 0.0:
		for o in team_units(ABYSS if str(a["team"]) == ORDER else ORDER):
			if o != def_uid and s.units.has(o) and pos_of(s.units[o]).distance_to(victim_pos) <= 1.5:
				_hurt_unit(att_uid, o, float(r["amount"]) * float(a["cleave"]) * _outpost_strike_mult(a, s.units[o]), "furious swing", str(r["kind"]))
	if thorns > 0.0 and s.units.has(att_uid):
		_hurt_unit(def_uid if s.units.has(def_uid) else -1, att_uid, thorns, "acid blood", "acid", victim_def)
	if not s.units.has(att_uid):
		return
	if Rules.has_trait(a, "trait.drain"):
		_heal_unit(a, float(r["amount"]) * ai("drain"))
	if float(a.get("devour", 0.0)) > 0.0:   # First Hunger feeds on everything it bites
		a["hp"] = minf(float(a["max_hp"]), float(a["hp"]) + float(r["amount"]) * float(a["devour"]))
	if runes != null and str(a["team"]) == ABYSS:
		runes.on_hit(att_uid, def_uid, float(r["amount"]), victim_pos)
	if Rules.has_trait(a, "trait.infect") and s.units.has(def_uid):
		s.units[def_uid]["infect_t"] = ai("infect_time")
		s.units[def_uid]["infect_by"] = str(a["def"])


func _nearest_entrance(from: Vector2i) -> Vector2i:
	var best: Vector2i = from
	var bd := 1 << 30
	for e in s.grid.entrances:
		var d: int = absi(e.x - from.x) + absi(e.y - from.y)
		if d < bd:
			bd = d
			best = e
	return best


## An Archivist (or the Collector) cuts a rune out of a structure and carries it. Returns true if it took one.
func steal_rune(u: Dictionary, organ_uid: int) -> bool:
	if runes == null or not s.organs.has(organ_uid):
		return false
	var held: Array = s.organs[organ_uid].get("runes", [])
	if held.is_empty():
		return false
	var rid := int(held[held.size() - 1])
	if not s.runes.has(rid):
		return false
	runes.unsocket(rid)
	var r: Dictionary = (s.runes[rid] as Dictionary).duplicate(true)
	s.runes.erase(rid)
	if not u.has("stolen"):
		u["stolen"] = []
	(u["stolen"] as Array).append(r)
	s.count("runes_stolen")
	s.fx.emit("rune_stolen", organ_uid, 0.0)
	s.fx.emit("rune_carried", int(u["uid"]), float(organ_uid))
	return true


## Stolen runes come back to the bag when the thief falls or gives up.
func _give_back(u: Dictionary) -> void:
	for r in u.get("stolen", []):
		var rr: Dictionary = (r as Dictionary).duplicate(true)
		rr["host"] = -1
		rr["active"] = true
		s.runes[int(rr["id"])] = rr
		s.fx.emit("rune_back", cell_of(u), 0.0)
	u["stolen"] = []


func _strike_organ(u: Dictionary, organ_uid: int) -> void:
	var ud := Reg.get_def(str(u["def"]))
	if str(ud.get("goal", "")) == "sample" and int(s.mods.get("archivists_sated", 0)) == 0 and (u.get("stolen", []) as Array).is_empty() and steal_rune(u, organ_uid):
		u["state"] = "flee"
		u["cd"] = ai("attack_period")
		_reveal(u)
		return
	if str(ud.get("goal", "")) == "loot" and float(u.get("loot", 0.0)) <= 0.0:
		var take := minf(float(ud.get("loot", 20.0)), economy.amount("resource.biomass"))
		if take >= 1.0:
			economy.apply("resource.biomass", -take, "Stolen by Seekers")
			u["loot"] = take
			u["state"] = "flee"
			u["cd"] = ai("attack_period")
			_reveal(u)
			s.fx.emit("loot_stolen", organ_uid, take)
			return
	var r: Dictionary = Rules.unit_vs_organ(u)
	r["amount"] = float(r["amount"]) * _consume_prism(u)
	u["cd"] = ai("attack_period") / float(u.get("rune_speed", 1.0))
	_reveal(u)
	var thorn_share := float(Reg.get_def(str(s.organs[organ_uid]["def"])).get("thorn_share", 0.0))
	s.fx.emit("strike_structure", {"uid": u.uid, "target": organ_uid, "ranged": reach(u) > ai("attack_range") + 0.1}, 0.0)
	organs.damage(organ_uid, float(r["amount"]), str(r["kind"]), str(u["def"]))
	if thorn_share > 0.0 and s.units.has(int(u["uid"])):   # Design 5.12: the Thorn Wall hurts whoever strikes it
		_hurt_unit(-1, int(u["uid"]), float(r["amount"]) * thorn_share, "bone thorns", "physical", "organ.thorn_wall")
		if not s.units.has(int(u["uid"])):
			return
	if float(u.get("devour", 0.0)) > 0.0:   # First Hunger heals from every bite of a structure
		var heal := float(r["amount"]) * float(u["devour"])
		u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + heal)
		s.fx.emit("devour", int(u["uid"]), heal)


func _consume_prism(u: Dictionary) -> float:
	if float(u.get("prism_t", 0.0)) <= 0.0:
		return 1.0
	var factor := 1.0 - clampf(float(u.get("prism_reduction", 0.0)), 0.0, 0.85)
	u.erase("prism_t")
	u.erase("prism_reduction")
	return factor


func _reveal(u: Dictionary) -> void:
	u["first_strike_ready"] = false
	u["hidden"] = false
	u["hide_t"] = 0.0


func _note_defence(target: Dictionary, source: String, amount: float) -> void:
	if str(target["team"]) == ORDER and (source.begins_with("species.") or source in ["organ.heart", "organ.bone_turret"]):
		s.note_wave("defence", source, minf(amount, float(target["hp"])))


func _hurt_unit(att_uid: int, def_uid: int, amount: float, reason: String, kind: String = "physical",
		by: String = "", can_intercept: bool = true) -> void:
	if not s.units.has(def_uid):
		return
	var d: Dictionary = s.units[def_uid]
	amount *= float(d.get("vuln", 1.0)) * float(d.get("shield_mult", 1.0))
	if kind == "physical" and amount > 0.0 and str(d["team"]) == ABYSS \
			and float(d.get("thrall_anchor_t", 0.0)) > 0.0 and s.units.has(att_uid) \
			and str(s.units[att_uid]["team"]) == ORDER:
		var brace := skill_of(d)
		if str(brace.get("kind", "")) == "thrall_anchor":
			amount *= 1.0 - float(brace["reduction"])
	var counter := 0.0
	if can_intercept and amount > 0.0 and str(d["team"]) == ABYSS and s.units.has(att_uid) \
			and str(s.units[att_uid]["team"]) == ORDER and float(d.get("crypt_parry_t", 0.0)) > 0.0:
		var sk := skill_of(d)
		if str(sk.get("kind", "")) == "crypt_parry" and pos_of(d).distance_to(pos_of(s.units[att_uid])) <= float(sk["radius"]):
			d.erase("crypt_parry_t")
			amount *= 1.0 - float(sk["reduction"])
			counter = float(d.get("atk", 5.0)) * float(sk["mult"])
	if amount > 0.0 and str(d["team"]) == ABYSS and float(d.get("lamp_shutter_t", 0.0)) > 0.0 \
			and s.units.has(att_uid) and str(s.units[att_uid]["team"]) == ORDER:
		var shutter := skill_of(d)
		if str(shutter.get("kind", "")) == "lamp_shutter":
			d.erase("lamp_shutter_t")
			amount = maxf(0.0, amount - float(shutter["amount"]))
			s.fx.emit("role_skill_impact", {"uid": def_uid, "kind": "lamp_shutter_hit", "from": pos_of(d),
				"at": pos_of(d), "radius": 1.0}, 0.0)
	var barrier := float(d.get("rampart_hp", 0.0))
	if barrier > 0.0 and amount > 0.0:
		var protected := minf(barrier, amount)
		d["rampart_hp"] = barrier - protected
		amount -= protected
	var sh := float(d.get("shield", 0.0))
	if sh > 0.0:
		var absorbed := minf(sh, amount)
		d["shield"] = sh - absorbed
		amount -= absorbed
	if can_intercept and amount > 0.0 and str(d["team"]) == ABYSS and s.units.has(att_uid) and str(s.units[att_uid]["team"]) == ORDER:
		var guard_uid := _jelly_guard_for(def_uid, d)
		if guard_uid >= 0:
			var guard: Dictionary = s.units[guard_uid]
			var sk := skill_of(guard)
			guard.erase("jelly_guard_t")
			var share := minf(amount * 0.5, float(sk["amount"]))
			amount -= share
			s.fx.emit("role_skill_impact", {"uid": guard_uid, "kind": "jelly_intercept", "from": pos_of(d),
				"at": pos_of(guard), "radius": float(sk["radius"])}, 0.0)
			_hurt_unit(att_uid, guard_uid, share, "Intercepted hit", kind, by, false)
			if not s.units.has(def_uid):
				return
	if by == "" and s.units.has(att_uid):
		by = str(s.units[att_uid]["def"])
	if not s.units.has(att_uid) or str(s.units[att_uid]["team"]) == ABYSS:
		_note_defence(d, by, amount)
	d["hp"] = float(d["hp"]) - amount
	d["last_hit"] = {"by": by, "reason": reason, "kind": kind}
	if att_uid >= 0:
		d["aggro"] = att_uid
		d["aggro_t"] = 3.0
	d["hide_t"] = 0.0
	if amount > 0.0 and s.units.has(att_uid):
		s.fx.emit("hit_direction", {"source": att_uid, "victim": def_uid}, amount)
	s.fx.emit("unit_hit", def_uid, amount)
	var dd := Reg.get_def(str(d["def"]))
	var give_up := float(dd.get("surrender", 0.0))
	if dd.has("cancel_order") and int(s.mods.get("voss_recipes", 0)) > 0:
		give_up = float(dd["cancel_order"])   # Keeper-7 obeys Voss's voice once it is beaten down
	if dd.has("spare_at") and story != null and story.can_spare(str(d["def"])):
		give_up = float(dd["spare_at"])       # Tessen kneels: the player decides (E3)
	if give_up > 0.0 and float(d["hp"]) > 0.0 and float(d["hp"]) <= float(d["max_hp"]) * give_up:
		_surrender(def_uid)
		return
	if float(d["hp"]) <= 0.0:
		_die(def_uid, att_uid)
	elif counter > 0.0 and s.units.has(att_uid):
		s.fx.emit("role_skill_impact", {"uid": def_uid, "kind": "crypt_counter", "from": pos_of(d),
			"at": pos_of(s.units[att_uid]), "radius": 1.8}, 0.0)
		_hurt_unit(def_uid, att_uid, counter, "Silent Riposte", "physical", "", false)


func _jelly_guard_for(target: int, u: Dictionary) -> int:
	# A charged Bastion cannot redirect an interception again.
	var nearest := INF
	var pick := -1
	for uid in team_units(ABYSS):
		var g: Dictionary = s.units[uid]
		if uid == target or float(g.get("jelly_guard_t", 0.0)) <= 0.0 or float(g["hp"]) <= 0.0:
			continue
		var distance := pos_of(g).distance_to(pos_of(u))
		if distance <= float(skill_of(g).get("radius", 0.0)) and distance < nearest:
			nearest = distance
			pick = int(uid)
	return pick


## A beaten captain lays down his weapon and leaves the fight (no death, no remains, no ordinary mind).
func _surrender(uid: int) -> void:
	var u: Dictionary = s.units[uid]
	if str(u["def"]) == "enemy.brann":
		s.fx.emit("brann_yield", uid, 0.0)
	_give_back(u)
	if float(u.get("loot", 0.0)) > 0.0:
		economy.apply("resource.biomass", float(u["loot"]), "Recovered from Seekers")
	s.units.erase(uid)
	s.count("surrenders")
	s.fx.emit("surrender", cell_of(u), 0.0)
	if story != null:
		story.surrendered(str(u["def"]))


func _die(uid: int, killer: int) -> void:
	if not s.units.has(uid):
		return
	var u: Dictionary = s.units[uid]
	var def_id := str(u["def"])
	var team := str(u.get("orig_team", u["team"]))   # an enthralled creature still dies as yours
	_give_back(u)
	if team == ORDER and relics != null and relics.has("relic.grave_bell") and economy != null:
		economy.apply("resource.genome", 3.0, "Grave Bell")
	if fire != null:
		fire.on_death(u)
	if chorus != null:
		chorus.on_death(u)
	if spores != null:
		spores.on_death(u)
	if float(u.get("death_burst", 0.0)) > 0.0:   # Design 5.11: a poison cloud from the Fungal Womb's brood
		var bp := pos_of(u)
		for e in team_units(ORDER if team == ABYSS else ABYSS):
			if s.units.has(e) and pos_of(s.units[e]).distance_to(bp) <= 1.6:
				_hurt_unit(-1, e, float(u["death_burst"]), "a spore burst", "poison", "Fungal Womb")
		if spores != null and spores.active():
			spores.plant(cell_of(u), 1)
		s.fx.emit("spore_burst", cell_of(u), 0.0)
	# A final blow only advances an allied creature still in the run. Damage
	# tagged with a definition but no UID (e.g. fire on the floor) has no owner.
	var credited: bool = team == ORDER and s.units.has(killer) and str(s.units[killer]["team"]) == ABYSS
	if team == ABYSS:
		for it in u.get("items", []):   # Design 6.5: the gear goes back to the bag
			s.items.append(str(it))
	if runes != null:
		runes.on_death(u, killer)
	var lh: Dictionary = u.get("last_hit", {})
	if team == ABYSS:
		Chime.remember(s, u, killer)
	elif u.get("chime_shadow", false) and s.story.has("chime"):
		s.story.chime["slain"] = true
	s.log_death({"victim": def_id, "team": team, "by": str(lh.get("by", "")), "reason": str(lh.get("reason", "")),
		"kind": str(lh.get("kind", ""))})
	s.units.erase(uid)
	if team == ORDER:
		s.count("invaders_killed")
		if float(u.get("loot", 0.0)) > 0.0:
			economy.apply("resource.biomass", float(u["loot"]), "Recovered from Seekers")
			s.fx.emit("loot_back", cell_of(u), float(u["loot"]))
		var d := Reg.get_def(def_id)
		if d.has("body"):
			economy.add_body(str(d["body"]))
			s.note_wave("spoils", "bodies", 1.0)
		if bool(u.get("boss", false)):
			s.count("bosses_slain")
			s.fx.emit("boss_slain", cell_of(u), 0.0)
		if bool(u.get("boss", false)) and story != null and story.boss_fell(def_id):
			pass
		elif bool(d.get("sentient", false)):
			_bus("mind_released", [uid, def_id])
			if minds != null:
				minds.release(def_id, cell_of(u))
		if credited and s.units.has(killer):
			var k: Dictionary = s.units[killer]
			if economy != null and economy.halls != null:
				economy.halls.collect_salvage(k, u)
			_count_line_kill(str(k["def"]))
			k["kills"] = int(k["kills"]) + 1
			if k.get("chime_power") == "mercy":
				Chime.mercy(self)
			if Rules.has_trait(k, "trait.grow_on_kill"):
				_trophy_on_kill(k, int(k["kills"]) - 1)
			_gain_xp(k, int(Defs.ZERO["species.zero"]["xp_per_kill"]) if str(k["def"]) == "species.zero" \
				else int(Defs.GROWTH["xp_boss"] if bool(u.get("boss", false)) else Defs.GROWTH["xp_per_kill"]))
		if s.phase != "sandbox":
			_drop_loot(u, killer)
	else:
		s.count("creatures_lost")
		if bool(u.get("spores", false)):
			for e in team_units(ORDER):
				if pos_of(s.units[e]).distance_to(pos_of(u)) <= 2.0:
					s.units[e]["slow_t"] = 4.0
			s.fx.emit("spores", uid, 0.0)
		if def_id == "species.zero":
			s.zero_dead = true
			s.fx.emit("zero_fell", uid, 0.0)
		_bus("creature_died", [uid, "killed" if killer >= 0 else "wounds"])
	s.fx.emit("unit_died", uid, 0.0)
	unit_died.emit(uid, def_id, team)


## Public damage entry for other systems (runes, bosses). `att_uid` may be -1.
func hurt(att_uid: int, def_uid: int, amount: float, reason: String, kind: String = "physical", by: String = "") -> void:
	_hurt_unit(att_uid, def_uid, amount, reason, kind, by)


func _bus(sig: String, args: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var bus = tree.root.get_node_or_null("Bus") if tree else null
	if bus:
		bus.callv("emit_signal", [sig] + args)


# ------------------------------------------------------------------ Design 5.12: the Fusion Chamber and the Void Engine

## The two creatures a Fusion Chamber would fuse: the strongest of two different lines within its radius. [] if none.
func fusion_pair(chamber: int) -> Array:
	if not s.organs.has(chamber):
		return []
	var fd: Dictionary = Reg.get_def(str(s.organs[chamber]["def"])).get("fusion", {})
	if fd.is_empty():
		return []
	var cells: Array = organs.cells_of(chamber)
	var at := Vector2.ZERO
	for c in cells:
		at += Vector2(c)
	at /= float(cells.size())
	var best := {}   # species -> uid of its strongest creature in reach
	for cu in team_units(ABYSS):
		var u: Dictionary = s.units[cu]
		if str(u["def"]) == "species.zero" or bool(u.get("boss", false)) or bool(u.get("hybrid", false)):
			continue
		if pos_of(u).distance_to(at) > float(fd["radius"]) + 1.0:
			continue
		var sp := str(u["def"])
		if not best.has(sp) or float(u["max_hp"]) > float(s.units[best[sp]]["max_hp"]):
			best[sp] = cu
	var picks: Array = best.values()
	picks.sort_custom(func(a, b): return float(s.units[a]["max_hp"]) + float(s.units[a].get("atk", 0.0)) * 4.0 \
		> float(s.units[b]["max_hp"]) + float(s.units[b].get("atk", 0.0)) * 4.0)
	return picks.slice(0, 2) if picks.size() >= 2 else []


func fusion_cost(chamber: int) -> Dictionary:
	return Reg.get_def(str(s.organs[chamber]["def"]))["fusion"]["cost"]


## Fuses the pair: the first keeps its body and takes a share of the second's health, strength and gifts.
func fuse(chamber: int) -> int:
	if not economy.is_working(chamber):
		return -1
	var pair := fusion_pair(chamber)
	if pair.is_empty() or not economy.can_afford(fusion_cost(chamber)):
		return -1
	economy.pay(fusion_cost(chamber), "Fusion Chamber")
	var share := float(Reg.get_def(str(s.organs[chamber]["def"]))["fusion"]["share"])
	var a: Dictionary = s.units[pair[0]]
	var b: Dictionary = s.units[pair[1]]
	var bd := Reg.get_def(str(b["def"]))
	var bs: Dictionary = bd.get("stats", {})
	a["bonus_hp"] = float(a["bonus_hp"]) + (float(bs.get("hp", 0.0)) + float(b.get("bonus_hp", 0.0))) * share
	a["bonus_atk"] = float(a.get("bonus_atk", 0.0)) + (float(bs.get("atk", 0.0)) + float(b.get("bonus_atk", 0.0))) * share
	for gift in ["wades", "fireproof", "shock_stun"]:
		if bd.has(gift) and not Reg.get_def(str(a["def"])).has(gift):
			a[gift] = bd[gift]   # read by water_system / fire_spread from the unit as well as the def
	a["cleave"] = maxf(float(a.get("cleave", 0.0)), float(bd.get("cleave", 0.0)))
	a["reach"] = maxf(float(a.get("reach", 0.0)), float(bd.get("range", 0.0)))
	a["hybrid"] = true
	a["hybrid_of"] = str(b["def"])
	_restat(a)
	a["hp"] = float(a["max_hp"])
	b["last_hit"] = {"by": "Fusion Chamber", "reason": "fused into a hybrid", "kind": "magic"}
	s.fx.emit("fusion", int(a["uid"]), 0.0)
	s.count("hybrids")
	_die(int(b["uid"]), -1)
	return int(a["uid"])


## Called by invasions at the start of a wave: Void Engines pull a creature from the void and send elites.
func void_pull(wave: int) -> void:
	for o in s.organs.keys():
		var vd: Dictionary = Reg.get_def(str(s.organs[o]["def"])).get("void", {})
		if vd.is_empty() or not economy.is_working(int(o)) or wave % int(vd["period"]) != 0:
			continue
		var lines: Array = []
		for sid in Defs.SPECIES:
			if str(sid) != "species.zero":
				lines.append(str(sid))
		lines.sort()
		var pick: String = lines[s.rng.get_rng("events").randi_range(0, lines.size() - 1)]
		var c := spawn_cell_near(int(o))
		if c.x >= 0:
			var born := spawn_creature(pick, c)
			if born >= 0:
				s.units[born]["from_void"] = true
				s.fx.emit("void_pull", born, 0.0)
		var q: Array = s.spawn_queue
		if not q.is_empty():
			var cell: Array = q[0]["cell"]
			for i in int(vd["elites"]):
				q.append({"enemy": str(vd["elite"]), "cell": [int(cell[0]), int(cell[1])], "elite": float(vd["elite_hp"])})


# ------------------------------------------------------------------ Design 5.13: evolution branches

func _count_line_kill(line: String) -> void:
	if line == "species.zero":
		return
	# Bestiary tracks the whole run even when the line no longer needs branch XP.
	s.line_kills[line] = int(s.line_kills.get(line, 0)) + 1
	if not s.branches.has(line) and int(s.line_kills[line]) == int(Defs.BRANCHES["kills"]):
		s.fx.emit("branch_ready", -1, 0.0)


## Lines whose creatures have earned a branch but have not taken one yet.
func branch_ready() -> Array:
	var out: Array = []
	for line in s.line_kills:
		if int(s.line_kills[line]) >= int(Defs.BRANCHES["kills"]) and not s.branches.has(line):
			out.append(str(line))
	out.sort()
	return out


func choose_branch(line: String, branch: String) -> bool:
	if not branch_ready().has(line) or not Defs.BRANCHES["options"].has(branch):
		return false
	s.branches[line] = branch
	for uid in team_units(ABYSS):
		if str(s.units[uid]["def"]) == line:
			_restat(s.units[uid])
			s.fx.emit("branch_taken", uid, 0.0)
	s.count("branches")
	return true


## Design 5.13: which marks the view draws over a unit (synergies in effect and special origins).
func marks(u: Dictionary) -> Array:
	var out: Array = []
	var rad := float(Defs.SYNERGY["radius"])
	if str(u["team"]) == ABYSS:
		var role := _role(u)
		if role == "hunter" and _ally_with_role(u, "hunter", rad):
			out.append("pack")
		if role != "defender" and _ally_with_role(u, "defender", rad):
			out.append("shield")
		if s.branches.has(str(u["def"])):
			out.append("branch")
		if bool(u.get("hybrid", false)):
			out.append("hybrid")
		if bool(u.get("from_void", false)):
			out.append("void")
	else:
		if float(u.get("sapped_t", 0.0)) > 0.0:
			out.append("sapped")
		if bool(u.get("elite", false)):
			out.append("elite")
	return out


# ------------------------------------------------------------------ Design 6.3: garrisons

func hall_at(c: Vector2i) -> int:
	var g = s.grid
	return int(g.room[g.idx(c)]) if g.in_bounds(c) else -1


## Keeper-7's flank can be intercepted for up to eight seconds after it appears.
const KEEPER_FLANK_TICKS := 80


func _keeper_flank_held() -> bool:
	var report: Dictionary = s.wave_report
	var hall := int(report.get("keeper_post", -1))
	if hall < 0 or bool(s.mods.get("rally", false)) or int(s.tick) >= int(report.get("keeper_rally_end", -1)):
		return false
	var escort_remains := false
	for uid in report.get("keeper_escort_units", []):
		if s.units.has(int(uid)):
			escort_remains = true
			break
	if not escort_remains:
		return false
	for uid in garrison(hall):
		if bool(s.units[uid].get("hall_manual", false)):
			return true
	return false


## Design 6.3: on the boss's day every garrison leaves its hall and the whole Abyss hunts together.
func rallied() -> bool:
	var boss := str(s.next_wave.get("boss", ""))
	if str(s.phase) != "wave" or boss.is_empty() or int(s.wave) < int(s.next_wave.get("number", 0)):
		return false
	# On a split approach, give the garrison time to intercept the escort.
	# Keeper-7 can have a brief remaining hold if the flank has a manual order.
	if bool(s.wave_report.get("escort_flank", false)):
		for spawn in s.spawn_queue:
			if str(spawn["enemy"]) == boss:
				return false
		if _keeper_flank_held():
			return false
	return true


## On the boss's day the creatures gather round the Core; when it is over they go back to their halls.
func _rally() -> void:
	var on := rallied()
	if on == bool(s.mods.get("rally", false)):
		return
	s.mods["rally"] = on
	var hu: int = organs.heart_uid()
	if hu < 0:
		return
	# they gather round the Core (meeting the boss further out was measured worse: 30% vs 60% in Root Passages)
	var ring: Array = []
	var hc: Vector2i = organs.cells_of(hu)[0]
	for dy in range(-4, 6):
		for dx in range(-4, 6):
			var c := hc + Vector2i(dx, dy)
			if s.grid.in_bounds(c) and s.grid.walkable(c) and hall_at(c) == s.grid.heart_room:
				ring.append(c)
	ring.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(hc)) < Vector2(b).distance_to(Vector2(hc)))
	var k := 0
	for uid in team_units(ABYSS):
		var u: Dictionary = s.units[uid]
		if str(u["def"]) == "species.zero":
			continue
		if on:
			if ring.is_empty():
				break
			u["hall_home"] = (u["home"] as Array).duplicate()
			var c: Vector2i = ring[(k * 2) % ring.size()]
			u["home"] = [c.x, c.y]
			k += 1
		elif u.has("hall_home"):
			u["home"] = u["hall_home"]
			u.erase("hall_home")
		u["path"] = []
		if str(u["state"]) in ["idle", "recover"]:
			_set_target(u, -1, "", "return")
	if on:
		s.fx.emit("rally", -1, 0.0)


func capacity(ri: int) -> int:
	var g = s.grid
	if ri < 0 or ri >= g.rooms.size():
		return 0
	if ri == g.heart_room:
		return int(Defs.GARRISON["core"])
	var r: Rect2i = g.rooms[ri]
	var area := r.size.x * r.size.y
	if area >= int(Defs.GARRISON["large_area"]):
		return int(Defs.GARRISON["large"])
	if area >= int(Defs.GARRISON["medium_area"]):
		return int(Defs.GARRISON["medium"])
	return int(Defs.GARRISON["small"])


## Creatures stationed in a hall (Zero walks free).
func garrison(ri: int) -> Array:
	var out: Array = []
	for uid in team_units(ABYSS):
		if int(s.units[uid].get("hall", -1)) == ri and str(s.units[uid]["def"]) != "species.zero":
			out.append(uid)
	return out


func reserve() -> Array:
	var out: Array = []
	for uid in team_units(ABYSS):
		var u: Dictionary = s.units[uid]
		if int(u.get("hall", -1)) < 0 and str(u["def"]) != "species.zero":
			out.append(uid)
	return out


## May this creature fight that enemy? Garrisons fight in their hall (and just past its doorways),
## the reserve only what stands right next to it; Zero has his own leash.
func in_my_hall(u: Dictionary, target: Dictionary) -> bool:
	if str(u["team"]) != ABYSS or str(u["def"]) == "species.zero" or s.phase == "sandbox":
		return true   # the sandbox (developer testbed) keeps free-roaming creatures
	if rallied():
		return true   # the last day: the whole Abyss rises against the boss
	var ri := int(u.get("hall", -1))
	if ri < 0:
		return pos_of(target).distance_to(pos_of(u)) <= reach(u) + 1.0
	if hall_at(cell_of(target)) == ri:
		return true
	var r: Rect2i = s.grid.rooms[ri]
	var tp := pos_of(target)
	var out := float(Defs.GARRISON["reach_out"])
	return tp.x >= r.position.x - out and tp.y >= r.position.y - out and tp.x <= r.end.x - 1 + out and tp.y <= r.end.y - 1 + out


## A rally temporarily replaces home. Orders given during the rally must survive it.
static func post_of(u: Dictionary) -> Vector2i:
	var cell: Array = u.get("hall_home", u["home"])
	return Vector2i(cell[0], cell[1])


func assignment_preview(uid: int, ri: int) -> Dictionary:
	return squad_preview([uid], ri)


## Reserve different posts in selection order without changing units, paths or RNG.
func squad_preview(ids: Array, ri: int) -> Dictionary:
	return _plan_posts(ids, ri, true)


func _plan_posts(ids: Array, ri: int, check_route: bool) -> Dictionary:
	if ids.is_empty():
		return {"ok": false, "reason": "Select a fighter first."}
	if ri < 0 or ri >= s.grid.rooms.size():
		return {"ok": false, "reason": "Creatures stand in halls, not in corridors."}
	var stationed := garrison(ri)
	var cap := capacity(ri)
	var occupied := {}
	var orders := {}
	var newcomers := 0
	for other in stationed:
		occupied[post_of(s.units[other])] = true
	for uid in ids:
		if orders.has(uid) or not s.units.has(uid) or s.units[uid].team != ABYSS or s.units[uid].def == "species.zero":
			return {"ok": false, "reason": "Only your creatures stand in garrisons."}
		var same := stationed.has(uid)
		orders[uid] = {"ok": true, "same": same}
		if not same:
			newcomers += 1
	var free := maxi(0, cap - stationed.size())
	if newcomers > free:
		if ids.size() == 1:
			return {"ok": false, "reason": "This hall is full (%s).", "arg": "%d / %d" % [stationed.size(), cap]}
		return {"ok": false, "reason": "Free posts / needed: %s", "arg": "%d / %d" % [free, newcomers]}
	var candidates := _post_cells(ri) if newcomers > 0 else []
	# Keep the original spread (every third cell), filling any vacated posts first.
	var free_cells := []
	if newcomers > 0:
		for stride in 3:
			for i in range(stride, candidates.size(), 3):
				if not occupied.has(candidates[i]):
					free_cells.append(candidates[i])
		if free_cells.size() < newcomers:
			return {"ok": false, "reason": "There is no open path to this post."}
	var next := 0
	for uid in ids:
		var u: Dictionary = s.units[uid]
		var dest := post_of(u)
		if not orders[uid].same:
			dest = free_cells[next]
			next += 1
		var route: Array = []
		if check_route:
			var start := cell_of(u)
			if not s.grid.in_bounds(dest) or not s.grid.walkable(dest):
				return {"ok": false, "reason": "There is no open path to this post."}
			route = paths.path(start, dest)
			if start != dest and route.is_empty():
				return {"ok": false, "reason": "There is no open path to this post."}
		orders[uid].cell = dest
		orders[uid].route = route
	var lead: Dictionary = orders[ids[0]]
	return {"ok": true, "orders": orders, "same": newcomers == 0, "cell": lead.cell, "route": lead.route,
		"occupied": stationed.size(), "after": stationed.size() + newcomers, "capacity": cap}


func assign_squad(ids: Array, ri: int) -> Dictionary:
	var plan := squad_preview(ids, ri)
	if not plan.ok:
		return plan
	var changed := []
	for uid in ids:
		if not plan.orders[uid].same or not s.units[uid].get("hall_manual", false):
			changed.append(uid)
		_apply_post(uid, ri, plan.orders[uid], true)
	plan.changed = changed
	return plan


## Station a creature in a hall. Refused when the hall is full or not a hall.
func assign(uid: int, ri: int, manual := true) -> Dictionary:
	var slot := _plan_posts([uid], ri, false)
	if not bool(slot["ok"]):
		return slot
	return _apply_post(uid, ri, slot, manual)


func _apply_post(uid: int, ri: int, slot: Dictionary, manual: bool) -> Dictionary:
	var u: Dictionary = s.units[uid]
	if manual:
		u["hall_manual"] = true
		u.erase("post")
	if bool(slot["same"]):
		return slot
	var hc: Vector2i = slot["cell"]
	u["hall"] = ri
	if u.has("hall_home"):
		u.hall_home = [hc.x, hc.y]
	else:
		u["home"] = [hc.x, hc.y]
	u.erase("post")
	u["path"] = []
	if str(u["state"]) in ["idle", "recover", "return"]:
		_set_target(u, -1, "", "return")
	s.fx.emit("garrison", uid, float(ri))
	return slot

func unassign(uid: int) -> void:
	if s.units.has(uid):
		s.units[uid]["hall"] = -1
		s.units[uid].erase("hall_manual")


var _route_halls: Array = []
var _route_key := -1


## Halls the Order crosses on its way from any entrance to the Core (cached per map change).
func route_halls() -> Array:
	if _route_key == int(s.grid_version) and not _route_halls.is_empty():
		return _route_halls
	_route_key = int(s.grid_version)
	_route_halls = []
	var hu: int = organs.heart_uid()
	if hu < 0:
		return _route_halls
	paths.ensure()
	var goal: Array = paths.stand_cells(organs.cells_of(hu))
	var hits := {}
	for e in s.grid.entrances:
		var seen := {}
		for c in paths.path_to_any(e, goal, 3):
			var ri := hall_at(c)
			if ri >= 0 and ri != s.grid.heart_room and not seen.has(ri):
				seen[ri] = true
				hits[ri] = int(hits.get(ri, 0)) + 1
	_route_halls = hits.keys()
	# the halls every road crosses first (chokepoints), then the ones nearer the Core
	var hc := Vector2(organs.cells_of(hu)[0])
	_route_halls.sort_custom(func(a, b):
		if int(hits[a]) != int(hits[b]):
			return int(hits[a]) > int(hits[b])
		return Vector2(s.grid.room_center(a)).distance_to(hc) < Vector2(s.grid.room_center(b)).distance_to(hc))
	return _route_halls


## Where a newborn stands by default: its summoner's hall if the Order passes there, else the nearest hall
## with room on the Order's road, else the Core's hall, else any hall with room, else the reserve.
## The player moves them by dragging; this only makes a sensible first guess.
func auto_assign(uid: int, prefer: int) -> void:
	var road: Array = route_halls()
	if prefer >= 0 and road.has(prefer) and bool(assign(uid, prefer, false)["ok"]):
		return
	for ri in road:   # chokepoints first
		if bool(assign(uid, ri, false)["ok"]):
			return
	if bool(assign(uid, s.grid.heart_room, false)["ok"]):
		return
	var at := pos_of(s.units[uid])
	var best := -1
	var bd := INF
	for ri in s.grid.rooms.size():
		if ri == s.grid.heart_room or garrison(ri).size() >= capacity(ri):
			continue
		var d := at.distance_to(Vector2(s.grid.room_center(ri)))
		if d < bd:
			bd = d
			best = ri
	if best >= 0 and bool(assign(uid, best, false)["ok"]):
		return
	s.units[uid]["hall"] = -1


## Floor cells of a hall where the garrison waits: spread from the middle, free of structures.
func _post_cell(ri: int, k: int) -> Vector2i:
	var cells := _post_cells(ri)
	return s.grid.room_center(ri) if cells.is_empty() else cells[(k * 3) % cells.size()]


func _post_cells(ri: int) -> Array:
	var g = s.grid
	var r: Rect2i = g.rooms[ri]
	var mid: Vector2i = g.room_center(ri)
	var cells: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if g.walkable(c) and hall_at(c) == ri:
				cells.append(c)
	cells.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(mid)) < Vector2(b).distance_to(Vector2(mid)))
	return cells


# ------------------------------------------------------------------ Design 6.4: quirks and abilities

func _roll_quirks(u: Dictionary) -> void:
	var r: RandomNumberGenerator = s.rng.get_rng("breeding")
	var ch: Array = Defs.QUIRKS["chances"]
	var x := r.randf()
	var n := 0 if x < float(ch[0]) else (1 if x < float(ch[0]) + float(ch[1]) else 2)
	var pool: Array = (Defs.QUIRKS["pool"] as Dictionary).keys()
	pool.sort()
	var got: Array = []
	var guard := 0
	while got.size() < n and guard < 20:
		guard += 1
		var q: String = pool[r.randi_range(0, pool.size() - 1)]
		if got.has(q):
			continue
		var clash := false
		for g in got:
			if (Defs.QUIRKS["pool"][q].get("excludes", []) as Array).has(g) or (Defs.QUIRKS["pool"][g].get("excludes", []) as Array).has(q):
				clash = true
		if not clash:
			got.append(q)
	u["quirks"] = got


func evolution_options(u: Dictionary) -> Dictionary:
	return Defs.EVOLUTIONS.get(str(u.get("def", "")), {})


func evolution_of(u: Dictionary) -> Dictionary:
	return evolution_options(u).get("forms", {}).get(str(u.get("evolution", "")), {})


func evolution_xp(u: Dictionary) -> int:
	# Feeding Ren a Mind grows his normal level, but only his own finishes
	# qualify for a battle form. The existing kill counter survives old saves.
	if str(u.get("def", "")) == "species.zero":
		return int(u.get("kills", 0)) * int(Defs.ZERO["species.zero"]["xp_per_kill"])
	return int(u.get("xp", 0))


func choose_evolution(uid: int, id: String) -> bool:
	if not s.units.has(uid):
		return false
	var u: Dictionary = s.units[uid]
	var spec := evolution_options(u)
	if str(u["team"]) != ABYSS or spec.is_empty() or not str(u.get("evolution", "")).is_empty():
		return false
	if evolution_xp(u) < int(spec["xp"]) or not spec["forms"].has(id):
		return false
	u["evolution"] = id
	s.count("evolutions")
	return true


func skill_of(u: Dictionary) -> Dictionary:
	var form := evolution_of(u)
	return form["skill"] if not form.is_empty() else Defs.SKILLS.get(str(u["def"]), {})

func _clear_skill_line(from: Vector2, to: Vector2, floor_only := false) -> bool:
	# Test crossed cells at quarter-tile steps, including closed partitions.
	# Unit positions are expressed relative to their cell centers.
	var samples := maxi(1, ceili(from.distance_to(to) * 4.0))
	for i in range(0 if floor_only else 1, samples + (1 if floor_only else 0)):
		var p := from.lerp(to, float(i) / float(samples))
		var cell := Vector2i(p.round())
		if floor_only:
			if not s.grid.walkable(cell):
				return false
		elif not s.grid.is_floor(cell) or s.grid.is_sealed(cell) or s.grid.bulkhead[s.grid.idx(cell)] != 0:
			return false
	return true


## Fires the line's ability when it is ready and there is a reason to: an enemy in reach, or (healers and
## shields) a hurt ally near. Returns true when it fired.
func use_skill(u: Dictionary) -> bool:
	var sk := skill_of(u)
	if sk.is_empty() or float(u.get("skill_cd", 0.0)) > 0.0 or float(u.get("stun_t", 0.0)) > 0.0:
		return false
	var me := pos_of(u)
	var uid := int(u["uid"])
	var foes: Array = team_units(ORDER if str(u["team"]) == ABYSS else ABYSS)
	var friends: Array = team_units(str(u["team"]))
	var tgt := int(u["target"]) if str(u["target_kind"]) == "unit" and s.units.has(int(u["target"])) else -1
	var in_reach := tgt >= 0 and pos_of(s.units[tgt]).distance_to(me) <= reach(u) + 0.5
	var kind := str(sk["kind"])
	var atk := float(u.get("atk", 5.0))
	var dkind := str(Reg.get_def(str(u["def"])).get("damage", "physical"))
	var label := str(sk["name"])
	var impact_at := me
	var arc_points := PackedVector2Array()
	match kind:
		"echo_courier":
			if not bool(u.get("hidden", false)) or str(u["state"]) in ["retreat", "recover"]:
				return false
			var chosen := -1
			var closest := INF
			for ally in friends:
				var runner: Dictionary = s.units[ally]
				if int(ally) == uid or str(runner["state"]) != "retreat" or bool(runner.get("rooted", false)) \
						or float(runner.get("echo_passage_t", 0.0)) > 0.0 or not in_my_hall(u, runner):
					continue
				var spot := pos_of(runner)
				var gap := me.distance_to(spot)
				if gap > float(sk["radius"]) or gap > closest or (gap == closest and int(ally) >= chosen) \
						or not _clear_skill_line(me, spot, true):
					continue
				closest = gap
				chosen = int(ally)
			if chosen < 0:
				return false
			_reveal(u)
			impact_at = pos_of(s.units[chosen])
			s.units[chosen]["echo_passage_t"] = float(sk["time"])
		"echo_rank":
			if not in_reach or bool(u.get("hidden", false)) or str(u["state"]) != "engage" or tgt not in foes:
				return false
			var front: Dictionary = s.units[tgt]
			var delta := pos_of(front) - me
			var span := delta.length()
			if span < 0.15 or bool(front.get("hidden", false)) or not in_my_hall(u, front) or not _clear_skill_line(me, pos_of(front), true):
				return false
			var axis := delta / span
			var target := -1
			var depth := INF
			for rival in _visible_enemies(u, me, float(sk["radius"])):
				var behind: Dictionary = s.units[rival]
				var offset := pos_of(behind) - me
				var along := axis.dot(offset)
				if int(rival) == tgt or along < span + 0.35 or along > depth or (along == depth and int(rival) >= target) \
						or absf(axis.cross(offset)) > 0.42 or not in_my_hall(u, behind) \
						or not _clear_skill_line(me, pos_of(behind), true):
					continue
				target = int(rival)
				depth = along
			if target < 0:
				return false
			impact_at = pos_of(s.units[target])
			arc_points.append(pos_of(front))
			_hurt_unit(uid, tgt, atk * float(sk["mult"]) * 0.7, label, dkind)
			_hurt_unit(uid, target, atk * float(sk["mult"]), label, dkind)
		"crystal_stitch":
			var chosen := -1
			var least := float(sk["threshold"])
			var saved_tile := Vector2.ZERO
			for e in _visible_enemies(u, me, float(sk["radius"]) + 2.0):
				var foe: Dictionary = s.units[e]
				var site := int(foe["target"])
				if str(foe["target_kind"]) != "organ" or str(foe["state"]) == "flee" or not s.organs.has(site):
					continue
				var structure: Dictionary = s.organs[site]
				if str(structure["def"]) == "organ.heart":
					continue
				var ratio := float(structure["hp"]) / maxf(1.0, float(structure["max_hp"]))
				if ratio >= float(sk["threshold"]) or ratio > least or (ratio == least and chosen >= 0 and site >= chosen):
					continue
				var closest := INF
				var anchor := Vector2.ZERO
				for p in organs.cells_of(site):
					var cell := Vector2i(p)
					var at := Vector2(cell)
					var gap := me.distance_to(at)
					if gap <= float(sk["radius"]) and gap < closest and not s.grid.is_sealed(cell) \
							and in_my_hall(u, {"pos": [cell.x, cell.y]}) and _clear_skill_line(me, at):
						closest = gap
						anchor = at
				if closest < INF:
					saved_tile = anchor
					least = ratio
					chosen = site
			if chosen < 0:
				return false
			impact_at = saved_tile
			organs.heal(chosen, float(sk["amount"]))
		"crystal_shatter":
			var target := -1
			var longest := 0.0
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				var chill := float(rival.get("slow_t", 0.0))
				if chill <= 0.0 or not in_my_hall(u, rival) or not _clear_skill_line(me, pos_of(rival), true):
					continue
				if chill > longest or (chill == longest and (target < 0 or int(e) < target)):
					target = int(e)
					longest = chill
			if target < 0:
				return false
			impact_at = pos_of(s.units[target])
			s.units[target]["slow_t"] = 0.0
			_hurt_unit(uid, target, atk * float(sk["mult"]), label, "frost")
		"sal_quench":
			var tile := Vector2i(-1, -1)
			var nearest := INF
			var own := cell_of(u)
			for y in range(own.y - 2, own.y + 3):
				for x in range(own.x - 2, own.x + 3):
					var p := Vector2i(x, y)
					if not s.grid.on_fire(p) or s.grid.is_sealed(p):
						continue
					var distance := me.distance_to(Vector2(p))
					if distance > float(sk["radius"]) or distance >= nearest or not _clear_skill_line(me, Vector2(p)):
						continue
					var structure := int(s.grid.organ_at(p))
					if s.organs.has(structure):
						tile = p
						nearest = distance
			if tile.x < 0 and s.grid.on_fire(own) and float(u["hp"]) < float(u["max_hp"]):
				tile = own
			if tile.x < 0:
				return false
			impact_at = Vector2(tile)
			s.grid.fire[s.grid.idx(tile)] = 0.0
			_heal_unit(u, minf(float(sk["amount"]), float(u["max_hp"]) - float(u["hp"])))
		"sal_dart":
			if tgt < 0 or not foes.has(tgt):
				return false
			var raider: Dictionary = s.units[tgt]
			var building := int(raider["target"])
			impact_at = pos_of(raider)
			var distance := me.distance_to(impact_at)
			if distance <= reach(u) + 0.15 or distance > float(sk["radius"]) \
					or bool(raider.get("hidden", false)) or not in_my_hall(u, raider) \
					or not _clear_skill_line(me, impact_at, true) or str(raider["target_kind"]) != "organ" \
					or str(raider["state"]) == "flee" or not s.organs.has(building):
				return false
			_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, "fire")
		"lamp_shutter":
			if float(u.get("lamp_shutter_t", 0.0)) > 0.0:
				return false
			var threatened := false
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				if str(rival["target_kind"]) == "unit" and int(rival["target"]) == uid \
					and in_my_hall(u, rival) and _clear_skill_line(me, pos_of(rival)):
					threatened = true
					break
			if not threatened:
				return false
			u["lamp_shutter_t"] = float(sk["time"])
		"lamp_crossfire":
			if tgt < 0 or not foes.has(tgt):
				return false
			var target: Dictionary = s.units[tgt]
			impact_at = pos_of(target)
			if bool(target.get("hidden", false)) or me.distance_to(impact_at) > float(sk["radius"]) \
					or not in_my_hall(u, target) or not _clear_skill_line(me, impact_at):
				return false
			var spotter := -1
			var nearest := INF
			for f in friends:
				var peer: Dictionary = s.units[f]
				if int(f) == uid or int(peer["target"]) != tgt or str(peer["target_kind"]) != "unit" \
						or str(peer["state"]) != "engage" or float(peer["stun_t"]) > 0.0:
					continue
				var distance := pos_of(peer).distance_to(impact_at)
				if distance > reach(peer) or not _clear_skill_line(pos_of(peer), impact_at):
					continue
				if distance < nearest or (distance == nearest and int(f) < spotter):
					nearest = distance
					spotter = int(f)
			if spotter < 0:
				return false
			arc_points.append(pos_of(s.units[spotter]))
			_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, "lightning")
		"puff_clear":
			var infected: Array = friends.filter(func(f):
				var ally: Dictionary = s.units[f]
				return int(f) != uid and float(ally["infect_t"]) > 0.0 and in_my_hall(u, ally) \
					and me.distance_to(pos_of(ally)) <= float(sk["radius"]) and _clear_skill_line(me, pos_of(ally), true))
			if infected.is_empty():
				return false
			infected.sort_custom(func(a, b):
				var da := float(s.units[a]["hp"]) / float(s.units[a]["max_hp"])
				var db := float(s.units[b]["hp"]) / float(s.units[b]["max_hp"])
				return da < db or (da == db and int(a) < int(b)))
			for i in mini(int(sk["count"]), infected.size()):
				var ally: Dictionary = s.units[infected[i]]
				ally["infect_t"] = 0.0
				ally["infect_by"] = ""
				_heal_unit(ally, float(sk["amount"]))
				arc_points.append(pos_of(ally))
		"puff_bloom":
			var visible: Array = _visible_enemies(u, me, float(sk["radius"]) + float(sk["burst"])).filter(func(e):
				return in_my_hall(u, s.units[e]) and _clear_skill_line(me, pos_of(s.units[e]), true))
			var group: Array = []
			var first := -1
			var best_distance := INF
			for e in visible:
				var seed: Dictionary = s.units[e]
				var center := pos_of(seed)
				var distance := me.distance_to(center)
				if float(seed["infect_t"]) <= 0.0 or distance > float(sk["radius"]):
					continue
				var nearby: Array = visible.filter(func(other):
					var at := pos_of(s.units[other])
					return other != e and center.distance_to(at) <= float(sk["burst"]) and _clear_skill_line(center, at, true))
				if nearby.is_empty():
					continue
				if nearby.size() > group.size() or (nearby.size() == group.size() and \
						(distance < best_distance or (distance == best_distance and int(e) < first))):
					group = nearby
					first = int(e)
					best_distance = distance
			if first < 0:
				return false
			impact_at = pos_of(s.units[first])
			group.sort_custom(func(a, b):
				var da := impact_at.distance_squared_to(pos_of(s.units[a]))
				var db := impact_at.distance_squared_to(pos_of(s.units[b]))
				return da < db or (da == db and int(a) < int(b)))
			group = group.slice(0, int(sk["count"]) - 1)
			group.push_front(first)
			for foe in group:
				if not s.units.has(foe):
					continue
				arc_points.append(pos_of(s.units[foe]))
				_hurt_unit(uid, foe, atk * float(sk["mult"]), label, "poison")
				if not s.units.has(uid):
					return true
		"thrall_anchor":
			if (water != null and water.in_water(cell_of(u))) or float(u.get("thrall_anchor_t", 0.0)) > 0.0:
				return false
			var threats := 0
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				if str(rival["target_kind"]) == "unit" and int(rival["target"]) == uid and in_my_hall(u, rival):
					threats += 1
			if threats < int(sk["count"]):
				return false
			u["thrall_anchor_t"] = float(sk["time"])
		"thrall_flood":
			if water == null or not water.in_water(cell_of(u)):
				return false
			var targets: Array = _visible_enemies(u, me, float(sk["radius"])).filter(func(e):
				return water.in_water(cell_of(s.units[e])) and in_my_hall(u, s.units[e]))
			if targets.is_empty():
				return false
			var body: Dictionary = water.body_from([cell_of(u)], {}, true)
			targets = targets.filter(func(e): return body.has(cell_of(s.units[e])))
			if targets.is_empty():
				return false
			targets.sort_custom(func(a, b):
				var da := me.distance_squared_to(pos_of(s.units[a]))
				var db := me.distance_squared_to(pos_of(s.units[b]))
				return da < db or (da == db and int(a) < int(b)))
			for i in mini(int(sk["count"]), targets.size()):
				var victim := int(targets[i])
				if not s.units.has(victim):
					continue
				arc_points.append(pos_of(s.units[victim]))
				_hurt_unit(uid, victim, atk * float(sk["mult"]), label, "lightning")
				if not s.units.has(uid):
					return true
		"reaper_gather":
			var chosen := -1
			var least_hp := INF
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				var hp := float(rival["hp"])
				if bool(rival.get("boss", false)) or not in_my_hall(u, rival) or not _clear_skill_line(me, pos_of(rival)):
					continue
				if hp >= float(rival["max_hp"]) * float(sk["critical"]):
					continue
				if hp < least_hp or (hp == least_hp and int(e) < chosen):
					chosen = int(e)
					least_hp = hp
			if chosen < 0:
				return false
			impact_at = pos_of(s.units[chosen])
			_hurt_unit(uid, chosen, atk * float(sk["mult"]), label, dkind)
			if not s.units.has(chosen) and s.units.has(uid):
				_heal_unit(u, minf(float(sk["heal"]), float(u["max_hp"]) - float(u["hp"])))
		"reaper_hook":
			if tgt < 0 or not foes.has(tgt):
				return false
			var victim: Dictionary = s.units[tgt]
			var from := pos_of(victim)
			var gap := me.distance_to(from)
			if gap <= reach(u) + 0.15 or gap > float(sk["radius"]) or not in_my_hall(u, victim):
				return false
			if bool(victim.get("boss", false)) or bool(victim.get("rooted", false)) or bool(victim.get("hidden", false)) or str(victim["state"]) == "flee":
				return false
			# Check the entire line, not just the destination, to prevent dragging
			# across a building or a barricade. It never pulls into the caster.
			if not _clear_skill_line(me, from, true):
				return false
			var landed := from.move_toward(me, minf(float(sk["pull"]), maxf(0.0, gap - 0.95)))
			victim["pos"] = [landed.x, landed.y]
			victim["path"] = []
			victim["resets"] = 0
			impact_at = landed
			arc_points.append(from)
			_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, dkind)
		"skull_far_toll":
			var chosen := -1
			var least_hp := INF
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				var pos := pos_of(rival)
				if me.distance_to(pos) < float(sk["minimum"]) or not in_my_hall(u, rival) or not _clear_skill_line(me, pos):
					continue
				var hp := float(rival["hp"])
				if hp < least_hp or (hp == least_hp and int(e) < chosen):
					chosen = int(e)
					least_hp = hp
			if chosen < 0:
				return false
			impact_at = pos_of(s.units[chosen])
			_hurt_unit(uid, chosen, atk * float(sk["mult"]), label, "frost")
		"skull_break_press":
			var counts: Dictionary = {}
			# Group only attackers as they approach the very same ally.
			for e in _visible_enemies(u, me, float(sk["ally_range"]) + float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				var ally_id := int(rival["target"])
				if ally_id == uid or not friends.has(ally_id) or str(rival["target_kind"]) != "unit":
					continue
				var ally: Dictionary = s.units[ally_id]
				var center := pos_of(ally)
				var enemy_at := pos_of(rival)
				if me.distance_to(center) > float(sk["ally_range"]) or center.distance_to(enemy_at) > float(sk["radius"]):
					continue
				if not in_my_hall(u, rival) or not _clear_skill_line(me, enemy_at):
					continue
				if not counts.has(ally_id):
					counts[ally_id] = []
				counts[ally_id].append(e)
			var focus := -1
			var most := 1
			for a in counts:
				var count: int = counts[a].size()
				if count > most or (count == most and focus >= 0 and int(a) < focus):
					focus = int(a)
					most = count
			if focus < 0:
				return false
			impact_at = pos_of(s.units[focus])
			var targets: Array = counts[focus]
			targets.sort_custom(func(a, b):
				var da := impact_at.distance_squared_to(pos_of(s.units[a]))
				var db := impact_at.distance_squared_to(pos_of(s.units[b]))
				return da < db or (da == db and int(a) < int(b)))
			for i in mini(int(sk["count"]), targets.size()):
				var victim := int(targets[i])
				if not s.units.has(victim):
					continue
				arc_points.append(pos_of(s.units[victim]))
				_hurt_unit(uid, victim, atk * float(sk["mult"]), label, "frost")
				if not s.units.has(uid):
					return true
		"wisp_vigil":
			var chosen := -1
			var lowest := float(sk["critical"])
			for f in friends:
				var ally: Dictionary = s.units[f]
				if int(f) == uid or pos_of(ally).distance_to(me) > float(sk["radius"]):
					continue
				var fraction := float(ally["hp"]) / float(ally["max_hp"])
				if fraction <= float(sk["critical"]) and (chosen < 0 or fraction < lowest or (fraction == lowest and int(f) < chosen)):
					chosen = int(f)
					lowest = fraction
			if chosen < 0:
				return false
			impact_at = pos_of(s.units[chosen])
			_heal_with_credit(u, s.units[chosen], float(sk["amount"]))
		"wisp_clear":
			var cleared := false
			for f in friends:
				var ally: Dictionary = s.units[f]
				if int(f) == uid or pos_of(ally).distance_to(me) > float(sk["radius"]) or float(ally.get("slow_t", 0.0)) <= 0.0:
					continue
				ally["slow_t"] = 0.0
				arc_points.append(pos_of(ally))
				_heal_with_credit(u, ally, float(sk["amount"]))
				cleared = true
			if not cleared:
				return false
		"mend", "ward", "spore":
			var hurt := false
			for f in friends:
				var fu: Dictionary = s.units[f]
				if pos_of(fu).distance_to(me) <= float(sk["radius"]) and float(fu["hp"]) < float(fu["max_hp"]) * 0.8:
					hurt = true
			if not hurt and not (kind == "ward" and in_reach) and not (kind == "spore" and in_reach):
				return false
			for f in friends:
				var fu: Dictionary = s.units[f]
				if pos_of(fu).distance_to(me) > float(sk["radius"]):
					continue
				if kind == "ward":
					var before := float(fu.get("shield", 0.0))
					fu["shield"] = maxf(before, float(sk["amount"]))
					if s.phase == "wave" and str(u["team"]) == ABYSS and float(fu["shield"]) > before:
						s.fx.emit("support_ward", int(f), float(fu["shield"]) - before)
				else:
					_heal_with_credit(u, fu, float(sk["amount"]))
			if kind == "spore":
				for e in foes:
					if s.units.has(e) and pos_of(s.units[e]).distance_to(me) <= float(sk["radius"]):
						s.units[e]["infect_t"] = ai("infect_time")
						s.units[e]["infect_by"] = str(u["def"])
		"mimic_lure":
			var lure_target := -1
			var distance := INF
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				if not in_my_hall(u, rival):
					continue
				if bool(rival.get("boss", false)) or str(rival.get("state", "")) == "flee" or float(rival.get("loot", 0.0)) > 0.0 \
						or not (rival.get("stolen", []) as Array).is_empty() or float(rival.get("mimic_lure_t", 0.0)) > 0.0:
					continue
				var target_kind := str(rival.get("target_kind", ""))
				var target_uid := int(rival.get("target", -1))
				var distracted: bool = (target_kind == "unit" and target_uid != uid and s.units.has(target_uid)) \
					or (target_kind == "organ" and s.organs.has(target_uid))
				var d := me.distance_to(pos_of(rival))
				if distracted and (d < distance or (is_equal_approx(d, distance) and int(e) < lure_target)):
					lure_target = int(e)
					distance = d
			if lure_target < 0:
				return false
			var marked: Dictionary = s.units[lure_target]
			# The chest opens, but the next ordinary bite still gets its earned opener.
			u["hidden"] = false
			u["hide_t"] = 0.0
			marked["mimic_lure_uid"] = uid
			marked["mimic_lure_t"] = float(sk["time"])
			_set_target(marked, uid, "unit", "engage")
			impact_at = pos_of(marked)
		"mimic_snap":
			if not in_reach:
				return false
			var victim: Dictionary = s.units[tgt]
			if not in_my_hall(u, victim):
				return false
			impact_at = pos_of(victim)
			for e in foes:
				if int(e) != tgt and pos_of(s.units[e]).distance_to(impact_at) <= float(sk["radius"]):
					return false
			var charged := bool(u.get("hidden", false)) and bool(u.get("first_strike_ready", false))
			_reveal(u)
			_hurt_unit(uid, tgt, atk * float(sk["ambush_mult"] if charged else sk["mult"]), label, dkind)
		"grave_rally":
			if not in_reach:
				return false
			var rallied := false
			for f in friends:
				var ally: Dictionary = s.units[f]
				if int(f) == uid or pos_of(ally).distance_to(me) > float(sk["radius"]) or float(ally.get("grave_rally_t", 0.0)) > 0.0:
					continue
				ally["grave_rally_t"] = float(sk["time"])
				ally["grave_rally_bonus"] = float(sk["bonus"])
				rallied = true
			if not rallied:
				return false
		"crypt_parry":
			if not in_reach:
				return false
			u["crypt_parry_t"] = float(sk["time"])
		"prism_focus":
			var best := -1.0
			var enemy := -1
			for e in _visible_enemies(u, me, float(sk["radius"])):
				var rival: Dictionary = s.units[e]
				var power := float(rival["atk"]) * float(rival.get("rune_atk", 1.0))
				if power > best:
					best = power
					enemy = int(e)
			if enemy < 0 or best <= 0.0 or float(s.units[enemy].get("prism_t", 0.0)) > 0.0:
				return false
			impact_at = pos_of(s.units[enemy])
			s.units[enemy]["prism_t"] = float(sk["time"])
			s.units[enemy]["prism_reduction"] = float(sk["reduction"])
		"jelly_guard":
			if not in_reach:
				return false
			var has_nearby_ally := false
			for f in friends:
				if int(f) != uid and pos_of(s.units[f]).distance_to(me) <= float(sk["radius"]):
					has_nearby_ally = true
					break
			if not has_nearby_ally:
				return false
			u["jelly_guard_t"] = float(sk["time"])
		"rampart":
			if not in_reach:
				return false
			var applied := false
			for f in friends:
				var fu: Dictionary = s.units[f]
				if int(f) == uid or pos_of(fu).distance_to(me) > float(sk["radius"]):
					continue
				# Multiple Ramparts cannot pile barriers on the same ally.
				if float(fu.get("rampart_t", 0.0)) > 0.0:
					continue
				fu["rampart_hp"] = float(sk["amount"])
				fu["rampart_t"] = float(sk["time"])
				applied = true
			if not applied:
				return false
		"fade":
			if not in_reach or bool(u.get("hidden", false)):
				return false
			u["hidden"] = true
			u["first_strike_ready"] = true
		_:
			if not in_reach:
				return false
			var tp := pos_of(s.units[tgt])
			match kind:
				"slam":
					for e in foes:
						if s.units.has(e) and pos_of(s.units[e]).distance_to(me) <= float(sk["radius"]):
							s.units[e]["stun_t"] = maxf(float(s.units[e].get("stun_t", 0.0)), float(sk["time"]))
							_hurt_unit(uid, e, atk * float(sk["mult"]), label, dkind)
				"acid", "breath":
					impact_at = tp
					for e in foes:
						if s.units.has(e) and pos_of(s.units[e]).distance_to(tp) <= float(sk["radius"]):
							_hurt_unit(uid, e, atk * float(sk["mult"]), label, "poison" if kind == "acid" else "fire")
							if s.units.has(e) and kind == "acid":
								s.units[e]["infect_t"] = ai("infect_time")
								s.units[e]["infect_by"] = str(u["def"])
				"ember_splash", "frost_lock":
					impact_at = tp
					for e in foes:
						if not s.units.has(e) or pos_of(s.units[e]).distance_to(tp) > float(sk["radius"]):
							continue
						var elemental := kind == "ember_splash"
						_hurt_unit(uid, e, atk * float(sk["mult"]), label, "fire" if elemental else "frost")
						if not s.units.has(e):
							continue
						var victim: Dictionary = s.units[e]
						if elemental:
							# Refresh one burn, never stack a separate tick per Ooze.
							if float(victim.get("ember_t", 0.0)) <= 0.0:
								victim["ember_next"] = 0.5
							victim["ember_t"] = float(sk["burn"])
							victim["ember_uid"] = uid
							victim["ember_damage"] = atk * 0.18
						else:
							victim["slow_t"] = maxf(float(victim.get("slow_t", 0.0)), float(sk["time"]))
				"shade_bite":
					var rival: Dictionary = s.units[tgt]
					var focused_on := int(rival.get("target", -1))
					var focus_kind := str(rival.get("target_kind", ""))
					var distracted: bool = (focus_kind == "unit" and focused_on != uid and friends.has(focused_on)) or (focus_kind == "organ" and s.organs.has(focused_on))
					if not distracted:
						return false
					impact_at = tp
					_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, dkind)
					if s.units.has(uid):
						u["hidden"] = true
						u["shade_t"] = float(sk["pause"])
						u["cd"] = maxf(float(u["cd"]), float(sk["pause"]))
				"bloom_bite":
					var low := 1.0
					var chosen := -1
					for f in friends:
						if int(f) == uid or not s.units.has(f):
							continue
						var friend: Dictionary = s.units[f]
						var ratio := float(friend["hp"]) / maxf(1.0, float(friend["max_hp"]))
						if ratio < low and float(friend["hp"]) > 0.0 and pos_of(friend).distance_to(me) <= float(sk["radius"]):
							low = ratio
							chosen = int(f)
					if chosen < 0:
						return false
					_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, "poison")
					if s.units.has(chosen):
						var ally: Dictionary = s.units[chosen]
						impact_at = pos_of(ally)
						_heal_unit(ally, minf(float(sk["amount"]), (float(ally["max_hp"]) - float(ally["hp"])) / maxf(0.01, float(ally.get("heal_mult", 1.0)))))
				"corrosive_bite":
					impact_at = tp
					var chosen: Dictionary = s.units[tgt]
					if float(chosen.get("armor", 0.0)) + float(chosen.get("rune_armor", 0.0)) <= 0.0:
						return false
					chosen["corrosion_t"] = maxf(float(chosen.get("corrosion_t", 0.0)), float(sk["time"]))
					chosen["corrosion_strip"] = maxf(float(chosen.get("corrosion_strip", 0.0)), float(sk["strip"]))
					_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, "acid")
				"storm_arc":
					impact_at = tp
					arc_points.append(me)
					var hit := tgt
					var visited := {}
					var damage := atk * float(sk["mult"])
					var jump_dist := float(sk["radius"]) * float(sk["radius"])
					# Rune fire and Ember Ooze are independent sources of the same opening.
					var first: Dictionary = s.units[tgt]
					var burning := float(first.get("burn_t", 0.0)) > 0.0 or float(first.get("ember_t", 0.0)) > 0.0
					var jumps := int(sk["jumps"])
					var total := jumps + (int(sk["fire_jumps"]) if burning else 0)
					for n in total + 1:
						if hit < 0:
							break
						visited[hit] = true
						var hit_at := pos_of(s.units[hit])
						arc_points.append(hit_at)
						if n > jumps:
							s.note_wave("build_combos", "storm_fire", 1.0)
						_hurt_unit(uid, hit, damage, label, "lightning")
						if not s.units.has(uid):
							return true
						if n == total:
							break
						hit = -1
						var nearest := jump_dist
						for e in foes:
							if visited.has(e) or not s.units.has(e):
								continue
							var dist := hit_at.distance_squared_to(pos_of(s.units[e]))
							if dist <= jump_dist and (hit < 0 or dist < nearest or (is_equal_approx(dist, nearest) and int(e) < hit)):
								hit = int(e)
								nearest = dist
						damage *= float(sk["falloff"])
				"faultline":
					var direction := (tp - me).normalized()
					if direction.is_zero_approx():
						direction = Vector2.RIGHT
					impact_at = me + direction * float(sk["radius"])
					for e in foes:
						if not s.units.has(e):
							continue
						var offset := pos_of(s.units[e]) - me
						var forward := offset.dot(direction)
						if forward >= 0.0 and forward <= float(sk["radius"]) and absf(offset.cross(direction)) <= float(sk["width"]):
							_hurt_unit(uid, e, atk * float(sk["mult"]), label, dkind)
				"lunge":
					_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, dkind)
				"double":
					_hurt_unit(uid, tgt, atk, label, dkind)
				"chain":
					_hurt_unit(uid, tgt, atk * float(sk["mult"]), label, dkind)
					var left := int(sk["count"])
					for e in foes:
						if left <= 0:
							break
						if e != tgt and s.units.has(e) and pos_of(s.units[e]).distance_to(tp) <= 3.0:
							_hurt_unit(uid, e, atk * float(sk["mult"]), label, dkind)
							left -= 1
				"spin":
					for e in foes:
						if s.units.has(e) and pos_of(s.units[e]).distance_to(me) <= float(sk["radius"]):
							_hurt_unit(uid, e, atk * float(sk["mult"]), label, dkind)
				"shock", "flash":
					impact_at = tp
					for e in foes:
						if s.units.has(e) and pos_of(s.units[e]).distance_to(tp) <= float(sk["radius"]):
							s.units[e]["stun_t"] = maxf(float(s.units[e].get("stun_t", 0.0)), float(sk["time"]))
							if kind == "shock":
								_hurt_unit(uid, e, atk * float(sk["mult"]), label, "lightning")
				_:
					return false
	if not s.units.has(uid):
		return true
	u["skill_cd"] = float(sk["cd"]) * skill_cd_mult(u)
	s.count("skills_used")
	if kind in ["spin", "shock", "flash", "spore", "breath", "ward", "ember_splash", "frost_lock", "rampart", "faultline", "corrosive_bite", "storm_arc", "jelly_guard", "bloom_bite", "prism_focus", "shade_bite", "grave_rally", "crypt_parry", "mimic_lure", "mimic_snap", "wisp_vigil", "wisp_clear", "skull_far_toll", "skull_break_press", "reaper_gather", "reaper_hook", "thrall_anchor", "thrall_flood", "puff_clear", "puff_bloom", "lamp_shutter", "lamp_crossfire", "sal_quench", "sal_dart", "crystal_stitch", "crystal_shatter", "echo_courier", "echo_rank"]:
		s.fx.emit("role_skill_impact", {"uid": uid, "kind": kind, "from": me, "at": impact_at,
			"radius": float(sk["radius"]), "arc_points": arc_points}, 0.0)
	s.fx.emit("skill", uid, 0.0)
	return true


# ------------------------------------------------------------------ Design 6.5: growth and loot

func _grow(u: Dictionary, amount: int) -> void:
	if str(u["team"]) != ABYSS:
		return
	var levels: Array = Defs.GROWTH["levels"]
	u["xp"] = int(u["xp"]) + amount
	while int(u["level"]) - 1 < levels.size() and int(u["xp"]) >= int(levels[int(u["level"]) - 1]):
		u["level"] = int(u["level"]) + 1
		var st: Dictionary = Reg.get_def(str(u["def"]))["stats"]
		u["bonus_hp"] = float(u["bonus_hp"]) + float(st["hp"]) * float(Defs.GROWTH["per_level"]["hp"])
		u["bonus_atk"] = float(u["bonus_atk"]) + float(st["atk"]) * float(Defs.GROWTH["per_level"]["atk"])
		_restat(u)
		u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + float(u["max_hp"]) * 0.3)
		s.count("levels_gained")
		s.fx.emit("creature_level", int(u["uid"]), float(u["level"]))


func skill_cd_mult(u: Dictionary) -> float:
	var m := float(Defs.GROWTH["elder_skill_cd"]) if int(u.get("level", 1)) >= 5 else 1.0
	for it in u.get("items", []):
		m *= float(Defs.ITEMS[str(it)].get("skill_cd", 1.0))
	if awakened(u):   # Design 6.9: Bestiary rank III
		m *= float(Defs.BESTIARY["ranks"][2]["skill_cd"])
	return m


func awakened(u: Dictionary) -> bool:
	return str(u.get("team", "")) == ABYSS and int(s.mods.get("best." + str(u["def"]), 0)) >= 3


func _drop_loot(u: Dictionary, killer: int) -> void:
	if not s.units.has(killer) or str(s.units[killer]["team"]) != ABYSS:
		return
	var r: RandomNumberGenerator = s.rng.get_rng("relics")
	var boss := bool(u.get("boss", false))
	var chance := 1.0 if boss else (float(Defs.LOOT["elite"]) if bool(u.get("elite", false)) \
		else float(Defs.LOOT["by_enemy"].get(str(u["def"]), Defs.LOOT["chance"])))
	if r.randf() >= chance:
		return
	var rarity := "legendary"
	if not boss:
		var w: Dictionary = Defs.LOOT["rarity"]
		var x := r.randf() * (float(w["common"]) + float(w["rare"]) + float(w["legendary"]))
		rarity = "common" if x < float(w["common"]) else ("rare" if x < float(w["common"]) + float(w["rare"]) else "legendary")
	var pool: Array = []
	for id in Defs.ITEMS:
		if str(Defs.ITEMS[id]["rarity"]) == rarity:
			pool.append(str(id))
	pool.sort()
	var it: String = pool[r.randi_range(0, pool.size() - 1)]
	s.items.append(it)
	s.count("items_found")
	s.note_wave("loot_items", it, 1.0)
	s.fx.emit("loot", cell_of(u), float(Defs.ITEMS.keys().find(it)))


static func _own_regeneration(u: Dictionary) -> float:
	return float(u.get("regen_flat", 0.0)) + float(u.get("regen", 0.0)) * float(u["max_hp"])


func _equipment_stats(u: Dictionary) -> Dictionary:
	var stats := {
		"hp": float(u["max_hp"]),
		"attack": float(u["atk"]) * float(u.get("rune_atk", 1.0)),
		"armour": float(u["armor"]) + float(u.get("rune_armor", 0.0)),
		"speed": float(u["speed"]) * float(u.get("rune_speed", 1.0)),
		"regen": _own_regeneration(u) * float(u.get("heal_mult", 1.0)),
		"thorns": float(u.get("thorns", 0.0)),
	}
	var ability := skill_of(u)
	if ability.has("cd"):
		stats["recharge"] = float(ability["cd"]) * skill_cd_mult(u)
	return stats


## Preview filling a free slot. Keep the existing loadout and reuse the real stat calculation.
func preview_equipment(uid: int, id: String) -> Dictionary:
	if not s.units.has(uid) or not Defs.ITEMS.has(id):
		return {}
	var current: Dictionary = s.units[uid]
	var equipped: Array = current.get("items", [])
	if str(current["team"]) != ABYSS or str(current["def"]) == "species.zero" or equipped.size() >= int(Defs.LOOT["slots"]):
		return {}
	var candidate := current.duplicate()
	candidate["items"] = equipped + [id]
	_restat(candidate)
	return {"before": _equipment_stats(current), "after": _equipment_stats(candidate)}


func equip(item_index: int, uid: int) -> bool:
	if item_index < 0 or item_index >= s.items.size() or not s.units.has(uid):
		return false
	var u: Dictionary = s.units[uid]
	if str(u["team"]) != ABYSS:
		return false
	if not u.has("items"):
		u["items"] = []
	if (u["items"] as Array).size() >= int(Defs.LOOT["slots"]):
		s.items.append(str((u["items"] as Array).pop_front()))   # the oldest goes back to the bag
	(u["items"] as Array).append(str(s.items[item_index]))
	s.items.remove_at(item_index)
	_restat(u)
	s.fx.emit("equip", uid, 0.0)
	return true


func unequip(uid: int, slot: int) -> bool:
	if not s.units.has(uid):
		return false
	var its: Array = s.units[uid].get("items", [])
	if slot < 0 or slot >= its.size():
		return false
	s.items.append(str(its[slot]))
	its.remove_at(slot)
	_restat(s.units[uid])
	return true

