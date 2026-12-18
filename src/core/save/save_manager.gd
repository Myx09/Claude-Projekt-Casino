class_name SaveManager
extends RefCounted
## Liest/schreibt Dictionaries als JSON ueber ein austauschbares [SaveBackend].

const KEY_RUN := "run"
const KEY_LEADERBOARD := "leaderboard"
const KEY_SETTINGS := "settings"
const KEY_PROFILE := "profile"
const FORMAT_VERSION := 1

var backend: SaveBackend


func _init(p_backend: SaveBackend = null) -> void:
	backend = p_backend if p_backend != null else create_platform_backend()


static func create_platform_backend() -> SaveBackend:
	if OS.has_feature("web"):
		return WebSaveBackend.new()
	return FileSaveBackend.new()


func save_dict(key: String, data: Dictionary) -> bool:
	var wrapped := {"version": FORMAT_VERSION, "data": data}
	return backend.write(key, JSON.stringify(wrapped))


## Liefert {} wenn nichts gespeichert ist oder die Datei beschaedigt ist.
func load_dict(key: String) -> Dictionary:
	var text := backend.read(key)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or not (parsed.get("data") is Dictionary):
		push_warning("Spielstand '%s' ist beschaedigt und wird ignoriert." % key)
		return {}
	return parsed["data"]


func erase(key: String) -> void:
	backend.erase(key)
