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
	u["brand_cd"] = float(Reg.get_def(boss_id)["brand"]["cooldown"]) * 0.5
	u["brand"] = {}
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
		if int(u["phase"]) >= 2:
			out.append([creatures.pos_of(u), float(Reg.get_def(str(u["def"]))["dampen_radius"])])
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


func _enter_phase(u: Dictionary, d: Dictionary, ph: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var bus = tree.root.get_node_or_null("Bus") if tree else null
	if bus:
		bus.boss_phase.emit(str(u["def"]), ph)
	s.fx.emit("boss_phase", int(u["uid"]), float(ph))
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
