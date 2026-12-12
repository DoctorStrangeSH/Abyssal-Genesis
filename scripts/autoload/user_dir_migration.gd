extends Node
## Runs first (autoload order). The project was renamed "Fallen Below" -> "Abyssal Genesis", which moves
## Godot's user:// folder (.../app_userdata/<name>). If the new folder has no saves yet, copy the old
## folder's saves over once: Fallen Below's save.json and settings, and Abyssal Genesis's ag/ folder.

const OLD_NAME := "Fallen Below"


func _init() -> void:
	if ProjectSettings.get_setting("application/config/name") == "Abyssal Genesis Bell Preview":
		return
	migrate()


static func migrate() -> void:
	var here := ProjectSettings.globalize_path("user://").trim_suffix("/")
	var old := here.get_base_dir().path_join(OLD_NAME)
	if here == old or not DirAccess.dir_exists_absolute(old):
		return
	if FileAccess.file_exists(here.path_join("save.json")) or DirAccess.dir_exists_absolute(here.path_join("ag")):
		return
	DirAccess.make_dir_recursive_absolute(here)
	_copy_dir(old, here)
	print("user dir migrated from ", old)


static func _copy_dir(from: String, to: String) -> void:
	var d := DirAccess.open(from)
	if d == null:
		return
	DirAccess.make_dir_recursive_absolute(to)
	for f in d.get_files():
		if f.ends_with(".json") or f.ends_with(".bak") or f.ends_with(".cfg"):
			DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for sub in d.get_directories():
		if sub == "ag" or sub == "saves":
			_copy_dir(from.path_join(sub), to.path_join(sub))
