class_name PlayerProfile
extends RefCounted
## Dauerhafte, run-uebergreifende Statistiken, Rekorde und freischaltbare Inhalte.

## Freischaltbare Spielfiguren: Index -> {bedingung, beschreibung}
const CHARACTER_NAMES := ["Max", "Lena", "Jamal", "Ayana"]
const UNLOCKS := [
	{"stat": "", "goal": 0, "text": "Von Anfang an verfuegbar"},
	{"stat": "", "goal": 0, "text": "Von Anfang an verfuegbar"},
	{"stat": "roulette_spins", "goal": 15, "text": "Spiele 15 Roulette-Runden"},
	{"stat": "highest_balance", "goal": 2500, "text": "Erreiche 2.500 Taler Kontostand"},
]

var stats: Dictionary = {
	"runs_started": 0,
	"runs_finished": 0,
	"bankruptcies": 0,
	"best_score": 0,
	"highest_balance": 0,
	"biggest_win": 0,
	"total_wagered": 0,
	"roulette_spins": 0,
	"roulette_wins": 0,
	"blackjack_hands": 0,
	"blackjack_wins": 0,
	"blackjacks": 0,
	"slots_spins": 0,
	"slots_jackpots": 0,
}
var tutorial_done: bool = false
var last_character: int = 0


func add(stat: String, amount: int = 1) -> void:
	stats[stat] = int(stats.get(stat, 0)) + amount


func record_max(stat: String, value: int) -> bool:
	if value > int(stats.get(stat, 0)):
		stats[stat] = value
		return true
	return false


func is_character_unlocked(index: int) -> bool:
	if index < 0 or index >= UNLOCKS.size():
		return false
	var u: Dictionary = UNLOCKS[index]
	return u["stat"] == "" or int(stats.get(u["stat"], 0)) >= int(u["goal"])


func unlock_progress(index: int) -> float:
	var u: Dictionary = UNLOCKS[index]
	if u["stat"] == "":
		return 1.0
	return clampf(float(stats.get(u["stat"], 0)) / float(u["goal"]), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"stats": stats, "tutorial_done": tutorial_done, "last_character": last_character}


func from_dict(d: Dictionary) -> void:
	var s: Variant = d.get("stats", {})
	if s is Dictionary:
		for k: String in stats.keys():
			stats[k] = maxi(0, int(s.get(k, 0)))
	tutorial_done = bool(d.get("tutorial_done", false))
	last_character = clampi(int(d.get("last_character", 0)), 0, 3)
