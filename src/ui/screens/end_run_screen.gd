class_name EndRunScreen
extends Screen
## "Run beenden": Score (= Kontostand) anzeigen, Namen eingeben, in die Bestenliste eintragen.
## Der Button wird nach dem ersten Druck gesperrt -> kein mehrfaches Eintragen.

var _name: LineEdit
var _submit: Button
var _cancel: Button
var _busy := false


func build() -> void:
	add_child(UiKit.dim_background(0.75))
	var panel := UiKit.panel(Vector2(620, 0))
	add_child(UiKit.centered(panel))
	var m := UiKit.margin(14)
	panel.add_child(m)
	var v := UiKit.vbox(14)
	m.add_child(v)
	v.add_child(UiKit.title("Run beenden", 46))
	var w := Game.wallet
	var at_risk := w.get_amount_at_risk()
	var score := w.get_balance() + _refundable()
	v.add_child(UiKit.label("Dein Score", 22, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var sl := UiKit.title(Game.format_money(score), 48)
	sl.add_theme_color_override("font_color", UiTheme.WIN)
	v.add_child(sl)
	if at_risk > _refundable():
		v.add_child(UiKit.label("Hinweis: Einsätze einer laufenden Runde verfallen.", 18, UiTheme.LOSE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.label("Name für die Bestenliste:", 20))
	_name = LineEdit.new()
	_name.max_length = Leaderboard.MAX_NAME_LENGTH
	_name.text = Leaderboard.DEFAULT_NAME
	_name.select_all_on_focus = true
	_name.custom_minimum_size = Vector2(0, 56)
	_name.virtual_keyboard_enabled = true
	_name.text_submitted.connect(func(_t: String) -> void: _on_submit())
	v.add_child(_name)
	var row := UiKit.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	_cancel = UiKit.button("Weiterspielen", close, 220)
	_submit = UiKit.button("Eintragen & beenden", _on_submit, 300)
	row.add_child(_cancel)
	row.add_child(_submit)
	_name.focus_neighbor_bottom = _name.get_path_to(_submit)
	_submit.focus_neighbor_top = _submit.get_path_to(_name)
	_cancel.focus_neighbor_top = _cancel.get_path_to(_name)


func _refundable() -> int:
	return Game.wallet.get_saveable_balance() - Game.wallet.get_balance()


func first_focus() -> Control:
	return _submit


func _on_submit() -> void:
	if _busy:
		return
	_busy = true
	_submit.disabled = true
	_cancel.disabled = true
	main.close_all_overlays()
	var rank := Game.session.end_run(_name.text)
	if rank < 0:
		Audio.play("error")
		main.goto_main_menu()
		return
	main.end_run_finished(rank)


func on_back() -> void:
	close()
