class_name Wallet
extends RefCounted
## Zentrale Verwaltung von Guthaben, Einsaetzen und Auszahlungen.
##
## Regeln (Invarianten):
##  * Das Guthaben ist immer eine ganze Zahl >= 0.
##  * Ein Einsatz wird sofort abgebucht und nur akzeptiert, wenn 0 < Betrag <= Guthaben.
##  * Jeder Einsatz bekommt einen [BetTicket]; ein Ticket wird hoechstens einmal abgerechnet.
##  * Nur die Wallet veraendert das Guthaben - Spiele rufen ausschliesslich diese API auf.

signal balance_changed(new_balance: int, delta: int)
signal ticket_settled(ticket: BetTicket)

const MAX_BALANCE: int = 1_000_000_000_000

var _balance: int = 0
var _open: Dictionary = {}   # id -> BetTicket
var _next_id: int = 1

## Statistik dieses Kontos (wird fuer Rekorde benutzt)
var total_wagered: int = 0
var total_paid_out: int = 0
var biggest_win: int = 0
var peak_balance: int = 0


func _init(start_balance: int = 0) -> void:
	reset(start_balance)


func reset(start_balance: int) -> void:
	_balance = clampi(start_balance, 0, MAX_BALANCE)
	_open.clear()
	total_wagered = 0
	total_paid_out = 0
	biggest_win = 0
	peak_balance = _balance
	balance_changed.emit(_balance, 0)


## Run-Statistik fuer den Spielstand.
func stats_to_dict() -> Dictionary:
	return {"total_wagered": total_wagered, "total_paid_out": total_paid_out,
		"biggest_win": biggest_win, "peak_balance": peak_balance}


func stats_from_dict(d: Dictionary) -> void:
	total_wagered = maxi(0, int(d.get("total_wagered", 0)))
	total_paid_out = maxi(0, int(d.get("total_paid_out", 0)))
	biggest_win = maxi(0, int(d.get("biggest_win", 0)))
	peak_balance = maxi(_balance, int(d.get("peak_balance", 0)))


func get_balance() -> int:
	return _balance


## Summe aller noch offenen Einsaetze (liegen "auf dem Tisch").
func get_amount_at_risk() -> int:
	var s := 0
	for t: BetTicket in _open.values():
		s += t.stake
	return s


## Guthaben, das gespeichert wird: Einsaetze, deren Runde noch nicht begonnen hat,
## gelten als nicht verloren (sie werden beim Laden zurueckgegeben).
func get_saveable_balance() -> int:
	var s := _balance
	for t: BetTicket in _open.values():
		if not t.committed:
			s += t.stake
	return s


func has_open_tickets() -> bool:
	return not _open.is_empty()


func is_valid_amount(amount: int) -> bool:
	return amount > 0 and amount <= _balance


func can_bet(amount: int) -> bool:
	return is_valid_amount(amount)


## Bucht einen neuen Einsatz ab. Liefert null, wenn der Einsatz ungueltig ist.
func place_bet(amount: int, game: String, label: String = "") -> BetTicket:
	if not is_valid_amount(amount):
		return null
	var t := BetTicket.new(_next_id, game, amount, label)
	_next_id += 1
	_open[t.id] = t
	_change(-amount)
	total_wagered += amount
	return t


## Erhoeht einen offenen Einsatz (Verdoppeln, weitere Chips auf dasselbe Feld).
func raise_bet(ticket: BetTicket, amount: int) -> bool:
	if ticket == null or not ticket.is_open() or not _open.has(ticket.id):
		return false
	if not is_valid_amount(amount):
		return false
	ticket.stake += amount
	_change(-amount)
	total_wagered += amount
	return true


## Verringert einen noch nicht festgeschriebenen Einsatz (Chip zuruecknehmen).
func lower_bet(ticket: BetTicket, amount: int) -> bool:
	if ticket == null or not ticket.is_open() or ticket.committed:
		return false
	if amount <= 0 or amount > ticket.stake:
		return false
	if amount == ticket.stake:
		return refund(ticket)
	ticket.stake -= amount
	total_wagered -= amount
	_change(amount)
	return true


## Rechnet einen Einsatz ab. [param total_return] ist der Gesamtbetrag, der zurueck aufs
## Konto geht (Einsatz + Gewinn; 0 bei Verlust). Liefert false bei Doppel-Abrechnung.
func settle(ticket: BetTicket, total_return: int) -> bool:
	if ticket == null or not ticket.is_open() or not _open.has(ticket.id):
		return false
	if total_return < 0:
		return false
	_open.erase(ticket.id)
	ticket.payout = total_return
	ticket.state = BetTicket.State.SETTLED
	if total_return > 0:
		_change(total_return)
		total_paid_out += total_return
		biggest_win = maxi(biggest_win, total_return - ticket.stake)
	ticket_settled.emit(ticket)
	return true


## Gibt einen offenen Einsatz vollstaendig zurueck (z.B. Chips vom Tisch nehmen, Push).
func refund(ticket: BetTicket) -> bool:
	if ticket == null or not ticket.is_open():
		return false
	if not ticket.committed:
		total_wagered -= ticket.stake
		var ok := settle(ticket, ticket.stake)
		total_paid_out -= ticket.stake
		return ok
	return settle(ticket, ticket.stake)


## Gibt alle nicht festgeschriebenen Einsaetze zurueck (z.B. beim Verlassen eines Tisches).
func refund_uncommitted() -> void:
	for t: BetTicket in _open.values().duplicate():
		if not t.committed:
			refund(t)


## Verwirft offene, bereits laufende Einsaetze (Runde abgebrochen = verloren).
func forfeit_committed() -> void:
	for t: BetTicket in _open.values().duplicate():
		if t.committed:
			settle(t, 0)


func _change(delta: int) -> void:
	_balance = clampi(_balance + delta, 0, MAX_BALANCE)
	peak_balance = maxi(peak_balance, _balance)
	balance_changed.emit(_balance, delta)
