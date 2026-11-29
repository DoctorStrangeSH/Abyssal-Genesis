extends PanelContainer
## "First steps" for the very first sprouts (UI pass, playtest prep): a short checklist under the top strip.
## Each step is checked against the sprout state; the current step's dock button pulses.
## Hidden for good once every step was done (campaign flag "first_steps").

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

## id, text, dock button to highlight ("" = none)
const STEPS := [
	["gate", "Build a Summoning Gate [2] next to the Core", "organ.incubator"],
	["summon", "Click the Gate and summon a creature", ""],
	["altar", "Build an Altar of Transmutation [1]: remains become essence", "organ.stomach"],
	["rune", "Click a structure and set a rune into it", ""],
	["wave", "Hold the first wave", ""],
]

var sp
var campaign
var buttons := {}
var rows := {}
var t := 0.0
var done_t := -1.0


func _ready() -> void:
	add_theme_stylebox_override("panel", Kit.box(Kit.INK_SOFT, Color(Kit.GOLD, 0.45), 8, 8))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	v.add_child(UI.label(Loc.t("First steps"), 14, Kit.GOLD))
	for s in STEPS:
		var l := UI.label("", 12, Kit.PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(290, 0)
		v.add_child(l)
		rows[s[0]] = l
	position = Vector2(10, 46)


func is_done(id: String) -> bool:
	var st = sp.state
	match id:
		"gate":
			return _has("organ.incubator")
		"summon":
			return int(st.stats.get("creatures_born", 0)) > 0
		"altar":
			return _has("organ.stomach")
		"rune":
			for rid in st.runes:
				if int(st.runes[rid]["host"]) >= 0:
					return true
			return false
		"wave":
			return int(st.stats.get("waves_cleared", 0)) > 0
	return false


func _has(def_id: String) -> bool:
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == def_id:
			return true
	return false


func refresh(delta: float, blocked: bool) -> void:
	t += delta
	if campaign == null or campaign.flags.has("first_steps") or sp.state == null or sp.state.phase == "sandbox":
		visible = false
		_clear_pulse()
		return
	var current := ""
	var all := true
	for s in STEPS:
		var ok := is_done(str(s[0]))
		var l: Label = rows[s[0]]
		l.text = ("✓ " if ok else "○ ") + Loc.t(str(s[1]))
		l.add_theme_color_override("font_color", Color(0.55, 0.85, 0.65, 0.8) if ok else (Kit.PAPER if current == "" else Color(0.7, 0.68, 0.8)))
		if not ok and current == "":
			current = str(s[0])
		all = all and ok
	if all:
		visible = not blocked
		if done_t < 0.0:
			done_t = 2.5
		done_t -= delta
		modulate.a = clampf(done_t, 0.0, 1.0)
		if done_t <= 0.0:
			campaign.flags["first_steps"] = true
			visible = false
		_clear_pulse()
		return
	visible = not blocked
	_clear_pulse()
	for s in STEPS:
		if str(s[0]) == current and str(s[2]) != "" and buttons.has(str(s[2])):
			var b: Button = buttons[str(s[2])]
			b.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.3, 0.7), 0.5 + 0.5 * sin(t * 6.0))


func _clear_pulse() -> void:
	for k in buttons:
		(buttons[k] as Button).self_modulate = Color.WHITE
