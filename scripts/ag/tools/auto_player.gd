extends RefCounted
## A simple automatic player (used by tests/ag/run_bot.gd and the run scene's --autoplay screenshots).
## Builds Gate + Altar + Tower + Seer's Orb near the Core, Mana Crystals when mana is the limit,
## summons a mixed army, merges and sets runes (Gate, Core, Tower), picks runes by preference.

const Reg = preload("res://scripts/ag/core/registry.gd")
const PREF := ["rune.fire", "rune.lightning", "rune.rebirth", "rune.ward", "rune.might", "rune.mending",
	"rune.haste", "rune.ice", "rune.sacrifice", "rune.summon", "rune.accumulation", "rune.spread",
	"rune.resonance", "rune.transmute", "rune.mirror"]
## Blueprints the bot actually builds with (others would waste a reward).
const USEFUL_BLUEPRINTS := ["organ.mana_crystal", "organ.nerve_node", "organ.ore_drill", "organ.hunter_nest", "organ.bone_cradle", "organ.bone_turret", "organ.sensor"]
var beat := 0   # calls of play(); the costly searches run on a few of them
const ARMY := ["species.bone_crawler", "species.devourer", "species.blood_tick", "species.devourer", "species.lymphatic", "species.nerve_stalker"]

var army_i := 0
# Optional reproducible playtest constraints; default policy unchanged.
var army_limit := -1
var army_override: Array = []
var expand_ore := true    # disable the generic ore policy for controlled economy comparisons

var core_ring := false   # benchmark: no construction or deliberate posts outside the Core hall


## Story scenes: read through, take the first option of a decision.
var defence_branch := "branch.bulwark"
var offence_branch := "branch.fury"
var prefer_reward_rune := ""
var last_choice := false   # run_bot --choice=last: take the last option of every decision


func story(sp) -> void:
	if sp.story == null:
		return
	var guard := 0
	while sp.story.active() and guard < 50:
		guard += 1
		if sp.story.at_choice():
			var ch: Array = sp.story.choices().filter(func(x): return not bool(x.get("locked", false)))
			sp.story.choose(str(ch[ch.size() - 1 if last_choice else 0]["option"]))
		else:
			sp.story.advance()


func pick(sp, policy: String = "greedy") -> void:
	story(sp)
	if policy != "greedy":
		sp.invasions.choose(-1)
		return
	var opts: Array = sp.state.reward["options"]
	var best := -1
	var best_rank := 999
	for i in opts.size():
		var o: Dictionary = opts[i]
		var rank := (-60 if USEFUL_BLUEPRINTS.has(str(o["blueprint"])) else 60) if o.has("blueprint") else (-50 if o.has("relic") else PREF.find(str(o["rune"])) - (5 if int(o["level"]) > 1 else 0))
		if not prefer_reward_rune.is_empty() and str(o.get("rune", "")) == prefer_reward_rune:
			rank = -75
		if rank < best_rank:
			best_rank = rank
			best = i
	sp.invasions.choose(best)


func _claim_hall(sp) -> void:
	var g = sp.state.grid
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var best := -1
	var bd := INF
	for ri in g.rooms.size():
		if not ["vein", "crypt", "shrine"].has(sp.halls.kind(ri)) or sp.halls.is_claimed(ri):
			continue
		var d := Vector2(g.room_center(ri)).distance_to(Vector2(hc))
		if d < bd:
			bd = d
			best = ri
	if best < 0:
		return
	var def_id := "organ.stomach" if sp.halls.kind(best) == "crypt" else "organ.mana_crystal"
	var rect: Rect2i = g.rooms[best]
	for y in range(rect.position.y + 1, rect.end.y - 1):
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var c := Vector2i(x, y)
			if not sp.organs.can_place(def_id, c)["ok"]:
				continue
			var route: Array = sp.organs.channel_route(c)
			if route.size() > 12 or sp.economy.amount("resource.biomass") < 40.0 + 2.0 * route.size():
				return
			if sp.organs.place(def_id, c) < 0:
				continue
			for rc in route:
				if rc != c:
					sp.organs.lay_channel(rc)
			return


func _linked_spot(sp, def_id: String) -> Vector2i:
	var g = sp.state.grid
	if sp.organs.heart_uid() < 0:
		return Vector2i(-1, -1)
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var best := Vector2i(-1, -1)
	var bd := INF
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if Vector2(c).distance_to(Vector2(hc)) > 6.0:
				continue
			if core_ring and not _fits_in_core(sp, def_id, c):
				continue
			if not sp.organs.can_place(def_id, c)["ok"]:
				continue
			var touches := false
			for fc in sp.organs.footprint_cells(def_id, c):
				for nb in g.neighbors(fc):
					if sp.state.network.has(nb):
						touches = true
			if touches and Vector2(c).distance_to(Vector2(hc)) < bd:
				bd = Vector2(c).distance_to(Vector2(hc))
				best = c
	return best


func _fits_in_core(sp, def_id: String, cell: Vector2i) -> bool:
	var g = sp.state.grid
	for c in sp.organs.footprint_cells(def_id, cell):
		if not g.in_bounds(c) or int(g.room[g.idx(c)]) != int(g.heart_room):
			return false
	return true


## Places a structure by the network near the Core, or (the Core's hall full) in the nearest other hall,
## carving the channel to it like a player does. Returns the uid or -1.
func _place_smart(sp, def_id: String) -> int:
	var c := _linked_spot(sp, def_id)
	if c.x >= 0:
		return sp.organs.place(def_id, c)
	if core_ring or beat % 10 != 0 or sp.organs.heart_uid() < 0:
		return -1   # the far search (routes) runs once a second
	var g = sp.state.grid
	var hc: Vector2i = sp.organs.cells_of(sp.organs.heart_uid())[0]
	var spots: Array = []
	for y in g.h:
		for x in g.w:
			var q := Vector2i(x, y)
			var dist: float = Vector2(q).distance_to(Vector2(hc))
			if dist > 16.0 or g.room[g.idx(q)] < 0:
				continue
			spots.append([dist, q])
	spots.sort_custom(func(a, b): return a[0] < b[0])
	for e in spots:
		var q: Vector2i = e[1]
		if not sp.organs.can_place(def_id, q)["ok"]:
			continue
		var info: Dictionary = sp.organs.join_info(def_id, q)
		if not bool(info["reachable"]) and not bool(info["joined"]):
			continue
		var total: Dictionary = (Reg.get_def(def_id).get("cost", {}) as Dictionary).duplicate()
		for r in sp.organs.route_cost(info["route"]):
			total[r] = float(total.get(r, 0.0)) + float(sp.organs.route_cost(info["route"])[r])
		if not sp.economy.can_afford(total):
			return -1
		return sp.organs.place_joined(def_id, q)
	return -1


## Design 5.2/5.3: a drill on the seam with the cheapest channel, then ore into the Core, the Gate and the Altar.
func _expand(sp) -> void:
	if core_ring or not expand_ore or OS.get_cmdline_user_args().has("--turtle") or beat % 10 != 5:
		return
	if str(sp.state.phase) == "prep" and int(sp.state.wave) >= 2 and _has(sp, "organ.ore_drill") < 0 \
			and not (sp.state.mods.get("closed", []) as Array).has("organ.ore_drill"):
		var g = sp.state.grid
		var best := Vector2i(-1, -1)
		var best_len := 9999
		for y in g.h:
			for x in g.w:
				var q := Vector2i(x, y)
				if g.tissue_at(q) != 23 or not sp.organs.can_place("organ.ore_drill", q)["ok"]:
					continue
				var info: Dictionary = sp.organs.join_info("organ.ore_drill", q)
				if bool(info["reachable"]) and (info["route"] as Array).size() < best_len:
					best_len = (info["route"] as Array).size()
					best = q
		if best.x >= 0 and sp.economy.amount("resource.biomass") > 80.0 + best_len * 2.0:
			sp.organs.place_joined("organ.ore_drill", best)
	for def_id in ["organ.heart", "organ.incubator", "organ.stomach", "organ.mana_crystal"]:
		var uid: int = sp.organs.heart_uid() if def_id == "organ.heart" else _has(sp, def_id)
		if uid >= 0 and sp.economy.amount("resource.biomass") > 90.0 and sp.organs.upgrade(uid):
			return


## The summoner of this kind with the shortest queue (fewer than 2 waiting), or -1.
func _free_summoner(sp, def_id: String) -> int:
	var best := -1
	var bq := 2
	var ks: Array = sp.state.organs.keys()
	ks.sort()
	for uid in ks:
		if str(sp.state.organs[uid]["def"]) != def_id:
			continue
		var q: int = (sp.state.breeding.get(int(uid), {}).get("queue", []) as Array).size()
		if q < bq:
			bq = q
			best = int(uid)
	return best


func _count(sp, def_id: String) -> int:
	var n := 0
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == def_id:
			n += 1
	return n


## Nests that lines in the rotation need, open in this sprout and not built yet.
func _needed_nests(sp, army: Array) -> Array:
	var out: Array = []
	for sid in army:
		var home := str(Reg.get_def(str(sid)).get("home", ""))
		if home != "" and not out.has(home) and _has(sp, home) < 0 and not (sp.state.mods.get("closed", []) as Array).has(home):
			out.append(home)
	return out


func _has(sp, def_id: String) -> int:
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == def_id:
			return int(uid)
	return -1


func play(sp) -> void:
	beat += 1
	story(sp)
	if beat % 10 == 3:
		_garrisons(sp)
	if beat % 10 == 4:
		_wear_loot(sp)
	for line in sp.creatures.branch_ready():   # Design 5.13: defenders take Bulwark, the rest Fury
		var role := str(Reg.get_def(str(line)).get("role", ""))
		sp.creatures.choose_branch(str(line), defence_branch if role == "defender" else offence_branch)
	# Ash Depths: put out fire that touches a structure, while mana lasts
	if sp.fire != null and sp.fire.active():
		var g = sp.state.grid
		for uid in sp.state.organs:
			for c in sp.organs.cells_of(int(uid)):
				for q in [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]:
					if g.on_fire(q) and sp.economy.amount("resource.energy") > 30.0:
						sp.fire.player_quench(q)
	# Dawn's Drill: plug a breach close to the Core with a cheap structure
	if sp.drill != null and sp.drill.active() and str(sp.state.phase) == "prep" and sp.drill.breach().x >= 0 \
			and sp.drill.pluggers().is_empty() and sp.economy.amount("resource.biomass") > 60.0:
		var b: Vector2i = sp.drill.breach()
		var placed := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not placed and sp.organs.can_place("organ.nerve_node", b + Vector2i(dx, dy))["ok"]:
					placed = sp.organs.place("organ.nerve_node", b + Vector2i(dx, dy)) >= 0
	# Design 4.3: spread into a useful hall (veins, a crypt, a shrine) with a channel and a Mana Crystal
	if not core_ring and sp.halls != null and str(sp.state.phase) == "prep" and sp.economy.amount("resource.biomass") > 110.0 and int(sp.state.wave) >= 2 and sp.halls.claimed().size() < 3 and OS.get_cmdline_user_args().has("--claim"):
		_claim_hall(sp)
	# Nerve Labyrinth: name the voices in seized structures while mana lasts
	if sp.chorus != null:
		for uid in sp.state.organs.keys():
			if sp.chorus.is_seized(int(uid)) and (sp.chorus.name_cost() <= 0.0 or sp.economy.amount("resource.energy") > 35.0):
				sp.chorus.name_voice(int(uid))
	# build order, then a Mana Crystal whenever mana is the limit and essence is plenty
	var built := false
	for def_id in ["organ.incubator", "organ.stomach", "organ.nerve_node", "organ.sensor"]:
		if (sp.state.mods.get("closed", []) as Array).has(def_id):
			continue   # not opened yet in this campaign
		if _has(sp, def_id) < 0:
			_place_smart(sp, def_id)
			built = true
			break
	if not built and sp.economy.net("resource.energy") < 1.0 and sp.economy.amount("resource.biomass") > 70.0:
		_place_smart(sp, "organ.mana_crystal")
	_expand(sp)
	# Design 5.7: carve the channel again to anything a sapper cut off (the button a player would press)
	if beat % 10 == 1:
		for ou in sp.state.organs.keys():
			if int(ou) != sp.organs.heart_uid() and not bool(sp.state.organs[ou]["connected"]):
				sp.organs.join_structure(int(ou))
	# merge pairs, then set runes: Gate, Core, Tower
	var free: Array = sp.runes.free_runes()
	for i in free.size():
		for j in range(i + 1, free.size()):
			if sp.state.runes.has(free[i]) and sp.state.runes.has(free[j]) and sp.runes.can_merge(free[i], free[j])["ok"]:
				sp.runes.merge(free[i], free[j])
	for host in [_has(sp, "organ.incubator"), sp.organs.heart_uid(), _has(sp, "organ.nerve_node"), _has(sp, "organ.stomach"),
			_has(sp, "organ.mana_crystal"), _has(sp, "organ.ore_drill")]:   # Design 6.6: craft runes into the economy
		if host < 0:
			continue
		for rid in sp.runes.free_runes():
			if sp.runes.can_socket(rid, host)["ok"]:
				sp.runes.socket(rid, host)
	# summon while mana stays positive and essence allows
	var gate := _has(sp, "organ.incubator")
	if gate >= 0 and _can_recruit(sp):
		var army: Array = ARMY.duplicate() if army_override.is_empty() else army_override.duplicate()
		for extra in sp.state.mods.get("species", []) if army_override.is_empty() else []:   # creatures opened by rooted biomes join the rotation
			army.append(str(extra))
		army = army.filter(func(x): return not (sp.state.mods.get("closed", []) as Array).has(str(x)))
		var sid: String = army[army_i % army.size()] if not army.is_empty() else ""
		# Design 5.4: a line with a nest of its own is called there; the nest is built when it is open
		var home := str(Reg.get_def(sid).get("home", "organ.incubator"))
		var where: int = _has(sp, home)
		if where < 0:
			if not (sp.state.mods.get("closed", []) as Array).has(home) and sp.economy.amount("resource.biomass") > 80.0:
				_place_smart(sp, home)
			army_i += 1   # call someone else meanwhile
		elif not sid.is_empty() and (sp.state.breeding.get(where, {}).get("queue", []) as Array).size() < 2 \
				and sp.economy.net("resource.energy") > 0.5 and sp.creatures.queue_breed(where, sid):
			army_i += 1
	# Design 5.4/5.7: a Bone Turret and a Guard Post keep the far drill
	var drill := _has(sp, "organ.ore_drill")
	if drill >= 0 and _has(sp, "organ.bone_turret") < 0 and beat % 10 == 7 and sp.economy.amount("resource.biomass") > 90.0 \
			and not (sp.state.mods.get("closed", []) as Array).has("organ.bone_turret"):
		var dc: Vector2i = sp.organs.cells_of(drill)[0]
		for dd in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(0, 2)]:
			if sp.organs.can_place("organ.bone_turret", dc + dd)["ok"] and sp.organs.place_joined("organ.bone_turret", dc + dd) >= 0:
				break
	# minds: digest; emergency renewal when the Core is hurt
	var hu: int = sp.organs.heart_uid()
	if hu >= 0 and float(sp.state.organs[hu]["hp"]) < 0.5 * float(sp.state.organs[hu]["max_hp"]):
		sp.commands.issue("command.regen", null)


## Design 6.3: what a careful player does by dragging: the Core's hall gets its two, then the chokepoint
## halls of the Order's road are filled in order; the rest stay where they are.
func _garrisons(sp) -> void:
	if str(sp.state.phase) == "wave" and sp.creatures.rallied():
		return
	var order: Array = [sp.state.grid.heart_room]
	if not core_ring:
		order.append_array(sp.creatures.route_halls())
	var units: Array = []
	for uid in sp.creatures.team_units("abyss"):
		var u: Dictionary = sp.state.units[uid]
		if str(u["def"]) != "species.zero" and not u.has("post") and str(u["state"]) != "engage":
			units.append(uid)
	var want := {}   # uid -> hall
	var k := 0
	for ri in order:
		var cap: int = sp.creatures.capacity(ri)
		for i in cap:
			if k >= units.size():
				break
			want[units[k]] = ri
			k += 1
	for uid in want:
		if int(sp.state.units[uid].get("hall", -1)) != int(want[uid]):
			sp.creatures.unassign(uid)
	for uid in want:
		sp.creatures.assign(uid, int(want[uid]))


func _can_recruit(sp) -> bool:
	if army_limit < 0:
		return true
	var slots := 0
	for uid in sp.creatures.team_units("abyss"):
		if str(sp.state.units[uid]["def"]) != "species.zero":
			slots += 1
	for order in sp.state.breeding.values():
		slots += (order.get("queue", []) as Array).size()
	return slots < army_limit


## Design 6.5: loot goes to the toughest creature with a free slot.
func _wear_loot(sp) -> void:
	while not sp.state.items.is_empty():
		var best := -1
		var bh := -1.0
		for uid in sp.creatures.team_units("abyss"):
			var u: Dictionary = sp.state.units[uid]
			if str(u["def"]) != "species.zero" and (u.get("items", []) as Array).size() < 2 and float(u["max_hp"]) > bh:
				bh = float(u["max_hp"])
				best = uid
		if best < 0 or not sp.creatures.equip(0, best):
			return

