extends Node
## Story slice (ROADMAP stage 10, TECH_SPEC NARR-01/03/05): SceneScheduler + decisions written to CampaignState.
## Scene state lives in `s.story` (saved with the sprout); decisions, deeds and flags in the campaign `c`.
## A scene stops time (SproutState.time_stopped) and waits for a calm moment: no boss alive, the Core
## not under attack, and the run between waves. At most Defs.STORY.major_per_sprout "major"
## scenes per sprout; "mandatory" and "intro" scenes always play. Whispers never stop time.

const Story = preload("res://scripts/ag/data/story.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Rules = preload("res://scripts/ag/story/narrative_rules.gd")

signal campaign_changed

const PRIORITY := {"intro": 0, "mandatory": 1, "find": 1, "decision": 2, "major": 3}
const CALM_PHASES := ["prep", "reward", "won", "lost", "sandbox"]

const Chime = preload("res://scripts/ag/systems/second_chime.gd")
var s
var c
var organs
var creatures
var economy
var bosses


func setup(state, campaign, organ_system, creature_system, economy_system, boss_system) -> void:
	s = state
	c = campaign
	organs = organ_system
	creatures = creature_system
	economy = economy_system
	bosses = boss_system
	if s.story.is_empty():
		s.story = {"queue": [], "current": {}, "played": [], "majors": 0, "whisper": {}, "next_whisper": 0, "ended": ""}
	if not s.fx.is_connected(_on_fx):
		s.fx.connect(_on_fx)


## Called when a run starts.
func begin() -> void:
	if s.expedition.is_empty() and not c.last_fallen.is_empty():
		s.story["fallen"] = c.last_fallen.duplicate(true)
	if c.act <= 0 and not c.flags.has("prologue"):
		queue("scene.prologue")
	var mem: Dictionary = Defs.ECHO["memories"]
	for depth in mem:   # Echoes of Genesis: a "what if" memory, once, at the start of a deep enough echo
		if int(s.mods.get("echo", 0)) >= int(depth) and not c.flags.has(str(mem[depth])):
			queue(str(mem[depth]))
			break
	if str(s.biome_id) == "biome.roots" and not c.flags.has("roots_arrive"):
		queue("scene.roots_arrive")
	if str(s.biome_id) == "biome.fungal" and not c.flags.has("fungal_arrive"):
		queue("scene.fungal_arrive")
	if str(s.biome_id) == "biome.crystal" and not c.flags.has("crystal_arrive"):
		queue("scene.crystal_arrive")
	if str(s.biome_id) == "biome.nerve" and not c.flags.has("nerve_arrive"):
		queue("scene.nerve_arrive")
	if str(s.biome_id) == "biome.nerve":
		_chorus_mods()
	if str(s.biome_id) == "biome.core" and not c.flags.has("core_arrive"):
		queue("scene.core_arrive")
	if str(s.biome_id) == "biome.core":
		var d := Rules.from_campaign(c)
		if Rules.zero_state(d) == "rival":
			s.mods["void_king"] = 1
		if Rules.aurelia_state(d) == "archon_daughter":
			s.mods["aurelia_enemy"] = 1
	if str(s.biome_id) == "biome.drill" and not c.flags.has("drill_arrive"):
		queue("scene.drill_arrive")
	if str(s.biome_id) == "biome.drill":
		var dv := Rules.from_campaign(c)
		if str(dv["V2"]) == "abandon" and str(dv["V3"]) != "body":
			s.mods["voss_reborn"] = 1
		_siege_allies()
		_vael_mods()
	_voice_mods()
	if str(s.biome_id) == "biome.ash" and not c.flags.has("ash_arrive"):
		queue("scene.ash_arrive")
	if str(s.biome_id) == "biome.labs" and not c.flags.has("labs_arrive"):
		queue("scene.labs_arrive")
	if str(s.biome_id) == "biome.mines" and not c.flags.has("mines_arrive"):
		queue("scene.mines_arrive")
	if str(s.biome_id) == "biome.labs" and str(c.decisions.get("V2", "")) == "protect":
		sprout_place_shard()   # she comes back to you in every White Labs sprout
	if str(s.biome_id) == "biome.labs" and str(c.decisions.get("V2", "")) == "abandon":
		s.mods["archivists_sated"] = 1
	if str(s.biome_id) == "biome.mines" and str(c.decisions.get("V1", "")) == "accept":
		s.mods["voss_recipes"] = 1   # her laboratory stays open in every later sprout of the Flooded Mines
	if str(s.biome_id) == "biome.fungal" and str(c.decisions.get("IV", "")) == "ally":
		_ally_ivara()   # the alliance holds in every later sprout of the Mushroom Depths
	elif str(c.decisions.get("IV", "")) == "refuse":
		s.mods["spore_immune"] = 1


func queue(id: String) -> void:
	var cur: Dictionary = s.story["current"]
	if (s.story["queue"] as Array).has(id) or (s.story["played"] as Array).has(id) or str(cur.get("id", "")) == id:
		return
	s.story["queue"].append(id)


func active() -> bool:
	return not (s.story["current"] as Dictionary).is_empty()


func current_scene() -> Dictionary:
	return Story.SCENES.get(str(s.story["current"].get("id", "")), {})


## Lines of the current part (before the choice, or the chosen option's aftermath), with "if" filters applied.
func current_lines() -> Array:
	var sc := current_scene()
	if sc.is_empty():
		return []
	var opt := str(s.story["current"].get("opt", ""))
	var src: Array = sc["lines"]
	if opt != "":
		src = _choice(sc, opt).get("after", [])
	var out: Array = []
	for l in src:
		if _cond(str(l.get("if", ""))):
			out.append(l)
	return out


func current_line() -> Dictionary:
	var ls := current_lines()
	var i := int(s.story["current"].get("i", 0))
	return ls[i] if i < ls.size() else {}


## True when the scene waits for a choice (the last line before the choice is shown with the options).
func at_choice() -> bool:
	if not active():
		return false
	var sc := current_scene()
	return sc.has("choices") and str(s.story["current"].get("opt", "")) == "" \
		and int(s.story["current"].get("i", 0)) >= current_lines().size() - 1


func choices() -> Array:
	var out: Array = []
	var open: Array = []
	for ch in current_scene().get("choices", []):
		var item: Dictionary = (ch as Dictionary).duplicate()
		if item.has("minds"):   # Z2 "own": a voice of its own grows out of many kept minds
			item["locked"] = c.minds_archived < int(Defs.STORY["z2_own_minds"])
			if bool(item["locked"]):
				item["why"] = "Needs minds kept in the Archive: %s."
				item["why_arg"] = "%d / %d" % [c.minds_archived, int(Defs.STORY["z2_own_minds"])]
		if item.has("ending"):
			if open.is_empty():
				open = endings_open()
			item["locked"] = not open.has(str(item["option"]))
		out.append(item)
	return out


func advance() -> void:
	if not active() or at_choice():
		return
	var cur: Dictionary = s.story["current"]
	cur["i"] = int(cur.get("i", 0)) + 1
	if int(cur["i"]) >= current_lines().size():
		_finish()


func choose(option: String) -> bool:
	if not at_choice():
		return false
	var sc := current_scene()
	if _choice(sc, option).is_empty():
		return false
	for ch in choices():
		if str(ch["option"]) == option and bool(ch.get("locked", false)):
			return false
	var key := str(sc["decision"])
	c.decide(key, option)
	_apply(key, option)
	s.story["current"]["opt"] = option
	s.story["current"]["i"] = 0
	s.count("decisions")
	campaign_changed.emit()
	if current_lines().is_empty():
		_finish()
	return true


## Ends the current scene at once (auto player); picks the first option if a choice is open.
func skip() -> void:
	while active():
		if at_choice():
			for ch in choices():
				if not bool(ch.get("locked", false)):
					choose(str(ch["option"]))
					break
		else:
			advance()


func tick(_dt: float) -> void:
	_triggers()
	var w: Dictionary = s.story["whisper"]
	if not w.is_empty() and s.tick >= int(w["until"]):
		s.story["whisper"] = {}
	poll()


## Starts the next queued scene if the moment is calm. Safe to call every frame.
func poll() -> void:
	if active() or (s.story["queue"] as Array).is_empty() or not calm():
		return
	var best := ""
	var best_p := 99
	for id in s.story["queue"]:
		var kind := str(Story.SCENES[id]["kind"])
		# pacing caps the "major" scenes only: a key decision is never pushed out of its sprout
		if kind == "major" and int(s.story["majors"]) >= int(Defs.STORY["major_per_sprout"]):
			continue
		if kind == "decision" and c.decisions.has(str(Story.SCENES[id]["decision"])) \
				and not (str(Story.SCENES[id]["decision"]) == "END" and int(s.mods.get("echo", 0)) > 0):
			continue
		var p := int(PRIORITY[kind])
		if p < best_p:
			best_p = p
			best = id
	if best == "":
		return
	s.story["queue"].erase(best)
	var k := str(Story.SCENES[best]["kind"])
	if k == "major":
		s.story["majors"] = int(s.story["majors"]) + 1
	s.story["current"] = {"id": best, "i": 0, "opt": ""}
	s.fx.emit("scene_started", -1, 0.0)


func calm() -> bool:
	if not CALM_PHASES.has(str(s.phase)):
		return false
	if bosses != null and not bosses.bosses().is_empty():
		return false
	var hu: int = organs.heart_uid()
	return hu < 0 or not s.alerts.has(hu) or s.lost


## The player clicked a find on the map (Story.FINDS). Plays once per campaign.
func find(find_id: String) -> bool:
	if not Story.FINDS.has(find_id) or c.flags.has(find_id):
		return false
	queue(str(Story.FINDS[find_id]["scene"]))
	return true


## Crystal Caves: the player touched a note of the lullaby. Keeps the next of seven; true if one was taken.
func take_note() -> bool:
	var Res = load("res://scripts/ag/systems/resonance_system.gd")
	var n: int = Res.notes_found(c) + 1
	if n > int(Defs.RESONANCE["notes"]):
		return false
	c.flags["note_%d" % n] = true
	s.fx.emit("note_taken", -1, float(n))
	if n == 1:
		queue("scene.note_first")
	elif n == int(Defs.RESONANCE["notes"]):
		c.flags["lullaby"] = true
		queue("scene.lullaby")
	campaign_changed.emit()
	return true


## Voss-beta's fragment next to the Core (V2 = protect).
func sprout_place_shard() -> void:
	if organs == null:
		return
	for uid in s.organs:
		if str(s.organs[uid]["def"]) == "organ.voss_shard":
			return
	var hu: int = organs.heart_uid()
	if hu < 0:
		return
	var cells: Array = organs.cells_of(hu)
	for c in cells:
		for dy in [-2, -1, 0, 1, 2]:
			for dx in [-2, -1, 0, 1, 2]:
				var q: Vector2i = c + Vector2i(dx, dy)
				if organs.can_place("organ.voss_shard", q)["ok"] and organs.place("organ.voss_shard", q) >= 0:
					s.fx.emit("voss_shard", q, 0.0)
					return


## A beaten boss may kneel instead of dying while its decision is open (Tessen, E3).
func can_spare(def_id: String) -> bool:
	return def_id == "boss.tessen" and not c.decisions.has("E3")


## Brann surrendered (enemy "surrender" threshold): his scene, if E1 is still open.
func surrendered(def_id: String) -> void:
	if def_id == "enemy.brann" and not c.decisions.has("E1"):
		queue("scene.brann")
	if def_id == "boss.tessen":
		queue("scene.tessen")
	if def_id == "boss.keeper":
		c.flags["keeper_released"] = true
		c.add_deed("keeper", "cancelled_my_order")
		queue("scene.keeper_release")


## The boss fell: Kassian's mind becomes a scene (decision E2) instead of an ordinary mind.
func boss_fell(def_id: String) -> bool:
	if def_id == "boss.voss_reborn" and not c.flags.has("voss_reborn_fell"):
		c.flags["voss_reborn_fell"] = true
		c.add_deed("voss", "broke_my_new_body")
		queue("scene.voss_reborn_fall")
		return false
	if def_id == "boss.archon":
		queue("scene.archon_fall")
		if int(s.mods.get("aurelia_enemy", 0)) > 0 and not c.decisions.has("A5"):
			queue("scene.aurelia_a5")
		if not c.decisions.has("END") or int(s.mods.get("echo", 0)) > 0:
			queue("scene.finale")   # an echo may return to the Heart and choose again (Bible 19.2)
		return false
	if def_id == "boss.drill" and not c.flags.has("drill_fall"):
		queue("scene.drill_fall")
		return false
	if def_id == "boss.chorus" and not c.decisions.has("Z3"):
		queue("scene.ren_truth")
		return false
	if def_id == "boss.guardian" and not c.decisions.has("A3"):
		queue("scene.guardian")
		return false
	if def_id == "boss.keeper" and not c.flags.has("keeper_released"):
		c.flags["keeper_broken"] = true
		c.add_deed("keeper", "broke_me")
		queue("scene.keeper_broken")
		return false   # its fragment of Voss still drifts out as an ordinary mind
	if def_id != "boss.iron_executioner" or c.decisions.has("E2"):
		return false
	queue("scene.kassian")
	return true


func whisper_text() -> Dictionary:
	return s.story["whisper"]


func _triggers() -> void:
	if not c.flags.has("ren_version") and creatures.zero_uid() >= 0:
		queue("scene.ren_version")
	if s.phase == "prep" and s.wave >= int(Defs.STORY["aurelia_after_wave"]) and not c.decisions.has("Z1"):
		queue("scene.aurelia_wall")
	if str(s.biome_id) == "biome.fungal" and s.phase == "prep" and s.wave >= int(Defs.STORY["ivara_after_wave"]) and not c.decisions.has("IV"):
		queue("scene.ivara")
	if str(s.biome_id) == "biome.labs" and s.phase == "prep" and s.wave >= int(Defs.STORY["voss_beta_after_wave"]) and not c.decisions.has("V2"):
		queue("scene.voss_beta")
	if str(s.biome_id) == "biome.drill" and s.phase == "prep" and s.wave >= int(Defs.STORY["vael_after_wave"]) and not c.decisions.has("VA"):
		queue("scene.vael")
	if str(s.biome_id) == "biome.drill" and s.phase == "prep" and s.wave >= int(Defs.STORY["allies_after_wave"]) and not c.flags.has("allies_seen"):
		queue("scene.allies")
	if str(s.biome_id) == "biome.nerve" and s.phase == "prep" and s.wave >= int(Defs.STORY["voss_omega_after_wave"]) and not c.decisions.has("V3"):
		queue("scene.voss_omega")
	if str(s.biome_id) == "biome.nerve" and s.phase == "prep" and s.wave >= int(Defs.STORY["nora_after_wave"]) and not c.decisions.has("CH"):
		queue("scene.nora")
	if str(s.biome_id) == "biome.mines" and s.phase == "prep" and s.wave >= int(Defs.STORY["voss_after_wave"]) and not c.decisions.has("V1"):
		queue("scene.voss_alpha")
	var act2 := str(s.biome_id) == "biome.fungal" or str(s.biome_id) == "biome.mines"
	var act3 := str(s.biome_id) == "biome.labs" or str(s.biome_id) == "biome.ash"
	if act2 and s.phase == "prep" and s.wave >= int(Defs.STORY["expedition_after_wave"]) and not c.decisions.has("A1"):
		queue("scene.expedition")
	if act3 and s.phase == "prep" and s.wave >= int(Defs.STORY["refinery_after_wave"]) and not c.decisions.has("A2"):
		queue("scene.refinery")
	if act3 and s.phase == "prep" and s.wave >= int(Defs.STORY["voice_after_wave"]) and not c.decisions.has("Z2"):
		queue("scene.voice")
	# Brann leads one wave of the Root Passages while E1 is open
	if str(s.biome_id) == "biome.roots" and s.phase == "prep" and s.wave == int(Defs.STORY["brann_wave"]) - 1 \
			and not c.decisions.has("E1") and not bool(s.story.get("brann", false)):
		var q: Array = s.next_wave.get("queue", [])
		if not q.is_empty():
			var cell: Array = q[0]["cell"]
			q.append({"enemy": "enemy.brann", "cell": [int(cell[0]), int(cell[1])]})
			s.story["brann"] = true
	if s.story["ended"] == "" and (s.phase == "won" or s.phase == "lost" or s.lost):
		_end_sprout(s.phase == "won")


func _end_sprout(won: bool) -> void:
	if not str(s.story.get("ended", "")).is_empty():
		return
	var rift = preload("res://scripts/ag/run/expedition.gd")
	if won and not rift.destinations(s).is_empty():
		# A boss clears this leg, not the expedition. Save the choice point without campaign rewards.
		s.story["ended"] = "rift"
		campaign_changed.emit()
		return
	s.story["ended"] = "won" if won else "lost"
	var closed_before: Array = c.closed_ids()
	c.sprouts += 1
	if s.expedition.is_empty():
		c.last_fallen = {} if won else Chime.clean(s.story.get("fallen", {}))
	var stats: Dictionary = s.stats if s.expedition.is_empty() else rift.progress_stats(s)
	var wave_mem := int(stats.get("waves_cleared", 0)) * int(Defs.SLEEP["memory_per_wave"])
	if not won:
		wave_mem = int(floor(float(wave_mem) * float(Defs.SLEEP["memory_lost_share"])))
	var gain := wave_mem + (int(Defs.SLEEP["memory_rooted"]) if won else 0)
	gain += int(Defs.SLEEP["gifts"]["sleep.deep_memory"]["memory"]) * c.gift_level("sleep.deep_memory")
	# Design 6.9: tasks done and bosses slain are remembered too; every line's kills go to the Bestiary
	var task_mem := int(stats.get("tasks_done", 0)) * int(Defs.BESTIARY["memory_per_task"])
	var boss_mem := int(stats.get("bosses_slain", 0)) * int(Defs.BESTIARY["memory_per_boss"])
	gain += task_mem + boss_mem
	s.story["memory_parts"] = [wave_mem, int(Defs.SLEEP["memory_rooted"]) if won else 0, task_mem, boss_mem]
	for line in s.line_kills:
		c.line_kills[str(line)] = int(c.line_kills.get(str(line), 0)) + int(s.line_kills[line])
	var echo := int(s.mods.get("echo", 0))
	if won and echo > 0:   # Echoes of Genesis: rooting at depth N opens depth N+1
		c.echo_depth_max = maxi(c.echo_depth_max, echo)
		gain += int(Defs.ECHO["memory_per_depth"]) * echo
	c.memory += gain
	s.story["memory"] = gain
	if won and str(c.decisions.get("V2", "")) == "protect":
		for uid in s.organs:
			if str(s.organs[uid]["def"]) == "organ.voss_shard":
				c.flags["voss_beta_safe"] = true
	s.story["opened"] = []
	if won:
		var opened: Array = []
		if not c.rooted.has(s.biome_id):
			for sid in Defs.SPECIES:
				if str(Defs.SPECIES[sid].get("unlock", "")) == str(s.biome_id):
					opened.append(str(sid))
		s.story["opened"] = opened
		c.sprouts_rooted += 1
		if not c.rooted.has(s.biome_id):
			c.rooted.append(s.biome_id)
		queue("scene.rooted")
	else:
		queue("scene.burned")
	# Design 4.2: structures and creatures this sprout opened (by sprouts played or the biome rooted)
	var closed_after: Array = c.closed_ids()
	for id in closed_before:
		if not closed_after.has(id) and not (s.story["opened"] as Array).has(id):
			(s.story["opened"] as Array).append(id)
	campaign_changed.emit()


func _finish() -> void:
	var id := str(s.story["current"]["id"])
	s.story["played"].append(id)
	s.story["current"] = {}
	match id:
		"scene.prologue":
			c.flags["prologue"] = true
			c.act = maxi(c.act, 1)
		"scene.ren_version":
			c.flags["ren_version"] = true
		"scene.roots_arrive":
			c.flags["roots_arrive"] = true
		"scene.fungal_arrive":
			c.flags["fungal_arrive"] = true
			c.act = maxi(c.act, 2)
		"scene.mines_arrive":
			c.flags["mines_arrive"] = true
			c.act = maxi(c.act, 2)
		"scene.crystal_arrive":
			c.flags["crystal_arrive"] = true
			c.act = maxi(c.act, 4)
		"scene.core_arrive":
			c.flags["core_arrive"] = true
			c.act = maxi(c.act, 5)
		"scene.drill_arrive":
			c.flags["drill_arrive"] = true
			c.act = maxi(c.act, 5)
		"scene.allies":
			c.flags["allies_seen"] = true
		"scene.drill_fall":
			c.flags["drill_fall"] = true
		"scene.nerve_arrive":
			c.flags["nerve_arrive"] = true
			c.act = maxi(c.act, 4)
		"scene.ash_arrive":
			c.flags["ash_arrive"] = true
			c.act = maxi(c.act, 3)
		"scene.labs_arrive":
			c.flags["labs_arrive"] = true
			c.act = maxi(c.act, 3)
	if (Defs.ECHO["memories"] as Dictionary).values().has(id):
		c.flags[id] = true   # an echo memory is seen once; the Archive lists it
	for fid in Story.FINDS:
		if str(Story.FINDS[fid]["scene"]) == id:
			c.flags[fid] = true
			if fid == "find.wooden_sword":
				c.add_deed("ren", "found_my_sword")
	s.fx.emit("scene_finished", -1, 0.0)
	campaign_changed.emit()


func _apply(key: String, option: String) -> void:
	if key == "END":
		if not c.endings_seen.has(option):
			c.endings_seen.append(option)   # the Book of Outcomes
		if c.canon_ending == "":
			c.canon_ending = option   # the first ending stays the canon of the profile
		if c.flags.has("ending"):
			return   # an echo: the canon (and its "year later") does not change
		c.flags["ending"] = option
		queue("scene.year_later")
		if root_epilogue():
			queue("scene.root_epilogue")
		return
	match key + "=" + option:
		"Z1=let_speak":
			c.add_deed("ren", "let_me_speak")
			c.add_deed("aurelia", "a_child_answered")
			var q: Array = s.next_wave.get("queue", [])
			if not q.is_empty():
				var cell: Array = q[0]["cell"]
				for e in Defs.STORY["let_speak_extra"]:
					q.append({"enemy": str(e), "cell": [int(cell[0]), int(cell[1])]})
		"Z1=silence":
			c.add_deed("ren", "silenced_me")
			c.add_deed("aurelia", "screaming_wall")
			for uid in _nearest_structures(2):
				var o: Dictionary = s.organs[uid]
				var dmg := float(o["max_hp"]) * float(Defs.STORY["silence_damage"])
				o["hp"] = maxf(1.0, float(o["hp"]) - dmg)
				o["last_hit"] = {"by": "", "reason": "silenced Ren", "kind": "story"}
				s.fx.emit("organ_hit", uid, dmg)
		"IV=ally":
			c.add_deed("ivara", "sheltered_us")
			_ally_ivara()
		"IV=refuse":
			c.add_deed("ivara", "sent_us_away")
			s.mods["spore_immune"] = 1
			var yi: Dictionary = Defs.STORY["ivara_refuse"]
			for r in yi:
				economy.apply(str(r), float(yi[r]), "Ivara's samples")
		"V1=accept":
			c.add_deed("voss", "listened_to_me")
			s.mods["voss_recipes"] = 1
		"V1=refuse":
			c.add_deed("voss", "burned_my_notes")
			var yv: Dictionary = Defs.STORY["voss_refuse"]
			for r in yv:
				economy.apply(str(r), float(yv[r]), "Voss's burnt notes")
		"V2=protect":
			c.add_deed("voss", "hid_me")
			sprout_place_shard()
		"V2=abandon":
			c.add_deed("voss", "gave_me_away")
			s.mods["archivists_sated"] = 1
			var ya: Dictionary = Defs.STORY["voss_abandon"]
			for r in ya:
				economy.apply(str(r), float(ya[r]), "Voss-beta's loose notes")
		"A3=gentle":
			c.add_deed("aurelia", "told_me_gently")
			c.memory += int(Defs.STORY["a3_gentle_memory"])
			c.flags["aurelia_knows"] = true
		"A3=crystal":
			c.add_deed("aurelia", "forced_the_truth")
			c.flags["aurelia_knows"] = true
			var yc: Dictionary = Defs.STORY["a3_crystal"]
			for r in yc:
				economy.apply(str(r), float(yc[r]), "Lia's crystal")
		"A3=hide":
			c.add_deed("aurelia", "hid_the_truth")
		"A1=spare":
			c.add_deed("aurelia", "spared_my_expedition")
			c.memory += int(Defs.STORY["a1_spare_memory"])
		"A1=use":
			c.add_deed("aurelia", "used_us_as_bait")
			_gain(Defs.STORY["a1_use"], "The expedition's packs")
			var bq: Array = s.next_wave.get("queue", [])
			var keep: Array = []
			for i in bq.size():
				if (i + 1) % int(Defs.STORY["a1_bait_share"]) != 0:
					keep.append(bq[i])
			if not bq.is_empty():
				s.next_wave["queue"] = keep
		"A2=show":
			c.add_deed("aurelia", "showed_me_the_refinery")
			c.memory += int(Defs.STORY["a2_show_memory"])
			c.flags["aurelia_saw_refinery"] = true
		"A2=hide":
			c.add_deed("aurelia", "hid_the_refinery")
			_gain(Defs.STORY["a2_hide"], "Refinery dust")
		"Z2=ren", "Z2=voss", "Z2=own":
			c.add_deed("ren", "voice_" + option)
			_voice_mods()
		"V3=body":
			c.add_deed("voss", "promised_me_a_body")
			s.mods["voss_recipes"] = 1   # she works for you again in this sprout: runes come a level higher
		"V3=archive":
			c.add_deed("voss", "kept_me_as_record")
			c.minds_archived += 1
			c.memory += int(Defs.STORY["v3_archive_memory"])
		"V3=erase":
			c.add_deed("voss", "erased_me")
			_gain(Defs.STORY["v3_erase"], "Voss-omega's erased interface")
		"CH=voice":
			c.add_deed("nora", "named_us")
			c.flags["chorus_named"] = true
			_chorus_mods()
		"CH=suppress":
			c.add_deed("nora", "silenced_us")
			_chorus_mods()
		"A5=spare":
			c.add_deed("aurelia", "spared_me_at_the_end")
		"A5=kill":
			c.add_deed("aurelia", "ended_me_at_his_side")
		"VA=deal":
			c.add_deed("vael", "made_a_deal")
			_vael_mods()
		"VA=refuse":
			c.add_deed("vael", "turned_me_away")
			_vael_mods()
			_gain(Defs.STORY["vael_refuse"], "Vael's map of the drill shafts")
		"Z3=door":
			c.add_deed("ren", "let_go_of_the_door")
			c.flags["ren_knows"] = true
			c.memory += int(Defs.STORY["z3_door_memory"])
		"Z3=recording":
			c.add_deed("ren", "heard_it_from_voss")
			c.flags["ren_knows"] = true
			_gain(Defs.STORY["z3_recording"], "Voss-omega's recording")
		"Z3=lie":
			c.add_deed("ren", "still_holding_the_door")
		"E3=spare":
			c.add_deed("tessen", "let_me_go")
			c.flags["evidence_ledgers"] = true
			c.flags["tessen_shard"] = true
		"E3=kill":
			c.add_deed("tessen", "ended_me")
			var yt: Dictionary = Defs.STORY["tessen_kill"]
			var kt: Array = yt.keys()
			kt.sort()
			for r in kt:
				economy.apply(str(r), float(yt[r]), "The Collector's exoskeleton")
		"E1=spare":
			c.add_deed("brann", "spared_me")
			c.flags["evidence_photo"] = true
			s.mods["no_seekers"] = 1
			var nq: Array = s.next_wave.get("queue", [])
			for i in range(nq.size() - 1, -1, -1):
				if str(nq[i]["enemy"]) == "enemy.seeker":
					nq.remove_at(i)
		"E1=devour":
			c.add_deed("ren", "absorbed_brann")
			c.minds_digested += 1
			var yb: Dictionary = Defs.STORY["brann_devour"]
			var kb: Array = yb.keys()
			kb.sort()
			for r in kb:
				economy.apply(str(r), float(yb[r]), "Brann's mind")
		"E2=archive":
			c.add_deed("kassian", "kept_my_mind")
			c.minds_archived += 1
			c.flags["evidence_kassian"] = true
		"E2=digest":
			c.add_deed("ren", "absorbed_kassian")
			c.minds_digested += 1
			var y: Dictionary = Defs.STORY["kassian_digest"]
			var keys: Array = y.keys()
			keys.sort()
			for r in keys:
				economy.apply(str(r), float(y[r]), "Kassian's mind")


## The hidden epilogue "The Root" (Bible 15.5): all seven notes, the wall of names, and Voss-omega heard.
func root_epilogue() -> bool:
	return c.flags.has("lullaby") and c.flags.has("find.names") and c.decisions.has("V3")


## The endings the Heart offers now (narrative_rules, same as tools/narrative_check.py).
func endings_open() -> Array:
	return Rules.available_endings(Rules.from_campaign(c))


## Old allies stand with you at the siege (Narrative Bible, Act V), each by an earlier decision.
func _siege_allies() -> void:
	if str(c.decisions.get("IV", "")) == "ally":
		s.mods["ally_ivara"] = 1
	if str(c.decisions.get("E1", "")) == "spare":
		s.mods["ally_brann"] = 1
	if str(c.decisions.get("CH", "")) == "voice":
		s.mods["ally_chorus"] = 1
	if str(c.decisions.get("E2", "")) == "archive":
		s.mods["ally_kassian"] = 1


func allies_count() -> int:
	var n := 0
	for k in ["ally_ivara", "ally_brann", "ally_chorus", "ally_kassian"]:
		n += 1 if int(s.mods.get(k, 0)) > 0 else 0
	return n


func _vael_mods() -> void:
	match str(c.decisions.get("VA", "")):
		"deal":
			s.mods["vael_deal"] = 1
		"refuse":
			s.mods["vael_pilot"] = 1


## The Chorus decision lasts for every later sprout of the Nerve Labyrinth.
func _chorus_mods() -> void:
	match str(c.decisions.get("CH", "")):
		"voice":
			s.mods["chorus_voice"] = 1
		"suppress":
			s.mods["chorus_suppressed"] = 1


func _gain(y: Dictionary, source: String) -> void:
	var ks: Array = y.keys()
	ks.sort()
	for r in ks:
		economy.apply(str(r), float(y[r]), source)


## Sheltering Ivara's people: spores heal your creatures, her Children leave, the Order sends Burners.
func _ally_ivara() -> void:
	s.mods["spore_ally"] = 1
	s.mods["extra_burners"] = int(Defs.STORY["ivara_burners"])
	var q: Array = s.next_wave.get("queue", [])
	for i in range(q.size() - 1, -1, -1):
		if str(Defs.ENEMIES.get(str(q[i]["enemy"]), {}).get("faction", "")) == "faction.spore":
			q.remove_at(i)


## The structures nearest the Core (not the Core), by distance then uid.
func _nearest_structures(n: int) -> Array:
	var hu: int = organs.heart_uid()
	if hu < 0:
		return []
	var hc: Vector2i = organs.cells_of(hu)[0]
	var list: Array = []
	var uids: Array = s.organs.keys()
	uids.sort()
	for uid in uids:
		if uid == hu:
			continue
		var cc: Vector2i = organs.cells_of(uid)[0]
		list.append([Vector2(cc).distance_squared_to(Vector2(hc)), uid])
	list.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for x in list.slice(0, n):
		out.append(int(x[1]))
	return out


func _choice(sc: Dictionary, option: String) -> Dictionary:
	for ch in sc.get("choices", []):
		if str(ch["option"]) == option:
			return ch
	return {}


func _cond(cond: String) -> bool:
	if cond == "":
		return true
	var parts := cond.split("=")
	var key := parts[0]
	var want := parts[1] if parts.size() > 1 else ""
	if key == "biome":
		return str(s.biome_id) == want
	if key == "allies":
		return str(allies_count()) == want
	if key in ["aurelia", "zero", "form", "voss"]:
		var d := Rules.from_campaign(c)
		var st := ""
		match key:
			"aurelia": st = Rules.aurelia_state(d)
			"zero": st = Rules.zero_state(d)
			"form": st = Rules.zero_form(d)
			"voss": st = Rules.voss_state(d)
		return st == want
	if key == "exposed":
		return str(int(Rules.archon_exposed(Rules.from_campaign(c)))) == want
	if key == "H":
		return str(Rules.from_campaign(c)["H"]) == want
	return str(c.decisions.get(key, "")) == want


func _on_fx(kind: String, target, _amount: float) -> void:
	var on := kind
	if kind == "organ_hit" and organs != null and int(target) == organs.heart_uid():
		on = "core_hit"
	for id in Story.WHISPERS:
		var w: Dictionary = Story.WHISPERS[id]
		if str(w["on"]) != on or c.flags.has(id):
			continue
		if w.has("biome") and str(w["biome"]) != str(s.biome_id):
			continue
		if s.tick < int(s.story["next_whisper"]):
			return
		c.flags[id] = true
		s.story["whisper"] = {"id": id, "until": s.tick + int(float(Defs.STORY["whisper_time"]) * 10.0)}
		s.story["next_whisper"] = s.tick + int(float(Defs.STORY["whisper_gap"]) * 10.0)
		return


## Z2: the voice the Abyss took stays with it in every later sprout.
func _voice_mods() -> void:
	match str(c.decisions.get("Z2", "")):
		"ren":
			s.mods["zero_voice_hp"] = int(Defs.STORY["z2_ren_zero_hp"])
		"voss":
			s.mods["voss_voice"] = 1
		"own":
			s.mods["own_voice"] = int(Defs.STORY["z2_own_impulse"])

