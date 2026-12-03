extends Node
## Plays the full campaign or one branch with one CampaignState, retrying a burned sprout,
## spending memory on the cheapest gift after each sprout (as a player would in the Sleep).
## godot --headless res://tests/ag/campaign_bot.tscn -- [--campaigns=N] [--tries=3] [--choice=last] [--route=mines|fungal] [--check-disk]
## Prints tries per biome, memory and gifts, the decisions taken and the ending.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const ORDER := ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs", "biome.ash",
	"biome.crystal", "biome.nerve", "biome.drill", "biome.core"]


const Menu = preload("res://scripts/ag/ui/ag_menu.gd")
var check_disk := false
var checkpoint_attempts := {}
var checkpoint_failures := 0


func _ready() -> void:
	var n := 1
	var tries := 3
	var route := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--campaigns="):
			n = int(a.substr(12))
		elif a.begins_with("--tries="):
			tries = int(a.substr(8))
		elif a.begins_with("--route="):
			route = a.trim_prefix("--route=")
	if not ["all", "mines", "fungal"].has(route):
		push_error("Unknown campaign route: " + route)
		get_tree().quit(2)
		return
	check_disk = "--check-disk" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var finished := 0
	var tries_total := {}
	var menu := Menu.new()
	Achievements.disabled = true
	for ci in n:
		checkpoint_attempts.clear()
		checkpoint_failures = 0
		if check_disk:
			# Never read or overwrite a real player's profile or legacy save.
			Saves.dir = "user://ag_campaign_test_%d_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec(), ci]
			Saves.legacy_path = Saves.dir + "no_legacy.json"
		var c = Saves.load_campaign() if check_disk else Campaign.new()
		if not OS.get_cmdline_user_args().has("--open"):
			c.flags["gated"] = true
		else:
			c.flags.erase("gated")
		var seed_value := 9000 + ci * 100
		var ok := true
		for b in ORDER:
			if route != "all" and (b == "biome.ash" or b == ("biome.fungal" if route == "mines" else "biome.mines")):
				seed_value += 1   # keep the baseline maps comparable even though the branch was skipped
				continue
			menu.campaign = c
			if not menu.unlocked_biomes().has(b):
				print("  FAIL: campaign menu has not unlocked ", b, " after ", c.rooted)
				ok = false
				break
			var won := false
			var k := 0
			while not won and k < tries:
				k += 1
				seed_value += 1
				var result: Dictionary = await _play(c, b, seed_value)
				c = result["campaign"]
				won = result["won"]
				_buy_gifts(c)
			tries_total[b] = int(tries_total.get(b, 0)) + k
			print("  campaign %d %-18s seed %d %s after %d tries · memory %d" % [ci, b, seed_value,
				"rooted" if won else "FAILED", k, c.memory])
			if not won or not c.rooted.has(b):
				ok = false
				break
			if check_disk:
				var disk = _reload_profile(c)
				if disk == null:
					ok = false
					break
				c = disk
				print("    disk restored: act %d, %d won biomes, %d decisions" % [c.act, c.rooted.size(), c.decisions.size()])
		ok = ok and not c.canon_ending.is_empty() and c.endings_seen.has(c.canon_ending)
		if check_disk:
			ok = ok and checkpoint_failures == 0 and checkpoint_attempts.has("biome.drill") and checkpoint_attempts.has("biome.core")
		if ok:
			finished += 1
		print("  campaign %d decisions: %s" % [ci, str(c.decisions)])
		print("  canon=%s seen=%s late checkpoints=%s" % [c.canon_ending, str(c.endings_seen), str(checkpoint_attempts)])
	menu.free()
	print("CAMPAIGNS: %d finished %d (route=%s, disk=%s)" % [n, finished, route, check_disk])
	print("TRIES PER BIOME (total): %s" % str(tries_total))
	print("TIME: %d ms" % (Time.get_ticks_msec() - t0))
	get_tree().quit(0 if finished == n else 1)


func _reload_profile(c):
	var before: Dictionary = _json_profile(c)
	if not Saves.save_campaign(c):
		print("    FAIL: could not write the campaign profile")
		return null
	var loaded = Saves.load_campaign()
	var after := _json_profile(loaded)
	if after != before or not Saves.last_notice.is_empty():
		print("    FAIL: campaign state changed across a disk round trip")
		for key in before:
			if before[key] != after.get(key):
				print("      changed profile field: ", key)
		return null
	return loaded


func _json_profile(c) -> Dictionary:
	# JSON decodes nested integers as numbers; compare both sides in that format.
	return JSON.parse_string(JSON.stringify(c.to_dict(), "", true, true))


func _checkpoint(sp, biome: String):
	var hash_before: int = sp.state.state_hash()
	var report: Dictionary = sp.state.wave_report.duplicate(true)
	var plan: Dictionary = sp.state.drill_plan.duplicate(true)
	var bosses: Array = sp.bosses.bosses()
	var profile = _reload_profile(sp.campaign)
	if profile == null or not Saves.save_sprout(sp.state):
		return null
	var state = Saves.load_sprout()
	if state == null or Saves.has_sprout():
		return null
	var loaded := SproutRoot.new()
	add_child(loaded)
	loaded.set_process(false)
	loaded.resume(state, profile)
	if loaded.state.state_hash() != hash_before or loaded.state.wave_report != report \
			or loaded.state.drill_plan != plan or loaded.bosses.bosses() != bosses:
		print("    FAIL: campaign checkpoint mismatch at ", biome, " tick ", state.tick)
		loaded.queue_free()
		return null
	print("    resumed ", biome, " at tick ", state.tick, " wave ", state.wave, " phase ", state.phase,
		"; battle report, boss IDs and terrain plan match; Ironman file consumed")
	return loaded


func _play(c, biome: String, seed_value: int) -> Dictionary:
	var sp = SproutRoot.new()
	add_child(sp)
	sp.set_process(false)
	sp.start_run(seed_value, biome, c)
	var ap = AutoPlayer.new()
	ap.last_choice = OS.get_cmdline_user_args().has("--choice=last")
	for t in 24000:
		ap.story(sp)
		if sp.invasions.is_over() and not sp.story.active() and (sp.state.story["queue"] as Array).is_empty():
			break
		if sp.state.phase == "reward":
			ap.pick(sp, "greedy")
		if t % 10 == 0:
			ap.play(sp)
		if OS.get_cmdline_user_args().has("--trace") and biome == OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--trace") + 1] \
				and sp.state.phase == "wave" and sp.state.phase_t <= 0.0 and sp.state.spawn_queue.size() == sp.state.next_wave.get("queue", []).size():
			var defs: Array = []
			for ou in sp.state.organs:
				defs.append(str(sp.state.organs[ou]["def"]).trim_prefix("organ.") + ("" if bool(sp.state.organs[ou]["connected"]) else "!"))
			print("      wave %d: creatures %d ess %d mana %d (net %.1f) kit %s benched %s · %s" % [sp.state.wave, sp.creatures.team_units("abyss").size(),
				sp.economy.amount("resource.biomass"), sp.economy.amount("resource.energy"), sp.economy.net("resource.energy"),
				str(c.active_loadout()), str(sp.state.mods.get("benched", [])), ", ".join(defs)])
		if check_disk and not checkpoint_attempts.has(biome):
			var drill_ready: bool = biome == "biome.drill" and sp.state.phase == "prep" and not sp.state.drill_plan.is_empty()
			var boss_alive: bool = biome == "biome.core" and sp.state.phase == "wave" and not sp.bosses.bosses().is_empty()
			if drill_ready or boss_alive:
				var resumed = _checkpoint(sp, biome)
				checkpoint_attempts[biome] = resumed != null
				if resumed == null:
					checkpoint_failures += 1
				else:
					sp.queue_free()
					sp = resumed
					c = sp.campaign

		sp.step()
	for i in 5:   # end-of-sprout scenes (rooted / burned, the finale)
		sp.story.tick(0.0)
		ap.story(sp)
	var won: bool = sp.state.phase == "won" and (biome != "biome.core" \
		or (sp.state.story["played"].has("scene.finale") and sp.state.story["played"].has("scene.year_later")))
	if not won and OS.get_cmdline_user_args().has("--why"):
		print("    lost %s at wave %d/%d (tutorial %d) · core hp %d · invaders %d" % [biome, int(sp.state.wave), sp.invasions.total_waves(), int(sp.state.mods.get("tutorial", 0)), int(sp.state.core_hp() if sp.state.has_method("core_hp") else -1), sp.state.units.size()])
	if OS.get_cmdline_user_args().has("--scenes"):
		print("    %s scenes: %s · still queued: %s" % [biome, str(sp.state.story["played"]), str(sp.state.story["queue"])])
	sp.queue_free()
	await get_tree().process_frame
	return {"won": won, "campaign": c}


## The cheapest gift that can be bought, repeatedly, like a careful player.
func _buy_gifts(c) -> void:
	# the Grimoire first (new toys), cheapest first
	var g2 := 0
	while g2 < 10:
		g2 += 1
		var gbest := ""
		var gc := 1 << 30
		var gids: Array = Defs.GRIMOIRE.keys()
		gids.sort()
		for gid in gids:
			if c.grimoire_state(str(gid)) == "can" and int(Defs.GRIMOIRE[gid]["cost"]) < gc:
				gc = int(Defs.GRIMOIRE[gid]["cost"])
				gbest = str(gid)
		if gbest == "":
			break
		c.buy_grimoire(gbest)
	var guard := 0
	while guard < 20:
		guard += 1
		var best := ""
		var bc := 1 << 30
		var ids: Array = Defs.SLEEP["gifts"].keys()
		ids.sort()
		for id in ids:
			if c.can_buy_gift(id)["ok"] and c.gift_cost(id) < bc:
				bc = c.gift_cost(id)
				best = str(id)
		if best == "":
			return
		c.buy_gift(best)
