extends RefCounted
## Translates measured wave results into short, independent lines for the reward window.

const Reg = preload("res://scripts/ag/core/registry.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")


static func _top(tally: Dictionary) -> Array:
	var keys := tally.keys()
	keys.sort_custom(func(a, b):
		return str(a) < str(b) if is_equal_approx(float(tally[a]), float(tally[b])) else float(tally[a]) > float(tally[b]))
	return keys


static func _name(id: String) -> String:
	if id == "unknown":
		return Loc.t("Unidentified source")
	return Loc.t(str(Reg.get_def(id).get("name", id)))


static func _health(amount: float) -> String:
	if amount > 0.0 and amount < 1.0:
		return "<1"
	return str(roundi(amount))


static func bulwark_line(report: Dictionary) -> String:
	var shield := float(report.get("build_combos", {}).get("bulwark_shield", 0.0))
	return Loc.t("Living Bulwark created %s HP of shields.") % _health(shield) if shield > 0.0 else ""


static func outpost_line(report: Dictionary) -> String:
	var ore := float(report.get("spoils", {}).get("outpost_ore", 0.0))
	return Loc.t("Ore recovered by outposts: +%s.") % _health(ore) if ore > 0.0 else ""


static func lines(report: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if report.is_empty():
		return out
	var hits: Dictionary = report.get("core_hits", {})
	var core_loss := 0.0
	for value in hits.values():
		core_loss += float(value)
	if core_loss <= 0.0:
		out.append(Loc.t("The Core took no damage this wave."))
	else:
		var sources := PackedStringArray()
		for key in _top(hits).slice(0, 2):
			sources.append("%s (%s)" % [_name(str(key)), _health(float(hits[key]))])
		var line := Loc.t("Core damage: %s HP · %s") % [_health(core_loss), ", ".join(sources)]
		if hits.size() > 2:
			line += " " + Loc.t("and others")
		if float(report.get("core_weakness", {}).get("holy", 0.0)) > 0.0:
			line += " · " + Loc.t("Holy damage exploits the Core's weakness.")
		out.append(line)
	var defence: Dictionary = report.get("defence", {})
	var sorted := _top(defence)
	if not sorted.is_empty():
		var lead := str(sorted[0])
		out.append(Loc.t("Leading recorded damage: %s (%s HP).") % [_name(lead), _health(float(defence[lead]))])
	var recipes: Dictionary = report.get("recipes", {})
	var combos := _top(recipes)
	var turrets: Dictionary = report.get("turret_runes", {})
	if not combos.is_empty():
		var recipe := str(combos[0])
		out.append(Loc.t("Fusion in action: %s ×%d.") % [Loc.t(str(Defs.RECIPES.get(recipe, {}).get("name", recipe))), int(recipes[recipe])])
	elif not turrets.is_empty():
		var elements := PackedStringArray()
		for key in _top(turrets):
			elements.append(_name(str(key)))
		out.append(Loc.t("Turret rune effects: %s.") % ", ".join(elements))
	var extra_arcs := int(report.get("build_combos", {}).get("storm_fire", 0))
	if extra_arcs > 0:
		out.append(Loc.t("Fire + Living Arc: %d extra jumps hit.") % extra_arcs)
	var protection := bulwark_line(report)
	if not protection.is_empty():
		out.append(protection)
	var bodies := int(report.get("spoils", {}).get("bodies", 0))
	var loot: Dictionary = report.get("loot_items", {})
	var finds: Array[String] = []
	var salvage := outpost_line(report)
	if not salvage.is_empty():
		finds.append(salvage)
	if bodies > 0:
		finds.append(Loc.t("Bodies for the Soul Cauldron: %d") % bodies)
	var gear: Array = _top(loot)
	if not gear.is_empty():
		var count := 0
		for n in loot.values():
			count += int(n)
		var title := Loc.t(str(Defs.ITEMS.get(gear[0], {}).get("name", gear[0])))
		var extra := "" if count == 1 else " +" + str(count - 1)
		finds.append(Loc.t("Gear in Creatures [U]: %s") % (title + extra))
	if not finds.is_empty():
		out.append("  ·  ".join(finds))
	return out


## The final wound is capped to health remaining; use the measured wave tally, not the last hitter.
static func defeat_line(report: Dictionary) -> String:
	var hits: Dictionary = report.get("core_hits", {})
	var sorted := _top(hits)
	if sorted.is_empty():
		return ""
	var source := str(sorted[0])
	return Loc.t("Most Core damage in the final wave: %s (%s HP).") % [_name(source), _health(float(hits[source]))]


## The advice only refers to a rune actually offered on this reward screen.
static func hint(report: Dictionary, options: Array) -> String:
	if report.is_empty():
		return ""
	var by: Dictionary = report.get("defence", {})
	var tower := float(by.get("organ.bone_turret", 0.0))
	var ally := 0.0
	for key in by:
		if str(key).begins_with("species."):
			ally += float(by[key])
	var took_damage: bool = not (report.get("core_hits", {}) as Dictionary).is_empty()
	var want: Array[String] = []
	if took_damage:
		want = ["rune.ice"]
	elif tower > ally:
		want = ["rune.fire", "rune.ice", "rune.lightning"]
	elif ally > 0.0:
		want = ["rune.might", "rune.haste", "rune.mending"]
	for id in want:
		for option in options:
			if str(option.get("rune", "")) != id:
				continue
			if took_damage:
				return Loc.t("Try %s in a Gate or turret to slow enemies along the route.") % _name(id)
			if tower > ally:
				return Loc.t("Try %s in a turret's free socket to keep that defence working.") % _name(id)
			return Loc.t("Try %s at the Gate to strengthen the creatures it summons.") % _name(id)
	if took_damage:
		return Loc.t("Consider essence: build or summon along the marked route before dawn.")
	return Loc.t("Defence held. Check the next route before spending your reward.")
