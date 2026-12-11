extends Node
## Shared preferences used by Abyssal Genesis. Campaign progression lives in Saves.

const SAVE_PATH := "user://save.json"
const DisplayLayout = preload("res://scripts/ui/display_layout.gd")

var music_volume := 0.7
var sfx_volume := 0.8
var auto_pause := true
var fullscreen := false
var window_preset := Vector2i.ZERO
var compact_tasks := false
var keymap := {}
var language := ""
var no_save := false
var _settings_document := {}


func _ready() -> void:
	load_game()


func save_game() -> void:
	if no_save:
		return
	# Preserve unrelated fields for players migrating a profile from the old version.
	var data := _settings_document.duplicate(true)
	data.merge({
		"version": int(data.get("version", 2)), "music_volume": music_volume,
		"sfx_volume": sfx_volume, "auto_pause": auto_pause, "fullscreen": fullscreen,
		"window_preset": [window_preset.x, window_preset.y], "compact_tasks": compact_tasks,
		"keymap": keymap, "language": language,
	}, true)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write preferences: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	_settings_document = data


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		push_warning("Cannot read saved preferences; using defaults.")
		return
	var d: Dictionary = parsed
	_settings_document = d
	music_volume = clampf(float(d.get("music_volume", 0.7)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.8)), 0.0, 1.0)
	auto_pause = bool(d.get("auto_pause", true))
	fullscreen = bool(d.get("fullscreen", false))
	compact_tasks = bool(d.get("compact_tasks", false))
	var window_data: Variant = d.get("window_preset")
	window_preset = Vector2i.ZERO
	if window_data is Array and window_data.size() == 2:
		var saved_size := Vector2i(int(window_data[0]), int(window_data[1]))
		if saved_size in DisplayLayout.WINDOW_PRESETS:
			window_preset = saved_size
	keymap = {}
	var km = d.get("keymap", {})
	if km is Dictionary:
		for a in km:
			keymap[str(a)] = int(km[a])
	apply_window()
	language = str(d.get("language", ""))


func apply_window(resize_automatic := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen := DisplayServer.window_get_current_screen()
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if not fullscreen and (window_preset != Vector2i.ZERO or resize_automatic):
		_resize_window.call_deferred(screen)


func _resize_window(screen: int) -> void:
	if fullscreen or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var work := DisplayServer.screen_get_usable_rect(screen)
	var target := DisplayLayout.window_target(window_preset, work.size)
	var root := get_tree().root
	root.size = target
	if work.has_area():
		root.position = DisplayLayout.centered_in(work, target)
