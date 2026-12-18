class_name MainMenu
extends MenuScreen
## Hauptmenue: Neues Spiel, Fortsetzen, Bestenliste, Statistik, Einstellungen, Credits, Beenden.

var _first: Button


func build_content() -> void:
	Audio.play_music("menu")
	content.add_child(UiKit.title("Golden Lounge", 64))
	var sub := UiKit.label("Casino", 26, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_font_override("font", UiTheme.title_font)
	content.add_child(sub)
	var buttons: Array = []
	var has_run := Game.session.has_saved_run()
	if has_run:
		var b := UiKit.button("Fortsetzen  (%s)" % Game.format_money(Game.session.saved_run_balance()), _on_continue)
		buttons.append(b)
	buttons.append(UiKit.button("Neues Spiel", _on_new))
	buttons.append(UiKit.button("Bestenliste", func() -> void: main.show_screen(LeaderboardScreen.new())))
	buttons.append(UiKit.button("Statistik & Erfolge", func() -> void: main.show_screen(StatsScreen.new())))
	buttons.append(UiKit.button("Einstellungen", func() -> void: main.show_screen(SettingsScreen.new())))
	buttons.append(UiKit.button("Credits", func() -> void: main.show_screen(CreditsScreen.new())))
	if not OS.has_feature("web"):
		buttons.append(UiKit.button("Beenden", func() -> void: main.quit_game()))
	for b: Button in buttons:
		content.add_child(b)
	_first = buttons[0]
	UiKit.chain_focus(buttons)


func first_focus() -> Control:
	return _first


func _on_continue() -> void:
	main.continue_run()


func _on_new() -> void:
	main.show_screen(NewGameScreen.new())


func on_back() -> void:
	pass
