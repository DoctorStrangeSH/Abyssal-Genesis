extends Node
## Plays a fresh expedition using only normal actions.
const Run = preload("res://scripts/ag/run/sprout.gd")
const Expedition = preload("res://scripts/ag/run/expedition.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Profile = preload("res://scripts/ag/core/campaign_state.gd")
const Bot = preload("res://scripts/ag/tools/auto_player.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const ESS := "resource.biomass"
const ORE := "resource.ore"
const FORMS := {
	"species.bone_crawler": "form.rampart_golem",
	"species.blood_tick": "form.corrosive_ooze",
	"species.lymphatic": "form.vigil_wisp",
	"species.thrall": "form.drydock_sentinel",
	"species.reaper": "form.cairn_harvester",
}
var economy_first := false
var core_ring := false
var roster_limit := 8
var carry_gate := false
var require_win := false
var route_iii := ""
var roster := ""

var leg_initial_structures: Array = []


func _ready() -> void:
	Meta.no_save = true
	Achievements.disabled = true
	var seed_value := 41839
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_value = int(arg.substr(7))
		if arg.begins_with("--limit="):
			roster_limit = int(arg.substr(8))
		if arg == "--carry-gate":
			carry_gate = true
		if arg == "--require-win":
			require_win = true
		if arg.begins_with("--act-three="):
			route_iii = "biome." + arg.trim_prefix("--act-three=")
		if arg.begins_with("--roster="):
			roster = arg.trim_prefix("--roster=")
		if arg == "--outpost":
			economy_first = true
		if arg == "--core-ring":
			core_ring = true
	if economy_first and core_ring:
		_end("conflicting policies")
		return
	var sp := Run.new()
	add_child(sp)
	sp.start_run(seed_value, Expedition.ROUTE[0], Profile.new(), 0, Expedition.new_state(seed_value))
	sp.set_process(false)
	var player := Bot.new()
	_play_act(sp, player)
	var first: Dictionary = _measure(sp)
	print("EXPEDITION ACT 1 " + JSON.stringify(first))
	if sp.state.phase != "won":
		_end("no crossing")
		return
	var hall := -1 if core_ring else _travel_hall(sp)
	var cargo := ORE if sp.economy.amount(ORE) >= 20.0 else ESS
	var manifest := Expedition.manifest(sp, hall, cargo)
	var next = Expedition.prepare_leg(sp, hall, cargo)
	if manifest.is_empty() or next == null:
		_end("crossing failed")
		return
	sp.resume(next)
	leg_initial_structures = sp.state.organs.keys()
	var carried_gate_ids := {}
	for organ in manifest["organs"]:
		var id := int(organ.get("source_uid", -1))
		if bool(Defs.ORGANS.get(str(organ["def"]), {}).get("summoner", false)):
			carried_gate_ids[id] = true
	for source in manifest["units"]:
		var uid := int(source["uid"])
		if not sp.state.units.has(uid):
			_end("surviving roster changed across the Rift")
			return
		var candidate: Dictionary = sp.state.units[uid]
		for field in ["xp", "level", "evolution", "items", "quirks"]:
			if candidate.get(field) != source.get(field, candidate.get(field)):
				_end("durable roster data changed across the Rift")
				return
		if carried_gate_ids.has(int(source.get("birth_structure", -1))) != (int(candidate.get("gate", -1)) >= 0):
			_end("incorrect birth link after crossing")
			return
	print("EXPEDITION ARRIVAL " + JSON.stringify(_measure(sp)))
	_play_act(sp, Bot.new())
	print("EXPEDITION ACT 2 " + JSON.stringify(_measure(sp)))
	if sp.state.phase == "won" and not route_iii.is_empty():
		hall = -1 if core_ring else _travel_hall(sp)
		cargo = ORE if sp.economy.amount(ORE) >= 20.0 else ESS
		var candidate = Expedition.prepare_leg(sp, hall, cargo, route_iii)
		if candidate == null:
			_end("third-act crossing failed")
			return
		sp.resume(candidate)
		leg_initial_structures = sp.state.organs.keys()
		if not (sp.fire.active() if route_iii == "biome.ash" else sp.quarantine.active()):
			_end("selected biome rule inactive")
			return
		print("EXPEDITION ACT 3 ARRIVAL " + JSON.stringify(_measure(sp)))
		_play_act(sp, Bot.new())
		print("EXPEDITION ACT 3 " + JSON.stringify(_measure(sp)))
	_end("victory" if sp.state.phase == "won" else ("defeat" if sp.invasions.is_over() else "timeout"))


func _play_act(sp, player) -> void:
	leg_initial_structures = sp.state.organs.keys()
	player.prefer_reward_rune = "rune.ward"
	player.core_ring = core_ring
	player.expand_ore = not economy_first and not core_ring
	player.army_limit = roster_limit
	if economy_first:
		player.army_override.assign(["species.bone_crawler", "species.blood_tick", "species.bone_crawler",
			"species.devourer", "species.blood_tick", "species.bone_crawler", "species.devourer", "species.blood_tick"])
	if roster == "mixed":
		player.army_override.assign(["species.bone_crawler", "species.devourer", "species.blood_tick",
			"species.nerve_stalker", "species.lymphatic", "species.bone_crawler", "species.devourer", "species.blood_tick"])
	# Match the played scene's preparation pacing; do not skip dawn, waves or the boss.
	sp.night_scale = float(Defs.WAVES["night_scale"])
	var last := -1
	for t in 22000:
		player.story(sp)
		if sp.invasions.is_over():
			player.story(sp)
			return
		var wave: int = sp.state.wave
		if sp.state.phase == "wave" and wave != last:
			last = wave
			print("EXPEDITION DAWN " + JSON.stringify(_measure(sp)))
		if sp.state.phase == "reward":
			if economy_first and wave == 2 and player._has(sp, "organ.ore_drill") < 0:
				sp.invasions.choose(-1)
			else:
				player.pick(sp)
		if t % 20 == 0:
			var saving: bool = economy_first and sp.state.phase == "prep" and wave >= 2 and player._has(sp, "organ.ore_drill") < 0
			if saving:
				_build_drill(sp)
			else:
				player.play(sp)
			if core_ring and sp.state.phase == "prep" and player._has(sp, "organ.bone_turret") < 0:
				player._place_smart(sp, "organ.bone_turret")
			if economy_first and sp.state.phase == "prep":
				_deploy_fortifications(sp, player)
			for uid in sp.creatures.team_units("abyss"):
				var u: Dictionary = sp.state.units[uid]
				var form := str(FORMS.get(u["def"], ""))
				if not form.is_empty() and str(u.get("evolution", "")).is_empty():
					sp.creatures.choose_evolution(uid, form)
		sp.step()


func _build_drill(sp) -> void:
	var g = sp.state.grid
	var best_len := 10000
	var best := Vector2i(-1, -1)
	for y in g.h:
		for x in g.w:
			var c := Vector2i(x, y)
			if g.tissue_at(c) != Grid.T_ORE or not sp.organs.can_place("organ.ore_drill", c)["ok"]:
				continue
			var join: Dictionary = sp.organs.join_info("organ.ore_drill", c)
			var n: int = join["route"].size()
			if (join["reachable"] or join["joined"]) and n < best_len:
				best = c
				best_len = n
	var price := float(Defs.ORGANS["organ.ore_drill"]["cost"][ESS]) + best_len * float(Defs.ECONOMY["channel_cost"][ESS])
	if best.x >= 0 and sp.economy.amount(ESS) >= price + 55.0:
		sp.organs.place_joined("organ.ore_drill", best)


func _upgrade(sp, player) -> void:
	if sp.economy.amount(ESS) < 70.0:
		return
	for kind in ["organ.heart", "organ.guard_post", "organ.bone_turret", "organ.ore_drill"]:
		var id: int = player._has(sp, kind)
		if id >= 0 and int(sp.state.organs[id].get("level", 1)) == 1 and sp.organs.upgrade(id):
			break


func _deploy_fortifications(sp, player) -> void:
	var s = sp.state
	if sp.economy.amount(ESS) < 70.0:
		return
	_upgrade(sp, player)
	if s.biome_id != "biome.mines" or int(s.wave) < 2:
		return
	var sites: Array = sp.creatures.route_halls()
	var post_hall: int = sp.invasions.keeper_flank_hall()
	if post_hall >= 0:
		sites = [post_hall] + sites
	for hall in sites.slice(0, 3):
		var has_post := false
		for uid in s.organs:
			if s.organs[uid]["def"] == "organ.guard_post" and Expedition.room_of(sp, int(uid)) == int(hall):
				has_post = true
		if not has_post and _connect_in_hall(sp, int(hall), "organ.guard_post") >= 0:
			return
	var turrets: int = player._count(sp, "organ.bone_turret")
	if turrets < 3:
		if _connect_in_hall(sp, int(s.grid.heart_room), "organ.bone_turret") >= 0:
			return
		for hall in sites.slice(0, 2):
			if _connect_in_hall(sp, int(hall), "organ.bone_turret") >= 0:
				return


func _connect_in_hall(sp, hall: int, kind: String) -> int:
	var room: Rect2i = sp.state.grid.rooms[hall]
	for y in range(room.position.y + 1, room.end.y - 1):
		for x in range(room.position.x + 1, room.end.x - 1):
			var c := Vector2i(x, y)
			if not sp.organs.can_place(kind, c)["ok"]:
				continue
			var join: Dictionary = sp.organs.join_info(kind, c)
			var cost: float = float(Defs.ORGANS[kind]["cost"][ESS]) + float(sp.organs.route_cost(join["route"]).get(ESS, 0.0))
			if (join["reachable"] or join["joined"]) and sp.economy.amount(ESS) >= cost + 45.0:
				return sp.organs.place_joined(kind, c)
	return -1


func _travel_hall(sp) -> int:
	var halls := Expedition.room_options(sp)
	var keep := "organ.incubator" if carry_gate else "organ.ore_drill"
	for uid in sp.state.organs:
		if sp.state.organs[uid]["def"] == keep:
			var hall := Expedition.room_of(sp, int(uid))
			if halls.has(hall):
				return hall
	return -1


func _measure(sp) -> Dictionary:
	var s = sp.state
	var units: Array = []
	var skeletons: Array = []
	for uid in sp.creatures.team_units("abyss"):
		var u: Dictionary = s.units[uid]
		if u["def"] != "species.zero":
			units.append([u["def"], int(u.get("level", 1)), str(u.get("evolution", "")), u.get("items", [])])
		if u["def"] == "species.devourer":
			skeletons.append({"hp": roundi(float(u["max_hp"])), "kills": int(u.get("kills", 0)), "trophies": float(u.get("gorge", -1.0))})
	var gains: Dictionary = s.ledger.get(ORE, {})
	var kinds := {}
	var outside := 0
	var built_outside := 0
	for o in s.organs.values():
		var uid := int(o["uid"])
		if Expedition.room_of(sp, uid) != int(s.grid.heart_room):
			outside += 1
			if not leg_initial_structures.has(uid) and o["def"] != "organ.voss_shard":
				built_outside += 1
		var key := "%s %d" % [o["def"], o.get("level", 1)]
		kinds[key] = int(kinds.get(key, 0)) + 1
	var runes := {}
	for r in s.runes.values():
		var key := "%s %d" % [r["rune"], r.get("level", 1)]
		runes[key] = int(runes.get(key, 0)) + 1
	return {"biome": s.biome_id, "phase": s.phase, "day": s.wave, "units": units, "runes": runes, "skeletons": skeletons,
		"ore": roundi(sp.economy.amount(ORE)), "ore_ledger": gains, "buildings": kinds, "outside": outside, "built_outside": built_outside,
		"essence": roundi(sp.economy.amount(ESS)), "losses": int(s.stats.get("creatures_lost", 0)),
		"born": int(s.stats.get("creatures_born", 0)), "kills": int(s.stats.get("invaders_killed", 0)),
		"core_hp": roundi(float(s.organs.get(sp.organs.heart_uid(), {}).get("hp", 0.0)))}


func _end(status: String) -> void:
	print("EXPEDITION PROGRESSION: " + status)
	get_tree().quit(0 if status == "victory" or (not require_win and status in ["defeat", "no crossing"]) else 1)
