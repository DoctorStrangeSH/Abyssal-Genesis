extends RefCounted
## Text of the Memory Archive (NARR-05/06, basic): decisions made and what the characters remember.
## Shared by the run ([M]) and the menu.

const Story = preload("res://scripts/ag/data/story.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


static func build(c) -> String:
	var lines: Array = []
	lines.append(Loc.t("Sprouts: %d · taken root: %d") % [c.sprouts, c.sprouts_rooted])
	lines.append(Loc.t("Minds kept: %d · absorbed: %d · given to Ren: %d") % [c.minds_archived, c.minds_digested, c.minds_to_zero])
	lines.append("")
	lines.append(Loc.t("Decisions"))
	var any := false
	for key in Defs.DECISIONS:
		var k := str(key).trim_prefix("decision.")
		if not c.decisions.has(k):
			continue
		any = true
		var label := str(c.decisions[k])
		for id in Story.SCENES:
			if str(Story.SCENES[id].get("decision", "")) != k:
				continue
			for ch in Story.SCENES[id].get("choices", []):
				if str(ch["option"]) == str(c.decisions[k]):
					label = Loc.t(str(ch["label"]))
		lines.append("  %s: %s" % [Loc.t(str(Defs.DECISIONS[key]["name"])), label])
	if not any:
		lines.append("  " + Loc.t("None yet."))
	var finds: Array = []
	for fid in Story.FINDS:
		if c.flags.has(fid):
			finds.append(Loc.t(str(Story.FINDS[fid]["name"])))
	if not finds.is_empty():
		lines.append("")
		lines.append(Loc.t("Finds"))
		for f in finds:
			lines.append("  · " + f)
	var echoes: Array = []
	for id in Defs.ECHO["memories"].values():
		if c.flags.has(str(id)):
			echoes.append("  · " + Loc.t(str(Defs.ECHO["memory_titles"][str(id)])))
	if not echoes.is_empty():
		lines.append("")
		lines.append(Loc.t("Echo memories"))
		lines.append_array(echoes)
	lines.append("")
	lines.append(Loc.t("What they remember about you"))
	any = false
	for ch_id in Story.CHARACTERS:
		var deeds: Array = c.last_deeds(ch_id, 3)
		if deeds.is_empty():
			continue
		any = true
		lines.append("  " + Loc.t(str(Story.CHARACTERS[ch_id]["name"])))
		for dd in deeds:
			lines.append("    · " + Loc.t(str(Story.DEEDS.get(str(dd["deed"]), {"text": str(dd["deed"])})["text"])))
	if not any:
		lines.append("  " + Loc.t("No one remembers anything yet."))
	return "\n".join(lines)


## Up to two "while you slept" lines for the result; decision lines once per campaign (marks them seen).
static func sleep_lines(c, won: bool) -> Array:
	var out: Array = []
	for id in Story.SLEEP_LINES:
		var on := str(Story.SLEEP_LINES[id]["on"])
		if on == ("won" if won else "lost"):
			out.append(Loc.t(str(Story.SLEEP_LINES[id]["text"])))
	for id in Story.SLEEP_LINES:
		var on := str(Story.SLEEP_LINES[id]["on"])
		if not on.contains("=") or c.flags.has("slept." + id):
			continue
		var kv := on.split("=")
		if str(c.decisions.get(kv[0], "")) == kv[1]:
			c.flags["slept." + id] = true
			out.append(Loc.t(str(Story.SLEEP_LINES[id]["text"])))
			break
	return out
