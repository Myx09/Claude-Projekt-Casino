class_name Leaderboard
extends RefCounted
## Lokale Bestenliste. Ein Run kann genau einmal eingetragen werden (Run-ID wird gemerkt).

const MAX_ENTRIES := 10
const MAX_KNOWN_IDS := 500
const MAX_NAME_LENGTH := 16
const DEFAULT_NAME := "Spieler"

var entries: Array[Dictionary] = []      # {name, score, run_id, date, character}
var submitted_run_ids: Array[String] = []


static func sanitize_name(raw: String) -> String:
	var n := raw.strip_edges().replace("\n", " ").replace("\t", " ")
	while n.contains("  "):
		n = n.replace("  ", " ")
	if n.length() > MAX_NAME_LENGTH:
		n = n.substr(0, MAX_NAME_LENGTH).strip_edges()
	return n if not n.is_empty() else DEFAULT_NAME


func was_submitted(run_id: String) -> bool:
	return submitted_run_ids.has(run_id)


## Traegt einen Run ein. Liefert den Platz (1-basiert) oder 0, wenn er nicht in die Top-Liste kam,
## oder -1, wenn der Eintrag abgelehnt wurde (doppelt / ungueltig).
func submit(run_id: String, player_name: String, score: int, character: int = 0, date_text: String = "") -> int:
	if run_id.is_empty() or was_submitted(run_id) or score < 0:
		return -1
	submitted_run_ids.append(run_id)
	if submitted_run_ids.size() > MAX_KNOWN_IDS:
		submitted_run_ids = submitted_run_ids.slice(submitted_run_ids.size() - MAX_KNOWN_IDS)
	var entry := {
		"name": sanitize_name(player_name),
		"score": score,
		"run_id": run_id,
		"date": date_text if not date_text.is_empty() else Time.get_date_string_from_system(),
		"character": character,
		"seq": _next_seq(),
	}
	entries.append(entry)
	# stabil sortieren: hoeherer Score zuerst, bei Gleichstand der aeltere Eintrag zuerst
	entries.sort_custom(_compare)
	var rank := entries.find(entry) + 1
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	return rank if rank <= MAX_ENTRIES else 0


static func _compare(a: Dictionary, b: Dictionary) -> bool:
	if a["score"] != b["score"]:
		return a["score"] > b["score"]
	return a["seq"] < b["seq"]


func _next_seq() -> int:
	var m := -1
	for e in entries:
		m = maxi(m, e["seq"])
	return m + 1


func best_score() -> int:
	return entries[0]["score"] if not entries.is_empty() else 0


func to_dict() -> Dictionary:
	return {"entries": entries, "submitted": submitted_run_ids}


func from_dict(d: Dictionary) -> void:
	entries.clear()
	submitted_run_ids.clear()
	for e: Variant in d.get("entries", []):
		if e is Dictionary and e.has("score") and e.has("run_id"):
			entries.append({
				"name": sanitize_name(str(e.get("name", ""))),
				"score": maxi(0, int(e["score"])),
				"run_id": str(e["run_id"]),
				"date": str(e.get("date", "")),
				"character": int(e.get("character", 0)),
				"seq": entries.size(),
			})
	for id: Variant in d.get("submitted", []):
		submitted_run_ids.append(str(id))
	for e in entries:
		if not submitted_run_ids.has(e["run_id"]):
			submitted_run_ids.append(e["run_id"])
	entries.sort_custom(_compare)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
