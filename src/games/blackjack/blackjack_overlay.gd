class_name BlackjackOverlay
extends GameOverlay
## Blackjack-Tisch. [BlackjackGame] meldet Ereignisse (Karte geben, aufdecken, Ergebnis ...),
## die hier in eine Warteschlange kommen und nacheinander animiert werden. Waehrend der
## Animation sind die Aktionsknoepfe gesperrt -> keine doppelten oder ungueltigen Aktionen.

const SHOE_POS := Vector2(1130, 40)
const DEALER_Y := 70.0
const HAND_Y := 300.0

var game: BlackjackGame
var rack: ChipRack
var pending_bet := 0
var last_bet := 0
var _queue: Array[Dictionary] = []
var _playing := false
var _dealer_views: Array[CardView] = []
var _hand_views: Array = []           # Array von Array[CardView]
var _hand_labels: Array[Label] = []
var _dealer_label: Label
var _bet_label: Label
var _status: Label
var _bet_panel: Control
var _action_panel: HBoxContainer
var _insurance_panel: HBoxContainer
var _deal_btn: Button
var _clear_btn: Button
var _hit_btn: Button
var _stand_btn: Button
var _double_btn: Button
var _split_btn: Button
var _cards_layer: Control
var _bet_chips: BetStack

static var _shared_shoe: Shoe


func _init() -> void:
	super()
	game_title = "Blackjack"
	rules_key = "blackjack"


func build_game() -> void:
	if _shared_shoe == null:
		_shared_shoe = Shoe.new(6)
	game = BlackjackGame.new(Game.wallet, _shared_shoe)
	game.event.connect(_on_event)
	var felt := FeltText.new()
	felt.position = Vector2(0, 0)
	felt.size = Vector2(1280, 600)
	body.add_child(felt)
	var shoe_gfx := ShoeGraphic.new()
	shoe_gfx.position = SHOE_POS - Vector2(30, 10)
	body.add_child(shoe_gfx)
	dealer_sprite.position = Vector2(470, 70)
	body.add_child(dealer_sprite)
	player_sprite.position = Vector2(110, 470)
	body.add_child(player_sprite)
	_cards_layer = Control.new()
	_cards_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_cards_layer)
	_dealer_label = UiKit.label("", 24, UiTheme.CREAM)
	_dealer_label.position = Vector2(760, 110)
	body.add_child(_dealer_label)
	_bet_chips = BetStack.new()
	_bet_chips.position = Vector2(640, 480)
	body.add_child(_bet_chips)
	_status = UiKit.label("Wähle deinen Einsatz und drücke „Austeilen“.", 20, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_status.position = Vector2(240, 250)
	_status.size = Vector2(800, 30)
	body.add_child(_status)
	# Einsatz-Bereich
	_bet_panel = Control.new()
	_bet_panel.position = Vector2(0, 520)
	body.add_child(_bet_panel)
	rack = ChipRack.new()
	rack.position = Vector2(240, 0)
	rack.custom_minimum_size = Vector2(800, 84)
	_bet_panel.add_child(rack)
	for b: ChipRack.ChipButton in rack.buttons():
		if b.chip_name != "own":
			b.pressed.connect(_add_chip.bind(b))
	rack.own_confirmed.connect(_add_amount)
	var row := UiKit.hbox(10)
	row.position = Vector2(400, -70)
	_bet_panel.add_child(row)
	_bet_label = UiKit.label("", 22, UiTheme.GOLD_LIGHT)
	_bet_label.custom_minimum_size = Vector2(200, 54)
	_bet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_bet_label)
	_clear_btn = UiKit.button("Löschen", _clear_bet, 130)
	row.add_child(_clear_btn)
	_deal_btn = UiKit.button("AUSTEILEN", _deal, 200)
	_deal_btn.add_theme_font_size_override("font_size", 26)
	row.add_child(_deal_btn)
	# Spielaktionen
	_action_panel = UiKit.hbox(12)
	_action_panel.position = Vector2(300, 545)
	body.add_child(_action_panel)
	_hit_btn = UiKit.button("Karte", func() -> void: _act("hit"), 150)
	_stand_btn = UiKit.button("Halten", func() -> void: _act("stand"), 150)
	_double_btn = UiKit.button("Verdoppeln", func() -> void: _act("double"), 170)
	_split_btn = UiKit.button("Teilen", func() -> void: _act("split"), 150)
	for b: Button in [_hit_btn, _stand_btn, _double_btn, _split_btn]:
		_action_panel.add_child(b)
	_insurance_panel = UiKit.hbox(12)
	_insurance_panel.position = Vector2(330, 545)
	body.add_child(_insurance_panel)
	_insurance_panel.add_child(UiKit.button("Versichern", func() -> void: _insure(true), 260))
	_insurance_panel.add_child(UiKit.button("Keine Versicherung", func() -> void: _insure(false), 300))
	rack.refresh()
	_show_controls()


func first_focus() -> Control:
	if _action_panel.visible:
		return _hit_btn
	if _insurance_panel.visible:
		return _insurance_panel.get_child(0)
	return _deal_btn if not _deal_btn.disabled else rack.first_button()


func can_leave() -> bool:
	return not _playing and not game.is_round_running()


func on_leave_table() -> void:
	pending_bet = 0
	super()


# ------------------------------------------------------------ Einsatz
func _available() -> int:
	return Game.wallet.get_balance() - pending_bet


func _add_chip(b: ChipRack.ChipButton) -> void:
	_add_amount(b.value)


func _add_amount(v: int) -> void:
	if game.is_round_running() or _playing:
		return
	if v <= 0 or v > _available():
		Audio.play("error")
		_status.text = "Nicht genug Guthaben für diesen Chip."
		return
	pending_bet += v
	Audio.play_varied("chip_place")
	_show_controls()


func _clear_bet() -> void:
	pending_bet = 0
	Audio.play("chip_stack")
	_show_controls()


func _deal() -> void:
	if _playing or game.is_round_running():
		return
	if pending_bet <= 0 or not Game.wallet.can_bet(pending_bet):
		Audio.play("error")
		_status.text = "Setze zuerst einen gültigen Einsatz."
		return
	_clear_table()
	last_bet = pending_bet
	var bet := pending_bet
	pending_bet = 0
	_bet_chips.amount = bet
	Game.hold_display()
	Game.profile.add("blackjack_hands")
	dealer_sprite.play("deal")
	if not game.start_round(bet):
		Game.release_display()
		pending_bet = bet
		Audio.play("error")
	_show_controls()
	if main.tutorial != null:
		main.tutorial.notify("bet_placed")


func _clear_table() -> void:
	for v in _dealer_views:
		v.queue_free()
	for hv: Array in _hand_views:
		for v: CardView in hv:
			v.queue_free()
	for l in _hand_labels:
		l.queue_free()
	_dealer_views.clear()
	_hand_views.clear()
	_hand_labels.clear()
	_dealer_label.text = ""


# ------------------------------------------------------------ Aktionen
func _act(what: String) -> void:
	if _playing:
		return
	var ok := false
	match what:
		"hit": ok = game.hit()
		"stand": ok = game.stand()
		"double": ok = game.double_down()
		"split": ok = game.split()
	if not ok:
		Audio.play("error")
	_show_controls()


func _insure(yes: bool) -> void:
	if _playing:
		return
	game.take_insurance(yes)
	_show_controls()


func _show_controls() -> void:
	var running := game.is_round_running() or _playing
	_bet_panel.visible = not running
	_action_panel.visible = running and game.phase == BlackjackGame.Phase.PLAYER and not _playing
	_insurance_panel.visible = game.phase == BlackjackGame.Phase.INSURANCE and not _playing
	if _insurance_panel.visible:
		(_insurance_panel.get_child(0) as Button).text = "Versichern (%s)" % Game.format_money(game.insurance_cost())
	_hit_btn.disabled = not game.can_hit()
	_double_btn.disabled = not game.can_double()
	_split_btn.disabled = not game.can_split()
	if not running:
		rack.refresh(_available())
		_deal_btn.disabled = pending_bet <= 0
		_clear_btn.disabled = pending_bet <= 0
		_bet_label.text = "Einsatz: %s" % Game.format_money(pending_bet)
		_bet_chips.amount = pending_bet
	leave_button.disabled = running
	focus_default.call_deferred()


# ------------------------------------------------------------ Animation
func _on_event(kind: String, data: Dictionary) -> void:
	_queue.append({"kind": kind, "data": data})
	if not _playing:
		_play_queue()


func _play_queue() -> void:
	_playing = true
	_show_controls()
	var sp := Game.anim_speed()
	while not _queue.is_empty():
		var e: Dictionary = _queue.pop_front()
		var d: Dictionary = e["data"]
		match e["kind"]:
			"deal":
				_animate_deal(d)
				await get_tree().create_timer(0.32 / sp, true).timeout
			"reveal":
				if _dealer_views.size() > 1:
					_dealer_views[1].flip(true)
				await get_tree().create_timer(0.35 / sp, true).timeout
				_update_labels(true)
			"split":
				var hi: int = d["hand"]
				var moved: CardView = _hand_views[hi].pop_back()
				_hand_views.insert(d["new_hand"], [moved])
				var l := UiKit.label("", 20, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
				_cards_layer.add_child(l)
				_hand_labels.insert(d["new_hand"], l)
				Audio.play("chip_stack")
				_bet_chips.amount = _total_stake()
				_layout_hands()
				await get_tree().create_timer(0.3 / sp, true).timeout
			"double":
				Audio.play("chip_stack")
				_bet_chips.amount = _total_stake()
				_status.text = "Verdoppelt!"
			"insurance_offer":
				_status.text = "Der Dealer zeigt ein Ass – Versicherung für %s?" % Game.format_money(d["cost"])
			"insurance_lost":
				_status.text = "Der Dealer hat keinen Blackjack – Versicherung verloren."
			"peek":
				_status.text = "Der Dealer prüft auf Blackjack …"
				await get_tree().create_timer(0.4 / sp, true).timeout
			"turn":
				_status.text = "Hand %d: Karte oder Halten?" % (int(d["hand"]) + 1) if game.hands.size() > 1 else "Karte oder Halten?"
				_update_labels(false)
			"shuffle":
				Audio.play("shuffle")
				_status.text = "Neues Deck wird gemischt …"
				await get_tree().create_timer(0.7 / sp, true).timeout
			"result":
				await _show_result(d)
	_playing = false
	_show_controls()


func _animate_deal(d: Dictionary) -> void:
	var v := CardView.new(d["card"], false)
	v.position = SHOE_POS
	v.rotation = -0.4
	_cards_layer.add_child(v)
	Audio.play_varied("card_deal")
	var target: Vector2
	if d["to"] == "dealer":
		_dealer_views.append(v)
		target = _dealer_pos(_dealer_views.size() - 1, _dealer_views.size())
		_relayout_dealer()
	else:
		var hi: int = d["hand"]
		while _hand_views.size() <= hi:
			_hand_views.append([])
			var l := UiKit.label("", 20, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
			_cards_layer.add_child(l)
			_hand_labels.append(l)
		_hand_views[hi].append(v)
		target = _hand_card_pos(hi, _hand_views[hi].size() - 1)
		# bereits liegende Karten der Hand nachruecken, damit der Faecher zentriert bleibt
		for ci in _hand_views[hi].size() - 1:
			create_tween().tween_property(_hand_views[hi][ci], "position", _hand_card_pos(hi, ci), 0.2)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(v, "position", target, 0.28 / Game.anim_speed()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "rotation", 0.0, 0.28 / Game.anim_speed())
	if d["face_up"]:
		get_tree().create_timer(0.2 / Game.anim_speed(), true).timeout.connect(func() -> void:
			if is_instance_valid(v):
				v.flip(true)
				_update_labels(false))


func _total_stake() -> int:
	var s := 0
	for h in game.hands:
		s += h.ticket.stake
	return s


func _dealer_pos(i: int, n: int) -> Vector2:
	return Vector2(640 - CardView.SIZE.x / 2 + (i - (n - 1) / 2.0) * 70, DEALER_Y)


func _relayout_dealer() -> void:
	for i in _dealer_views.size() - 1:
		create_tween().tween_property(_dealer_views[i], "position", _dealer_pos(i, _dealer_views.size()), 0.2)


func _hand_center(hi: int) -> float:
	var n := maxi(_hand_views.size(), game.hands.size())
	return 640.0 + (hi - (n - 1) / 2.0) * 290.0


func _hand_card_pos(hi: int, ci: int) -> Vector2:
	var count: int = maxi(1, _hand_views[hi].size())
	var step := 48.0 if game.hands.size() <= 2 else 34.0
	return Vector2(_hand_center(hi) - CardView.SIZE.x / 2 + (ci - (count - 1) / 2.0) * step, HAND_Y + ci * 4.0)


func _layout_hands() -> void:
	for hi in _hand_views.size():
		var hv: Array = _hand_views[hi]
		for ci in hv.size():
			create_tween().tween_property(hv[ci], "position", _hand_card_pos(hi, ci), 0.25)
	_update_labels(false)


func _update_labels(dealer_revealed: bool) -> void:
	for hi in mini(_hand_labels.size(), game.hands.size()):
		var h := game.hands[hi]
		var shown := _visible_cards(_hand_views[hi])
		var txt := _value_text(shown, h.from_split)
		var l := _hand_labels[hi]
		var marker := "» " if hi == game.active and game.phase == BlackjackGame.Phase.PLAYER and game.hands.size() > 1 else ""
		l.text = "%s%s\nEinsatz %s%s" % [marker, txt, Game.format_money(h.ticket.stake), "  (x2)" if h.doubled else ""]
		# Summe rechts neben den Karten (nicht vom Chipstapel verdeckt); bei vielen Haenden darunter
		var nv: int = _hand_views[hi].size()
		if game.hands.size() <= 2:
			var right := _hand_card_pos(hi, nv - 1).x + CardView.SIZE.x + 12
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.position = Vector2(right, HAND_Y + 30)
			l.size = Vector2(200, 50)
		else:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(_hand_center(hi) - 120, HAND_Y + 140 + nv * 4)
			l.size = Vector2(240, 50)
	var dshown := _visible_cards(_dealer_views)
	var dtext := _value_text(dshown, false)
	if dealer_revealed and dtext.contains(" / "):
		dtext = dtext.get_slice(" / ", 1)   # Dealer entscheidet nicht: weiche Hand zeigt nur den Endwert
	_dealer_label.text = "Dealer: %s" % dtext if not dshown.is_empty() else ""
	_dealer_label.position = Vector2(_dealer_pos(_dealer_views.size() - 1, _dealer_views.size()).x + 110, DEALER_Y + 44)


func _visible_cards(views: Array) -> Array[Card]:
	var out: Array[Card] = []
	for v: CardView in views:
		if v.revealed:
			out.append(v.card)
	return out


func _value_text(cards: Array[Card], from_split: bool) -> String:
	var h := BlackjackHand.new()
	h.from_split = from_split
	for c in cards:
		h.add(c)
	return h.describe() if not cards.is_empty() else ""


func _show_result(d: Dictionary) -> void:
	_update_labels(true)
	var outcomes: Array = d["outcomes"]
	var names := {"win": "Gewonnen", "lose": "Verloren", "push": "Push", "blackjack": "BLACKJACK!", "bust": "Bust"}
	var colors := {"win": UiTheme.WIN, "lose": UiTheme.LOSE, "push": UiTheme.CREAM, "blackjack": UiTheme.GOLD_LIGHT, "bust": UiTheme.LOSE}
	for hi in mini(outcomes.size(), _hand_labels.size()):
		var o: String = outcomes[hi]
		var l := _hand_labels[hi]
		l.text = "%s – %s" % [names[o], game.hands[hi].describe()]
		l.add_theme_color_override("font_color", colors[o])
		if o == "blackjack":
			Game.profile.add("blackjacks")
		if o == "win" or o == "blackjack":
			Game.profile.add("blackjack_wins")
	if d["dealer_blackjack"]:
		_status.text = "Dealer hat Blackjack."
	elif game.dealer.is_bust():
		_status.text = "Dealer überkauft sich mit %d!" % d["dealer_total"]
	else:
		_status.text = "Dealer hat %d." % d["dealer_total"]
	Game.release_display()
	var net: int = d["total_return"] - d["total_stake"]
	celebrate(net, d["total_stake"])
	main.after_round()
	await get_tree().create_timer(0.6 / Game.anim_speed(), true).timeout
	# Einsatz fuer die naechste Runde vorschlagen
	if last_bet <= Game.wallet.get_balance():
		pending_bet = last_bet
	_status.text += "  Neuer Einsatz bereit – „Austeilen“ für die nächste Runde."


func _unhandled_input(event: InputEvent) -> void:
	if is_top() and _bet_panel.visible:
		if event.is_action_pressed("chip_prev"):
			rack.cycle(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("chip_next"):
			rack.cycle(1)
			get_viewport().set_input_as_handled()
			return
	super(event)


## Beschriftung auf dem Filz.
class FeltText extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(640, -260)
		draw_arc(c, 640, deg_to_rad(40), deg_to_rad(140), 96, Color(1, 0.85, 0.4, 0.35), 3.0, true)
		draw_arc(c, 690, deg_to_rad(44), deg_to_rad(136), 96, Color(1, 0.85, 0.4, 0.2), 2.0, true)
		var f := UiTheme.title_font
		var t1 := "BLACKJACK ZAHLT 3 ZU 2"
		var w1 := f.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(f, Vector2(640 - w1 / 2, 230), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.86, 0.5, 0.55))
		var t2 := "Dealer steht auf allen 17  •  Versicherung zahlt 2 zu 1"
		var f2 := UiTheme.body_font
		var w2 := f2.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(f2, Vector2(640 - w2 / 2, 290), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.35))
		draw_arc(Vector2(640, 480), 46, 0, TAU, 48, Color(1, 0.86, 0.5, 0.4), 2.5, true)


## Kartenschlitten oben rechts.
class ShoeGraphic extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 150, 150), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(-4, -4, 150, 150), Color("2a1a10"))
		draw_rect(Rect2(6, 6, 130, 130), Color("7a1428"))
		draw_rect(Rect2(14, 14, 114, 114), Color("e9b949"), false, 2.0)
		draw_rect(Rect2(-4, -4, 150, 150), Color("c9963c"), false, 3.0)


## Chipstapel fuer den aktuellen Einsatz.
class BetStack extends Node2D:
	var amount := 0:
		set(v):
			amount = v
			queue_redraw()

	func _draw() -> void:
		if amount <= 0:
			return
		var rest := amount
		var y := 0.0
		var count := 0
		var values := ChipRack.VALUES.duplicate()
		values.reverse()
		for v: int in values:
			while rest >= v and count < 12:
				draw_texture_rect(UiKit.chip_texture(str(v)), Rect2(-26, -26 - y, 52, 52), false)
				rest -= v
				y += 5
				count += 1
		if rest > 0 and count < 12:
			draw_texture_rect(UiKit.chip_texture("own"), Rect2(-26, -26 - y, 52, 52), false)
		var txt := Game.format_money(amount, false)
		var f := UiTheme.body_font
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_rect(Rect2(-w / 2 - 6, 30, w + 12, 24), Color(0, 0, 0, 0.7))
		draw_string(f, Vector2(-w / 2, 48), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiTheme.GOLD_LIGHT)
