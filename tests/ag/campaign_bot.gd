extends Node
## Plays a whole campaign: every biome in act order with one CampaignState, retrying a burned sprout,
## spending memory on the cheapest gift after each sprout (as a player would in the Sleep).
## godot --headless res://tests/ag/campaign_bot.tscn -- [--campaigns=N] [--tries=3] [--choice=last]
## Prints tries per biome, memory and gifts, the decisions taken and the ending.

const SproutRoot = preload("res://scripts/ag/run/sprout.gd")
const AutoPlayer = preload("res://scripts/ag/tools/auto_player.gd")
const Campaign = preload("res://scripts/ag/core/campaign_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const ORDER := ["biome.catacombs", "biome.roots", "biome.fungal", "biome.mines", "biome.labs", "biome.ash",
	"biome.crystal", "biome.nerve", "biome.drill", "biome.core"]


func _ready() -> void:
	var n := 1
	var tries := 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--campaigns="):
			n = int(a.substr(12))
		elif a.begins_with("--tries="):
			tries = int(a.substr(8))
	var t0 := Time.get_ticks_msec()
	var finished := 0
	var tries_total := {}
	for ci in n:
		var c = Campaign.new()
		if not OS.get_cmdline_user_args().has("--open"):
			c.flags["gated"] = true   # a brand-new campaign: structures and creatures open step by step
		var seed_value := 9000 + ci * 100
		var ok := true
		for b in ORDER:
			var won := false
			var k := 0
			while not won and k < tries:
				k += 1
				seed_value += 1
				won = await _play(c, b, seed_value)
				_buy_gifts(c)
			tries_total[b] = int(tries_total.get(b, 0)) + k
			print("  campaign %d %-18s %s after %d tries · memory %d · gifts %s" % [ci, b, "rooted" if won else "FAILED", k, c.memory, str(c.gifts)])
			if not won:
				ok = false
				break
		if ok:
			finished += 1
		print("  campaign %d decisions: %s" % [ci, str(c.decisions)])
	print("CAMPAIGNS: %d finished %d" % [n, finished])
	print("TRIES PER BIOME (total): %s" % str(tries_total))
	print("TIME: %d ms" % (Time.get_ticks_msec() - t0))
	get_tree().quit()


func _play(c, biome: String, seed_value: int) -> bool:
	var sp = SproutRoot.new()
	add_child(sp)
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
		sp.step()
	for i in 5:   # end-of-sprout scenes (rooted / burned, the finale)
		sp.story.tick(0.0)
		ap.story(sp)
	var won: bool = sp.state.phase == "won"
	if not won and OS.get_cmdline_user_args().has("--why"):
		print("    lost %s at wave %d/%d (tutorial %d) · core hp %d · invaders %d" % [biome, int(sp.state.wave), sp.invasions.total_waves(), int(sp.state.mods.get("tutorial", 0)), int(sp.state.core_hp() if sp.state.has_method("core_hp") else -1), sp.state.units.size()])
	if OS.get_cmdline_user_args().has("--scenes"):
		print("    %s scenes: %s · still queued: %s" % [biome, str(sp.state.story["played"]), str(sp.state.story["queue"])])
	sp.queue_free()
	await get_tree().process_frame
	return won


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
