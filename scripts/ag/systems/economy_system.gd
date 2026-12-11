extends Node
## Resources of a sprout (GDD 5, TECH_SPEC AG-04).
## Every change goes through apply() with a named source, so the ledger always explains the stock.
## rates() is the single source of truth: tick() applies it and forecast() multiplies it,
## so the forecast equals what happens while the situation stays the same.
## Energy deficit: organs fall asleep by priority (low first) until the balance is not negative;
## they wake up again only when the balance stays non-negative with them awake (no flapping).

const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")

const RESOURCES := ["resource.biomass", "resource.energy", "resource.genome", "resource.ore"]
const WORKING := ["normal", "damaged", "critical", "recovering"]
const ENERGY := "resource.energy"

var s       # SproutState
var organs  # OrganSystem
var creatures = null  # CreatureSystem: creature upkeep
var runes = null      # RuneSystem: socketed runes cost mana
var relics = null     # RelicSystem (Design 4.4): Mana Spring, Hungry Altar, the Dry Veins omen
var halls = null      # HallSystem (Design 4.3): vein halls and crypts


func setup(state, organ_system) -> void:
	s = state
	organs = organ_system


static func eco(key: String):
	return Defs.ECONOMY[key]


# ------------------------------------------------------------------ stock

func amount(res: String) -> float:
	return float(s.resources.get(res, 0.0))


func cap(res: String) -> float:
	var total := 0.0
	for uid in _uids():
		var d := Reg.get_def(str(s.organs[uid]["def"]))
		total += float((d.get("storage", {}) as Dictionary).get(res, 0.0))
	return total


func can_afford(cost: Dictionary) -> bool:
	for r in cost:
		if amount(str(r)) + 0.0001 < float(cost[r]):
			return false
	return true


## First resource that is short, or "" when the cost is affordable.
func missing(cost: Dictionary) -> String:
	var keys: Array = cost.keys()
	keys.sort()
	for r in keys:
		if amount(str(r)) + 0.0001 < float(cost[r]):
			return str(r)
	return ""


func pay(cost: Dictionary, source: String) -> bool:
	if not can_afford(cost):
		return false
	var keys: Array = cost.keys()
	keys.sort()
	for r in keys:
		apply(str(r), -float(cost[r]), source)
	return true


## The only way resources change. Overflow above the cap is recorded, not hidden.
func apply(res: String, delta: float, source: String, quiet: bool = false) -> void:
	var before := amount(res)
	var after := before + delta
	var c := cap(res)
	if after > c:
		_record(res, "Overflow", c - after)
		after = c
	if after < 0.0 and after > -0.001:
		after = 0.0   # rounding: can_afford() allows a hair of tolerance
	if after < 0.0 and not quiet:   # a rate running dry is a recorded Shortage (starvation), not an error
		push_warning("Economy: %s would go below zero (%s)" % [res, source])
		_record(res, "Shortage", -after)
		after = 0.0
	s.resources[res] = after
	_record(res, source, delta)


func _record(res: String, source: String, delta: float) -> void:
	if not s.ledger.has(res):
		s.ledger[res] = {}
	s.ledger[res][source] = float(s.ledger[res].get(source, 0.0)) + delta


# ------------------------------------------------------------------ rates

func _uids() -> Array:
	var out: Array = s.organs.keys()
	out.sort()
	return out


## A structure standing on its vein: crystal (Catacombs, tissue 1) or essence (Root Passages, tissue 4).
func on_vein(uid: int) -> bool:
	var want = Reg.get_def(str(s.organs[uid]["def"])).get("vein_tissue", 1)
	var kinds: Array = want if want is Array else [int(want)]
	for c in organs.cells_of(uid):
		if kinds.has(s.grid.tissue_at(c)):
			return true
	return false


func is_working(uid: int) -> bool:
	return WORKING.has(str(s.organs[uid]["state"])) and float(s.organs[uid].get("lull_t", 0.0)) <= 0.0 \
		and float(s.organs[uid].get("seized_t", 0.0)) <= 0.0


func organ_name(uid: int) -> String:
	return str(Reg.get_def(str(s.organs[uid]["def"])).get("name", "?"))


## Flows per second at this moment: [{"res", "amount", "source"}], deterministic order.
## With dt > 0, finite sources can only produce what actually remains.
func rates(dt: float = 0.0) -> Array:
	var out: Array = []
	for uid in _uids():
		var o: Dictionary = s.organs[uid]
		var d := Reg.get_def(str(o["def"]))
		var working := is_working(uid) or str(o["def"]) == "organ.heart"
		if not working:
			continue
		var name := organ_name(uid)
		var prod: Dictionary = d.get("produces", {})
		var lm := level_mult(uid)
		if bool(d.get("ore_drill", false)):
			var left := seam_left(uid)
			if left > 0.0:
				var mining := float(Defs.ORE["drill_rate"]) * lm
				if dt > 0.0:
					mining = minf(mining, left / dt)
				out.append({"res": "resource.ore", "amount": mining, "source": name})
		for r in prod:
			if RESOURCES.has(str(r)):
				out.append({"res": str(r), "amount": float(prod[r]) * lm, "source": "Roots" if str(r) == "resource.biomass" and str(o["def"]) == "organ.heart" else name})
		var vb: Dictionary = d.get("vein_bonus", {})
		if not vb.is_empty() and on_vein(uid):
			for r in vb:
				out.append({"res": str(r), "amount": float(vb[r]) * lm, "source": _vein_name(uid)})
		var sw: Dictionary = d.get("soul_well", {})
		if not sw.is_empty():   # Design 5.12: the Soul Well draws mana from creatures resting near it
			var souls := mini(souls_near(uid, float(sw["radius"])), int(sw["cap"]))
			if souls > 0:
				out.append({"res": ENERGY, "amount": float(souls) * float(sw["mana"]) * lm, "source": name})
		var sh: Dictionary = d.get("spore_harvest", {})
		if not sh.is_empty():   # Design 5.12: the Spore Harvester gathers shards from spores and spore caps
			var sp_amt := minf(float(spore_cells(uid, float(sh["radius"]))) * float(sh["per_cell"]), float(sh["cap"]))
			if sp_amt > 0.0:
				out.append({"res": "resource.genome", "amount": sp_amt * lm, "source": name})
		if float(d.get("parasite", 0.0)) > 0.0:   # Design 5.8: the Parasite Heart copies its richest neighbour
			var copied: Dictionary = parasite_copy(uid)
			for r in copied:
				out.append({"res": str(r), "amount": float(copied[r]), "source": name})
		var up: Dictionary = d.get("upkeep", {})
		var upm := 1.0 + float(s.mods.get("echo_upkeep_pct", 0)) / 100.0   # Echoes of Genesis: heavy stones
		if runes != null:
			upm *= 1.0 - runes.craft_value(uid, "rune.thrift") / 100.0   # Design 6.6
		for r in up:
			out.append({"res": str(r), "amount": -float(up[r]) * upm, "source": name})
		if float(o.get("upkeep_extra", 0.0)) > 0.0:
			out.append({"res": ENERGY, "amount": -float(o["upkeep_extra"]), "source": name})
	if creatures != null:
		var cu: float = creatures.upkeep_rate() * (1.0 - s.starve_frac)
		if cu > 0.0:
			out.append({"res": ENERGY, "amount": -cu, "source": "Creatures"})
	if runes != null:
		var rm: float = runes.mana_rate()
		if rm > 0.0:
			out.append({"res": ENERGY, "amount": -rm, "source": "Runes"})
	var mu: float = minds_upkeep() * (1.0 - s.starve_frac)
	if mu > 0.0:
		out.append({"res": ENERGY, "amount": -mu, "source": "Kept minds"})
	# digestion: each working Stomach works on its own body from the queue
	var k := 0
	for uid in _uids():
		if str(s.organs[uid]["def"]) != "organ.stomach" or not is_working(uid):
			continue
		if k >= s.bodies.size():
			break
		var body: Dictionary = s.bodies[k]
		var bd := Reg.get_def(str(body["id"]))
		var speed := _digest_speed(uid, body, dt)
		# The crypt's processing bonus changes elapsed time, not the yield of a
		# corpse. Keep the existing affinities, level, rune and relic yield modifiers.
		var yield_mult := (1.5 if relics != null and relics.has("relic.hungry_altar") else 1.0) * level_mult(uid)
		var y: Dictionary = bd.get("yield", {})
		for r in y:
			out.append({"res": str(r), "amount": float(y[r]) / float(bd["mass"]) * speed * yield_mult, "source": "Transmutation"})
		k += 1
	# regeneration: biomass spent on healing organs in range
	var heal := regen_plan()
	var total := 0.0
	for uid in heal:
		total += float(heal[uid])
	if total > 0.0:
		out.append({"res": "resource.biomass", "amount": -total * float(eco("regen_cost")), "source": "Regeneration"})
	if relics != null and relics.has("relic.mana_spring"):
		out.append({"res": ENERGY, "amount": 1.5, "source": "Relic: Mana Spring"})
	if str(s.omen) == "omen.dry_veins":
		out.append({"res": ENERGY, "amount": -1.0, "source": "Omen: Dry Veins"})
	if halls != null and halls.vein_rate() > 0.0:
		out.append({"res": "resource.biomass", "amount": halls.vein_rate(), "source": "Halls: veins"})
	# Ivara's people live in your halls and feed on your mana (Mushroom Depths alliance)
	if int(s.mods.get("mana_bonus_x10", 0)) > 0:
		out.append({"res": "resource.energy", "amount": float(s.mods["mana_bonus_x10"]) / 10.0, "source": "Gift: Mana Well"})
	if int(s.mods.get("voss_voice", 0)) > 0:
		out.append({"res": "resource.energy", "amount": float(Defs.STORY["z2_voss_mana"]), "source": "Voss's voice"})
	if int(s.mods.get("voss_recipes", 0)) > 0:
		out.append({"res": "resource.energy", "amount": -float(Defs.STORY["voss_upkeep"]), "source": "Voss's laboratory"})
	if int(s.mods.get("chorus_voice", 0)) > 0 and str(s.biome_id) == "biome.nerve":
		out.append({"res": "resource.energy", "amount": -float(Defs.CHORUS["voice_upkeep"]), "source": "Voices of the Chorus"})
	if int(s.mods.get("spore_ally", 0)) > 0:
		out.append({"res": "resource.energy", "amount": -float(Defs.STORY["ivara_upkeep"]), "source": "Ivara's people"})
	return out


## {organ uid: hp per second} that working Regenerative Tissue would heal now.
func regen_plan() -> Dictionary:
	var plan := {}
	if amount("resource.biomass") < 5.0:
		return plan   # no biomass left to spend on healing
	var rng: int = int(eco("regen_range"))
	for uid in _uids():
		if str(s.organs[uid]["def"]) != "organ.regen_tissue" or not is_working(uid):
			continue
		var src: Array = organs.cells_of(uid)
		for other in _uids():
			var o: Dictionary = s.organs[other]
			if float(o["hp"]) >= float(o["max_hp"]):
				continue
			var near := false
			for a in src:
				for b in organs.cells_of(other):
					if maxi(absi(a.x - b.x), absi(a.y - b.y)) <= rng:
						near = true
			if near:
				plan[other] = float(plan.get(other, 0.0)) + float(eco("regen_heal"))
	return plan


func net(res: String) -> float:
	var n := 0.0
	for f in rates():
		if f["res"] == res:
			n += float(f["amount"])
	return n


## {res: {"net": float, "lines": {source: float}}} over `seconds` at the current rates.
func forecast(seconds: float = 10.0) -> Dictionary:
	var out := {}
	for r in RESOURCES:
		out[r] = {"net": 0.0, "lines": {}}
	for f in rates():
		var e: Dictionary = out[f["res"]]
		e["net"] = float(e["net"]) + float(f["amount"]) * seconds
		e["lines"][f["source"]] = float(e["lines"].get(f["source"], 0.0)) + float(f["amount"]) * seconds
	return out


# ------------------------------------------------------------------ deficit

## Puts organs to sleep (lowest priority, then highest upkeep, then newest) while energy would run out,
## and wakes sleepers (highest priority first) when the balance stays non-negative with them.
func balance_energy(dt: float) -> void:
	s.starving = false
	s.starve_frac = 0.0
	var guard := 0
	while amount(ENERGY) + net(ENERGY) * dt < 0.0 and guard < 64:
		guard += 1
		# runes go dormant before structures do (Rune System Bible: "runes become inactive by priority")
		if runes != null:
			var rv: int = runes.sleep_candidate()
			if rv >= 0:
				runes.set_active(rv, false)
				continue
		var victim := _sleep_candidate()
		if victim < 0:
			break
		s.organs[victim]["asleep"] = true
		organs.refresh(victim)
		s.fx.emit("organ_sleep", victim, 0.0)
	if amount(ENERGY) + net(ENERGY) * dt < 0.0 and (creatures != null or minds_upkeep() > 0.0):
		# every organ that can sleep is asleep and it is still not enough: creatures get only
		# the share of energy that exists, and weaken in proportion to what they miss
		var cu: float = (creatures.upkeep_rate() if creatures != null else 0.0) + minds_upkeep()
		if cu > 0.0:
			var without := net(ENERGY) + cu
			var paid := clampf((amount(ENERGY) / dt + without) / cu, 0.0, 1.0)
			s.starve_frac = 1.0 - paid
			s.starving = s.starve_frac > 0.0
		return
	var sleepers: Array = []
	for uid in _uids():
		if bool(s.organs[uid].get("asleep", false)):
			sleepers.append(uid)
	sleepers.sort_custom(func(a, b): return _wake_key(a) > _wake_key(b))
	for uid in sleepers:
		var up := float((Reg.get_def(str(s.organs[uid]["def"])).get("upkeep", {}) as Dictionary).get(ENERGY, 0.0)) + float(s.organs[uid].get("upkeep_extra", 0.0))
		if net(ENERGY) - up >= 0.0:
			s.organs[uid]["asleep"] = false
			organs.refresh(uid)
			s.fx.emit("organ_wake", uid, 0.0)
	if runes != null:
		for rid in runes.sleeping():
			var rr: Dictionary = s.runes[rid]
			var cost: float = runes.rune_mana(str(rr["rune"]), int(rr["level"]))
			var host := int(rr["host"])
			if s.organs.has(host) and is_working(host) and net(ENERGY) - cost >= 0.0:
				runes.set_active(rid, true)


func minds_upkeep() -> float:
	return float(s.kept_minds) * float(Defs.MINDS["archive_upkeep"])


func _sleep_candidate() -> int:
	var best := -1
	var best_key := []
	for uid in _uids():
		var o: Dictionary = s.organs[uid]
		if str(o["def"]) == "organ.heart" or not is_working(uid):
			continue
		var up := float((Reg.get_def(str(o["def"])).get("upkeep", {}) as Dictionary).get(ENERGY, 0.0)) + float(o.get("upkeep_extra", 0.0))
		if up <= 0.0:
			continue
		var key := [int(o.get("priority", 1)), -up, -int(uid)]
		if best < 0 or key < best_key:
			best = uid
			best_key = key
	return best


func _wake_key(uid: int) -> Array:
	return [int(s.organs[uid].get("priority", 1)), -int(uid)]


# ------------------------------------------------------------------ tick

func tick(dt: float) -> void:
	balance_energy(dt)
	var flows := rates(dt)
	var heal := regen_plan()
	# income first, then spending: a stock that nets positive never dips below zero in between
	for f in flows:
		if float(f["amount"]) > 0.0:
			apply(str(f["res"]), float(f["amount"]) * dt, str(f["source"]))
	for f in flows:
		if float(f["amount"]) <= 0.0:
			apply(str(f["res"]), float(f["amount"]) * dt, str(f["source"]), true)
	for uid in heal:
		organs.heal(int(uid), float(heal[uid]) * dt)
	_advance_digestion(dt)
	_advance_seams(dt)
	_forge(dt)
	_impulses(dt)


## Design 5.8 (network view): what one structure makes per second right now ({res: amount}).
func organ_output(uid: int) -> Dictionary:
	var out := {}
	if not s.organs.has(uid):
		return out
	var o: Dictionary = s.organs[uid]
	var d := Reg.get_def(str(o["def"]))
	if not (is_working(uid) or str(o["def"]) == "organ.heart"):
		return out
	var lm := level_mult(uid)
	for r in d.get("produces", {}):
		out[str(r)] = float(out.get(str(r), 0.0)) + float(d["produces"][r]) * lm
	if on_vein(uid):
		for r in d.get("vein_bonus", {}):
			out[str(r)] = float(out.get(str(r), 0.0)) + float(d["vein_bonus"][r]) * lm
	if bool(d.get("ore_drill", false)) and seam_left(uid) > 0.0:
		out["resource.ore"] = drill_capacity(uid)
	var sw: Dictionary = d.get("soul_well", {})
	if not sw.is_empty():
		var souls := mini(souls_near(uid, float(sw["radius"])), int(sw["cap"]))
		if souls > 0:
			out[ENERGY] = float(out.get(ENERGY, 0.0)) + float(souls) * float(sw["mana"]) * lm
	var sh: Dictionary = d.get("spore_harvest", {})
	if not sh.is_empty():
		var g_amt := minf(float(spore_cells(uid, float(sh["radius"]))) * float(sh["per_cell"]), float(sh["cap"])) * lm
		if g_amt > 0.0:
			out["resource.genome"] = float(out.get("resource.genome", 0.0)) + g_amt
	if float(d.get("parasite", 0.0)) > 0.0:
		var pc: Dictionary = parasite_copy(uid)
		for r in pc:
			out[str(r)] = float(out.get(str(r), 0.0)) + float(pc[r])
	return out


## What a Parasite Heart copies right now: a share of the richest neighbour's output (not another parasite's).
func parasite_copy(uid: int) -> Dictionary:
	var share := float(Reg.get_def(str(s.organs[uid]["def"])).get("parasite", 0.0))
	var best := {}
	var best_sum := 0.0
	var seen := {}
	for c in organs.cells_of(uid):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n: int = s.grid.organ_at(c + Vector2i(dx, dy))
				if n < 0 or n == uid or seen.has(n) or not s.organs.has(n):
					continue
				seen[n] = true
				if float(Reg.get_def(str(s.organs[n]["def"])).get("parasite", 0.0)) > 0.0:
					continue
				var o: Dictionary = organ_output(n)
				var sum := 0.0
				for r in o:
					sum += float(o[r])
				if sum > best_sum:
					best_sum = sum
					best = o
	var out := {}
	for r in best:
		out[r] = float(best[r]) * share
	return out


# ------------------------------------------------------------------ Design 5.2: ore, levels, the Rune Forge

## Output multiplier of a strengthened structure (level 1..3), its hall and an Ancient Symbiont beside it.
func level_mult(uid: int, preview_level: int = -1) -> float:
	var lv := clampi(preview_level if preview_level > 0 else int(s.organs[uid].get("level", 1)), 1, 3)
	var ab: float = runes.craft_value(uid, "rune.abundance") if runes != null else 0.0   # Design 6.6
	return float(Defs.ORE["level_mult"][lv - 1]) * hall_mult(uid) * symbiont_mult(uid) * (1.0 + ab / 100.0)


## Use the same live value for cannon damage and for the selected-structure preview.
func turret_damage(uid: int, preview_level: int = -1) -> float:
	var o: Dictionary = s.organs[uid]
	var id := str(o["def"])
	var t: Dictionary = Reg.get_def(id).get("turret", {})
	if t.is_empty():
		return 0.0
	var lv := clampi(int(o.get("level", 1)), 1, 3)
	var target := lv if preview_level < 0 else clampi(preview_level, 1, 3)
	var target_mult := float(Defs.ORE["level_mult"][target - 1])
	if id == "organ.heart" and s.phase != "sandbox" and int(Defs.BIOMES.get(s.biome_id, {}).get("act", 1)) >= 2:
		target_mult = lerpf(1.0, target_mult, Defs.CORE_LATE_TURRET_LEVEL_SHARE)
	return float(t["damage"]) * (level_mult(uid) / float(Defs.ORE["level_mult"][lv - 1])) * target_mult


## Design 5.12: own creatures (not Zero) within `radius` cells of the structure.
func souls_near(uid: int, radius: float) -> int:
	if creatures == null or not s.organs.has(uid):
		return 0
	var at := Vector2(organs.cells_of(uid)[0])
	var n := 0
	for cu in creatures.team_units("abyss"):
		var u: Dictionary = s.units[cu]
		if str(u["def"]) != "species.zero" and creatures.pos_of(u).distance_to(at) <= radius:
			n += 1
	return n


## Design 5.12: floor cells with spores (and spore caps, worth three) within `radius` of the structure.
func spore_cells(uid: int, radius: float) -> int:
	var g = s.grid
	var at: Vector2i = organs.cells_of(uid)[0]
	var r := ceili(radius)
	var n := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := at + Vector2i(dx, dy)
			if not g.in_bounds(c) or Vector2(dx, dy).length() > radius:
				continue
			if g.spore[g.idx(c)] > 0:
				n += 1
			if g.tissue_at(c) == g.T_CAP:
				n += 3
	return n


## Design 5.12: a working Ancient Symbiont touching the structure makes it work better (does not stack).
func symbiont_mult(uid: int) -> float:
	for n in neighbours(uid):
		var sy: Dictionary = Reg.get_def(str(s.organs[n]["def"])).get("symbiont", {})
		if not sy.is_empty() and is_working(n):
			return float(sy["mult"])
	return 1.0


## Structures touching this one (8 neighbours of every cell).
func neighbours(uid: int) -> Array:
	var out: Array = []
	for c in organs.cells_of(uid):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n: int = s.grid.organ_at(c + Vector2i(dx, dy))
				if n >= 0 and n != uid and s.organs.has(n) and not out.has(n):
					out.append(n)
	return out


## Design 5.12: summoning speed from a working Alchemy Furnace anywhere in the network (does not stack).
func furnace_mult() -> float:
	var best := 0.0
	for uid in _uids():
		var f := float(Reg.get_def(str(s.organs[uid]["def"])).get("furnace", 0.0))
		if f > best and is_working(uid):
			best = f
	return 1.0 + best


## Design 5.4: a machine in the hall kind that suits it works better (Defs.HALL_AFFINITY).
func hall_mult(uid: int) -> float:
	var bb: Dictionary = Reg.get_def(str(s.organs[uid]["def"])).get("biome_bonus", {})
	var biome_k := float(bb.get(str(s.biome_id), 1.0))   # the Fungal Womb in the Mushroom Depths
	return biome_k * _hall_kind_mult(uid)


func _hall_kind_mult(uid: int) -> float:
	var aff: Dictionary = Defs.HALL_AFFINITY.get(str(s.organs[uid]["def"]), {})
	if aff.is_empty() or halls == null:
		return 1.0
	var g = s.grid
	var c: Vector2i = organs.cells_of(uid)[0]
	var ri: int = g.room[g.idx(c)]
	if ri < 0:
		return 1.0
	return float(aff.get(halls.kind(ri), 1.0))


## The ore seam cell a Deep Drill stands on ("" when none).
func seam_key(uid: int) -> String:
	for c in organs.cells_of(uid):
		if s.grid.tissue_at(c) == Grid.T_ORE:
			return "%d,%d" % [c.x, c.y]
	return ""


## Ore still left in the seam under a drill.
func seam_left(uid: int) -> float:
	var k := seam_key(uid)
	if k == "":
		return 0.0
	return float(s.ore_left.get(k, Defs.ORE["stock"]))


## Rated extraction at this site, if powered and the seam is not empty.
func drill_capacity(uid: int, preview_level: int = -1) -> float:
	return float(Defs.ORE["drill_rate"]) * level_mult(uid, preview_level)


func _advance_seams(dt: float) -> void:
	for uid in _uids():
		var d := Reg.get_def(str(s.organs[uid]["def"]))
		if not bool(d.get("ore_drill", false)) or not is_working(uid):
			continue
		var k := seam_key(uid)
		if k == "":
			continue
		var left: float = seam_left(uid)
		if left <= 0.0:
			continue
		left = maxf(0.0, left - drill_capacity(uid) * dt)
		s.ore_left[k] = left
		if left <= 0.0:
			s.fx.emit("seam_dry", uid, 0.0)


## The Rune Forge: every forge_period of work it turns ore and mana into a level-1 rune (a stronger forge
## makes a level-2 rune at level 3).
func _forge(dt: float) -> void:
	if runes == null:
		return
	for uid in _uids():
		var o: Dictionary = s.organs[uid]
		if not bool(Reg.get_def(str(o["def"])).get("rune_forge", false)) or not is_working(uid):
			continue
		var cost: Dictionary = Defs.ORE["forge_cost"]
		if not can_afford(cost):
			continue   # waits for ore; its timer does not run
		o["forge_t"] = float(o.get("forge_t", 0.0)) + dt * level_mult(uid)
		if float(o["forge_t"]) < float(Defs.ORE["forge_period"]):
			continue
		o["forge_t"] = 0.0
		for r in cost:
			apply(str(r), -float(cost[r]), "Rune Forge")
		var ids := []
		for id in Defs.RUNES:
			ids.append(str(id))
		ids.sort()
		var pick: String = ids[s.rng.get_rng("events").randi_range(0, ids.size() - 1)]
		var rv: int = runes.add_rune(pick, 2 if int(o.get("level", 1)) >= 3 else 1)
		s.fx.emit("rune_forged", rv, 0.0)


func _digest_speed(uid: int, body: Dictionary, dt: float) -> float:
	var speed := float(eco("digest_speed")) * (float(halls.digest_mult(uid)) if halls != null else 1.0)
	if dt > 0.0:
		speed = minf(speed, float(body["left"]) / dt)
	return speed


func _advance_digestion(dt: float) -> void:
	var k := 0
	var done: Array = []
	for uid in _uids():
		if str(s.organs[uid]["def"]) != "organ.stomach" or not is_working(uid):
			continue
		if k >= s.bodies.size():
			break
		var body: Dictionary = s.bodies[k]
		body["left"] = float(body["left"]) - _digest_speed(uid, body, dt) * dt
		if float(body["left"]) <= 0.0001:
			done.append(body)
		k += 1
	for b in done:
		s.bodies.erase(b)
		s.fx.emit("digested", str(b["id"]), 0.0)


func add_body(body_id: String) -> void:
	var d := Reg.get_def(body_id)
	if d.is_empty():
		return
	s.bodies.append({"id": body_id, "left": float(d["mass"])})


func impulse_cap() -> float:
	var n := 0
	for uid in _uids():
		if str(s.organs[uid]["def"]) == "organ.nerve_node" and is_working(uid):
			n += 1
	return float(eco("impulse_base_cap")) + float(eco("impulse_cap_per_node")) * n


func impulse_rate() -> float:
	var r := 0.0
	for uid in _uids():
		if is_working(uid):
			r += float((Reg.get_def(str(s.organs[uid]["def"])).get("produces", {}) as Dictionary).get("impulse", 0.0))
	return r


func _impulses(dt: float) -> void:
	s.impulses = clampf(s.impulses + impulse_rate() * dt, 0.0, impulse_cap())


func _vein_name(uid: int) -> String:
	for c in organs.cells_of(uid):
		match s.grid.tissue_at(c):
			1: return "Crystal vein"
			4: return "Essence vein"
			7: return "Spore caps"
			10: return "Old battery"
	return "Vein"
