extends Node
## Bosses (ROADMAP 09). Slice: the Iron Executioner, brother Kassian. Every ability is telegraphed
## and has an answer the player can see:
##   1. The Brand     - marks a structure in reach; 2 s later it burns (renew it, shield it, lure him off);
##   2. Dampening     - his aura silences runes on creatures near him, except those with Rune Ward;
##   3. Unhelmed      - armour drops, fury: harder, faster swings that also hit everyone next to the target.
## The boss walks and fights with the ordinary invader AI (creature_system); this system adds the phases.

const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

var s
var organs
var creatures
var spores = null   # SporeSystem: the Mother of Plague plants and stands on spores
var water = null    # WaterSystem: Keeper-7 floods halls and sends current
var quarantine = null   # QuarantineSystem: the Collector seals halls
var fire = null     # FireSpread: the Ash Colossus burns the floor
var resonance = null   # ResonanceSystem: the Guardian's lullaby
var chorus = null   # ChorusSystem: the Chorus of Six Hundred seizes structures
var drill = null    # DrillSystem: the Great Drill bores tunnels


func setup(state, organ_system, creature_system) -> void:
	s = state
	organs = organ_system
	creatures = creature_system


func spawn(boss_id: String, cell: Vector2i) -> int:
	var uid: int = creatures.spawn_enemy(boss_id, cell)
	if uid < 0:
		return -1
	var u: Dictionary = s.units[uid]
	u["boss"] = true
	u["phase"] = 1
	var bp := int(s.mods.get("echo_boss_hp_pct", 0))
	if bp != 0:   # Echoes of Genesis: echoes of the bosses
		u["max_hp"] = float(u["max_hp"]) * (1.0 + float(bp) / 100.0)
		u["hp"] = float(u["max_hp"])
	var d := Reg.get_def(boss_id)
	u["brand_cd"] = float(d["brand"]["cooldown"]) * 0.5 if d.has("brand") else 0.0
	u["brand"] = {}
	u["swell_t"] = 0.0
	u["cleave"] = float(d.get("lash", 0.0))   # First Hunger: its roots lash everyone around the target
	u["spawn_cd"] = float(d.get("offshoots", d.get("bloom", {})).get("cooldown", 0.0)) * 0.5
	u["cloud_cd"] = float(d.get("cloud", {}).get("cooldown", 0.0)) * 0.5
	u["cloud"] = {}
	u["charm_cd"] = float(d.get("enthrall", {}).get("cooldown", 0.0)) * 0.5
	u["flood_cd"] = float(d.get("flood", {}).get("cooldown", 0.0)) * 0.5
	u["flood"] = {}
	u["surge_cd"] = float(d.get("surge", {}).get("cooldown", 0.0)) * 0.5
	u["surge_t"] = 0.0
	u["order_cd"] = float(d.get("false_order", {}).get("cooldown", 0.0)) * 0.5
	u["sample_cd"] = float(d.get("sample", {}).get("cooldown", 0.0)) * 0.5
	u["sample"] = {}
	u["lock_cd"] = float(d.get("lockdown", {}).get("cooldown", 0.0)) * 0.5
	u["song_cd"] = float(d.get("lullaby", {}).get("cooldown", 0.0)) * 0.5
	u["song_t"] = 0.0
	u["notes_cd"] = 0.0
	u["last_cd"] = float(d.get("last_minutes", {}).get("cooldown", 0.0)) * 0.5
	u["last_t"] = 0.0
	u["rain_cd"] = 0.0
	u["erupt_cd"] = float(d.get("eruption", {}).get("cooldown", 0.0)) * 0.5
	u["erupt_t"] = 0.0
	if d.has("voice_hp"):   # decision CH: a Chorus with a voice is weaker, a suppressed one stronger
		var mult := 1.0
		if int(s.mods.get("chorus_voice", 0)) > 0:
			mult = float(d["voice_hp"])
		elif int(s.mods.get("chorus_suppressed", 0)) > 0:
			mult = float(d["suppress_hp"])
		u["max_hp"] = float(u["max_hp"]) * mult
		u["hp"] = float(u["max_hp"])
	if d.has("vael_deal_hp"):   # decision VA and Kassian's mind (E2) at the siege
		var hm := 1.0
		if int(s.mods.get("vael_deal", 0)) > 0:
			hm = float(d["vael_deal_hp"])
		elif int(s.mods.get("vael_pilot", 0)) > 0:
			hm = float(d["vael_pilot_hp"])
		u["max_hp"] = float(u["max_hp"]) * hm
		u["hp"] = float(u["max_hp"])
		if int(s.mods.get("ally_kassian", 0)) > 0:
			u["armor"] = maxf(0.0, float(u["armor"]) - float(d["kassian_armor"]))
	if int(s.mods.get("tutorial", 0)) > 0:   # Design 4.7: the first boss of a new campaign is gentler
		u["max_hp"] = float(u["max_hp"]) * float(Defs.WAVES["tutorial_boss"])
		u["hp"] = float(u["max_hp"])
		u["atk"] = float(u["atk"]) * float(Defs.WAVES["tutorial_boss"])
	u["burst_cd"] = float(d.get("sunburst", {}).get("cooldown", 0.0)) * 0.5
	u["burst"] = {}
	u["aur_cd"] = float(d.get("aurelia_song", {}).get("cooldown", 0.0)) * 0.5
	u["mirror_cd"] = float(d.get("mirror", {}).get("cooldown", 0.0)) * 0.5
	u["rewrite_cd"] = float(d.get("rewrite", {}).get("cooldown", 0.0)) * 0.5
	u["rewrite_t"] = 0.0
	u["assist_cd"] = float(d.get("assistants", {}).get("cooldown", 0.0)) * 0.5
	u["bore_cd"] = float(d.get("bore", {}).get("cooldown", 0.0)) * 0.5
	u["bore_t"] = 0.0
	u["dawn_cd"] = float(d.get("dawnlight", {}).get("cooldown", 0.0)) * 0.5
	u["dawn_t"] = 0.0
	u["seize_cd"] = float(d.get("mass_seize", {}).get("cooldown", 0.0)) * 0.5
	u["seize_t"] = 0.0
	u["echo_cd"] = float(d.get("echoes", {}).get("cooldown", 0.0)) * 0.5
	u["hp_seen"] = float(u["hp"])
	_abilities(u, d, 1)
	s.count("bosses")
	s.fx.emit("boss_arrives", uid, 0.0)
	return uid


func bosses() -> Array:
	var out: Array = []
	var keys: Array = s.units.keys()
	keys.sort()
	for uid in keys:
		if bool(s.units[uid].get("boss", false)):
			out.append(int(uid))
	return out


## One live source for the HUD, map and arena; paused and saved timers stay in sync.
func warnings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if str(s.biome_id) not in ["biome.core", "biome.drill"]:
		return out
	for uid in bosses():
		var u: Dictionary = s.units[uid]
		var d: Dictionary = Defs.BOSSES[str(u["def"])]
		var abilities: Array = d["phases"][int(u["phase"]) - 1]["abilities"]
		var here: Vector2 = creatures.pos_of(u)
		if abilities.has("sunburst"):
			var burst: Dictionary = u.get("burst", {})
			if float(burst.get("t", 0.0)) > 0.0:
				var at := Vector2(burst["cell"][0], burst["cell"][1])
				var radius := float(d["sunburst"]["radius"])
				out.append({"kind": "sunburst", "left": burst["t"], "at": at,
					"radius": radius, "organs": sunburst_organs(at, radius)})
		if abilities.has("rewrite") and float(u.get("rewrite_t", 0.0)) > 0.0:
			var radius := float(d["rewrite"]["radius"])
			out.append({"kind": "rewrite", "left": u["rewrite_t"], "at": here,
				"radius": radius, "units": rewrite_targets(here, radius)})
		if abilities.has("bore") and float(u.get("bore_t", 0.0)) > 0.0 and drill != null:
			var cells: Array = u.get("bore_cells", drill.bore_cells(creatures.cell_of(u), int(d["bore"]["length"])))
			if not cells.is_empty():
				var last: Array = cells.back()
				out.append({"kind": "bore", "left": u["bore_t"], "at": Vector2(last[0], last[1]), "cells": cells})
		if abilities.has("dawnlight") and float(u.get("dawn_t", 0.0)) > 0.0:
			out.append({"kind": "dawnlight", "left": u["dawn_t"], "at": here, "radius": d["dawnlight"]["radius"]})
	out.sort_custom(func(a, b): return float(a["left"]) < float(b["left"]))
	return out


static func phase_for(d: Dictionary, ratio: float) -> int:
	var phase := 1
	var phases: Array = d["phases"]
	for i in phases.size():
		if ratio < float(phases[i]["hp_below"]) or (i == 0):
			phase = i + 1
	return phase


## Cells within the Dampening aura of any boss in phase 2+ (read by rune_system).
func dampers() -> Array:
	var out: Array = []
	for uid in bosses():
		var u: Dictionary = s.units[uid]
		var d := Reg.get_def(str(u["def"]))
		if d.has("dampen_radius") and int(u["phase"]) >= 2:
			out.append([creatures.pos_of(u), float(d["dampen_radius"])])
	return out


func tick(dt: float) -> void:
	# crystal notes shatter when their Guardian falls
	for nid in s.units.keys():
		if s.units.has(nid) and str(s.units[nid]["def"]) == "enemy.note" and not s.units.has(int(s.units[nid].get("note_of", -1))):
			creatures.hurt(-1, int(nid), 9999.0, "its song ended")
	for uid in bosses():
		var u: Dictionary = s.units[uid]
		var d := Reg.get_def(str(u["def"]))
		var ratio := float(u["hp"]) / maxf(1.0, float(u["max_hp"]))
		var ph := phase_for(d, ratio)
		if ph != int(u["phase"]):
			u["phase"] = ph
			_enter_phase(u, d, ph)
		var abilities: Array = d["phases"][ph - 1]["abilities"]
		if abilities.has("brand_organ"):
			_brand(u, d, dt)
		if abilities.has("sprout_offshoots"):
			_sprout(u, d, dt)
		if abilities.has("spore_cloud"):
			_cloud(u, d, dt)
		if abilities.has("enthrall"):
			_enthrall(u, d, dt)
		if abilities.has("bloom"):
			_bloom(u, d, dt)
		if abilities.has("flood"):
			_flood(u, d, dt)
		if abilities.has("surge"):
			_surge(u, d, dt)
		if abilities.has("false_order"):
			_false_order(u, d, dt)
		if abilities.has("sample"):
			_sample(u, d, dt)
		if abilities.has("lockdown"):
			_lockdown(u, d, dt)
		if abilities.has("lullaby"):
			_lullaby(u, d, dt)
		if abilities.has("note_shields"):
			_note_shields(u, d, dt)
		if abilities.has("last_minutes"):
			_last_minutes(u, d, dt)
		u["shield_mult"] = (1.0 - float(d["note_shields"]["reduce"])) if d.has("note_shields") and not notes_of(int(u["uid"])).is_empty() else 1.0
		if abilities.has("radiance"):
			_radiance(u, d, dt)
		if abilities.has("sunburst"):
			_sunburst(u, d, dt)
		if abilities.has("stone_out"):
			u["hp"] = float(u["hp"]) - float(u["max_hp"]) * float(d["stone_out"]["age"]) * dt
			u["last_hit"] = {"by": "", "reason": "old age", "kind": ""}
		if d.has("aurelia_song") and int(s.mods.get("aurelia_enemy", 0)) > 0:
			_aurelia_song(u, d, dt)
		if abilities.has("rewrite"):
			_rewrite(u, d, dt)
		if abilities.has("assistants"):
			u["assist_cd"] = float(u["assist_cd"]) - dt
			if float(u["assist_cd"]) <= 0.0:
				u["assist_cd"] = float(d["assistants"]["cooldown"])
				for i in int(d["assistants"]["count"]):
					creatures.spawn_enemy("enemy.archivist", creatures.cell_of(u))
				s.fx.emit("echoes", int(u["uid"]), float(d["assistants"]["count"]))
		if abilities.has("mirror"):
			_mirror(u, d, dt)
		if abilities.has("bore"):
			_bore(u, d, dt)
		if abilities.has("dawnlight"):
			_dawnlight(u, d, dt)
		if abilities.has("mass_seize"):
			_mass_seize(u, d, dt)
		if abilities.has("echoes"):
			_echoes(u, d, dt)
		if abilities.has("hunger_for_names") and chorus != null:
			var held: int = chorus.seized_count()
			if held > 0:
				u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + float(u["max_hp"]) * float(d["hunger_for_names"]["heal"]) * float(held) * dt)
		if abilities.has("ash_rain"):
			_ash_rain(u, d, dt)
		if abilities.has("burning_trail") and fire != null:
			fire.ignite(creatures.cell_of(u))
		if abilities.has("eruption"):
			_eruption(u, d, dt)
		if abilities.has("shard"):
			u["rune_atk"] = 1.0 + float(d["shard"]["atk_per_rune"]) * float((u.get("stolen", []) as Array).size())


## First Hunger: passive parts of a phase (set on spawn and on every phase change).
func _abilities(u: Dictionary, d: Dictionary, ph: int) -> void:
	var ab: Array = d["phases"][ph - 1]["abilities"]
	u["devour"] = float(d["devour"]["heal"]) if ab.has("devour") else 0.0
	u["avoid_core"] = ab.has("devour")
	if ab.has("stone_out"):
		var so: Dictionary = d["stone_out"]
		u["armor"] = 0.0
		u["rune_atk"] = float(so["atk"])
		u["rune_speed"] = float(so["speed"])
	if ab.has("child"):
		u["atk"] = 0.0
		u["rune_speed"] = 0.4
		u["goal_heart"] = false
	if ab.has("unstable"):
		u["rune_speed"] = float(d["unstable"]["speed"])
		u["vuln"] = float(d["unstable"]["vuln"])
	if ab.has("overheat"):
		var oh: Dictionary = d["overheat"]
		u["rune_speed"] = float(oh["speed"])
		u["rune_atk"] = float(oh["atk"])
		u["vuln"] = float(oh["vuln"])
	if ab.has("starving"):
		var st: Dictionary = d["starving"]
		u["goal_heart"] = true
		u["rune_speed"] = float(st["speed"])
		u["rune_atk"] = float(st["atk"])
		u["vuln"] = float(st["vuln"])
		u["swell_t"] = 0.0


## Mother of Plague, phase 1-2: a telegraphed cloud of spores where your creatures crowd.
func _cloud(u: Dictionary, d: Dictionary, dt: float) -> void:
	var cl: Dictionary = d["cloud"]
	var cur: Dictionary = u["cloud"]
	if not cur.is_empty():
		cur["t"] = float(cur["t"]) - dt
		if float(cur["t"]) <= 0.0:
			var at := Vector2(float(cur["cell"][0]), float(cur["cell"][1]))
			for uid in creatures.team_units("abyss"):
				var cu: Dictionary = s.units[uid]
				if creatures.pos_of(cu).distance_to(at) <= float(cl["radius"]):
					cu["infect_t"] = float(cl["time"])
					cu["infect_by"] = str(u["def"])
			if spores != null:
				spores.plant(Vector2i(roundi(at.x), roundi(at.y)), 1)
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("cloud_hit", Vector2i(roundi(at.x), roundi(at.y)), 0.0)
			u["cloud"] = {}
		return
	u["cloud_cd"] = float(u["cloud_cd"]) - dt
	if float(u["cloud_cd"]) > 0.0:
		return
	u["cloud_cd"] = float(cl["cooldown"])
	# the creature with the most others around it, within range
	var me: Vector2 = creatures.pos_of(u)
	var best := -1
	var best_n := -1
	for a in creatures.team_units("abyss"):
		var pa: Vector2 = creatures.pos_of(s.units[a])
		if pa.distance_to(me) > float(cl["range"]):
			continue
		var n := 0
		for b in creatures.team_units("abyss"):
			if creatures.pos_of(s.units[b]).distance_to(pa) <= float(cl["radius"]):
				n += 1
		if n > best_n:
			best_n = n
			best = a
	if best < 0:
		u["cloud_cd"] = 1.0
		return
	var c: Vector2i = creatures.cell_of(s.units[best])
	u["cloud"] = {"cell": [c.x, c.y], "t": float(d["phases"][int(u["phase"]) - 1]["telegraph"])}
	s.fx.emit("cloud_warn", c, 0.0)


## Mother of Plague, phase 2: creatures standing on spores fight for her for a while (not Ivara's allies).
func _enthrall(u: Dictionary, d: Dictionary, dt: float) -> void:
	u["charm_cd"] = float(u["charm_cd"]) - dt
	if float(u["charm_cd"]) > 0.0:
		return
	u["charm_cd"] = float(d["enthrall"]["cooldown"])
	if spores == null or int(s.mods.get("spore_ally", 0)) > 0:
		return
	var n := 0
	for uid in creatures.team_units("abyss"):
		var cu: Dictionary = s.units[uid]
		if str(cu["def"]) == "species.zero" or not spores.on_spore(creatures.cell_of(cu)):
			continue
		cu["orig_team"] = "abyss"
		cu["team"] = "order"
		cu["charmed_t"] = float(d["enthrall"]["time"])
		creatures._set_target(cu, -1, "", "idle")
		n += 1
	if n > 0:
		s.count("enthralled", n)
		s.fx.emit("enthrall", int(u["uid"]), float(n))


## Mother of Plague, phase 3: she takes root, calls Spore Children and heals on spores (not while burning).
func _bloom(u: Dictionary, d: Dictionary, dt: float) -> void:
	var b: Dictionary = d["bloom"]
	u["rooted"] = true
	var on: bool = spores != null and spores.on_spore(creatures.cell_of(u))
	if on and float(u.get("burn_t", 0.0)) <= 0.0:
		u["hp"] = minf(float(u["max_hp"]), float(u["hp"]) + float(u["max_hp"]) * float(b["heal"]) * dt)
	if spores != null and not on:
		spores.plant(creatures.cell_of(u), 1)
	u["spawn_cd"] = float(u["spawn_cd"]) - dt
	if float(u["spawn_cd"]) <= 0.0:
		u["spawn_cd"] = float(b["cooldown"])
		for i in int(b["count"]):
			creatures.spawn_enemy("enemy.spore_child", creatures.cell_of(u))
		s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
		s.fx.emit("offshoots", int(u["uid"]), float(b["count"]))


## Keeper-7, phases 1-2: quarantine. It marks the cell where most of your creatures and structures crowd;
## after the telegraph the cells around it turn to water.
func _flood(u: Dictionary, d: Dictionary, dt: float) -> void:
	if water == null:
		return
	var f: Dictionary = d["flood"]
	var cur: Dictionary = u["flood"]
	if not cur.is_empty():
		cur["t"] = float(cur["t"]) - dt
		if float(cur["t"]) <= 0.0:
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			water.flood(Vector2i(int(cur["cell"][0]), int(cur["cell"][1])), int(f["radius"]))
			u["flood"] = {}
		return
	u["flood_cd"] = float(u["flood_cd"]) - dt
	if float(u["flood_cd"]) > 0.0:
		return
	u["flood_cd"] = float(f["cooldown"])
	var me: Vector2 = creatures.pos_of(u)
	var best := Vector2i(-1, -1)
	var best_n := 0
	for a in creatures.team_units("abyss"):
		var pa: Vector2 = creatures.pos_of(s.units[a])
		if pa.distance_to(me) > float(f["range"]):
			continue
		var n := 0
		for b in creatures.team_units("abyss"):
			if creatures.pos_of(s.units[b]).distance_to(pa) <= 2.0:
				n += 1
		if n > best_n:
			best_n = n
			best = creatures.cell_of(s.units[a])
	if best_n == 0:
		u["flood_cd"] = 1.0
		return
	u["flood"] = {"cell": [best.x, best.y], "t": float(d["phases"][int(u["phase"]) - 1]["telegraph"])}
	s.fx.emit("flood_warn", best, 0.0)


## Keeper-7, phases 2-3: current through the water it stands in (or the nearest water): your creatures in it are shocked.
func _surge(u: Dictionary, d: Dictionary, dt: float) -> void:
	if water == null:
		return
	var sg: Dictionary = d["surge"]
	if float(u["surge_t"]) > 0.0:
		u["surge_t"] = float(u["surge_t"]) - dt
		if float(u["surge_t"]) <= 0.0:
			var body: Dictionary = water.body_from(_water_near(creatures.cell_of(u)))
			var n := 0
			for a in creatures.team_units("abyss"):
				var cu: Dictionary = s.units[a]
				if body.has(creatures.cell_of(cu)) and not water.wades(cu):
					cu["stun_t"] = maxf(float(cu.get("stun_t", 0.0)), float(sg["stun"]))
					creatures.hurt(int(u["uid"]), a, float(sg["damage"]), "the Keeper's current", "lightning", str(u["def"]))
					n += 1
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("water_pulse", creatures.cell_of(u), float(n))
		return
	u["surge_cd"] = float(u["surge_cd"]) - dt
	if float(u["surge_cd"]) > 0.0:
		return
	u["surge_cd"] = float(sg["cooldown"])
	if _water_near(creatures.cell_of(u)).is_empty():
		return
	u["surge_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
	s.fx.emit("surge_warn", int(u["uid"]), 0.0)


## Saved timers from the live encounter. A flood that lands before (or on)
## the surge tick also contributes to the projected connected water.
func keeper_warnings(u: Dictionary) -> Dictionary:
	if str(u.get("def", "")) != "boss.keeper" or water == null:
		return {}
	var d: Dictionary = Defs.BOSSES["boss.keeper"]
	var ph: Dictionary = d["phases"][int(u["phase"]) - 1]
	var abilities: Array = ph["abilities"]
	var out := {}
	var cast: Dictionary = u.get("flood", {})
	if abilities.has("flood") and float(cast.get("t", 0.0)) > 0.0:
		var p := Vector2i(cast["cell"][0], cast["cell"][1])
		out["flood"] = {"at": p, "left": cast["t"], "cells": water.flood_cells(p, int(d["flood"]["radius"]))}
	var surge := float(u.get("surge_t", 0.0))
	if abilities.has("surge") and surge > 0.0:
		var projected := {}
		if out.has("flood") and float(out["flood"]["left"]) <= surge:
			for c in out["flood"]["cells"]:
				projected[c] = true
		var cell: Vector2i = creatures.cell_of(u)
		var starts := _water_near(cell, projected)
		out["surge"] = {"at": cell, "left": surge, "cells": water.body_from(starts, projected).keys()}
	return out


func _water_near(c: Vector2i, projected := {}) -> Array:
	for r in 4:
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				var q := Vector2i(x, y)
				if water.in_water(q) or projected.has(q):
					return [q]
	return []


## Keeper-7, phase 3: in Voss's voice it orders your creatures standing in water nearby to stand still.
func _false_order(u: Dictionary, d: Dictionary, dt: float) -> void:
	if water == null:
		return
	u["order_cd"] = float(u["order_cd"]) - dt
	if float(u["order_cd"]) > 0.0:
		return
	var fo: Dictionary = d["false_order"]
	u["order_cd"] = float(fo["cooldown"])
	var me: Vector2 = creatures.pos_of(u)
	var n := 0
	for a in creatures.team_units("abyss"):
		var cu: Dictionary = s.units[a]
		if str(cu["def"]) == "species.zero" or creatures.pos_of(cu).distance_to(me) > float(fo["range"]):
			continue
		if water.in_water(creatures.cell_of(cu)):
			cu["stun_t"] = maxf(float(cu.get("stun_t", 0.0)), float(fo["stun"]))
			n += 1
	if n > 0:
		s.count("false_orders", n)
		s.fx.emit("false_order", int(u["uid"]), float(n))


## The Collector, phases 1-2: marks a structure with runes in reach; after the telegraph he cuts one out.
func _sample(u: Dictionary, d: Dictionary, dt: float) -> void:
	var sm: Dictionary = d["sample"]
	var cur: Dictionary = u["sample"]
	if not cur.is_empty():
		cur["t"] = float(cur["t"]) - dt
		if float(cur["t"]) <= 0.0:
			var target := int(cur["target"])
			u["sample"] = {}
			if s.organs.has(target):
				organs.damage(target, float(sm["damage"]), "physical", str(u["def"]))
				creatures.steal_rune(u, target)
				s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
				s.fx.emit("sample_hit", target, 0.0)
		return
	u["sample_cd"] = float(u["sample_cd"]) - dt
	if float(u["sample_cd"]) > 0.0:
		return
	var me: Vector2 = creatures.pos_of(u)
	var best := -1
	var bd := float(sm["range"])
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		if (s.organs[o].get("runes", []) as Array).is_empty():
			continue
		for c in organs.cells_of(int(o)):
			var dd := Vector2(c).distance_to(me)
			if dd <= bd:
				bd = dd
				best = int(o)
	if best < 0:
		u["sample_cd"] = 1.0
		return
	u["sample"] = {"target": best, "t": float(d["phases"][int(u["phase"]) - 1]["telegraph"])}
	u["sample_cd"] = float(sm["cooldown"])
	s.fx.emit("brand_warn", best, 0.0)


## The Collector, phase 2: seals the hall where most of your creatures stand and calls Archivists.
func _lockdown(u: Dictionary, d: Dictionary, dt: float) -> void:
	if quarantine == null:
		return
	u["lock_cd"] = float(u["lock_cd"]) - dt
	if float(u["lock_cd"]) > 0.0:
		return
	var ld: Dictionary = d["lockdown"]
	u["lock_cd"] = float(ld["cooldown"])
	var count := {}
	for a in creatures.team_units("abyss"):
		var c: Vector2i = creatures.cell_of(s.units[a])
		var ri: int = s.grid.room[s.grid.idx(c)]
		if ri >= 0 and ri != s.grid.heart_room:
			count[ri] = int(count.get(ri, 0)) + 1
	var best := -1
	var bn := 0
	var rooms: Array = count.keys()
	rooms.sort()
	for ri in rooms:
		if int(count[ri]) > bn:
			bn = int(count[ri])
			best = int(ri)
	if best >= 0 and quarantine.lockdown(best, float(ld["time"])) > 0:
		s.fx.emit("lockdown", int(u["uid"]), float(bn))
	for i in int(ld["archivists"]):
		creatures.spawn_enemy("enemy.archivist", creatures.cell_of(u))


## Resonance Guardian: the lullaby puts bare structures near it to sleep (runed ones are tuned instead).
func _lullaby(u: Dictionary, d: Dictionary, dt: float) -> void:
	if resonance == null:
		return
	var ly: Dictionary = d["lullaby"]
	if float(u["song_t"]) > 0.0:
		u["song_t"] = float(u["song_t"]) - dt
		if float(u["song_t"]) <= 0.0:
			var me: Vector2 = creatures.pos_of(u)
			for o in s.organs.keys():
				if int(o) == organs.heart_uid():
					continue
				for c in organs.cells_of(int(o)):
					if Vector2(c).distance_to(me) <= float(ly["range"]):
						var od: Dictionary = s.organs[o]
						if (od.get("runes", []) as Array).is_empty():
							od["lull_t"] = float(ly["sleep"])
						break
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("song", int(u["uid"]), 0.0)
		return
	u["song_cd"] = float(u["song_cd"]) - dt
	if float(u["song_cd"]) <= 0.0:
		u["song_cd"] = float(ly["cooldown"])
		u["song_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("song_warn", int(u["uid"]), 0.0)


## Live note IDs; also drives the visible shield links.
func notes_of(boss_uid: int) -> Array[int]:
	var out: Array[int] = []
	for uid in s.units:
		if str(s.units[uid]["def"]) == "enemy.note" and int(s.units[uid].get("note_of", -1)) == boss_uid:
			out.append(int(uid))
	return out


## Resonance Guardian, phase 2: crystal notes ring around it; while any stands it is shielded.
func _note_shields(u: Dictionary, d: Dictionary, dt: float) -> void:
	u["notes_cd"] = float(u["notes_cd"]) - dt
	if float(u["notes_cd"]) > 0.0 or not notes_of(int(u["uid"])).is_empty():
		return
	var ns: Dictionary = d["note_shields"]
	u["notes_cd"] = float(ns["cooldown"])
	var c: Vector2i = creatures.cell_of(u)
	var placed := 0
	var spots: Array = []
	for rr in [2, 1, 3]:
		for dy in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				if maxi(absi(dx), absi(dy)) == rr:
					spots.append(c + Vector2i(dx, dy))
	for q in spots:
		if placed >= int(ns["notes"]):
			break
		if s.grid.in_bounds(q) and s.grid.walkable(q):
			var n: int = creatures.spawn_enemy("enemy.note", q)
			if n >= 0:
				s.units[n]["note_of"] = int(u["uid"])
				placed += 1
	if placed > 0:
		s.fx.emit("notes_ring", int(u["uid"]), float(placed))


## Resonance Guardian, phase 3: the girl at the door calls; your creatures near it stop to listen.
func _last_minutes(u: Dictionary, d: Dictionary, dt: float) -> void:
	var lm: Dictionary = d["last_minutes"]
	if float(u["last_t"]) > 0.0:
		u["last_t"] = float(u["last_t"]) - dt
		if float(u["last_t"]) <= 0.0:
			var me: Vector2 = creatures.pos_of(u)
			for a in creatures.team_units("abyss"):
				if creatures.pos_of(s.units[a]).distance_to(me) <= float(lm["range"]):
					s.units[a]["stun_t"] = maxf(float(s.units[a].get("stun_t", 0.0)), float(lm["stun"]))
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("song", int(u["uid"]), 1.0)
		return
	u["last_cd"] = float(u["last_cd"]) - dt
	if float(u["last_cd"]) <= 0.0:
		u["last_cd"] = float(lm["cooldown"])
		u["last_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("song_warn", int(u["uid"]), 1.0)


## The Dawn Archon: the stone's light burns everything of yours close to him, every second.
func _radiance(u: Dictionary, d: Dictionary, dt: float) -> void:
	var rd: Dictionary = d["radiance"]
	var me: Vector2 = creatures.pos_of(u)
	for a in creatures.team_units("abyss"):
		if s.units.has(a) and creatures.pos_of(s.units[a]).distance_to(me) <= float(rd["range"]):
			creatures.hurt(int(u["uid"]), int(a), float(rd["dps"]) * dt, "the stone's radiance", "holy", str(u["def"]))
	for o in s.organs.keys():
		if not s.organs.has(o) or int(o) == organs.heart_uid():
			continue
		for c in organs.cells_of(int(o)):
			if Vector2(c).distance_to(me) <= float(rd["range"]):
				var od: Dictionary = s.organs[o]
				od["hp"] = maxf(1.0, float(od["hp"]) - float(od["max_hp"]) * float(rd["organ_dps"]) * dt)
				break


## Exact footprint used both for warning outlines and for the real hit. The Core is exempt.
func sunburst_organs(at: Vector2, radius: float) -> Array[int]:
	var out: Array[int] = []
	var heart: int = organs.heart_uid()
	for o in s.organs:
		if int(o) == heart:
			continue
		for c in organs.cells_of(int(o)):
			if Vector2(c).distance_to(at) <= radius:
				out.append(int(o))
				break
	return out


## The Dawn Archon, phase 2: he marks a structure with light (telegraph); then the light bursts around it.
func _sunburst(u: Dictionary, d: Dictionary, dt: float) -> void:
	var sb: Dictionary = d["sunburst"]
	var b: Dictionary = u["burst"]
	if not b.is_empty():
		b["t"] = float(b["t"]) - dt
		if float(b["t"]) <= 0.0:
			var at := Vector2(float(b["cell"][0]), float(b["cell"][1]))
			for o in sunburst_organs(at, float(sb["radius"])):
				if s.organs.has(o):
					organs.damage(o, float(s.organs[o]["max_hp"]) * float(sb["organ_damage"]), "holy", str(u["def"]))
			for a in creatures.team_units("abyss"):
				if s.units.has(a) and creatures.pos_of(s.units[a]).distance_to(at) <= float(sb["radius"]):
					creatures.hurt(int(u["uid"]), int(a), float(sb["damage"]), "a sunburst", "holy", str(u["def"]))
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("sunburst", Vector2i(int(b["cell"][0]), int(b["cell"][1])), 0.0)
			u["burst"] = {}
		return
	u["burst_cd"] = float(u["burst_cd"]) - dt
	if float(u["burst_cd"]) > 0.0:
		return
	u["burst_cd"] = float(sb["cooldown"])
	var me: Vector2 = creatures.pos_of(u)
	var best := Vector2i(-1, -1)
	var bd := float(sb["range"]) + 0.01
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		if int(o) == organs.heart_uid():
			continue   # the Core is his prize, not his target
		for c in organs.cells_of(int(o)):
			var dd := Vector2(c).distance_to(me)
			if dd < bd:
				bd = dd
				best = c
	if best.x < 0:
		return
	u["burst"] = {"cell": [best.x, best.y], "t": float(d["phases"][int(u["phase"]) - 1]["telegraph"])}
	s.fx.emit("sunburst_warn", best, float(sb["radius"]))


## Aurelia at the Archon's side: she sings the lullaby, and structures around the Core fall asleep.
func _aurelia_song(u: Dictionary, d: Dictionary, dt: float) -> void:
	var a: Dictionary = d["aurelia_song"]
	u["aur_cd"] = float(u["aur_cd"]) - dt
	if float(u["aur_cd"]) > 0.0:
		return
	u["aur_cd"] = float(a["cooldown"])
	var hu: int = organs.heart_uid()
	if hu < 0:
		return
	var core: Vector2 = Vector2(organs.cells_of(hu)[0])
	for o in s.organs.keys():
		if int(o) == hu:
			continue
		for c in organs.cells_of(int(o)):
			if Vector2(c).distance_to(core) <= float(a["radius"]):
				s.organs[o]["lull_t"] = float(a["sleep"])
				break
	s.fx.emit("song", -1, 2.0)


## Distance and faction are shared with the live arena/map warning.
func rewrite_targets(at: Vector2, radius: float) -> Array[int]:
	var out: Array[int] = []
	for a in creatures.team_units("abyss"):
		if creatures.pos_of(s.units[a]).distance_to(at) <= radius:
			out.append(int(a))
	return out


## Voss Reborn: she glows (telegraph), then rewrites every creature of yours around her: slowed, and infected.
func _rewrite(u: Dictionary, d: Dictionary, dt: float) -> void:
	var rw: Dictionary = d["rewrite"]
	if float(u["rewrite_t"]) > 0.0:
		u["rewrite_t"] = float(u["rewrite_t"]) - dt
		if float(u["rewrite_t"]) <= 0.0:
			var me: Vector2 = creatures.pos_of(u)
			var targets := rewrite_targets(me, float(rw["radius"]))
			for a in targets:
				var au: Dictionary = s.units[a]
				au["slow_t"] = maxf(float(au.get("slow_t", 0.0)), float(rw["slow"]))
				au["infect_t"] = maxf(float(au["infect_t"]), float(rw["infect"]))
				au["infect_by"] = str(u["def"])
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("rewrite", int(u["uid"]), float(targets.size()))
		return
	u["rewrite_cd"] = float(u["rewrite_cd"]) - dt
	if float(u["rewrite_cd"]) <= 0.0:
		u["rewrite_cd"] = float(rw["cooldown"])
		u["rewrite_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("rewrite_warn", int(u["uid"]), 0.0)


## The Void King: he copies one of your creatures, and the copy comes out of the dark on his side.
func _mirror(u: Dictionary, d: Dictionary, dt: float) -> void:
	u["mirror_cd"] = float(u["mirror_cd"]) - dt
	if float(u["mirror_cd"]) > 0.0:
		return
	u["mirror_cd"] = float(d["mirror"]["cooldown"])
	var mine: Array = []
	for a in creatures.team_units("abyss"):
		if str(s.units[a]["def"]) != "species.zero":
			mine.append(int(a))
	if mine.is_empty():
		return
	var r: RandomNumberGenerator = s.rng.get_rng("combat")
	var src: Dictionary = s.units[mine[r.randi_range(0, mine.size() - 1)]]
	var sid := str(src["def"])
	var cell: Vector2i = creatures.cell_of(u)
	var copy: int = creatures._new_unit(sid, "order", cell, Reg.get_def(sid))
	s.fx.emit("mirrored", copy, 0.0)


## The Great Drill: it glows (telegraph), then cuts a straight tunnel towards the Core.
func _bore(u: Dictionary, d: Dictionary, dt: float) -> void:
	if drill == null:
		return
	if float(u["bore_t"]) > 0.0:
		u["bore_t"] = float(u["bore_t"]) - dt
		if float(u["bore_t"]) <= 0.0:
			# Older saves may contain an active charge without a locked tunnel.
			var cells: Array = u.get("bore_cells", drill.bore_cells(creatures.cell_of(u), int(d["bore"]["length"])))
			var n: int = drill.carve_boss_tunnel(cells)
			u.erase("bore_cells")
			if n > 0:
				u["path"] = []
				s.count("drill_bored", n)
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("drill_bore", int(u["uid"]), float(n))
		return
	u["bore_cd"] = float(u["bore_cd"]) - dt
	if float(u["bore_cd"]) <= 0.0:
		u["bore_cd"] = float(d["bore"]["cooldown"])
		var cells: Array = drill.bore_cells(creatures.cell_of(u), int(d["bore"]["length"]))
		if cells.is_empty():
			return
		u["bore_cells"] = cells
		u["bore_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("drill_warn", int(u["uid"]), 0.0)


## The Great Drill, phase 2: the dawnstone flares and burns structures around it.
func _dawnlight(u: Dictionary, d: Dictionary, dt: float) -> void:
	var dl: Dictionary = d["dawnlight"]
	if float(u["dawn_t"]) > 0.0:
		u["dawn_t"] = float(u["dawn_t"]) - dt
		if float(u["dawn_t"]) <= 0.0:
			var me: Vector2 = creatures.pos_of(u)
			for o in s.organs.keys():
				if not s.organs.has(o):
					continue
				for c in organs.cells_of(int(o)):
					if Vector2(c).distance_to(me) <= float(dl["radius"]):
						organs.damage(int(o), float(s.organs[o]["max_hp"]) * float(dl["damage"]), "holy", str(u["def"]))
						break
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("dawnlight", int(u["uid"]), 0.0)
		return
	u["dawn_cd"] = float(u["dawn_cd"]) - dt
	if float(u["dawn_cd"]) <= 0.0:
		u["dawn_cd"] = float(dl["cooldown"])
		u["dawn_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("dawn_warn", int(u["uid"]), 0.0)


## Read-only: the same picker is used at the moment of impact. The threads can retarget as the boss moves.
func chorus_targets(u: Dictionary, ability: Dictionary) -> Array:
	if chorus == null:
		return []
	return chorus.nearest(creatures.pos_of(u), int(ability["count"]), float(ability["range"]))


## Chorus of Six Hundred: it reaches (telegraph) for the structures nearest to it and seizes them.
func _mass_seize(u: Dictionary, d: Dictionary, dt: float) -> void:
	if chorus == null:
		return
	var ms: Dictionary = d["mass_seize"]
	if float(u["seize_t"]) > 0.0:
		u["seize_t"] = float(u["seize_t"]) - dt
		if float(u["seize_t"]) <= 0.0:
			var n := 0
			for o in chorus_targets(u, ms):
				if chorus.seize(int(o), float(ms["time"])):
					n += 1
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("mass_seize", int(u["uid"]), float(n))
		return
	u["seize_cd"] = float(u["seize_cd"]) - dt
	if float(u["seize_cd"]) <= 0.0:
		u["seize_cd"] = float(ms["cooldown"])
		var targets := chorus_targets(u, ms)
		if targets.is_empty():
			return
		u["seize_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		for o in targets:
			s.fx.emit("chorus_warn", int(o), 1.0)


## Chorus of Six Hundred, phase 2: memory echoes break away from it.
func _echoes(u: Dictionary, d: Dictionary, dt: float) -> void:
	u["echo_cd"] = float(u["echo_cd"]) - dt
	if float(u["echo_cd"]) > 0.0:
		return
	u["echo_cd"] = float(d["echoes"]["cooldown"])
	for i in int(d["echoes"]["count"]):
		creatures.spawn_enemy("enemy.echo", creatures.cell_of(u))
	s.fx.emit("echoes", int(u["uid"]), float(d["echoes"]["count"]))


## Ash Colossus: each blow it takes shakes off ash that crawls away as Brood (at most one per cooldown).
func _ash_rain(u: Dictionary, d: Dictionary, dt: float) -> void:
	u["rain_cd"] = maxf(0.0, float(u["rain_cd"]) - dt)
	var hp := float(u["hp"])
	if hp < float(u["hp_seen"]) - 0.01 and float(u["rain_cd"]) <= 0.0:
		u["rain_cd"] = float(d["ash_rain"]["cooldown"])
		creatures.spawn_enemy("enemy.brood", creatures.cell_of(u))
		s.count("brood_shed")
	u["hp_seen"] = hp


## Ash Colossus, phase 3: it glows (telegraph), then everything around it bursts into flame.
func _eruption(u: Dictionary, d: Dictionary, dt: float) -> void:
	if float(u["erupt_t"]) > 0.0:
		u["erupt_t"] = float(u["erupt_t"]) - dt
		if float(u["erupt_t"]) <= 0.0 and fire != null:
			fire.ignite(creatures.cell_of(u), int(d["eruption"]["radius"]))
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("eruption", int(u["uid"]), 0.0)
		return
	u["erupt_cd"] = float(u["erupt_cd"]) - dt
	if float(u["erupt_cd"]) <= 0.0:
		u["erupt_cd"] = float(d["eruption"]["cooldown"])
		u["erupt_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("erupt_warn", int(u["uid"]), 0.0)


## First Hunger, phase 2: it swells (telegraph), then sheds Wild Offshoots around itself.
func _sprout(u: Dictionary, d: Dictionary, dt: float) -> void:
	var o: Dictionary = d["offshoots"]
	if float(u["swell_t"]) > 0.0:
		u["swell_t"] = float(u["swell_t"]) - dt
		if float(u["swell_t"]) <= 0.0:
			var c: Vector2i = creatures.cell_of(u)
			for i in int(o["count"]):
				creatures.spawn_enemy("enemy.offshoot", c)
			s.count("offshoots_shed", int(o["count"]))
			s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
			s.fx.emit("offshoots", int(u["uid"]), float(o["count"]))
		return
	u["spawn_cd"] = float(u["spawn_cd"]) - dt
	if float(u["spawn_cd"]) <= 0.0:
		u["spawn_cd"] = float(o["cooldown"])
		u["swell_t"] = float(d["phases"][int(u["phase"]) - 1]["telegraph"])
		s.fx.emit("hunger_swell", int(u["uid"]), 0.0)


func _enter_phase(u: Dictionary, d: Dictionary, ph: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var bus = tree.root.get_node_or_null("Bus") if tree else null
	if bus:
		bus.boss_phase.emit(str(u["def"]), ph)
	s.fx.emit("boss_phase", int(u["uid"]), float(ph))
	_abilities(u, d, ph)
	if (d["phases"][ph - 1]["abilities"] as Array).has("unhelmed_fury"):
		var f: Dictionary = d["fury"]
		u["armor"] = float(f["armor"])
		u["rune_atk"] = float(f["atk"])
		u["rune_speed"] = float(f["speed"])
		u["cleave"] = float(f["cleave"])
		u["brand"] = {}
		u["unhelmed"] = true


func _brand(u: Dictionary, d: Dictionary, dt: float) -> void:
	var b: Dictionary = u["brand"]
	if not b.is_empty():
		b["t"] = float(b["t"]) - dt
		if float(b["t"]) <= 0.0:
			var target := int(b["target"])
			u["brand"] = {}
			if s.organs.has(target):
				organs.damage(target, float(d["brand"]["damage"]), "fire", str(u["def"]))
				s.fx.emit("chapel_impact", int(u["uid"]), 0.0)
				s.fx.emit("brand_hit", target, float(d["brand"]["damage"]))
		return
	u["brand_cd"] = float(u["brand_cd"]) - dt
	if float(u["brand_cd"]) > 0.0:
		return
	var me: Vector2 = creatures.pos_of(u)
	var best := -1
	var bd := float(d["brand"]["range"])
	var keys: Array = s.organs.keys()
	keys.sort()
	for o in keys:
		for c in organs.cells_of(int(o)):
			var dd := Vector2(c).distance_to(me)
			if dd <= bd:
				bd = dd
				best = int(o)
	if best < 0:
		u["brand_cd"] = 1.0
		return
	var ph := int(u["phase"])
	u["brand"] = {"target": best, "t": float(d["phases"][ph - 1]["telegraph"])}
	u["brand_cd"] = float(d["brand"]["cooldown"])
	s.fx.emit("brand_warn", best, 0.0)
