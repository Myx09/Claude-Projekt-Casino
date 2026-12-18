class_name SaveBackend
extends RefCounted
## Abstrakte Speicher-Schnittstelle (Strategy-Muster). Jede Plattform bekommt die passende
## Implementierung; die restliche Spiellogik kennt nur diese drei Methoden.


func read(_key: String) -> String:
	push_error("SaveBackend.read ist abstrakt")
	return ""


func write(_key: String, _data: String) -> bool:
	push_error("SaveBackend.write ist abstrakt")
	return false


func erase(_key: String) -> void:
	push_error("SaveBackend.erase ist abstrakt")


func describe() -> String:
	return "abstract"
