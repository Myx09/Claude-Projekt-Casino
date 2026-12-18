extends TestCase


var w: Wallet
var table: RouletteTable


func before_each() -> void:
	w = Wallet.new(1000)
	table = RouletteTable.new(w, 42)


func test_wheel_has_37_unique_pockets() -> void:
	eq(RouletteRules.WHEEL_ORDER.size(), 37)
	var seen := {}
	for n in RouletteRules.WHEEL_ORDER:
		seen[n] = true
	eq(seen.size(), 37)


func test_colors() -> void:
	eq(RouletteRules.RED_NUMBERS.size(), 18)
	eq(RouletteRules.color_of(0), "green")
	eq(RouletteRules.color_of(1), "red")
	eq(RouletteRules.color_of(2), "black")
	eq(RouletteRules.color_of(36), "red")
	eq(RouletteRules.color_of(35), "black")


func test_payout_table() -> void:
	eq(RouletteRules.total_return(RouletteRules.BetType.STRAIGHT, [17], 10, 17), 360, "Plein 35:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.STRAIGHT, [17], 10, 18), 0)
	eq(RouletteRules.total_return(RouletteRules.BetType.SPLIT, [17, 20], 10, 20), 180, "Cheval 17:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.STREET, [16, 17, 18], 10, 16), 120, "Transversale 11:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.CORNER, [17, 18, 20, 21], 10, 21), 90, "Carre 8:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.SIX_LINE, [13, 14, 15, 16, 17, 18], 10, 13), 60, "Sechser 5:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.DOZEN, RouletteRules.numbers_for(RouletteRules.BetType.DOZEN, 1), 10, 24), 30, "Dutzend 2:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.COLUMN, RouletteRules.numbers_for(RouletteRules.BetType.COLUMN, 0), 10, 34), 30, "Kolonne 2:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.RED, RouletteRules.numbers_for(RouletteRules.BetType.RED), 10, 1), 20, "Rot 1:1")
	eq(RouletteRules.total_return(RouletteRules.BetType.BLACK, RouletteRules.numbers_for(RouletteRules.BetType.BLACK), 10, 1), 0)


func test_zero_loses_even_money() -> void:
	for t in [RouletteRules.BetType.RED, RouletteRules.BetType.BLACK, RouletteRules.BetType.EVEN, RouletteRules.BetType.ODD, RouletteRules.BetType.LOW, RouletteRules.BetType.HIGH]:
		eq(RouletteRules.total_return(t, RouletteRules.numbers_for(t), 100, 0), 0, "Null verliert fuer %s" % t)
	eq(RouletteRules.total_return(RouletteRules.BetType.STRAIGHT, [0], 10, 0), 360, "Plein auf Null")
	eq(RouletteRules.total_return(RouletteRules.BetType.FIRST_FOUR, [0, 1, 2, 3], 10, 0), 90)


func test_outside_sets() -> void:
	eq(RouletteRules.numbers_for(RouletteRules.BetType.EVEN).size(), 18)
	eq(RouletteRules.numbers_for(RouletteRules.BetType.LOW)[17], 18)
	eq(RouletteRules.numbers_for(RouletteRules.BetType.COLUMN, 2)[0], 3)
	eq(RouletteRules.numbers_for(RouletteRules.BetType.DOZEN, 2)[0], 25)


func test_legal_inside_combinations() -> void:
	eq(RouletteRules.classify_inside([5]), RouletteRules.BetType.STRAIGHT)
	eq(RouletteRules.classify_inside([2, 5]), RouletteRules.BetType.SPLIT)
	eq(RouletteRules.classify_inside([5, 6]), RouletteRules.BetType.SPLIT)
	eq(RouletteRules.classify_inside([3, 4]), -1, "3 und 4 liegen nicht nebeneinander")
	eq(RouletteRules.classify_inside([1, 2, 4, 5]), RouletteRules.BetType.CORNER)
	eq(RouletteRules.classify_inside([1, 5, 9, 13]), -1)
	eq(RouletteRules.classify_inside([0, 2, 3]), RouletteRules.BetType.TRIO)
	eq(RouletteRules.classify_inside([34, 35, 36]), RouletteRules.BetType.STREET)
	eq(RouletteRules.classify_inside([31, 32, 33, 34, 35, 36]), RouletteRules.BetType.SIX_LINE)


func test_expected_value_is_house_edge() -> void:
	# Jede Wette hat bei 37 Faechern denselben Erwartungswert 36/37 des Einsatzes
	for t in [RouletteRules.BetType.STRAIGHT, RouletteRules.BetType.RED, RouletteRules.BetType.DOZEN]:
		var nums: Array = [7] if t == RouletteRules.BetType.STRAIGHT else RouletteRules.numbers_for(t, 0)
		var sum := 0
		for res in range(37):
			sum += RouletteRules.total_return(t, nums, 37, res)
		eq(sum, 36 * 37, "EV fuer Typ %d" % t)


func test_table_place_and_spin_win() -> void:
	check(table.place("n:17", RouletteRules.BetType.STRAIGHT, [17], 10))
	check(table.place("out%d" % RouletteRules.BetType.RED, RouletteRules.BetType.RED, RouletteRules.numbers_for(RouletteRules.BetType.RED), 100))
	eq(w.get_balance(), 890)
	var res := table.spin(17)   # 17 ist schwarz
	eq(res["result"], 17)
	eq(res["total_return"], 360)
	eq(w.get_balance(), 1250)
	table.finish_round()
	eq(table.total_on_table(), 0)


func test_table_rejects_illegal_and_too_high() -> void:
	check(not table.place("n:3,4", RouletteRules.BetType.SPLIT, [3, 4], 10), "illegaler Split")
	check(not table.place("n:5", RouletteRules.BetType.STRAIGHT, [5], 1001), "ueber Guthaben")
	check(not table.place("col5", RouletteRules.BetType.COLUMN, [], 10), "unbekanntes Feld")
	eq(w.get_balance(), 1000)


func test_no_bets_while_spinning_and_no_double_payout() -> void:
	table.place("n:0", RouletteRules.BetType.STRAIGHT, [0], 10)
	table.spin(0)
	eq(w.get_balance(), 1350)
	check(not table.place("n:1", RouletteRules.BetType.STRAIGHT, [1], 10), "kein Setzen waehrend Drehung")
	eq(table.spin(0), {}, "keine zweite Drehung/Auszahlung")
	eq(w.get_balance(), 1350)


func test_undo_clear_rebet() -> void:
	table.place("n:1", RouletteRules.BetType.STRAIGHT, [1], 10)
	table.place("n:1", RouletteRules.BetType.STRAIGHT, [1], 25)
	eq(table.stake_on("n:1"), 35)
	check(table.undo())
	eq(table.stake_on("n:1"), 10)
	table.clear()
	eq(w.get_balance(), 1000)
	table.place("n:2", RouletteRules.BetType.STRAIGHT, [2], 50)
	table.spin(3)
	table.finish_round()
	eq(w.get_balance(), 950)
	check(table.rebet())
	eq(table.stake_on("n:2"), 50)
	eq(w.get_balance(), 900)
