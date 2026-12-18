class_name BlackjackHand
extends RefCounted
## Eine Blackjack-Hand (Spieler oder Dealer).

var cards: Array[Card] = []
var ticket: BetTicket = null
var doubled := false
var from_split := false
var split_aces := false
var finished := false
var outcome := ""   # "win", "lose", "push", "blackjack", "bust"


func add(c: Card) -> void:
	cards.append(c)


## Bester Wert <= 21, sonst die Mindestsumme.
func total() -> int:
	var t := 0
	var aces := 0
	for c in cards:
		t += c.value()
		if c.is_ace():
			aces += 1
	if aces > 0 and t + 10 <= 21:
		t += 10
	return t


## Weich = ein Ass zaehlt gerade als 11.
func is_soft() -> bool:
	var t := 0
	var has_ace := false
	for c in cards:
		t += c.value()
		has_ace = has_ace or c.is_ace()
	return has_ace and t + 10 <= 21


func is_blackjack() -> bool:
	return cards.size() == 2 and total() == 21 and not from_split


func is_bust() -> bool:
	return total() > 21


func can_split_cards() -> bool:
	return cards.size() == 2 and cards[0].rank == cards[1].rank


func describe() -> String:
	if is_blackjack():
		return "Blackjack"
	if is_bust():
		return "%d – Bust" % total()
	return ("%d / %d" % [total() - 10, total()]) if is_soft() and total() != 21 else str(total())
