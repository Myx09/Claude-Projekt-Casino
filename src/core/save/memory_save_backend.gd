class_name MemorySaveBackend
extends SaveBackend
## Fluechtiger Speicher fuer Unit-Tests.

var data: Dictionary = {}


func read(key: String) -> String:
	return data.get(key, "")


func write(key: String, value: String) -> bool:
	data[key] = value
	return true


func erase(key: String) -> void:
	data.erase(key)


func describe() -> String:
	return "Arbeitsspeicher (Test)"
