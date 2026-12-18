extends TestCase

var w: Wallet


func before_each() -> void:
	w = Wallet.new(1000)


func test_start_balance() -> void:
	eq(w.get_balance(), 1000)


func test_place_bet_debits() -> void:
	var t := w.place_bet(100, "x")
	check(t != null)
	eq(w.get_balance(), 900)
	eq(w.get_amount_at_risk(), 100)


func test_reject_invalid_amounts() -> void:
	check(w.place_bet(0, "x") == null, "0 abgelehnt")
	check(w.place_bet(-5, "x") == null, "negativ abgelehnt")
	check(w.place_bet(1001, "x") == null, "mehr als Guthaben abgelehnt")
	eq(w.get_balance(), 1000)


func test_all_in_allowed_then_nothing_more() -> void:
	check(w.place_bet(1000, "x") != null)
	eq(w.get_balance(), 0)
	check(w.place_bet(1, "x") == null, "bei 0 kein weiterer Einsatz")


func test_settle_once_only() -> void:
	var t := w.place_bet(100, "x")
	check(w.settle(t, 200))
	eq(w.get_balance(), 1100)
	check(not w.settle(t, 200), "zweite Auszahlung abgelehnt")
	eq(w.get_balance(), 1100, "keine doppelte Auszahlung")


func test_negative_payout_rejected() -> void:
	var t := w.place_bet(100, "x")
	check(not w.settle(t, -50))
	eq(w.get_balance(), 900)


func test_raise_bet_limited_by_balance() -> void:
	var t := w.place_bet(600, "x")
	check(not w.raise_bet(t, 500), "Erhoehung ueber Guthaben")
	check(w.raise_bet(t, 400))
	eq(t.stake, 1000)
	eq(w.get_balance(), 0)


func test_refund_and_lower() -> void:
	var t := w.place_bet(100, "x")
	check(w.lower_bet(t, 40))
	eq(w.get_balance(), 940)
	check(w.refund(t))
	eq(w.get_balance(), 1000)
	check(not w.refund(t), "doppelte Rueckgabe")
	eq(w.get_balance(), 1000)


func test_saveable_balance_counts_uncommitted() -> void:
	var a := w.place_bet(100, "x")
	var b := w.place_bet(50, "x")
	b.committed = true
	eq(w.get_saveable_balance(), 950, "nicht begonnene Runde zaehlt, laufende nicht")
	w.refund_uncommitted()
	eq(w.get_balance(), 950)
	check(not a.is_open())


func test_balance_never_negative() -> void:
	for i in 50:
		var t := w.place_bet(w.get_balance(), "x")
		if t:
			w.settle(t, 0)
	eq(w.get_balance(), 0)
	check(w.get_balance() >= 0)
