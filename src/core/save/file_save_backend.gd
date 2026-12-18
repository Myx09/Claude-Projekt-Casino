class_name FileSaveBackend
extends SaveBackend
## Speichert jeden Schluessel als JSON-Datei im Benutzerordner (user://).
## Windows: %APPDATA%/Godot/app_userdata/..., Linux: ~/.local/share/..., Android: interner App-Speicher.
## Schreibt zuerst in eine temporaere Datei und benennt dann um (kein halb geschriebener Spielstand).

var _dir: String


func _init(directory: String = "user://save") -> void:
	_dir = directory
	DirAccess.make_dir_recursive_absolute(_dir)


func _path(key: String) -> String:
	return "%s/%s.json" % [_dir, key]


func read(key: String) -> String:
	var p := _path(key)
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)


func write(key: String, data: String) -> bool:
	var p := _path(key)
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Speichern fehlgeschlagen: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(data)
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	return DirAccess.rename_absolute(tmp, p) == OK


func erase(key: String) -> void:
	var p := _path(key)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func describe() -> String:
	return "Datei (%s)" % ProjectSettings.globalize_path(_dir)
