extends Control
## Stock at a glance. Exact capacity and a rate breakdown stay on hover.
## Reads the economy only. `bar.economy = sp.economy` after the sprout starts.

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

const SLOTS := ["resource.biomass", "resource.energy", "resource.genome", "resource.ore", "impulse"]
const SLOT_W := 92.0
const INSET := 3.0
const FILL := [Color("ad93df"), Color("62bed1"), Color("deb879"), Color("cc8b65"), Color("a4d4c7")]
const RESOURCE_ART := preload("res://art/ag/ui/command_resources.png")
const ICON_SIDE := 20
const SLOT_LABELS := ["Essence", "Mana", "Shards", "Ore", "Impulses"]
const FORECAST_SECONDS := 10.0

var economy
var tip: CanvasLayer
var labels := {}
var icons: Control
var fractions := PackedFloat32Array()
var shortages := 0


func _ready() -> void:
	size = Vector2(SLOT_W * SLOTS.size() + INSET * 2.0, 36.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fractions.resize(SLOTS.size())
	tip = UI.hover_tip(self)
	var ledger := Panel.new()
	ledger.size = size
	ledger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger.add_theme_stylebox_override("panel", Kit.hud_frame(0))
	add_child(ledger)
	for i in SLOTS.size():
		var id: String = SLOTS[i]
		var tile := Control.new()
		tile.position = Vector2(INSET + i * SLOT_W, 0)
		tile.size = Vector2(SLOT_W, 36)
		tile.name = "Resource_" + id.get_file().replace(".", "_")
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(tile)
		var title := UI.label(Loc.t(SLOT_LABELS[i]), 11, Color("bfb4a6"))
		title.position = Vector2(29, 1)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size.x = SLOT_W - 35
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(title)
		var value := UI.label("", 17, Color("fff0d2"))
		value.position = Vector2(29, 12)
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.size.x = SLOT_W - 35
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(value)
		labels[id] = value
		tip.bind(tile, _tooltip.bind(id))
	icons = Control.new()
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.draw.connect(_draw_icons)
	add_child(icons)


func _process(_delta: float) -> void:
	if economy == null or economy.s == null:
		return
	for i in SLOTS.size():
		var id: String = SLOTS[i]
		var amount: float = float(economy.s.impulses) if id == "impulse" else float(economy.amount(id))
		var limit: float = float(economy.impulse_cap()) if id == "impulse" else float(economy.cap(id))
		var label: Label = labels[id]
		label.text = str(floori(amount))
		fractions[i] = clampf(amount / maxf(1.0, limit), 0.0, 1.0)
	shortages = 0
	for uid in economy.s.organs:
		if str(economy.s.organs[uid]["state"]) == "asleep":
			shortages += 1
	var mana: Label = labels["resource.energy"]
	mana.add_theme_color_override("font_color", Color("ffc59f") if shortages > 0 else Color("fff0d2"))
	icons.queue_redraw()


func _tooltip(id: String) -> String:
	if economy == null:
		return ""
	var is_impulse := id == "impulse"
	var amount: float = float(economy.s.impulses) if is_impulse else economy.amount(id)
	var limit: float = economy.impulse_cap() if is_impulse else economy.cap(id)
	var stock := Loc.t("Stock: %d / %d") % [floori(amount), int(limit)]
	if is_impulse:
		var ir: float = economy.impulse_rate() * FORECAST_SECONDS
		return Loc.t("Magic impulses") + " · " + stock + "\n" + Loc.t("Spent on commands to creatures. Resonance Towers produce them and raise the limit.") + "\n" + (Loc.t("Next %d game seconds:") % int(FORECAST_SECONDS)) + " +%.1f" % ir
	var d := Reg.get_def(id)
	var f: Dictionary = economy.forecast(FORECAST_SECONDS)
	var lines: Array = [Loc.t(str(d["name"])) + " · " + stock, Loc.t(str(d["desc"])), "", Loc.t("Next %d game seconds:") % int(FORECAST_SECONDS)]
	if id == "resource.energy" and shortages > 0:
		lines.append(Loc.t("Structures dormant: %d — not enough mana") % shortages)
	var src: Dictionary = f[id]["lines"]
	var keys: Array = src.keys()
	keys.sort_custom(func(a, b): return float(src[a]) > float(src[b]))
	for k in keys:
		lines.append("  %s%.1f  %s" % ["+" if float(src[k]) >= 0.0 else "", float(src[k]), Loc.t(str(k))])
	if keys.is_empty():
		lines.append("  " + Loc.t("No change"))
	var net: float = f[id]["net"]
	lines.append(Loc.t("Total: %s") % ("%s%.1f" % ["+" if net >= 0.0 else "", net]))
	if economy.amount(id) >= economy.cap(id) - 0.01 and net > 0.0:
		lines.append(Loc.t("Storage is full: the surplus is lost."))
	return "\n".join(lines)


func _draw_icons() -> void:
	for i in SLOTS.size():
		var left := INSET + i * SLOT_W
		if i > 0:
			icons.draw_line(Vector2(left, 6), Vector2(left, 30), Color("423637"))
		icons.draw_rect(Rect2(left + 3, 5, 23, 24), Color("0d1119"))
		icons.draw_rect(Rect2(left + 3, 5, 23, 24), Color("3c393d"), false, 1.0)
		var gauge := Rect2(left + 29.0, 31.0, SLOT_W - 36.0, 2.0)
		icons.draw_rect(gauge, Color("302b34"))
		var filled := floorf(gauge.size.x * fractions[i])
		if filled > 0.0:
			var col: Color = Color("e49c79") if SLOTS[i] == "resource.energy" and shortages > 0 else FILL[i]
			icons.draw_rect(Rect2(gauge.position, Vector2(filled, 2)), Color(col, 0.86))
		var rect := Rect2(left + 5.0, 7.0, ICON_SIDE, ICON_SIDE)
		var atlas := Rect2(i * ICON_SIDE, 0, ICON_SIDE, ICON_SIDE)
		icons.draw_texture_rect_region(RESOURCE_ART, rect, atlas)
