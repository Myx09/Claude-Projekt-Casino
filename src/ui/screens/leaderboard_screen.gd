class_name LeaderboardScreen
extends MenuScreen
## Lokale Bestenliste (Top 10). Nach dem Beenden eines Runs wird der neue Eintrag hervorgehoben.

var highlight_rank := -1
var _back: Button


func build_content() -> void:
	content.add_child(UiKit.title("Bestenliste", 52))
	if highlight_rank > 0:
		content.add_child(UiKit.label("Glückwunsch! Platz %d" % highlight_rank, 24, UiTheme.WIN, HORIZONTAL_ALIGNMENT_CENTER))
	elif highlight_rank == 0:
		content.add_child(UiKit.label("Run gespeichert – diesmal nicht in den Top 10.", 22, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var panel := UiKit.panel(Vector2(600, 0))
	content.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	panel.add_child(grid)
	for h in ["#", "Name", "Punkte", "Datum"]:
		grid.add_child(UiKit.label(h, 20, UiTheme.GOLD))
	var lb := Game.session.leaderboard
	if lb.entries.is_empty():
		grid.add_child(UiKit.label("–", 20))
		grid.add_child(UiKit.label("Noch keine Einträge", 20, UiTheme.MUTED))
		grid.add_child(Control.new())
		grid.add_child(Control.new())
	for i in lb.entries.size():
		var e: Dictionary = lb.entries[i]
		var col := UiTheme.WIN if i + 1 == highlight_rank else (UiTheme.GOLD_LIGHT if i < 3 else UiTheme.CREAM)
		grid.add_child(UiKit.label("%d." % (i + 1), 20, col))
		grid.add_child(UiKit.label(e["name"], 20, col))
		grid.add_child(UiKit.label(Game.format_money(int(e["score"])), 20, col))
		grid.add_child(UiKit.label(str(e["date"]), 18, UiTheme.MUTED))
	_back = UiKit.button("Zurück", go_back, 220)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_back)


func first_focus() -> Control:
	return _back


func on_back() -> void:
	go_back()
