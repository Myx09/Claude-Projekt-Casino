class_name RunState
extends RefCounted
## Daten eines Runs (eine Spielsitzung von 1000 Taler bis zum Beenden oder zur Pleite).

const START_BALANCE := 1000

var run_id: String = ""
var character: int = 0
var started_at: String = ""
var active: bool = false
## Zuletzt geladene Run-Statistik (siehe Wallet.stats_to_dict)
var loaded_stats: Dictionary = {}


static func generate_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%d-%08x%08x" % [Time.get_unix_time_from_system(), rng.randi(), rng.randi()]


func start(p_character: int) -> void:
	run_id = generate_id()
	character = p_character
	started_at = Time.get_datetime_string_from_system(false, true)
	active = true


func to_dict(balance: int, stats: Dictionary = {}) -> Dictionary:
	return {"run_id": run_id, "character": character, "started_at": started_at, "active": active,
		"balance": balance, "stats": stats}


## Liefert den gespeicherten Kontostand (oder -1, wenn kein gueltiger Run vorhanden ist).
func from_dict(d: Dictionary) -> int:
	if d.is_empty() or not d.get("active", false) or str(d.get("run_id", "")).is_empty():
		active = false
		return -1
	run_id = str(d["run_id"])
	character = clampi(int(d.get("character", 0)), 0, 3)
	started_at = str(d.get("started_at", ""))
	var s: Variant = d.get("stats", {})
	loaded_stats = s if s is Dictionary else {}
	active = true
	return maxi(0, int(d.get("balance", 0)))
