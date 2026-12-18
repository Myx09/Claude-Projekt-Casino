class_name GameOverScreen
extends MenuScreen
## Game Over bei Kontostand 0.

var _first: Button


func build_content() -> void:
	content.add_child(UiKit.title("Pleite!", 76))
	var t := UiKit.label("Dein Kontostand ist auf 0 Taler gefallen.\nDer Run ist vorbei – aber die Lounge hat immer geöffnet.", 22, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(t)
	var w := Game.wallet
	var info := UiKit.label("Höchster Kontostand in diesem Run: %s\nGrößter Einzelgewinn: %s\nGesamteinsatz: %s" % [
		Game.format_money(w.peak_balance), Game.format_money(w.biggest_win), Game.format_money(w.total_wagered)],
		20, UiTheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(info)
	var dealer := NewGameScreen.AnimatedPortrait.new(CharacterFrames.DEALER)
	dealer.custom_minimum_size = Vector2(120, 120)
	content.add_child(dealer)
	_first = UiKit.button("Neuer Run", func() -> void: main.show_screen(NewGameScreen.new()), 280)
	_first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_first)
	var menu := UiKit.button("Hauptmenü", func() -> void: main.show_screen(MainMenu.new()), 280)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(menu)
	UiKit.chain_focus([_first, menu])
	Audio.play("lose")


func first_focus() -> Control:
	return _first


func on_back() -> void:
	main.show_screen(MainMenu.new())
