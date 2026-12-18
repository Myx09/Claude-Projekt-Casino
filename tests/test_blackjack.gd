extends TestCase
## Kartenreihenfolge beim Austeilen: Spieler, Dealer (offen), Spieler, Dealer (verdeckt), dann Nachziehen.

var w: Wallet
var shoe: Shoe
var g: BlackjackGame


func before_each() -> void:
	w = Wallet.new(1000)
	shoe = Shoe.new(6, 7)
	g = BlackjackGame.new(w, shoe)


func _hand(ranks: Array) -> BlackjackHand:
	var h := BlackjackHand.new()
	for r: int in ranks:
		h.add(Card.new(r, 0))
	return h


func test_hand_values() -> void:
	eq(_hand([1, 13]).total(), 21)
	check(_hand([1, 13]).is_blackjack())
	eq(_hand([1, 6]).total(), 17)
	check(_hand([1, 6]).is_soft(), "A6 ist soft")
	eq(_hand([1, 6, 10]).total(), 17)
	check(not _hand([1, 6, 10]).is_soft(), "A6T ist hart")
	eq(_hand([1, 1, 9]).total(), 21)
	eq(_hand([10, 12, 5]).total(), 25)
	check(_hand([10, 12, 5]).is_bust())
	check(not _hand([10, 5, 6]).is_blackjack(), "21 mit 3 Karten ist kein Blackjack")
	check(_hand([12, 12]).can_split_cards())
	check(not _hand([12, 13]).can_split_cards(), "nur gleiche Raenge teilbar")


func test_shoe_has_312_cards() -> void:
	eq(Shoe.new(6, 1).cards.size(), 312)


func test_player_blackjack_pays_3_to_2() -> void:
	shoe.stack([1, 9, 13, 7])
	check(g.start_round(100))
	eq(g.phase, BlackjackGame.Phase.DONE)
	eq(g.hands[0].outcome, "blackjack")
	eq(w.get_balance(), 1150)


func test_blackjack_3_to_2_rounds_down() -> void:
	shoe.stack([1, 9, 13, 7])
	g.start_round(5)
	eq(w.get_balance(), 1007, "5 * 1.5 = 7.5 -> 7")


func test_dealer_blackjack_peek() -> void:
	shoe.stack([10, 13, 9, 1])
	g.start_round(100)
	eq(g.phase, BlackjackGame.Phase.DONE)
	eq(g.hands[0].outcome, "lose")
	eq(w.get_balance(), 900)


func test_both_blackjack_push() -> void:
	shoe.stack([1, 10, 13, 1])
	g.start_round(100)
	# Dealer zeigt 10 -> keine Versicherung, Peek: beide BJ
	eq(g.hands[0].outcome, "push")
	eq(w.get_balance(), 1000)


func test_insurance_pays_2_to_1() -> void:
	shoe.stack([10, 1, 8, 13])
	g.start_round(100)
	eq(g.phase, BlackjackGame.Phase.INSURANCE)
	g.take_insurance(true)
	# Hauptwette 100 verloren, Versicherung 50 zahlt 150 zurueck -> plus/minus null
	eq(w.get_balance(), 1000)
	eq(g.phase, BlackjackGame.Phase.DONE)


func test_insurance_lost_when_no_dealer_bj() -> void:
	shoe.stack([10, 1, 9, 7, 10])
	g.start_round(100)
	g.take_insurance(true)
	eq(g.phase, BlackjackGame.Phase.PLAYER)
	eq(w.get_balance(), 850)
	g.stand()   # 19 gegen A7 = soft 18 -> Dealer steht (S17) -> Spieler gewinnt
	eq(g.hands[0].outcome, "win")
	eq(w.get_balance(), 1050)


func test_dealer_stands_on_soft_17() -> void:
	shoe.stack([10, 1, 8, 6, 5])
	g.start_round(100)
	g.take_insurance(false)
	g.stand()
	eq(g.dealer.cards.size(), 2, "Dealer zieht nicht bei Soft 17")
	eq(g.dealer.total(), 17)
	eq(g.hands[0].outcome, "win")


func test_dealer_hits_16() -> void:
	shoe.stack([10, 10, 9, 6, 8])
	g.start_round(100)
	g.stand()
	eq(g.dealer.total(), 24)
	check(g.dealer.is_bust())
	eq(w.get_balance(), 1100)


func test_player_bust_loses_even_if_dealer_busts() -> void:
	shoe.stack([10, 10, 6, 6, 10])
	g.start_round(100)
	g.hit()
	eq(g.hands[0].outcome, "bust")
	eq(g.dealer.cards.size(), 2, "Dealer zieht nicht, wenn alle Haende bust sind")
	eq(w.get_balance(), 900)


func test_push_returns_stake() -> void:
	shoe.stack([10, 10, 8, 8])
	g.start_round(100)
	g.stand()
	eq(g.hands[0].outcome, "push")
	eq(w.get_balance(), 1000)


func test_double_down() -> void:
	shoe.stack([6, 10, 5, 7, 10])
	g.start_round(100)
	check(g.can_double())
	check(g.double_down())
	eq(g.hands[0].ticket.stake, 200)
	eq(g.hands[0].total(), 21)
	eq(w.get_balance(), 1200)


func test_double_needs_money() -> void:
	w.reset(150)
	shoe.stack([6, 10, 5, 7, 10])
	g.start_round(100)
	check(not g.can_double(), "nur 50 uebrig")
	check(not g.double_down())
	eq(w.get_balance(), 50)


func test_split_creates_second_hand() -> void:
	shoe.stack([8, 10, 8, 7, 3, 10, 2, 9])
	g.start_round(100)
	check(g.can_split())
	check(g.split())
	eq(g.hands.size(), 2)
	eq(w.get_balance(), 800)
	eq(g.hands[0].total(), 11)
	g.stand()              # Hand 1: 8+3 = 11 bleibt stehen
	eq(g.hands[1].total(), 18, "zweite Hand bekommt ihre zweite Karte (10)")
	g.stand()
	# Dealer 10+7 = 17. Hand1 11 verliert, Hand2 18 gewinnt
	eq(g.hands[0].outcome, "lose")
	eq(g.hands[1].outcome, "win")
	eq(w.get_balance(), 1000)


func test_split_aces_one_card_each_no_blackjack() -> void:
	shoe.stack([1, 9, 1, 8, 13, 12])
	g.start_round(100)
	g.take_insurance(false)
	check(g.split())
	eq(g.phase, BlackjackGame.Phase.DONE)
	eq(g.hands[0].total(), 21)
	check(not g.hands[0].is_blackjack(), "21 nach Split ist kein Blackjack")
	eq(g.hands[0].outcome, "win")
	eq(w.get_balance(), 1200)


func test_no_round_without_money() -> void:
	w.reset(0)
	check(not g.start_round(5))
	check(not g.start_round(0))


func test_no_actions_after_round() -> void:
	shoe.stack([10, 10, 8, 8])
	g.start_round(100)
	g.stand()
	var b := w.get_balance()
	check(not g.hit())
	check(not g.stand())
	check(not g.double_down())
	eq(w.get_balance(), b)
