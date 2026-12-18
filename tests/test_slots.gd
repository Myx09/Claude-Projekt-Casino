extends TestCase

var w: Wallet
var m: SlotMachine


func before_each() -> void:
	w = Wallet.new(1000)
	m = SlotMachine.new(w, 3)


func test_paytable() -> void:
	var S := SlotMachine.Sym
	eq(SlotMachine.multiplier([S.SEVEN, S.SEVEN, S.SEVEN]), 100)
	eq(SlotMachine.multiplier([S.CHERRY, S.CHERRY, S.CHERRY]), 6)
	eq(SlotMachine.multiplier([S.CHERRY, S.CHERRY, S.BELL]), 4)
	eq(SlotMachine.multiplier([S.CHERRY, S.BELL, S.CHERRY]), 2)
	eq(SlotMachine.multiplier([S.BELL, S.CHERRY, S.CHERRY]), 0)
	eq(SlotMachine.multiplier([S.BELL, S.BELL, S.CROWN]), 0)


func test_rtp_below_100_percent() -> void:
	var rtp := m.theoretical_rtp()
	check(rtp > 0.9 and rtp < 1.0, "RTP %.4f" % rtp)


func test_spin_settles_once_and_never_negative() -> void:
	for i in 200:
		var bal := w.get_balance()
		if bal < 5:
			break
		var r := m.spin(5)
		eq(w.get_balance(), bal - 5 + int(r["total_return"]))
	check(w.get_balance() >= 0)
	check(not w.has_open_tickets(), "keine offenen Tickets")


func test_spin_rejects_invalid_bet() -> void:
	eq(m.spin(0), {})
	eq(m.spin(1001), {})
	eq(w.get_balance(), 1000)
