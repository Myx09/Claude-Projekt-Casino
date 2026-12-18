class_name PauseMenu
extends Screen
## Pausemenue mit Zugang zu allen anderen Menues.

var _first: Button


func build() -> void:
	add_child(UiKit.dim_background(0.65))
	var panel := UiKit.panel(Vector2(440, 0))
	add_child(UiKit.centered(panel))
	var m := UiKit.margin(12)
	panel.add_child(m)
	var v := UiKit.vbox(10)
	m.add_child(v)
	v.add_child(UiKit.title("Pause", 50))
	v.add_child(UiKit.label("Kontostand: %s" % Game.format_money(Game.wallet.get_balance()), 22, UiTheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	var buttons: Array = []
	_first = UiKit.button("Weiterspielen", close)
	buttons.append(_first)
	buttons.append(UiKit.button("Spielregeln", func() -> void: main.open_overlay(RulesDialog.new("all"))))
	buttons.append(UiKit.button("Einstellungen", func() -> void: main.open_submenu(SettingsScreen.new())))
	buttons.append(UiKit.button("Bestenliste", func() -> void: main.open_submenu(LeaderboardScreen.new())))
	buttons.append(UiKit.button("Statistik & Erfolge", func() -> void: main.open_submenu(StatsScreen.new())))
	buttons.append(UiKit.button("Run beenden", func() -> void: main.open_overlay(EndRunScreen.new())))
	buttons.append(UiKit.button("Speichern & Hauptmenü", func() -> void: main.goto_main_menu()))
	if not OS.has_feature("web"):
		buttons.append(UiKit.button("Speichern & Spiel beenden", func() -> void: main.quit_game()))
	for b: Button in buttons:
		v.add_child(b)
	UiKit.chain_focus(buttons)


func first_focus() -> Control:
	return _first


func on_back() -> void:
	close()
