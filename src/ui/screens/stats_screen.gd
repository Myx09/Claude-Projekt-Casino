class_name StatsScreen
extends MenuScreen
## Persoenliche Rekorde, Statistiken und freischaltbare Spielfiguren.

var _back: Button


func build_content() -> void:
	content.add_child(UiKit.title("Statistik & Erfolge", 46))
	Game.session.sync_profile()
	var p := Game.profile
	var s := p.stats
	var panel := UiKit.panel(Vector2(640, 0))
	content.add_child(panel)
	var cols := UiKit.hbox(40)
	panel.add_child(cols)
	var rows_left := [
		["Bester Score", Game.format_money(s["best_score"])],
		["Höchster Kontostand", Game.format_money(s["highest_balance"])],
		["Größter Einzelgewinn", Game.format_money(s["biggest_win"])],
		["Runs gestartet / beendet", "%d / %d" % [s["runs_started"], s["runs_finished"]]],
		["Pleiten", str(s["bankruptcies"])],
		["Gesamteinsatz", Game.format_money(s["total_wagered"])],
	]
	var rows_right := [
		["Roulette-Runden", str(s["roulette_spins"])],
		["Roulette-Gewinne", str(s["roulette_wins"])],
		["Blackjack-Hände", str(s["blackjack_hands"])],
		["Gewonnene Hände", str(s["blackjack_wins"])],
		["Blackjacks", str(s["blackjacks"])],
		["Slot-Drehungen / Jackpots", "%d / %d" % [s["slots_spins"], s["slots_jackpots"]]],
	]
	for rows: Array in [rows_left, rows_right]:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		cols.add_child(g)
		for r: Array in rows:
			g.add_child(UiKit.label(r[0], 18, UiTheme.MUTED))
			g.add_child(UiKit.label(r[1], 19, UiTheme.GOLD_LIGHT))
	content.add_child(UiKit.label("Freischaltbare Spielfiguren", 24, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var row := UiKit.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	for i in 4:
		var v := UiKit.vbox(2)
		var pic := NewGameScreen.AnimatedPortrait.new(i)
		pic.custom_minimum_size = Vector2(96, 96)
		if not p.is_character_unlocked(i):
			pic.modulate = Color(0.15, 0.15, 0.15)
		v.add_child(pic)
		var txt: String = PlayerProfile.CHARACTER_NAMES[i] if p.is_character_unlocked(i) else "%d %%" % int(p.unlock_progress(i) * 100)
		v.add_child(UiKit.label(txt, 18, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.value = p.unlock_progress(i)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(120, 8)
		v.add_child(bar)
		var hint := UiKit.label(PlayerProfile.UNLOCKS[i]["text"], 13, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(130, 0)
		v.add_child(hint)
		row.add_child(v)
	_back = UiKit.button("Zurück", go_back, 220)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_back)


func first_focus() -> Control:
	return _back


func on_back() -> void:
	go_back()
