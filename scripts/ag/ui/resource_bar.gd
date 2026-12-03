extends Control
## Top resource bar (GDD 5, 15): stock / cap, 10-second forecast, and a tooltip that names every source.
## Reads the economy only. `bar.economy = sp.economy` after the sprout starts.

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

const SLOTS := ["resource.biomass", "resource.energy", "resource.genome", "resource.ore", "impulse"]
const SLOT_W := 108.0
const LEDGER_LABEL_W := 76.0
const FILL := [Color("ad93df"), Color("62bed1"), Color("deb879"), Color("cc8b65"), Color("a4d4c7")]
const SLOT_LABELS := ["Essence", "Mana", "Shards", "Deep Ore", "Impulses"]
const FORECAST_SECONDS := 10.0

var economy
var tip: CanvasLayer
var labels := {}
var icons: Control
var fractions := PackedFloat32Array()
var shortages := 0


func _ready() -> void:
	size = Vector2(LEDGER_LABEL_W + SLOT_W * SLOTS.size() + 4.0, 36.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fractions.resize(SLOTS.size())
	tip = UI.hover_tip(self)
	var ledger := Panel.new()
	ledger.size = size
	ledger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger.add_theme_stylebox_override("panel", Kit.flat(Color("131e24"), Color("304c51"), 2, 0))
	add_child(ledger)
	var heading := UI.label(Loc.t("Resources").to_upper(), 11, Color("a4c3bd"))
	heading.position = Vector2(9, 9)
	heading.size = Vector2(LEDGER_LABEL_W - 16.0, 17)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	for i in SLOTS.size():
		var id: String = SLOTS[i]
		var tile := Control.new()
		tile.position = Vector2(LEDGER_LABEL_W + i * SLOT_W, 0)
		tile.size = Vector2(SLOT_W, 36)
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(tile)
		var title := UI.label(Loc.t(SLOT_LABELS[i]), 10, Color("a2bab8"))
		title.position = Vector2(28, 2)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size.x = SLOT_W - 35
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(title)
		var value := UI.label("", 14, Color("fff0d2"))
		value.position = Vector2(28, 13)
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
		label.text = "%d / %d" % [floori(amount), int(limit)]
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
	if id == "impulse":
		var ir: float = economy.impulse_rate() * FORECAST_SECONDS
		return Loc.t("Magic impulses") + "\n" + Loc.t("Spent on commands to creatures. Resonance Towers produce them and raise the limit.") + "\n" + (Loc.t("Next %d seconds:") % int(FORECAST_SECONDS)) + " +%.1f" % ir
	var d := Reg.get_def(id)
	var f: Dictionary = economy.forecast(FORECAST_SECONDS)
	var lines: Array = [Loc.t(str(d["name"])), Loc.t(str(d["desc"])), "", Loc.t("Next %d seconds:") % int(FORECAST_SECONDS)]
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
		var left := LEDGER_LABEL_W + i * SLOT_W
		icons.draw_line(Vector2(left, 6), Vector2(left, 30), Color("365057"))
		var gauge := Rect2(left + 28.0, 30.0, SLOT_W - 36.0, 2.0)
		icons.draw_rect(gauge, Color("2b3b40"))
		var filled := floorf(gauge.size.x * fractions[i])
		if filled > 0.0:
			var col: Color = Color("e49c79") if SLOTS[i] == "resource.energy" and shortages > 0 else FILL[i]
			icons.draw_rect(Rect2(gauge.position, Vector2(filled, 2)), Color(col, 0.86))
		var c := Vector2(left + 15.0, 17.0)
		match SLOTS[i]:
			"resource.biomass":   # Essence: a violet drop of magic
				var pts0 := PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 2), c + Vector2(3, 7), c + Vector2(-3, 7), c + Vector2(-6, 2)])
				icons.draw_colored_polygon(pts0, Color("8969d1"))
				icons.draw_circle(c + Vector2(-2, 1), 2.0, Color("e4d8ff"))
			"resource.energy":    # Mana: a pulsing soul-blue orb
				icons.draw_circle(c, 7.0, Color("51c8d6"))
				icons.draw_circle(c + Vector2(-2, -2), 2.5, Color("c9f6fb"))
			"resource.genome":    # Evolution Shards: golden crystals
				icons.draw_colored_polygon(PackedVector2Array([c + Vector2(-2, -9), c + Vector2(2, -3), c + Vector2(0, 8), c + Vector2(-4, -2)]), Color("e7b85f"))
				icons.draw_colored_polygon(PackedVector2Array([c + Vector2(4, -4), c + Vector2(7, 1), c + Vector2(5, 8), c + Vector2(2, 2)]), Color("a0702c"))
			"resource.ore":       # Deep Ore: a copper nugget in dark stone
				icons.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 2), c + Vector2(-3, -6), c + Vector2(5, -5), c + Vector2(8, 3), c + Vector2(2, 8), c + Vector2(-5, 7)]), Color("3a2c3c"))
				icons.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 0), c + Vector2(0, -4), c + Vector2(4, -1), c + Vector2(1, 4)]), Color("d98c46"))
				icons.draw_rect(Rect2(c + Vector2(0, -3), Vector2(2, 2)), Color("ffe2a0"))
			"impulse":
				var pts2 := PackedVector2Array([c + Vector2(2, -9), c + Vector2(-5, 1), c + Vector2(0, 1), c + Vector2(-2, 9), c + Vector2(5, -2), c + Vector2(0, -2)])
				icons.draw_colored_polygon(pts2, Color("c9f6fb"))
