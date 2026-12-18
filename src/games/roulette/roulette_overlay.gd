class_name RouletteOverlay
extends GameOverlay
## Roulette-Tisch: Rad, Tableau, Chip-Auswahl und Aktionen. Die Logik steckt in [RouletteTable].

var table: RouletteTable
var wheel: RouletteWheelView
var board: RouletteBoard
var rack: ChipRack
var info: Label
var total_label: Label
var history_box: HBoxContainer
var spin_btn: Button
var undo_btn: Button
var clear_btn: Button
var rebet_btn: Button
var _last_spin: Dictionary = {}

static var _shared_history: Array[int] = []


func _init() -> void:
	super()
	game_title = "Roulette"
	rules_key = "roulette"


func build_game() -> void:
	table = RouletteTable.new(Game.wallet)
	table.history = _shared_history
	table.bets_changed.connect(_refresh)
	wheel = RouletteWheelView.new()
	wheel.position = Vector2(26, 18)
	wheel.size = Vector2(330, 330)
	body.add_child(wheel)
	wheel.spin_finished.connect(_on_spin_finished)
	var hist_title := UiKit.label("Letzte Zahlen", 16, UiTheme.MUTED)
	hist_title.position = Vector2(30, 354)
	body.add_child(hist_title)
	history_box = UiKit.hbox(4)
	history_box.position = Vector2(30, 378)
	body.add_child(history_box)
	dealer_sprite.position = Vector2(110, 520)
	body.add_child(dealer_sprite)
	player_sprite.position = Vector2(270, 520)
	body.add_child(player_sprite)
	var plate := UiKit.label("Croupier          Du", 16, UiTheme.MUTED)
	plate.position = Vector2(80, 590)
	body.add_child(plate)
	board = RouletteBoard.new(table)
	board.position = Vector2(410, 26)
	board.size = board.custom_minimum_size
	body.add_child(board)
	board.spot_activated.connect(_on_spot)
	board.spot_hovered.connect(_on_hover)
	info = UiKit.label("Wähle einen Chip und tippe auf das Tableau (Mitte, Kante oder Ecke).", 18, UiTheme.CREAM)
	info.position = Vector2(410, 330)
	info.size = Vector2(800, 26)
	body.add_child(info)
	var row := UiKit.hbox(10)
	row.position = Vector2(410, 370)
	body.add_child(row)
	total_label = UiKit.label("", 22, UiTheme.GOLD_LIGHT)
	total_label.custom_minimum_size = Vector2(230, 54)
	total_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(total_label)
	undo_btn = UiKit.button("Rückgängig", _on_undo, 150)
	clear_btn = UiKit.button("Löschen", _on_clear, 120)
	rebet_btn = UiKit.button("Nochmal", _on_rebet, 120)
	spin_btn = UiKit.button("DREHEN", _on_spin, 160)
	spin_btn.add_theme_font_size_override("font_size", 26)
	for b: Button in [undo_btn, clear_btn, rebet_btn, spin_btn]:
		row.add_child(b)
	rack = ChipRack.new()
	rack.position = Vector2(400, 460)
	rack.custom_minimum_size = Vector2(800, 84)
	body.add_child(rack)
	var keys := UiKit.label("Q/R bzw. L/R-Schultertaste: Chip wechseln", 14, UiTheme.MUTED)
	keys.position = Vector2(410, 548)
	body.add_child(keys)
	_update_history()
	_refresh()


func first_focus() -> Control:
	return board


func can_leave() -> bool:
	return not table.spinning


func _refresh() -> void:
	if rack == null:
		return
	rack.refresh()
	var on_table := table.total_on_table()
	total_label.text = "Einsatz: %s" % Game.format_money(on_table if not table.spinning else _last_spin.get("total_stake", on_table))
	spin_btn.disabled = table.spinning or table.bets.is_empty()
	undo_btn.disabled = table.spinning or table.bets.is_empty()
	clear_btn.disabled = undo_btn.disabled
	var needed := 0
	for b in table.last_round:
		needed += int(b["amount"])
	rebet_btn.disabled = table.spinning or table.last_round.is_empty() or not table.bets.is_empty() or needed > Game.wallet.get_balance()
	board.locked = table.spinning
	leave_button.disabled = table.spinning
	board.queue_redraw()


func _on_hover(s: RouletteBoard.Spot) -> void:
	if table.spinning or s == null:
		return
	var payout: int = RouletteRules.PAYOUT[s.type]
	var mine := table.stake_on(s.id)
	info.text = "%s  •  zahlt %d:1%s" % [s.label, payout, ("  •  dein Einsatz: %s" % Game.format_money(mine)) if mine > 0 else ""]


func _on_spot(s: RouletteBoard.Spot) -> void:
	if table.spinning:
		return
	if board.winning_number >= 0:
		board.winning_number = -1
		board.winners.clear()
		wheel.unlock_ball()
	var amount := rack.amount()
	if amount <= 0 or not Game.wallet.can_bet(amount):
		Audio.play("error")
		info.text = "Nicht genug Guthaben für diesen Einsatz."
		return
	if table.place(s.id, s.type, s.numbers, amount, s.label):
		Audio.play_varied("chip_place")
		_on_hover(s)
	else:
		Audio.play("error")
	if main.tutorial != null:
		main.tutorial.notify("bet_placed")


func _on_undo() -> void:
	if table.undo():
		Audio.play("chip_place", 0.8)


func _on_clear() -> void:
	table.clear()
	Audio.play("chip_stack")


func _on_rebet() -> void:
	if table.rebet():
		Audio.play("chip_stack")
	else:
		Audio.play("error")


func _on_spin() -> void:
	if table.spinning or table.bets.is_empty():
		return
	Game.hold_display()
	_last_spin = table.spin()
	board.winning_number = -1
	board.winners.clear()
	wheel.unlock_ball()
	Game.profile.add("roulette_spins")
	dealer_sprite.play("deal")
	info.text = "Rien ne va plus – nichts geht mehr!"
	_refresh()
	wheel.spin_to(_last_spin["result"])
	Game.request_save()


func _on_spin_finished(result: int) -> void:
	board.winning_number = result
	board.winners.assign(_last_spin["winners"])
	var col: String = {"red": "Rot", "black": "Schwarz", "green": "Grün"}[RouletteRules.color_of(result)]
	info.text = "Gewinnzahl: %d %s" % [result, col]
	Game.release_display()
	var net: int = _last_spin["total_return"] - _last_spin["total_stake"]
	if _last_spin["total_return"] > 0:
		Game.profile.add("roulette_wins")
	flash_message("%d  %s" % [result, col], UiTheme.CREAM if result != 0 else UiTheme.WIN, 54, 0.12)
	table.finish_round()
	_update_history()
	_refresh()
	board.queue_redraw()
	celebrate(net, _last_spin["total_stake"])
	main.after_round()


func _update_history() -> void:
	for c in history_box.get_children():
		c.queue_free()
	for n in table.history.slice(0, 10):
		var p := PanelContainer.new()
		var col := Color("0e8a4f") if n == 0 else (Color("c3202e") if RouletteRules.is_red(n) else Color("1c1c22"))
		var sb := UiTheme.box(col, UiTheme.GOLD_DARK, 1, 6)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		p.add_theme_stylebox_override("panel", sb)
		var l := UiKit.label(str(n), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		l.custom_minimum_size = Vector2(22, 0)
		p.add_child(l)
		history_box.add_child(p)


func _unhandled_input(event: InputEvent) -> void:
	if is_top() and not table.spinning:
		if event.is_action_pressed("chip_prev"):
			rack.cycle(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("chip_next"):
			rack.cycle(1)
			get_viewport().set_input_as_handled()
			return
	super(event)
