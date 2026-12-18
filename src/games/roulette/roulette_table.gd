class_name RouletteTable
extends RefCounted
## Spielablauf eines Roulette-Tisches: Chips setzen/zuruecknehmen, Drehen, Abrechnen.
## Alle Geldbewegungen laufen ueber die [Wallet].

signal bets_changed

const GAME_ID := "roulette"

var wallet: Wallet
var rng := RandomNumberGenerator.new()
## spot_id -> {type, numbers, ticket, label}
var bets: Dictionary = {}
var _undo: Array[Dictionary] = []          # {spot, amount}
var last_round: Array[Dictionary] = []     # fuer "Nochmal setzen"
var spinning := false
var last_result := -1
var history: Array[int] = []


func _init(p_wallet: Wallet, seed_value: int = -1) -> void:
	wallet = p_wallet
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func total_on_table() -> int:
	var s := 0
	for b: Dictionary in bets.values():
		s += (b["ticket"] as BetTicket).stake
	return s


func stake_on(spot_id: String) -> int:
	return (bets[spot_id]["ticket"] as BetTicket).stake if bets.has(spot_id) else 0


## Setzt [param amount] auf ein Feld. Ungueltige Kombinationen oder zu hohe Betraege werden abgelehnt.
func place(spot_id: String, type: RouletteRules.BetType, numbers: Array, amount: int, label: String = "") -> bool:
	if spinning or not wallet.can_bet(amount):
		return false
	if not _is_legal(spot_id, type, numbers):
		return false
	if bets.has(spot_id):
		if not wallet.raise_bet(bets[spot_id]["ticket"], amount):
			return false
	else:
		var t := wallet.place_bet(amount, GAME_ID, label)
		if t == null:
			return false
		bets[spot_id] = {"type": type, "numbers": numbers.duplicate(), "ticket": t, "label": label}
	_undo.append({"spot": spot_id, "amount": amount})
	bets_changed.emit()
	return true


func _is_legal(spot_id: String, type: RouletteRules.BetType, numbers: Array) -> bool:
	match type:
		RouletteRules.BetType.COLUMN, RouletteRules.BetType.DOZEN, RouletteRules.BetType.RED, \
		RouletteRules.BetType.BLACK, RouletteRules.BetType.EVEN, RouletteRules.BetType.ODD, \
		RouletteRules.BetType.LOW, RouletteRules.BetType.HIGH:
			return RouletteRules.legal_bets().get(spot_id, -1) == type
	return RouletteRules.classify_inside(numbers) == type


func undo() -> bool:
	if spinning or _undo.is_empty():
		return false
	var u: Dictionary = _undo.pop_back()
	var spot: String = u["spot"]
	if not bets.has(spot):
		return false
	var t: BetTicket = bets[spot]["ticket"]
	var amount: int = u["amount"]
	if amount >= t.stake:
		wallet.refund(t)
		bets.erase(spot)
	else:
		wallet.lower_bet(t, amount)
	bets_changed.emit()
	return true


func clear() -> void:
	if spinning:
		return
	for b: Dictionary in bets.values():
		wallet.refund(b["ticket"])
	bets.clear()
	_undo.clear()
	bets_changed.emit()


## Setzt die Einsaetze der letzten Runde erneut (soweit das Guthaben reicht).
func rebet() -> bool:
	if spinning or last_round.is_empty():
		return false
	var needed := 0
	for b in last_round:
		needed += int(b["amount"])
	if needed > wallet.get_balance():
		return false
	for b in last_round:
		place(b["spot"], b["type"], b["numbers"], b["amount"], b["label"])
	return true


## Startet die Drehung: das Ergebnis wird sofort zufaellig bestimmt und abgerechnet,
## die Anzeige zeigt es erst nach der Animation (siehe Game.hold_display()).
## Liefert {result, total_return, total_stake, winners: [spot_id...]} oder {} wenn keine Einsaetze.
func spin(forced_result: int = -1) -> Dictionary:
	if spinning or bets.is_empty():
		return {}
	spinning = true
	var result := forced_result if forced_result >= 0 else rng.randi_range(0, 36)
	last_round.clear()
	var total_ret := 0
	var total_stake := 0
	var winners: Array[String] = []
	for spot: String in bets.keys():
		var b: Dictionary = bets[spot]
		var t: BetTicket = b["ticket"]
		t.committed = true
		last_round.append({"spot": spot, "type": b["type"], "numbers": b["numbers"], "amount": t.stake, "label": b["label"]})
		var ret := RouletteRules.total_return(b["type"], b["numbers"], t.stake, result)
		total_stake += t.stake
		total_ret += ret
		if ret > 0:
			winners.append(spot)
		wallet.settle(t, ret)
	last_result = result
	history.push_front(result)
	if history.size() > 12:
		history.resize(12)
	return {"result": result, "total_return": total_ret, "total_stake": total_stake, "winners": winners}


## Nach der Animation: Tisch fuer die naechste Runde freigeben.
func finish_round() -> void:
	spinning = false
	bets.clear()
	_undo.clear()
	bets_changed.emit()
