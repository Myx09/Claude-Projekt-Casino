class_name BlackjackGame
extends RefCounted
## Blackjack-Spielablauf (klassische Regeln, siehe docs/adr/0006):
##  * 6 Decks, Dealer steht auf allen 17 (auch Soft 17), Blackjack zahlt 3:2 (abgerundet).
##  * Verdoppeln auf den ersten zwei Karten (auch nach Split, nicht bei geteilten Assen).
##  * Teilen gleicher Raenge bis zu 4 Haende; geteilte Asse erhalten je nur eine Karte.
##  * Versicherung bei Ass des Dealers (halber Einsatz, zahlt 2:1); Dealer prueft bei Ass/10 auf Blackjack.
## Die Klasse meldet jeden Schritt ueber [signal event], die Oberflaeche animiert die Schritte nacheinander.

signal event(kind: String, data: Dictionary)

enum Phase { BETTING, INSURANCE, PLAYER, DEALER, DONE }

const GAME_ID := "blackjack"
const MAX_HANDS := 4

var wallet: Wallet
var shoe: Shoe
var phase: Phase = Phase.BETTING
var hands: Array[BlackjackHand] = []
var dealer := BlackjackHand.new()
var active := 0
var insurance: BetTicket = null
var base_bet := 0
var last_summary: Dictionary = {}


func _init(p_wallet: Wallet, p_shoe: Shoe = null) -> void:
	wallet = p_wallet
	shoe = p_shoe if p_shoe != null else Shoe.new(6)


func is_round_running() -> bool:
	return phase == Phase.INSURANCE or phase == Phase.PLAYER or phase == Phase.DEALER


func active_hand() -> BlackjackHand:
	return hands[active] if active < hands.size() else null


# ------------------------------------------------------------------ Start
func start_round(bet: int) -> bool:
	if is_round_running() or not wallet.can_bet(bet):
		return false
	var t := wallet.place_bet(bet, GAME_ID, "Hand 1")
	if t == null:
		return false
	t.committed = true
	base_bet = bet
	insurance = null
	last_summary = {}
	if shoe.needs_shuffle():
		shoe.shuffle()
		event.emit("shuffle", {})
	hands.clear()
	var h := BlackjackHand.new()
	h.ticket = t
	hands.append(h)
	dealer = BlackjackHand.new()
	active = 0
	_deal_to(h, 0)
	_deal_dealer(true)
	_deal_to(h, 0)
	_deal_dealer(false)
	if dealer.cards[0].is_ace() and wallet.can_bet(insurance_cost()):
		phase = Phase.INSURANCE
		event.emit("insurance_offer", {"cost": insurance_cost()})
	else:
		_after_insurance()
	return true


func insurance_cost() -> int:
	return base_bet / 2


func take_insurance(accept: bool) -> void:
	if phase != Phase.INSURANCE:
		return
	if accept and insurance_cost() > 0:
		insurance = wallet.place_bet(insurance_cost(), GAME_ID, "Versicherung")
		if insurance != null:
			insurance.committed = true
	_after_insurance()


func _after_insurance() -> void:
	var up := dealer.cards[0]
	if up.is_ace() or up.value() == 10:
		event.emit("peek", {})
		if dealer.is_blackjack():
			_reveal_hole()
			if insurance != null:
				wallet.settle(insurance, insurance.stake * 3)
			_finish_round()
			return
	if insurance != null:
		wallet.settle(insurance, 0)
		event.emit("insurance_lost", {})
	if hands[0].is_blackjack():
		_reveal_hole()
		_finish_round()
		return
	phase = Phase.PLAYER
	event.emit("turn", {"hand": active})


# ------------------------------------------------------------------ Spieleraktionen
func can_hit() -> bool:
	return phase == Phase.PLAYER and active_hand() != null and not active_hand().split_aces


func can_double() -> bool:
	var h := active_hand()
	return phase == Phase.PLAYER and h != null and h.cards.size() == 2 and not h.split_aces \
		and wallet.can_bet(h.ticket.stake)


func can_split() -> bool:
	var h := active_hand()
	return phase == Phase.PLAYER and h != null and h.can_split_cards() and hands.size() < MAX_HANDS \
		and not h.split_aces and wallet.can_bet(h.ticket.stake)


func hit() -> bool:
	if not can_hit():
		return false
	var h := active_hand()
	_deal_to(h, active)
	if h.is_bust() or h.total() == 21:
		_advance()
	return true


func stand() -> bool:
	if phase != Phase.PLAYER:
		return false
	_advance()
	return true


func double_down() -> bool:
	if not can_double():
		return false
	var h := active_hand()
	if not wallet.raise_bet(h.ticket, h.ticket.stake):
		return false
	h.doubled = true
	event.emit("double", {"hand": active})
	_deal_to(h, active)
	_advance()
	return true


func split() -> bool:
	if not can_split():
		return false
	var h := active_hand()
	var t := wallet.place_bet(h.ticket.stake, GAME_ID, "Hand %d" % (hands.size() + 1))
	if t == null:
		return false
	t.committed = true
	var nh := BlackjackHand.new()
	nh.ticket = t
	nh.from_split = true
	h.from_split = true
	nh.add(h.cards.pop_back())
	var aces := h.cards[0].is_ace()
	h.split_aces = aces
	nh.split_aces = aces
	hands.insert(active + 1, nh)
	event.emit("split", {"hand": active, "new_hand": active + 1})
	_deal_to(h, active)
	if aces:
		# geteilte Asse: jede Hand bekommt genau eine Karte, danach ist Schluss
		_deal_to(nh, active + 1)
		h.finished = true
		nh.finished = true
		_advance()
	elif h.total() == 21:
		_advance()
	return true


func _advance() -> void:
	var h := active_hand()
	if h != null:
		h.finished = true
	active += 1
	while active < hands.size():
		var n := hands[active]
		if n.finished:
			active += 1
			continue
		if n.cards.size() == 1:
			_deal_to(n, active)
		if n.total() == 21:
			n.finished = true
			active += 1
			continue
		event.emit("turn", {"hand": active})
		return
	_dealer_turn()


# ------------------------------------------------------------------ Dealer
func _dealer_turn() -> void:
	phase = Phase.DEALER
	_reveal_hole()
	var any_alive := false
	for h in hands:
		if not h.is_bust():
			any_alive = true
	if any_alive:
		while dealer.total() < 17:
			_deal_dealer(true)
	_finish_round()


func _reveal_hole() -> void:
	event.emit("reveal", {"card": dealer.cards[1]})


# ------------------------------------------------------------------ Abrechnung
## Berechnet die Gesamtrueckzahlung einer Hand (Einsatz + Gewinn) und setzt das Ergebnis.
func evaluate(h: BlackjackHand) -> int:
	var stake := h.ticket.stake
	if h.is_bust():
		h.outcome = "bust"
		return 0
	if h.is_blackjack() and not dealer.is_blackjack():
		h.outcome = "blackjack"
		return stake + (stake * 3) / 2
	if dealer.is_blackjack() and not h.is_blackjack():
		h.outcome = "lose"
		return 0
	if h.is_blackjack() and dealer.is_blackjack():
		h.outcome = "push"
		return stake
	if dealer.is_bust() or h.total() > dealer.total():
		h.outcome = "win"
		return stake * 2
	if h.total() == dealer.total():
		h.outcome = "push"
		return stake
	h.outcome = "lose"
	return 0


func _finish_round() -> void:
	var total_ret := 0
	var total_stake := 0
	var outcomes: Array[String] = []
	for h in hands:
		var ret := evaluate(h)
		total_stake += h.ticket.stake
		total_ret += ret
		outcomes.append(h.outcome)
		wallet.settle(h.ticket, ret)
	if insurance != null:
		total_stake += insurance.stake
		total_ret += insurance.payout
	phase = Phase.DONE
	last_summary = {"total_return": total_ret, "total_stake": total_stake, "outcomes": outcomes,
		"dealer_total": dealer.total(), "dealer_blackjack": dealer.is_blackjack()}
	event.emit("result", last_summary)


func _deal_to(h: BlackjackHand, index: int) -> void:
	var c := shoe.draw()
	h.add(c)
	event.emit("deal", {"to": "player", "hand": index, "card": c, "face_up": true})


func _deal_dealer(face_up: bool) -> void:
	var c := shoe.draw()
	dealer.add(c)
	event.emit("deal", {"to": "dealer", "hand": 0, "card": c, "face_up": face_up})
