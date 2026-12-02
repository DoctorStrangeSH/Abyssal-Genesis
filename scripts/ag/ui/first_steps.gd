extends PanelContainer
## Lessons (Design 4.7, onboarding): short checklists that appear one chapter at a time, when the thing they teach
## is open and needed. Each step is checked against the sprout state; the current step's dock button pulses.
## A finished chapter sets its campaign flag and never shows again.

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")

## chapter: flag, title, "needs" (what must be open for it to show), steps [id, text, dock button or ""]
const CHAPTERS := [
	{"flag": "first_steps", "title": "First steps", "needs": "", "steps": [
		["rune", "Open the Summoning Gate and set your runes into it", ""],
		["summon", "Your Summoning Gate stands in the next hall, on the Order's road. Click it and summon a creature", ""],
		["garrison", "Click a creature, then click the hall it should defend", ""],
		["altar", "Build a Soul Cauldron [1]: remains become essence", "organ.stomach"],
		["wave", "Hold the first wave", ""],
	]},
	{"flag": "lesson_halls", "title": "The halls", "needs": "", "steps": [
		["look", "Look at the floor plan in the top-right corner: coloured halls give something", ""],
		["channel", "Lay a rune channel [C] out of the Core's hall", "channel"],
		["claim", "Claim a hall: a structure in it, joined by the channel", ""],
	]},
	{"flag": "lesson_ore", "title": "Deep ore", "needs": "", "steps": [
		["drill", "Find a copper seam of deep ore in a far hall (the floor plan shows it) and build a Deep Drill [7] on it", "organ.ore_drill"],
		["strengthen", "Click a structure and strengthen it with ore", ""],
	]},
	{"flag": "lesson_network", "title": "The living network", "needs": "organ.hunter_nest", "steps": [
		["network", "Press [N] to see the network: what each machine makes, which are asleep, where a channel is cut", ""],
		["nest", "Build a nest: it calls creatures the Gate cannot", "organ.hunter_nest"],
		["branch", "Let one line of creatures kill six invaders, then choose its evolution branch", ""],
	]},
	{"flag": "lesson_tower", "title": "Impulses", "needs": "organ.nerve_node", "steps": [
		["tower", "Build a Resonance Tower [3]: it gives magic impulses", "organ.nerve_node"],
		["command", "Use a command (F, Y, T or H) during a wave", ""],
	]},
	{"flag": "lesson_merge", "title": "Rune fusion", "needs": "", "steps": [
		["merge", "Open the rune bag [I] and merge two equal runes into a stronger one", ""],
	]},
]

var sp
var redirect := {}   # machine id -> its family's dock button (Design 5.10)
var box: VBoxContainer
var built := ""
var look_t := 0.0
var net_seen := false   # the sandbox sets it when the network view [N] is opened
var campaign
var buttons := {}
var rows := {}
var t := 0.0
var done_t := -1.0
var progress: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", Kit.box(Kit.INK_SOFT, Color(Kit.GOLD, 0.45), 8, 8))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	position = Vector2(10, 46)
	Kit.animate_open(self)


## The chapter to teach now: the first unfinished one whose subject is open ({} when all are done).
func chapter() -> Dictionary:
	if campaign == null:
		return {}
	for ch in CHAPTERS:
		if campaign.flags.has(str(ch["flag"])):
			continue
		if str(ch["flag"]) != "first_steps" and not campaign.flags.has("first_steps"):
			return {}   # one lesson at a time, in order
		if str(ch["needs"]) != "" and not campaign.is_open(str(ch["needs"])):
			continue
		if str(ch["flag"]) != "first_steps" and int(campaign.sprouts) < 1 and not str(ch["flag"]) in ["lesson_halls", "lesson_ore"]:
			continue
		return ch
	return {}


func _build(ch: Dictionary) -> void:
	for c in box.get_children():
		c.queue_free()
	rows = {}
	var header := Kit.header(Loc.t(str(ch["title"])))
	progress = header.get_child(0) as Label
	box.add_child(header)
	for s in ch["steps"]:
		var l := UI.label("", 12, Kit.PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(290, 0)
		box.add_child(l)
		rows[s[0]] = l
	built = str(ch["flag"])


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
			var required := 2 if int(st.mods.get("tutorial", 0)) > 0 else 1
			for uid in st.organs:
				if str(st.organs[uid]["def"]) == "organ.incubator" and sp.runes.socketed(uid).size() >= required:
					return true
			return false
		"wave":
			return int(st.stats.get("waves_cleared", 0)) > 0
		"look":
			return look_t > 6.0   # a few seconds to look around
		"channel":
			return st.grid.channel.count(1) > 0
		"claim":
			return sp.halls != null and sp.halls.claimed().size() >= 2
		"tower":
			return _has("organ.nerve_node")
		"drill":
			return _has("organ.ore_drill")
		"strengthen":
			for ou in st.organs:
				if int(st.organs[ou].get("level", 1)) >= 2:
					return true
			return false
		"command":
			return int(st.stats.get("commands", 0)) > 0
		"merge":
			return int(st.stats.get("runes_merged", 0)) > 0
		"network":
			return net_seen
		"garrison":
			return int(st.stats.get("garrison_moves", 0)) > 0
		"nest":
			return _has("organ.hunter_nest") or _has("organ.bone_cradle") or _has("organ.fungal_womb")
		"branch":
			return not (st.branches as Dictionary).is_empty()
	return false


func _has(def_id: String) -> bool:
	for uid in sp.state.organs:
		if str(sp.state.organs[uid]["def"]) == def_id:
			return true
	return false


func refresh(delta: float, blocked: bool) -> void:
	t += delta
	var ch := chapter()
	if ch.is_empty() or sp.state == null or sp.state.phase == "sandbox":
		visible = false
		_clear_pulse()
		return
	if built != str(ch["flag"]):
		_build(ch)
		done_t = -1.0
		modulate.a = 1.0
	look_t += delta
	var current := ""
	var done := 0
	for s in ch["steps"]:
		var ok := is_done(str(s[0]))
		var l: Label = rows[s[0]]
		l.visible = not ok and current == ""
		if l.visible:
			l.text = Loc.t(str(s[1]))
			current = str(s[0])
		if ok:
			done += 1
	var total: int = ch["steps"].size()
	progress.text = "%s · %d/%d" % [Loc.t(str(ch["title"])), done, total]
	if done == total:
		visible = not blocked
		if done_t < 0.0:
			done_t = 2.5
		done_t -= delta
		modulate.a = clampf(done_t, 0.0, 1.0)
		if done_t <= 0.0:
			campaign.flags[str(ch["flag"])] = true
			visible = false
		_clear_pulse()
		return
	visible = not blocked
	_clear_pulse()
	for s in ch["steps"]:
		if str(s[0]) == current and str(s[2]) != "" and buttons.has(str(s[2])):
			var b: Button = buttons[str(s[2])]
			if not b.is_visible_in_tree() and redirect.has(str(s[2])):
				b = redirect[str(s[2])]   # the machine hides in a closed family row: pulse the family button
			b.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.3, 0.7), 0.5 + 0.5 * sin(t * 6.0))


func _clear_pulse() -> void:
	for k in buttons:
		(buttons[k] as Button).self_modulate = Color.WHITE
	for k in redirect:
		(redirect[k] as Button).self_modulate = Color.WHITE
