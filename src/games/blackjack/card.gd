class_name Card
extends RefCounted
## Eine Spielkarte. rank: 1 = Ass, 2..10, 11 = Bube, 12 = Dame, 13 = Koenig. suit: 0..3

const SUIT_SYMBOLS := ["♠", "♥", "♦", "♣"]
const RANK_NAMES := ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "B", "D", "K"]

var rank: int
var suit: int


func _init(p_rank: int, p_suit: int) -> void:
	rank = p_rank
	suit = p_suit


## Blackjack-Wert (Ass zaehlt hier 1, die Hand entscheidet ueber 11).
func value() -> int:
	return mini(rank, 10)


func is_ace() -> bool:
	return rank == 1


func is_red() -> bool:
	return suit == 1 or suit == 2


func label() -> String:
	return RANK_NAMES[rank] + SUIT_SYMBOLS[suit]


func _to_string() -> String:
	return label()
