extends RefCounted
## State of one sprout (= one run). Stage 02 skeleton: identity, clock, RNG and serialisation.
## Grid, organs, creatures, enemies and scene queue are added in stages 03-10 (TECH_SPEC 3, 5).

const Rng = preload("res://scripts/ag/core/rng_streams.gd")
const Grid = preload("res://scripts/ag/run/grid_state.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")

## Visible event for sound and effects: kind, target (uid or Vector2i), amount.
signal fx(kind: String, target, amount: float)

const SCHEMA := 3
const GEN_VERSION := 5      # bump when the map generator changes; old mid-run saves are then refused

var seed_value: int = 0
var gen_version: int = GEN_VERSION
var biome_id: String = "biome.catacombs"
var tick: int = 0           # fixed 10 Hz simulation ticks
var live_seconds := 0.0      # elapsed live preparation and combat; -1 for older saves
var rng: Rng
var resources := {"resource.biomass": 0.0, "resource.energy": 0.0, "resource.genome": 0.0}
var paused := false
var grid = null             # GridState
var organs := {}            # uid -> organ instance (TECH_SPEC 3 OrganInstance)
var next_uid: int = 1
var network := {}           # Vector2i -> true: cells linked to the Heart (recomputed, not saved)
var lost := false           # the Heart Bud died
var bodies: Array = []      # digestion queue: [{"id": body id, "left": mass}]
var impulses: float = 0.0   # nerve impulses for commands (stage 07)
var grid_version: int = 0  # bumped whenever walkability changes (organs grow / die); not saved
var units := {}             # uid -> creature or invader (creature_system.gd)
var breeding := {}          # gate uid -> queue, seconds of progress, optional aligned payment receipts
var alerts := {}            # organ uid -> seconds left: organ under attack, defenders respond
var zero_dead := false      # Zero fell in this sprout
var starving := false       # energy cannot pay the creatures: they weaken
var starve_frac := 0.0      # share of creature upkeep that is not paid this tick
var stats := {}             # counters for tests and the run summary
var strains := {}           # line id (species.x / organ.x) -> [mutation ids] (genetics_system.gd)
var recipes := {}           # "a+b" -> result found by breeding
var threats: Array = []     # [tick, kind, amount, attacker def, victim line] within the window
var proposals: Array = []   # adaptation offers (evolution_system.gd)
var adapt_cd := {}          # kind -> seconds before another offer
var next_proposal: int = 0
var seals := {}             # cell index -> seconds left (command "Seal passage")
var cmd_cd := {}            # command id -> cooldown seconds
var minds: Array = []       # pending minds: {"id", "def", "cell": [x, y], "left"}
var next_mind: int = 0
var kept_minds: int = 0     # minds archived in this sprout (cost energy upkeep)
var mind_stance := "digest" # what happens to a mind nobody decided about
var runes := {}             # rune instance id -> {"id", "rune", "level", "host": organ uid or -1, "active"}
var next_rune: int = 0
var book := {}              # discovered recipe id -> tick (Rune Book)
var rune_timers := {}       # str(organ uid) -> seconds to the next Summoning
var rebirths: Array = []    # [{"t", "unit": snapshot}]
var trig_budget: int = 64   # rune triggers left this tick (not saved)
var phase := "sandbox"      # sandbox (no waves) | prep | wave | reward | won | lost
var phase_t := 0.0
var wave: int = 0
var next_wave := {}         # {"number", "queue": [{"enemy", "cell": [x, y]}]}
var spawn_queue: Array = []
var wave_report := {}       # bounded tallies for the current/last wave; empty in older saves
var reward := {}            # {"options": [{"rune", "level"}], "essence"}
var combat_log: Array = []  # last deaths and destroyed organs, each with its cause
var ledger := {}            # res -> {source: total change}; explains every change of the stock
var ore_left := {}           # Design 5.2: ore still in each seam cell ("x,y" -> amount; missing = full)
var relics: Array = []        # relic_system.gd: relics held in this sprout (Design 4.4)
var omen := ""                # relic_system.gd: the omen over this sprout, "" none
var tasks: Array = []        # Design 6.7: tasks of the current night and day
var task_day := 0
var task_core_min := 1.0
var items: Array = []        # Design 6.5: loot in the bag (item ids), saved
var branches := {}           # Design 5.13: line -> chosen evolution branch id (this sprout)
var line_kills := {}         # Design 5.13: line -> invaders its creatures killed (this sprout)
var halls_used := {}         # hall_system.gd: shrine halls (room index as text) that already gave their rune
var trap_t := 0.0
var verse_t := 0.0           # root_song.gd: seconds left of the Root's current verse
var root_t := 0.0            # root_song.gd: seconds since the last verse ended
var root_warn := false
var drill_plan := {}         # drill_system.gd: {"cells", "breach"} of the tunnel the drills open next wave
var drill_t := 0.0           # drill_system.gd: seconds since the named Chorus last held an invader
var chorus_t := 0.0         # chorus_system.gd: seconds since the Chorus last seized a structure
var chorus_target := -1     # the structure it reaches for (telegraphed), -1 none
var song_t := 0.0           # resonance_system.gd: seconds since the crystals last sang
var song_warn := false
var vent_t := 0.0           # fire_spread.gd: seconds since the ember vents last flared
var vent_warn := false
var quarantine_plan := []  # quarantine_system.gd: hall indices sealed when the next wave starts
var lockdown_cells := []    # bulkheads the Collector sealed for a while
var lockdown_t := 0.0
var water_plan := []        # water_system.gd: [[x, y]] cells the water takes when the next wave starts
var water_t := 0.0          # seconds since the last pump pulse (Flooded Mines)
var water_warn := false     # the pumps are about to pulse (telegraph)
var spores_plan := []       # spore_system.gd: [[x, y]] cells the spores take when the next wave starts
var roots_plan := {}        # root_system.gd: {"grow": [[x, y]], "wither": [[x, y]], "wave"} for the next wave
var mods := {}              # gifts of the Sleep applied to this sprout: first_rune_level, reward_extra
var expedition := {}       # versioned, absent from ordinary and older runs
var story := {}             # story_system.gd: scene queue, current scene, whisper (decisions live in the campaign)


func _init(seed_in: int = 0, biome: String = "biome.catacombs") -> void:
	seed_value = seed_in
	biome_id = biome
	rng = Rng.new(seed_in)


func time_stopped() -> bool:
	return paused or phase == "reward" or phase == "won" or phase == "lost" \
		or not (story.get("current", {}) as Dictionary).is_empty()


func to_dict() -> Dictionary:
	return {
		"expedition": expedition.duplicate(true), "schema": SCHEMA, "gen_version": gen_version, "seed": str(seed_value), "biome": biome_id,
		"tick": tick, "live_seconds": live_seconds, "rng": rng.to_dict(), "resources": resources.duplicate(),
		"grid": grid.to_dict() if grid else {}, "organs": organs.values(), "next_uid": next_uid, "lost": lost,
		"bodies": bodies.duplicate(true), "impulses": impulses, "ledger": ledger.duplicate(true),
		"units": units.values(), "breeding": _int_keys_to_str(breeding), "zero_dead": zero_dead, "stats": stats.duplicate(true),
		"alerts": _int_keys_to_str(alerts),
		"strains": strains.duplicate(true), "recipes": recipes.duplicate(), "threats": threats.duplicate(true),
		"proposals": proposals.duplicate(true), "adapt_cd": adapt_cd.duplicate(), "next_proposal": next_proposal,
		"seals": _int_keys_to_str(seals), "cmd_cd": cmd_cd.duplicate(), "minds": minds.duplicate(true), "next_mind": next_mind,
		"kept_minds": kept_minds, "mind_stance": mind_stance, "combat_log": combat_log.duplicate(true),
		"runes": runes.values(), "next_rune": next_rune, "book": book.duplicate(), "rune_timers": rune_timers.duplicate(),
		"rebirths": rebirths.duplicate(true),
		"water_warn": water_warn, "vent_warn": vent_warn, "song_warn": song_warn, "root_warn": root_warn,
		"phase": phase, "phase_t": phase_t, "wave": wave, "next_wave": next_wave.duplicate(true),
		"spawn_queue": spawn_queue.duplicate(true), "reward": reward.duplicate(true), "wave_report": wave_report.duplicate(true), "story": story.duplicate(true), "mods": mods.duplicate(true), "roots_plan": roots_plan.duplicate(true), "spores_plan": spores_plan.duplicate(true), "water_plan": water_plan.duplicate(true), "water_t": water_t, "quarantine_plan": quarantine_plan.duplicate(),
		"lockdown_cells": lockdown_cells.duplicate(true), "lockdown_t": lockdown_t, "vent_t": vent_t, "song_t": song_t, "chorus_t": chorus_t, "chorus_target": chorus_target, "drill_plan": drill_plan.duplicate(true), "drill_t": drill_t, "verse_t": verse_t, "root_t": root_t, "halls_used": halls_used.duplicate(), "trap_t": trap_t, "relics": relics.duplicate(), "omen": omen, "ore_left": ore_left.duplicate(), "branches": branches.duplicate(), "items": items.duplicate(), "tasks": tasks.duplicate(true), "task_day": task_day, "task_core_min": task_core_min, "line_kills": line_kills.duplicate(),
	}


## Returns null when the save belongs to another generator version or is malformed.
static func from_dict(d: Dictionary):
	if int(d.get("schema", 0)) != SCHEMA or int(d.get("gen_version", 0)) != GEN_VERSION:
		return null
	var s = load("res://scripts/ag/run/sprout_state.gd").new(int(str(d.get("seed", "0"))), str(d.get("biome", "biome.catacombs")))
	var exp = d.get("expedition", {})
	if exp is Dictionary and int(exp.get("version", 0)) == 1:
		s.expedition = exp.duplicate(true)
	s.tick = int(d.get("tick", 0))
	s.live_seconds = float(d.get("live_seconds", -1.0))
	var r = d.get("rng", {})
	if r is Dictionary:
		s.rng = Rng.from_dict(r)
	var res = d.get("resources", {})
	if res is Dictionary:
		for k in Defs.RESOURCES:
			if res.has(k):
				s.resources[k] = float(res[k])
	var g = d.get("grid", {})
	if g is Dictionary and not (g as Dictionary).is_empty():
		s.grid = Grid.from_dict(g)
		if s.grid == null:
			return null
	var os = d.get("organs", [])
	if os is Array:
		for o in os:
			if o is Dictionary:
				var inst: Dictionary = (o as Dictionary).duplicate(true)
				inst["uid"] = int(inst.get("uid", 0))
				inst["cell"] = [int(inst["cell"][0]), int(inst["cell"][1])]
				for k in ["hp", "max_hp", "recover"]:
					inst[k] = float(inst.get(k, 0.0))
				inst["priority"] = int(inst.get("priority", 1))
				if inst.get("runes", []) is Array:
					var sockets: Array = inst.get("runes", [])
					for i in sockets.size():
						sockets[i] = int(sockets[i])
				s.organs[int(inst["uid"])] = inst
	s.next_uid = int(d.get("next_uid", 1))
	s.lost = bool(d.get("lost", false))
	var bs = d.get("bodies", [])
	if bs is Array:
		for b in bs:
			if b is Dictionary:
				s.bodies.append({"id": str(b.get("id", "")), "left": float(b.get("left", 0.0))})
	s.impulses = float(d.get("impulses", 0.0))
	var us = d.get("units", [])
	if us is Array:
		for u in us:
			if u is Dictionary:
				var inst: Dictionary = (u as Dictionary).duplicate(true)
				inst["uid"] = int(inst["uid"])
				for k in ["target", "level", "xp", "kills", "gate"]:
					if inst.has(k):
						inst[k] = int(inst[k])
				s.units[int(inst["uid"])] = inst
	var br = d.get("breeding", {})
	if br is Dictionary:
		for k in br:
			s.breeding[int(k)] = {"queue": (br[k].get("queue", []) as Array).duplicate(), "progress": float(br[k].get("progress", 0.0))}
			var receipts = br[k].get("paid")
			if receipts is Array and receipts.size() == s.breeding[int(k)].queue.size():
				s.breeding[int(k)].paid = receipts.duplicate(true)
	s.zero_dead = bool(d.get("zero_dead", false))
	var al = d.get("alerts", {})
	if al is Dictionary:
		var ak: Array = al.keys()
		ak.sort_custom(func(a, b): return int(a) < int(b))
		for k in ak:
			s.alerts[int(k)] = float(al[k])
	var sr = d.get("strains", {})
	if sr is Dictionary:
		for k in sr:
			s.strains[str(k)] = (sr[k] as Array).duplicate()
	var rc = d.get("recipes", {})
	if rc is Dictionary:
		s.recipes = rc.duplicate()
	var th = d.get("threats", [])
	if th is Array:
		for t in th:
			s.threats.append([int(t[0]), str(t[1]), float(t[2]), str(t[3]), str(t[4])])
	var pr = d.get("proposals", [])
	if pr is Array:
		for p in pr:
			var q: Dictionary = (p as Dictionary).duplicate(true)
			q["id"] = int(q["id"])
			s.proposals.append(q)
	var ac = d.get("adapt_cd", {})
	if ac is Dictionary:
		for k in ac:
			s.adapt_cd[str(k)] = float(ac[k])
	s.next_proposal = int(d.get("next_proposal", 0))
	var se = d.get("seals", {})
	if se is Dictionary:
		var sk: Array = se.keys()
		sk.sort_custom(func(a, b): return int(a) < int(b))
		for k in sk:
			s.seals[int(k)] = float(se[k])
	var cc = d.get("cmd_cd", {})
	if cc is Dictionary:
		for k in cc:
			s.cmd_cd[str(k)] = float(cc[k])
	var mi = d.get("minds", [])
	if mi is Array:
		for m in mi:
			var q: Dictionary = (m as Dictionary).duplicate(true)
			q["id"] = int(q["id"])
			s.minds.append(q)
	s.next_mind = int(d.get("next_mind", 0))
	s.kept_minds = int(d.get("kept_minds", 0))
	s.mind_stance = str(d.get("mind_stance", "digest"))
	var rs = d.get("runes", [])
	if rs is Array:
		for rune_inst in rs:
			var q: Dictionary = (rune_inst as Dictionary).duplicate(true)
			q["id"] = int(q["id"])
			q["level"] = int(q["level"])
			q["host"] = int(q["host"])
			s.runes[int(q["id"])] = q
	s.next_rune = int(d.get("next_rune", 0))
	var bk = d.get("book", {})
	if bk is Dictionary:
		for k in bk:
			s.book[str(k)] = int(bk[k])
	var rt = d.get("rune_timers", {})
	if rt is Dictionary:
		for k in rt:
			s.rune_timers[str(k)] = float(rt[k])
	var rb = d.get("rebirths", [])
	if rb is Array:
		s.rebirths = (rb as Array).duplicate(true)
	s.phase = str(d.get("phase", "sandbox"))
	s.phase_t = float(d.get("phase_t", 0.0))
	s.wave = int(d.get("wave", 0))
	s.next_wave = (d.get("next_wave", {}) as Dictionary).duplicate(true)
	s.spawn_queue = (d.get("spawn_queue", []) as Array).duplicate(true)
	s.reward = (d.get("reward", {}) as Dictionary).duplicate(true)
	var report = d.get("wave_report", {})
	if report is Dictionary:
		s.wave_report = report.duplicate(true)
	var qp = d.get("quarantine_plan", [])
	if qp is Array:
		for x in qp:
			s.quarantine_plan.append(int(x))
	var lc = d.get("lockdown_cells", [])
	if lc is Array:
		s.lockdown_cells = (lc as Array).duplicate(true)
	s.lockdown_t = float(d.get("lockdown_t", 0.0))
	s.vent_t = float(d.get("vent_t", 0.0))
	s.song_t = float(d.get("song_t", 0.0))
	s.chorus_t = float(d.get("chorus_t", 0.0))
	s.drill_t = float(d.get("drill_t", 0.0))
	s.verse_t = float(d.get("verse_t", 0.0))
	s.trap_t = float(d.get("trap_t", 0.0))
	s.omen = str(d.get("omen", ""))
	s.relics = []
	for rel in d.get("relics", []):
		s.relics.append(str(rel))
	var ol = d.get("ore_left", {})
	if ol is Dictionary:
		s.ore_left = (ol as Dictionary).duplicate()
	var tks = d.get("tasks", [])
	if tks is Array:
		s.tasks = (tks as Array).duplicate(true)
		for tk in s.tasks:
			tk["day"] = int(tk["day"])
			tk["need"] = int(tk["need"])
			tk["base"] = int(tk["base"])
	s.task_day = int(d.get("task_day", 0))
	s.task_core_min = float(d.get("task_core_min", 1.0))
	var its = d.get("items", [])
	if its is Array:
		for it in its:
			s.items.append(str(it))
	var brs = d.get("branches", {})
	if brs is Dictionary:
		s.branches = (brs as Dictionary).duplicate()
	var lk = d.get("line_kills", {})
	if lk is Dictionary:
		for k in lk:
			s.line_kills[str(k)] = int(lk[k])
	var hu = d.get("halls_used", {})
	if hu is Dictionary:
		s.halls_used = (hu as Dictionary).duplicate()
	s.root_t = float(d.get("root_t", 0.0))
	s.water_warn = bool(d.get("water_warn", false))
	s.vent_warn = bool(d.get("vent_warn", false))
	s.song_warn = bool(d.get("song_warn", false))
	s.root_warn = bool(d.get("root_warn", false))
	var dp = d.get("drill_plan", {})
	if dp is Dictionary:
		s.drill_plan = (dp as Dictionary).duplicate(true)
	s.chorus_target = int(d.get("chorus_target", -1))
	var wp = d.get("water_plan", [])
	if wp is Array:
		s.water_plan = (wp as Array).duplicate(true)
	s.water_t = float(d.get("water_t", 0.0))
	var spp = d.get("spores_plan", [])
	if spp is Array:
		s.spores_plan = (spp as Array).duplicate(true)
	var rp = d.get("roots_plan", {})
	if rp is Dictionary:
		s.roots_plan = (rp as Dictionary).duplicate(true)
	var md = d.get("mods", {})
	if md is Dictionary:
		for k in md:
			if str(k) == "rally":
				s.mods["rally"] = bool(md[k])
			else:
				s.mods[str(k)] = (md[k] as Array).duplicate() if md[k] is Array else int(md[k])
	var sto = d.get("story", {})
	if sto is Dictionary and not (sto as Dictionary).is_empty():
		s.story = (sto as Dictionary).duplicate(true)
		for k in ["majors", "next_whisper"]:
			s.story[k] = int(s.story.get(k, 0))
		var cur: Dictionary = s.story.get("current", {})
		if not cur.is_empty():
			cur["i"] = int(cur.get("i", 0))
		var wh: Dictionary = s.story.get("whisper", {})
		if not wh.is_empty():
			wh["until"] = int(wh.get("until", 0))
	var cl = d.get("combat_log", [])
	if cl is Array:
		s.combat_log = (cl as Array).duplicate(true)
	var st = d.get("stats", {})
	if st is Dictionary:
		for k in st:
			s.stats[str(k)] = int(st[k])
	var lg = d.get("ledger", {})
	if lg is Dictionary:
		for res_id in lg:
			s.ledger[str(res_id)] = {}
			for src in lg[res_id]:
				s.ledger[str(res_id)][str(src)] = float(lg[res_id][src])
	return s


## Exact encoding for saves: JSON keeps ~16 digits and would make a loaded fight drift.
func pack() -> String:
	return Marshalls.variant_to_base64(to_dict())


static func unpack(text: String):
	var v = Marshalls.base64_to_variant(text)
	if not v is Dictionary:
		return null
	return load("res://scripts/ag/run/sprout_state.gd").from_dict(v)


static func _int_keys_to_str(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[str(k)] = d[k]
	return out


## Session-safe wave counts. Keys are stable definition ids, never display labels.
func note_wave(group: String, key: String, amount: float) -> void:
	if phase != "wave" or int(wave_report.get("wave", -1)) != wave or amount <= 0.0:
		return
	if not wave_report.has(group):
		wave_report[group] = {}
	var totals: Dictionary = wave_report[group]
	totals[key] = float(totals.get(key, 0.0)) + amount


## Every death and every destroyed organ is logged with what caused it (GDD 9).
func log_death(entry: Dictionary) -> void:
	entry["t"] = tick
	combat_log.append(entry)
	if combat_log.size() > 60:
		combat_log.pop_front()
	count("deaths_logged")


func count(stat: String, n: int = 1) -> void:
	stats[stat] = int(stats.get(stat, 0)) + n


## Stable fingerprint of the serialised state (save/load round-trip and determinism tests).
func state_hash() -> int:
	# Wall time is presentation metadata, not part of deterministic simulation.
	var snapshot := to_dict()
	snapshot.erase("live_seconds")
	# normalised through JSON so 3 and 3.0 hash the same before and after a save
	return hash(JSON.stringify(JSON.parse_string(JSON.stringify(snapshot, "", true, true)), "", true, true))
