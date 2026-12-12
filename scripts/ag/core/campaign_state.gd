extends RefCounted
## Campaign data that survives sprouts (TECH_SPEC NARR-01, 5). Separate from Fallen Below's Meta.

const Reg = preload("res://scripts/ag/core/registry.gd")
const ProgressDefs = preload("res://scripts/ag/data/defs.gd")

const SCHEMA := 3

# --- Memory Archive (GDD 12)
var loadout := []           # Design 5.5: machines chosen for the next sprouts (ids from Defs.LOADOUT.pool)
var unlocked := []          # ids of species / organs / mutations / biomes opened for future sprouts
var recipes := {}           # recipe id -> result id (breeding results already discovered)
var memories := {}          # memory id -> {"version": int, "chosen": String}

# --- StoryState (NARR-01)
var act: int = 0            # 0 = prologue ... 5
var rooted := []            # rooted biome ids
var decisions := {}         # "Z1" -> "let_speak" (key without the "decision." prefix, as in narrative_check.py)
var flags := {}
var deeds := {}             # character id -> [{"deed": id, "act": int, "sprout": int}] (NARR-05)
var names_found := []       # the Twelve
var notes_found: int = 0    # seven notes of the lullaby
var endings_seen := []
var canon_ending: String = ""
var echo_depth_max: int = 0

# --- tendencies (Narrative Bible 14, rule 3)
var minds_digested: int = 0
var minds_archived: int = 0
var minds_to_zero: int = 0

# --- the Sleep (stage 11)
const Chime = preload("res://scripts/ag/systems/second_chime.gd")
var last_fallen := {}
var memory: int = 0         # earned by sprouts, spent on gifts
var gifts := {}             # gift id -> level
var line_kills := {}        # Design 6.9: species id -> kills by that line across the campaign
var expedition_receipts := {} # settled Rift run ids; save atomically with the awarded totals
var bestiary := {}          # Design 6.9: species id -> rank bought (1..3)

# --- stats
var sprouts: int = 0
var sprouts_rooted: int = 0
var veteran := false        # had a Fallen Below save (migration v2 -> v3)


## Writes a decision once. Returns false if it was already made or the option is unknown.
func decide(decision_key: String, option: String) -> bool:
	if decisions.has(decision_key):
		return false
	var def := Reg.get_def("decision." + decision_key)
	if not def.is_empty() and not (def.get("options", []) as Array).has(option):
		return false
	decisions[decision_key] = option
	return true


func add_deed(character_id: String, deed_id: String) -> void:
	if not deeds.has(character_id):
		deeds[character_id] = []
	(deeds[character_id] as Array).append({"deed": deed_id, "act": act, "sprout": sprouts})


func last_deeds(character_id: String, n: int = 3) -> Array:
	var all: Array = deeds.get(character_id, [])
	return all.slice(maxi(0, all.size() - n))


## Design 4.2: is a structure or creature open in this campaign? Old campaigns (no "gated" flag) have everything.
func is_open(id: String) -> bool:
	if not flags.has("gated"):
		return true
	var rule: Dictionary = load("res://scripts/ag/data/defs.gd").PROGRESSION.get(id, {})
	if rule.is_empty():
		return true
	if unlocked.has(id):
		return true   # bought in the Grimoire
	if rule.has("sprouts") and sprouts_rooted >= int(rule["sprouts"]):   # Design 6.1: only won runs open things
		return true
	return rule.has("rooted") and rooted.has(str(rule["rooted"]))


## Ids that are still closed (structures and creatures from Defs.PROGRESSION).
func closed_ids() -> Array:
	var out: Array = []
	for id in load("res://scripts/ag/data/defs.gd").PROGRESSION:
		if not is_open(str(id)):
			out.append(str(id))
	out.sort()
	return out


## Design 4.5: the Grimoire.
func grimoire_state(entry: String) -> String:
	var g: Dictionary = load("res://scripts/ag/data/defs.gd").GRIMOIRE[entry]
	if unlocked.has(entry):
		return "bought"
	var all_open := true
	for id in g["opens"]:
		if str(id).begins_with("relic.") or not is_open(str(id)):
			all_open = false
	if all_open:
		return "open"   # already opened by playing
	return "can" if memory >= int(g["cost"]) else "poor"


func buy_grimoire(entry: String) -> bool:
	if grimoire_state(entry) != "can":
		return false
	var g: Dictionary = load("res://scripts/ag/data/defs.gd").GRIMOIRE[entry]
	memory -= int(g["cost"])
	unlock(entry)
	for id in g["opens"]:
		unlock(str(id))
	return true


## Relics that can turn up in sprouts: all, except Grimoire relics not yet bought in a gated campaign.
func relic_pool() -> Array:
	var Defs = load("res://scripts/ag/data/defs.gd")
	var held_back := {}
	if flags.has("gated"):
		for e in Defs.GRIMOIRE:
			for id in Defs.GRIMOIRE[e]["opens"]:
				if str(id).begins_with("relic.") and not unlocked.has(str(id)):
					held_back[str(id)] = true
	var out: Array = []
	for id in Defs.RELICS:
		if not held_back.has(str(id)):
			out.append(str(id))
	out.sort()
	return out


func unlock(id: String) -> void:
	if not unlocked.has(id):
		unlocked.append(id)


## Design 5.5: machines that may join a sprout's set (open in this campaign, in the pool).
func loadout_choices() -> Array:
	var Defs = load("res://scripts/ag/data/defs.gd")
	var out: Array = []
	if not flags.has("gated"):
		return out   # old campaigns keep every machine at hand
	for id in Defs.LOADOUT["pool"]:
		if is_open(str(id)):
			out.append(str(id))
	return out


func loadout_slots() -> int:
	return int(load("res://scripts/ag/data/defs.gd").LOADOUT["slots"]) + gift_level("sleep.wide_set")


## The set the next sprout takes: the chosen machines that are open, filled up from the pool order.
func active_loadout() -> Array:
	var choices := loadout_choices()
	var out: Array = []
	for id in loadout:
		if choices.has(str(id)) and not out.has(str(id)) and out.size() < loadout_slots():
			out.append(str(id))
	for id in choices:
		if out.size() >= loadout_slots():
			break
		if not out.has(id):
			out.append(id)
	return out


func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA, "unlocked": unlocked, "recipes": recipes, "memories": memories,
		"act": act, "rooted": rooted, "decisions": decisions, "flags": flags, "deeds": deeds,
		"names_found": names_found, "notes_found": notes_found, "endings_seen": endings_seen,
		"canon_ending": canon_ending, "echo_depth_max": echo_depth_max,
		"minds": {"digested": minds_digested, "archived": minds_archived, "zero": minds_to_zero},
		"sprouts": sprouts, "sprouts_rooted": sprouts_rooted, "veteran": veteran,
		"last_fallen": last_fallen.duplicate(true), "memory": memory, "expedition_receipts": expedition_receipts, "gifts": gifts, "loadout": loadout, "line_kills": line_kills, "bestiary": bestiary,
	}


static func from_dict(d: Dictionary):
	var c = load("res://scripts/ag/core/campaign_state.gd").new()
	c.unlocked = _ids(d.get("unlocked", []), true)
	c.recipes = _dict(d.get("recipes", {}))
	c.memories = _dict(d.get("memories", {}))
	c.act = clampi(int(d.get("act", 0)), 0, 5)
	c.rooted = _ids(d.get("rooted", []))
	c.decisions = _dict(d.get("decisions", {}))
	c.flags = _dict(d.get("flags", {}))
	c.deeds = _dict(d.get("deeds", {}))
	c.names_found = _strings(d.get("names_found", []))
	c.notes_found = clampi(int(d.get("notes_found", 0)), 0, 7)
	c.endings_seen = _strings(d.get("endings_seen", []))
	c.canon_ending = str(d.get("canon_ending", ""))
	if c.flags.has("ending") and c.endings_seen.is_empty():   # campaigns that ended before the Book of Outcomes
		c.endings_seen.append(str(c.flags["ending"]))
		c.canon_ending = str(c.flags["ending"])
	c.echo_depth_max = clampi(int(d.get("echo_depth_max", 0)), 0, 10)
	var m = d.get("minds", {})
	if m is Dictionary:
		c.minds_digested = int(m.get("digested", 0))
		c.minds_archived = int(m.get("archived", 0))
		c.minds_to_zero = int(m.get("zero", 0))
	c.sprouts = int(d.get("sprouts", 0))
	c.sprouts_rooted = int(d.get("sprouts_rooted", 0))
	c.veteran = bool(d.get("veteran", false))
	c.last_fallen = Chime.clean(d.get("last_fallen", {}))
	c.memory = maxi(0, int(d.get("memory", 0)))
	c.expedition_receipts = _dict(d.get("expedition_receipts", {}))
	c.loadout = _strings(d.get("loadout", []))
	for key in ["line_kills", "bestiary"]:
		var bd = d.get(key, {})
		if bd is Dictionary:
			for k in bd:
				if Reg.has(Reg.resolve(str(k))):
					(c.get(key) as Dictionary)[Reg.resolve(str(k))] = int(bd[k])
	var g = d.get("gifts", {})
	if g is Dictionary:
		for k in g:
			c.gifts[str(k)] = int(g[k])
	return c


func gift_level(id: String) -> int:
	return int(gifts.get(id, 0))


## {"ok", "reason"}
func can_buy_gift(id: String) -> Dictionary:
	var all: Dictionary = load("res://scripts/ag/data/defs.gd").SLEEP["gifts"]
	if not all.has(id):
		return {"ok": false, "reason": "Unknown gift."}
	var g: Dictionary = all[id]
	if gift_level(id) >= int(g["max"]):
		return {"ok": false, "reason": "Already at its fullest."}
	if memory < gift_cost(id):
		return {"ok": false, "reason": "Not enough memory."}
	return {"ok": true, "reason": ""}


## Memory the next level of a gift costs (each level costs "step" more).
func gift_cost(id: String) -> int:
	var all: Dictionary = load("res://scripts/ag/data/defs.gd").SLEEP["gifts"]
	if not all.has(id):
		return 0
	return int(all[id]["cost"]) + int(all[id].get("step", 0)) * gift_level(id)


func buy_gift(id: String) -> bool:
	if not can_buy_gift(id)["ok"]:
		return false
	memory -= gift_cost(id)
	gifts[id] = gift_level(id) + 1
	return true


func rank_of(species: String) -> int:
	return int(bestiary.get(species, 0))


## Design 6.9: {"ok", "reason", "arg"} for the next Bestiary rank of a line.
func can_rank(species: String) -> Dictionary:
	var ranks: Array = load("res://scripts/ag/data/defs.gd").BESTIARY["ranks"]
	var r := rank_of(species)
	if r >= ranks.size():
		return {"ok": false, "reason": "The line is fully awakened."}
	var nx: Dictionary = ranks[r]
	if int(line_kills.get(species, 0)) < int(nx["kills"]):
		return {"ok": false, "reason": "The line needs %d kills.", "arg": int(nx["kills"])}
	if memory < int(nx["cost"]):
		return {"ok": false, "reason": "Not enough memory."}
	return {"ok": true, "reason": ""}


func buy_rank(species: String) -> bool:
	if not can_rank(species)["ok"]:
		return false
	var ranks: Array = load("res://scripts/ag/data/defs.gd").BESTIARY["ranks"]
	memory -= int(ranks[rank_of(species)]["cost"])
	bestiary[species] = rank_of(species) + 1
	return true


## Known ids only (renamed ids are resolved, removed ones are dropped).
static func _ids(v, include_grimoire := false) -> Array:
	var out: Array = []
	if v is Array:
		for x in v:
			var id := Reg.resolve(str(x))
			# Grimoire purchase receipts and rare relics live outside the general registry.
			var campaign_unlock := include_grimoire and (ProgressDefs.GRIMOIRE.has(id) or ProgressDefs.RELICS.has(id))
			if (campaign_unlock or Reg.has(id)) and not out.has(id):
				out.append(id)
	return out


static func _strings(v) -> Array:
	var out: Array = []
	if v is Array:
		for x in v:
			if not out.has(str(x)):
				out.append(str(x))
	return out


static func _dict(v) -> Dictionary:
	return v if v is Dictionary else {}
