extends Control
## Settings overlay: volume sliders, language, planning auto-pause, fullscreen.
## Used from the main menu and from a run (Esc). Emits `closed` when dismissed.

signal closed

const UI = preload("res://scripts/ui/ui_style.gd")
const Kit = preload("res://scripts/ag/ui/hud_kit.gd")
const DisplayLayout = preload("res://scripts/ui/display_layout.gd")

var allow_language := true  # changing language mid-run would leave half the screen untranslated
var language_changed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UI.panel()
	panel.name = "SettingsSurface"
	panel.custom_minimum_size = Vector2(520, 0)
	if _abyssal():
		panel.add_theme_stylebox_override("panel", Kit.hud_frame(21))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	v.add_child(Kit.command_title(Loc.t("SETTINGS"), true) if _abyssal() else UI.title(Loc.t("SETTINGS"), 28, true))

	v.add_child(_slider_row(Loc.t("Music"), Meta.music_volume, func(x: float):
		Meta.music_volume = x
	))
	v.add_child(_slider_row(Loc.t("Sound"), Meta.sfx_volume, func(x: float):
		Meta.sfx_volume = x
	, true))

	if allow_language:
		var lang_row := HBoxContainer.new()
		lang_row.add_theme_constant_override("separation", 8)
		var ll := UI.label(Loc.t("Language"), 16)
		ll.custom_minimum_size.x = 150
		lang_row.add_child(ll)
		for code in Loc.LANGUAGES:
			var b := UI.button(str(Loc.LANGUAGES[code]), Vector2(140, 38))
			b.add_theme_font_size_override("font_size", 15)
			if _abyssal():
				Kit.refine_hud_button(b, code == Loc.lang)
			elif code == Loc.lang:
				b.add_theme_stylebox_override("normal", UI.frame(Color(0.25, 0.14, 0.34), UI.ACCENT))
			var c: String = code
			b.pressed.connect(func():
				if Loc.lang != c:
					Loc.set_language(c)
					language_changed = true
					_close()
			)
			lang_row.add_child(b)
		v.add_child(lang_row)

	if not _abyssal():   # Fallen Below only: Abyssal Genesis has no cards or items in hand (owner, 01.12.2026)
		v.add_child(_check(Loc.t("Planning mode: time stops while you hold a card or an item"), Meta.auto_pause, func(on: bool):
			Meta.auto_pause = on
		))
	var resolution := _window_picker()
	v.add_child(_check(Loc.t("Fullscreen"), Meta.fullscreen, func(on: bool):
		Meta.fullscreen = on
		Meta.apply_window()
		resolution.disabled = on
	))
	var display_row := HBoxContainer.new()
	display_row.add_theme_constant_override("separation", 12)
	var display_label := UI.label(Loc.t("Window size"), 16)
	display_label.custom_minimum_size.x = 150
	display_row.add_child(display_label)
	display_row.add_child(resolution)
	v.add_child(display_row)
	var display_hint := UI.label(Loc.t("Fullscreen uses your monitor. Large windows fit the available desktop."), 13, UI.MUTED)
	display_hint.custom_minimum_size.x = 480
	display_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(display_hint)

	var kb := UI.button(Loc.t("Keys…"), Vector2(220, 40))
	if _abyssal():
		Kit.refine_hud_button(kb)
	kb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kb.pressed.connect(_open_keys)
	v.add_child(kb)

	var done := UI.primary(Loc.t("Done"), Vector2(220, 46))
	if _abyssal():
		Kit.refine_hud_button(done, true)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(_close)
	v.add_child(done)


func _window_picker() -> OptionButton:
	var picker := OptionButton.new()
	picker.name = "WindowSize"
	picker.custom_minimum_size = Vector2(245, 36)
	picker.add_theme_font_size_override("font_size", 15)
	picker.add_item(Loc.t("Automatic"), 0)
	var selected := 0
	for w in DisplayLayout.WINDOW_PRESETS:
		picker.add_item("%d × %d" % [w.x, w.y])
		if w == Meta.window_preset:
			selected = picker.item_count - 1
	picker.select(selected)
	picker.disabled = Meta.fullscreen
	picker.item_selected.connect(func(index: int):
		if index < 0 or index > DisplayLayout.WINDOW_PRESETS.size():
			return
		Meta.window_preset = DisplayLayout.WINDOW_PRESETS[index - 1] if index > 0 else Vector2i.ZERO
		Meta.apply_window(true)
		Meta.save_game()
	)
	return picker


func _slider_row(text: String, value: float, on_change: Callable, click_preview: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UI.label(text, 16)
	l.custom_minimum_size.x = 150
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = value
	sl.custom_minimum_size = Vector2(250, 28)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	var track := UI.frame(Kit.HUD_INK, Kit.HUD_EDGE, 1, 2, 0) if _abyssal() else UI.frame(Color(0.12, 0.09, 0.16), Color(0.35, 0.26, 0.45), 1, 4, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	sl.add_theme_stylebox_override("slider", track)
	var fill := UI.frame(Kit.HUD_TEAL if _abyssal() else Color(0.6, 0.42, 0.85), Color.TRANSPARENT, 0, 2, 0)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	row.add_child(sl)
	var pct := UI.label("%d%%" % int(round(value * 100.0)), 15, Color(1, 1, 1, 0.7))
	pct.custom_minimum_size.x = 50
	row.add_child(pct)
	sl.value_changed.connect(func(x: float):
		on_change.call(x)
		pct.text = "%d%%" % int(round(x * 100.0))
	)
	sl.drag_ended.connect(func(_changed: bool):
		Meta.save_game()
		if click_preview:
			Sfx.play("click")
	)
	return row


func _check(text: String, on: bool, on_toggle: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 15)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size.x = 480
	c.toggled.connect(func(x: bool):
		Sfx.play("click")
		on_toggle.call(x)
		Meta.save_game()
	)
	return c


func _close() -> void:
	Meta.save_game()
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and waiting != "":   # stage 14: the next key is the new binding
		get_viewport().set_input_as_handled()
		if k.keycode != KEY_ESCAPE:
			Keys.bind(waiting, k.keycode)
		waiting = ""
		_refresh_keys()
		return
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if keys_panel != null:
			keys_panel.queue_free()
			keys_panel = null
			return
		_close()


# ------------------------------------------------------------------ stage 14: key rebinding (Abyssal Genesis run)

const Keys = preload("res://scripts/ag/ui/keys.gd")
var keys_panel: PanelContainer
var waiting := ""
var key_buttons := {}


func _open_keys() -> void:
	if keys_panel != null:
		keys_panel.queue_free()
	keys_panel = PanelContainer.new()
	keys_panel.add_theme_stylebox_override("panel", UI.frame(Color(0.06, 0.05, 0.1, 0.98), Color(0.55, 0.45, 0.75), 2, 6, 14))
	if _abyssal():
		keys_panel.add_theme_stylebox_override("panel", Kit.hud_frame(14))
	keys_panel.position = Vector2(300, 40)
	keys_panel.custom_minimum_size = Vector2(680, 0)
	add_child(keys_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	keys_panel.add_child(v)
	v.add_child(Kit.command_title(Loc.t("KEYS"), true) if _abyssal() else UI.title(Loc.t("KEYS"), 22, true))
	v.add_child(UI.label(Loc.t("Click a key, then press the new one. Esc cancels."), 13, UI.MUTED))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	v.add_child(grid)
	key_buttons = {}
	for a in Keys.ACTIONS:
		grid.add_child(UI.label(Loc.t(str(a[1])), 14))
		var b := UI.button(Keys.label(Keys.key_of(str(a[0]))), Vector2(120, 30))
		var act := str(a[0])
		b.pressed.connect(func():
			waiting = act
			b.text = "…")
		key_buttons[act] = b
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var rs := UI.button(Loc.t("Defaults"), Vector2(180, 40))
	rs.pressed.connect(func():
		Keys.reset()
		_open_keys())
	row.add_child(rs)
	var ok := UI.primary(Loc.t("Done"), Vector2(180, 40))
	ok.pressed.connect(func():
		keys_panel.queue_free()
		keys_panel = null)
	row.add_child(ok)


func _refresh_keys() -> void:
	for act in key_buttons:
		(key_buttons[act] as Button).text = Keys.label(Keys.key_of(str(act)))


func _abyssal() -> bool:
	var sc := get_tree().current_scene
	return OS.has_feature("ag_proto") or (sc != null and sc.scene_file_path.begins_with("res://scenes/ag/"))

