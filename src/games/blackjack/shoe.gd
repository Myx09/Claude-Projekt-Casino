class_name Shoe
extends RefCounted
## Kartenschlitten mit mehreren 52er-Decks. Gemischt wird neu, sobald die Schnittkarte erreicht ist.

var decks: int
var cards: Array[Card] = []
var rng := RandomNumberGenerator.new()
var _cut_index := 0


func _init(p_decks: int = 6, seed_value: int = -1) -> void:
	decks = p_decks
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	shuffle()


func shuffle() -> void:
	cards.clear()
	for d in decks:
		for s in 4:
			for r in range(1, 14):
				cards.append(Card.new(r, s))
	# Fisher-Yates mit eigenem RNG (reproduzierbar in Tests)
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
	_cut_index = int(cards.size() * 0.25)


func needs_shuffle() -> bool:
	return cards.size() <= _cut_index


func draw() -> Card:
	if cards.is_empty():
		shuffle()
	return cards.pop_back()


## Nur fuer Tests: legt Karten so oben auf, dass sie in der angegebenen Reihenfolge gezogen werden.
func stack(order: Array) -> void:
	for i in range(order.size() - 1, -1, -1):
		var c: Variant = order[i]
		cards.append(c if c is Card else Card.new(int(c), i % 4))
