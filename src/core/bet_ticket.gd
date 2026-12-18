class_name BetTicket
extends RefCounted
## Beleg fuer einen Einsatz. Jeder Einsatz, der vom Konto abgebucht wird, erhaelt genau
## einen Beleg. Ein Beleg kann genau einmal abgerechnet werden (verhindert doppelte Auszahlungen).

enum State { OPEN, SETTLED }

var id: int
var game: String
var label: String
var stake: int = 0
var payout: int = 0
var state: State = State.OPEN
## true, sobald die Spielrunde laeuft (Karten verteilt / Kugel geworfen).
## Nicht festgeschriebene Einsaetze werden beim Speichern als "noch auf dem Konto" gewertet.
var committed: bool = false


func _init(p_id: int, p_game: String, p_stake: int, p_label: String = "") -> void:
	id = p_id
	game = p_game
	stake = p_stake
	label = p_label


func is_open() -> bool:
	return state == State.OPEN


func _to_string() -> String:
	return "BetTicket(#%d %s %s stake=%d %s)" % [id, game, label, stake, "OPEN" if is_open() else "SETTLED payout=%d" % payout]
