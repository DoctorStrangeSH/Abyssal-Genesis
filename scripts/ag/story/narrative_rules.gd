extends RefCounted
## Relationship states and endings (TECH_SPEC NARR-02, NARR-04). One to one with tools/narrative_check.py:
## tests/ag/unit/test_story.gd enumerates every combination and compares the totals with the script's output.
## `d` is a full decision set (A1..E3 plus tendencies ZF and H). Use `from_campaign()` for a real campaign.

const Defs = preload("res://scripts/ag/data/defs.gd")

## Options per key, same order as the script. Undecided keys default to the first... except where noted in DEFAULTS.
const KEYS := {
	"A1": ["spare", "use"], "A2": ["show", "hide"], "A3": ["gentle", "crystal", "hide"], "A5": ["spare", "kill"],
	"Z1": ["let_speak", "silence"], "Z2": ["ren", "voss", "own"], "Z3": ["door", "recording", "lie"],
	"ZF": ["starved", "balanced", "gorged"],
	"V1": ["accept", "refuse"], "V2": ["protect", "abandon"], "V3": ["body", "archive", "erase"],
	"E1": ["spare", "devour"], "E2": ["archive", "digest"], "E3": ["spare", "kill"],
	"H": ["low", "mid", "high"],
}

## Value assumed for a decision that has not been made yet (neutral for display only).
const DEFAULTS := {"A1": "spare", "A2": "show", "A3": "gentle", "A5": "spare", "Z1": "let_speak", "Z2": "own", "Z3": "door",
	"V1": "refuse", "V2": "protect", "V3": "archive", "E1": "devour", "E2": "digest", "E3": "kill"}

const ENDINGS := ["perfect_organism", "last_humanity", "eternal_cycle", "original_sin", "second_heart", "lullaby"]


static func aurelia_state(d: Dictionary) -> String:
	var state := ""
	if d["A3"] == "hide" or (d["A1"] == "use" and d["A2"] == "hide"):
		state = "archon_daughter"
	elif d["A3"] == "gentle":
		state = "ally"
	else:
		state = "estranged"
	if state == "archon_daughter" and d["A5"] == "kill":
		state = "dead"
	return state


static func zero_state(d: Dictionary) -> String:
	if d["Z3"] == "recording" and d["Z1"] == "silence":
		return "rival"
	if d["ZF"] == "starved" and d["Z2"] != "ren":
		return "rival"
	if d["Z3"] == "door" and d["ZF"] != "starved" and (d["Z1"] == "let_speak" or d["Z2"] == "ren"):
		return "brother"
	return "stranger"


static func zero_form(d: Dictionary) -> String:
	if d["ZF"] == "gorged":
		return "devourer"
	if d["ZF"] == "balanced" and d["H"] != "low":
		return "shepherd"
	if d["Z2"] == "ren":
		return "echo"
	return "vessel"


static func voss_state(d: Dictionary) -> String:
	if d["V3"] == "erase":
		return "erased"
	if d["V3"] == "body" and d["V1"] == "accept":
		return "claimant"
	return "keeper"


static func archon_exposed(d: Dictionary) -> bool:
	var evidence := int(d["E1"] == "spare") + int(d["E2"] == "archive") + int(d["E3"] == "spare")
	return evidence >= 2


static func available_endings(d: Dictionary) -> Array:
	var a := aurelia_state(d)
	var z := zero_state(d)
	var f := zero_form(d)
	var out: Array = ["perfect_organism", "last_humanity"]
	if a == "ally" and archon_exposed(d) and z != "rival":
		out.append("eternal_cycle")
	if voss_state(d) == "claimant":
		out.append("original_sin")
	if z == "brother" and f == "shepherd":
		out.append("second_heart")
	if a != "dead":
		out.append("lullaby")
	return out


## Tendencies from campaign counters (Narrative Bible 14 rule 3); thresholds in Defs.STORY.
static func tendencies(c) -> Dictionary:
	var total := float(c.minds_digested + c.minds_archived + c.minds_to_zero)
	var t: Dictionary = Defs.STORY["tendency"]
	if total <= 0.0:
		return {"H": "mid", "ZF": "balanced"}
	var h := float(c.minds_archived) / total
	var zf := float(c.minds_to_zero) / total
	var hs := "low" if h < float(t["h_mid"]) else ("mid" if h < float(t["h_high"]) else "high")
	var zs := "starved" if zf < float(t["zf_balanced"]) else ("balanced" if zf < float(t["zf_gorged"]) else "gorged")
	return {"H": hs, "ZF": zs}


## A full decision set for a campaign: made decisions, defaults for the rest, tendencies from counters.
static func from_campaign(c) -> Dictionary:
	var d := DEFAULTS.duplicate()
	for k in c.decisions:
		if KEYS.has(k):
			d[k] = str(c.decisions[k])
	d.merge(tendencies(c), true)
	return d


## Menu / title stage (NARR-08).
static func menu_stage(c) -> String:
	if c.decisions.has("END"):
		return "finale"
	if c.act <= 0:
		return "prologue"
	if c.act >= 5:
		return "act5"
	if c.act >= 4:
		return "act4"
	if c.act >= 3:
		return "act3"
	if c.act >= 2:
		return "act2"
	return "act1"
