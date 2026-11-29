extends Node
## Bosses (ROADMAP 09). Slice: the Iron Executioner, brother Kassian. Every ability is telegraphed
## and has an answer the player can see:
##   1. The Brand     - marks a structure in reach; 2 s later it burns (renew it, shield it, lure him off);
##   2. Dampening     - his aura silences runes on creatures near him, except those with Rune Ward;
##   3. Unhelmed      - armour drops, fury: harder, faster swings that also hit everyone next to the target.
## The boss walks and fights with the ordinary invader AI (creature_system); this system adds the phases.

const Reg = preload("res://scripts/ag/core/registry.gd")

var s
var organs
var creatures
var spores = null   # SporeSystem: the Mother of Plague plants and stands on spores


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
	var d := Reg.get_def(boss_id)
	u["brand_cd"] = float(d["brand"]["cooldown"]) * 0.5 if d.has("brand") else 0.0
	u["brand"] = {}
	u["swell_t"] = 0.0
	u["cleave"] = float(d.get("lash", 0.0))   # First Hunger: its roots lash everyone around the target
	u["spawn_cd"] = float(d.get("offshoots", d.get("bloom", {})).get("cooldown", 0.0)) * 0.5
	u["cloud_cd"] = float(d.get("cloud", {}).get("cooldown", 0.0)) * 0.5
	u["cloud"] = {}
	u["charm_cd"] = float(d.get("enthrall", {}).get("cooldown", 0.0)) * 0.5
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


## First Hunger: passive parts of a phase (set on spawn and on every phase change).
func _abilities(u: Dictionary, d: Dictionary, ph: int) -> void:
	var ab: Array = d["phases"][ph - 1]["abilities"]
	u["devour"] = float(d["devour"]["heal"]) if ab.has("devour") else 0.0
	u["avoid_core"] = ab.has("devour")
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
		s.fx.emit("offshoots", int(u["uid"]), float(b["count"]))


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
