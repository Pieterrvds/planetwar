class_name SaveGame
extends RefCounted
## Keeps one unfinished match and the settings on the device.

## The tests use their own files, so they never touch a real match.
static var path := "user://match.json"
static var settings_path := "user://settings.cfg"


static func exists() -> bool:
	return not read().is_empty()


static func write(war: War, told := {}) -> void:
	# Write next to it first, so a crash halfway never ruins the old save.
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return
	var data := war.to_save()
	data["told"] = told
	file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	DirAccess.rename_absolute(path + ".new", path)


static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == 2.0 and data.get("planets") is Array:
		return data
	return {}


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func setting(key: String, fallback: Variant) -> Variant:
	var file := ConfigFile.new()
	file.load(settings_path)
	return file.get_value("settings", key, fallback)


static func store_setting(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	file.set_value("settings", key, value)
	file.save(settings_path)
