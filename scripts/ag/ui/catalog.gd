extends RefCounted
## Design 5.14: the catalog of machines and creatures in the Memory Archive. Every card says what the thing does,
## what it costs, which hall it likes, which nest calls it, and how it opens if the campaign has not opened it yet.

const UI = preload("res://scripts/ui/ui_style.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

const PAPER := Color("ddd5c5")
const HALL_NAMES := {"vein": "hall of veins", "crypt": "crypt", "shrine": "shrine", "trap": "trap hall", "vault": "vault"}
const RES_NAMES := {"resource.biomass": "essence", "resource.genome": "shards", "resource.energy": "mana", "resource.ore": "ore"}
const ROLE_NAMES := {"defender": "Defender", "hunter": "Hunter", "parasite": "Parasite", "support": "Support", "ambusher": "Ambusher"}
const MACHINES := ["organ.stomach", "organ.incubator", "organ.mana_crystal", "organ.nerve_node", "organ.sensor", "organ.regen_tissue",
	"organ.ore_drill", "organ.rune_forge", "organ.hunter_nest", "organ.bone_cradle", "organ.fungal_womb", "organ.gene_chamber",
	"organ.bone_turret", "organ.guard_post", "organ.thorn_wall", "organ.soul_well", "organ.spore_harvester", "organ.alchemy_furnace",
	"organ.sacrifice_altar", "organ.parasite_heart", "organ.symbiont", "organ.void_engine", "organ.fusion_chamber"]


static func cost_text(cost: Dictionary) -> String:
	var parts: Array = []
	for r in cost:
		var a := float(cost[r])
		var num := str(int(a)) if is_equal_approx(a, roundf(a)) else ("%.2f" % a).rstrip("0").replace(".", Loc.t("."))
		parts.append("%s %s" % [num, Loc.t(str(RES_NAMES.get(str(r), r)))])
	return ", ".join(parts)


## How a closed thing opens ("" when it is open in this campaign).
static func open_hint(c, id: String) -> String:
	if c == null or c.is_open(id):
		var d := Reg.get_def(id)
		if d.has("unlock") and c != null and not c.rooted.has(str(d["unlock"])):
			return Loc.t("Opens when a sprout takes root in %s.") % Loc.t(str(Defs.BIOMES[str(d["unlock"])]["name"]))
		return ""
	var rule: Dictionary = Defs.PROGRESSION.get(id, {})
	var parts: Array = []
	if rule.has("sprouts"):
		parts.append(Loc.t("after %d sprouts") % int(rule["sprouts"]))
	if rule.has("rooted"):
		parts.append(Loc.t("when a sprout takes root in %s") % Loc.t(str(Defs.BIOMES[str(rule["rooted"])]["name"])))
	return Loc.t("Not opened yet. Opens %s.") % (" " + Loc.t("or") + " ").join(parts)


static func _card(id: String, lines: Array, hint: String, w: int) -> PanelContainer:
	var d := Reg.get_def(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.box(Color(0.06, 0.05, 0.09, 0.92), Color(0.3, 0.27, 0.38), 0, 8))
	card.custom_minimum_size = Vector2(w, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var ic := TextureRect.new()
	ic.texture = Kit.face(id)
	ic.custom_minimum_size = Vector2(48, 40)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if hint != "":
		ic.modulate = Color(0.05, 0.05, 0.08)   # a silhouette until it opens
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	col.add_child(UI.label(Loc.t(str(d["name"])), 14, UI.GOLD if hint == "" else UI.MUTED))
	var body := UI.label(Loc.t(str(d["desc"])), 12, PAPER if hint == "" else UI.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(w - 80, 0)
	col.add_child(body)
	for l in lines:
		var ll := UI.label(str(l), 11, Color(0.75, 0.72, 0.85))
		ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ll.custom_minimum_size = Vector2(w - 80, 0)
		col.add_child(ll)
	if hint != "":
		var hl := UI.label(hint, 11, Color(1.0, 0.75, 0.55))
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size = Vector2(w - 80, 0)
		col.add_child(hl)
	return card


static func machines(c, w: int = 340) -> Array:
	var out: Array = []
	for id in MACHINES:
		var d := Reg.get_def(id)
		var lines: Array = [Loc.t("Costs %s") % cost_text(d.get("cost", {}))]
		var up: Dictionary = d.get("upkeep", {})
		if not up.is_empty():
			lines[0] += " · " + Loc.t("upkeep %s a second") % cost_text(up)
		var aff: Dictionary = Defs.HALL_AFFINITY.get(id, {})
		for hk in aff:
			lines.append(Loc.t("Better in a %s: +%d%%") % [Loc.t(str(HALL_NAMES.get(str(hk), hk))), int(round((float(aff[hk]) - 1.0) * 100.0))])
		if d.has("nest"):
			var names: Array = []
			for sid in d["nest"]:
				names.append(Loc.t(str(Reg.get_def(str(sid))["name"])))
			lines.append(Loc.t("Calls: %s") % ", ".join(names))
		if int(d.get("rune_slots", 0)) > 0:   # Design 6.6
			var sk := str(d.get("socket", "war" if bool(d.get("summoner", false)) else "guard"))
			lines.append(Loc.t("Rune sockets: %d · for %s") % [int(d["rune_slots"]), Loc.t(str(Defs.SOCKET_NAMES[sk]))])
		if (d["footprint"] as Array).size() > 1:
			lines.append(Loc.t("Size: %d cells") % (d["footprint"] as Array).size())
		out.append(_card(id, lines, open_hint(c, id), w))
	return out


static func creatures(c, w: int = 340) -> Array:
	var out: Array = []
	var ids: Array = []
	for sid in Defs.SPECIES:
		if str(sid) != "species.zero":
			ids.append(str(sid))
	for sid in ids:
		var d := Reg.get_def(sid)
		var st: Dictionary = d.get("stats", {})
		var lines: Array = []
		var role := str(d.get("role", ""))
		if role != "":
			lines.append(Loc.t(str(ROLE_NAMES.get(role, role))))
		lines.append(Loc.t("Health %d · attack %d · armour %d · speed %.1f") % [int(st.get("hp", 0)), int(st.get("atk", 0)), int(st.get("armor", 0)), float(st.get("speed", 1.0))])
		var home := str(d.get("home", "organ.incubator"))
		lines.append(Loc.t("Called by: %s") % Loc.t(str(Reg.get_def(home)["name"])))
		lines.append(Loc.t("Costs %s") % cost_text(d.get("breed", {}).get("cost", {})))
		out.append(_card(sid, lines, open_hint(c, sid), w))
	return out
