extends PanelContainer
## Optional day and night objectives; never tells the player how to position the army.

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const Defs = preload("res://scripts/ag/data/defs.gd")
const Reg = preload("res://scripts/ag/core/registry.gd")

const RES_FMT := {"resource.biomass": "+%d essence", "resource.genome": "+%d evolution shards", "resource.energy": "+%d mana", "resource.ore": "+%d deep ore"}

var sp
var box: VBoxContainer
var content: VBoxContainer
var collapse_button: Button
var rows: Array = []
var flash_t := 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", Kit.hud_frame(6))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	collapse_button = Kit.refine_hud_button(Kit.small_button("", 163, 28))
	collapse_button.pressed.connect(func():
		Meta.compact_tasks = not Meta.compact_tasks
		_sync_compact()
		Meta.save_game()
	)
	box.add_child(collapse_button)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	box.add_child(content)
	for i in 2:
		var l := UI.label("", 12, Kit.PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(290, 0)
		content.add_child(l)
		rows.append(l)
	_sync_compact()


func _sync_compact() -> void:
	var collapsed := Meta.compact_tasks
	content.visible = not collapsed
	collapse_button.text = ("%s  %s" % ["+" if collapsed else "−", Loc.t("Tasks of the day")])
	collapse_button.tooltip_text = Loc.t("Show tasks" if collapsed else "Hide tasks")
	reset_size.call_deferred()


func reward_text(rw: Dictionary) -> String:
	var parts: Array = []
	for r in rw:
		if str(r) == "rune":
			parts.append(Loc.t("a rune"))
		else:
			parts.append(Loc.t(str(RES_FMT.get(str(r), "+%d"))) % int(rw[r]))
	return ", ".join(parts)


func task_text(t: Dictionary) -> String:
	var d: Dictionary = sp.tasks.def_of(t)
	var desc := Loc.t(str(d["desc"]))
	if desc.contains("%d"):
		desc = desc % int(t["need"])
	var mark := "○ "
	if bool(t["done"]):
		mark = "✓ "
	elif bool(t["failed"]):
		mark = "✗ "
	var tail := ""
	if str(d["kind"]) == "count" and not bool(t["done"]) and not bool(t["failed"]):
		var p: Array = sp.tasks.progress(t)
		tail = " (%d/%d)" % [mini(int(p[0]), int(p[1])), int(p[1])]
	var when := Loc.t("Night") if str(t["when"]) == "night" else Loc.t("Day")
	return "%s%s · %s: %s%s — %s" % [mark, when, Loc.t(str(d["name"])), desc, tail, reward_text(d.get("reward", {}))]


func refresh(delta: float, blocked: bool, top: float) -> void:
	var s = sp.state
	if s == null or s.phase in ["sandbox", "won", "lost"] or blocked or (s.tasks as Array).is_empty():
		visible = false
		return
	visible = true
	position = Vector2(10, top)
	flash_t = maxf(0.0, flash_t - delta)
	self_modulate = Color.WHITE.lerp(Color(1.5, 1.3, 0.8), flash_t)
	if not content.visible:
		return
	for i in rows.size():
		var l: Label = rows[i]
		if i >= s.tasks.size():
			l.visible = false
			continue
		var t: Dictionary = s.tasks[i]
		l.visible = true
		l.text = task_text(t)
		var col := Kit.PAPER
		if bool(t["done"]):
			col = Color(0.55, 0.85, 0.65, 0.85)
		elif bool(t["failed"]):
			col = Color(0.75, 0.5, 0.5, 0.7)
		l.add_theme_color_override("font_color", col)

func flash() -> void:
	flash_t = 1.0
