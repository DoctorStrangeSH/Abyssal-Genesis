extends RefCounted
## Compare the actual manifest with known hazards. No new landing map or fight is simulated.
const Expedition = preload("res://scripts/ag/run/expedition.gd")


static func profile(sp, hall: int, cargo: String) -> Dictionary:
	var manifest := Expedition.manifest(sp, hall, cargo)
	if manifest.is_empty():
		return {}
	var people: Array = manifest["units"]
	var immune := 0
	var resistant := 0
	var quench_skill := false
	var frost_skill := false
	for person in people:
		var u: Dictionary = sp.state.units[int(person["uid"])]
		var resist := float(u.get("resist", {}).get("fire", 0.0))
		var weakness := float(u.get("weak", {}).get("fire", 0.0))
		# Ground damage bypasses attack resistances. Do not treat a cloak as floor immunity.
		if sp.fire.fireproof(u):
			immune += 1
		if resist > weakness:
			resistant += 1
		var skill: Dictionary = sp.creatures.skill_of(u)
		quench_skill = quench_skill or skill.get("kind") == "sal_quench"
		frost_skill = frost_skill or skill.get("kind") == "frost_lock"
	var exposed := 0
	var ice_set := false
	var ice_spare := false
	var structures: Array = [manifest["core"]] + manifest["organs"]
	for building in structures:
		for rune in building["runes"]:
			exposed += 1
			ice_set = ice_set or rune["rune"] == "rune.ice"
	for rune in manifest["runes"]:
		ice_spare = ice_spare or rune["rune"] == "rune.ice"
	return {"travellers": people.size(), "immune": immune, "resistant": resistant, "quench_skill": quench_skill, "frost_skill": frost_skill,
		"exposed": exposed, "spares": (manifest["runes"] as Array).size(), "ice_set": ice_set, "ice_spare": ice_spare}


static func advice(data: Dictionary, biome: String) -> Dictionary:
	if data.is_empty():
		return {}
	if biome == "biome.labs":
		if int(data["exposed"]) == 0:
			return {"headline": Loc.t("No installed runes at risk"), "text": Loc.t("No socketed runes for the Collector to steal on arrival."), "warn": false}
		return {"headline": Loc.t("Runes at risk: %d") % data["exposed"], "text": Loc.t("Collector can steal %d installed runes. %d in your bag are safe.") % [data["exposed"], data["spares"]], "warn": true}
	if biome == "biome.ash":
		var lines := PackedStringArray()
		var count := int(data["travellers"])
		var immune := int(data["immune"])
		var exposed := count - immune
		if count == 0:
			lines.append(Loc.t("No surviving fighters to bring."))
		elif exposed == 0:
			lines.append(Loc.t("Burning floor will not harm your fighters."))
		elif count == 1:
			lines.append(Loc.t("Burning floor harms your only fighter."))
		elif exposed == count:
			lines.append(Loc.t("Burning floor harms the entire squad."))
		else:
			lines.append(Loc.t("Burning floor harms %d of your %d fighters.") % [exposed, count])
		var resistant := int(data["resistant"])
		if resistant > 0:
			if count == 1:
				lines.append(Loc.t("Your fighter takes less damage from fire attacks."))
			else:
				lines.append(Loc.t("Fire attacks deal less damage to %d of %d fighters.") % [resistant, count])
		if bool(data["ice_set"]):
			lines.append(Loc.t("Your socketed Ice rune can quench nearby flames."))
		elif bool(data["ice_spare"]):
			lines.append(Loc.t("Socket your spare Ice rune to quench flames."))
		elif bool(data["quench_skill"]):
			lines.append(Loc.t("Kiln Crest can quench one nearby tile at a time."))
		elif bool(data["frost_skill"]):
			lines.append(Loc.t("Frost Lock slows the Colossus but cannot quench the floor."))
		else:
			lines.append(Loc.t("Put out burning tiles manually. This costs mana."))
		var headline := Loc.t("No surviving fighters") if count == 0 else Loc.t("Squad is safe from burning floor")
		if exposed > 0:
			headline = Loc.t("Burning floor harms the squad") if exposed == count else Loc.t("Burning floor harms %d fighters") % exposed
		return {"headline": headline, "text": "\n".join(lines), "warn": count == 0 or immune < count or not bool(data["ice_set"])}
	return {}
