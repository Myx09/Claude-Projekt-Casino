class_name NewGameScreen
extends MenuScreen
## Neues Spiel: Spielfigur waehlen (zwei weitere werden freigespielt) und Run starten.

var _cards: Array[Button] = []
var _selected := 0
var _start: Button
var _info: Label


func build_content() -> void:
	content.add_child(UiKit.title("Neues Spiel", 52))
	content.add_child(UiKit.label("Wähle deine Spielfigur – jeder Run startet mit %s." % Game.format_money(RunState.START_BALANCE), 20, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var row := UiKit.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	_selected = Game.profile.last_character if Game.profile.is_character_unlocked(Game.profile.last_character) else 0
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 210)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		var v := UiKit.vbox(2)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var pic := AnimatedPortrait.new(i)
		pic.custom_minimum_size = Vector2(150, 150)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
		var unlocked := Game.profile.is_character_unlocked(i)
		var nl := UiKit.label(PlayerProfile.CHARACTER_NAMES[i] if unlocked else "Gesperrt", 22,
			UiTheme.GOLD_LIGHT if unlocked else UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nl)
		if not unlocked:
			pic.modulate = Color(0.15, 0.15, 0.15, 0.9)
		b.pressed.connect(_select.bind(i))
		b.focus_entered.connect(_show_info.bind(i))
		row.add_child(b)
		_cards.append(b)
	_info = UiKit.label("", 19, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(620, 54)
	content.add_child(_info)
	if Game.session.has_saved_run():
		var warn := UiKit.label("Achtung: Dein laufender Run (%s) wird ohne Bestenlisten-Eintrag verworfen." % Game.format_money(Game.session.saved_run_balance()), 18, UiTheme.LOSE, HORIZONTAL_ALIGNMENT_CENTER)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.custom_minimum_size = Vector2(620, 0)
		content.add_child(warn)
	var actions := UiKit.hbox(16)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(actions)
	actions.add_child(UiKit.button("Zurück", on_back, 180))
	_start = UiKit.button("Run starten", _on_start, 260)
	actions.add_child(_start)
	_select(_selected, false)


func first_focus() -> Control:
	return _cards[_selected]


func _select(i: int, sound: bool = true) -> void:
	_selected = i
	for k in _cards.size():
		_cards[k].button_pressed = k == i
	_show_info(i)
	var ok := Game.profile.is_character_unlocked(i)
	_start.disabled = not ok
	if sound and ok:
		Audio.play("chip_place")


func _show_info(i: int) -> void:
	var p := Game.profile
	if p.is_character_unlocked(i):
		_info.text = "%s – bereit für die Lounge." % PlayerProfile.CHARACTER_NAMES[i]
	else:
		_info.text = "Freischalten: %s  (%d %%)" % [PlayerProfile.UNLOCKS[i]["text"], int(p.unlock_progress(i) * 100)]


func _on_start() -> void:
	if not Game.profile.is_character_unlocked(_selected):
		Audio.play("error")
		return
	Audio.play("chip_stack")
	main.start_new_run(_selected)


func on_back() -> void:
	main.show_screen(MainMenu.new())


## Animierte Vorschau einer Spielfigur (Idle-Animation).
class AnimatedPortrait extends Control:
	var _index: int
	var _frames: Array[AtlasTexture] = []
	var _t := 0.0
	var _f := 0

	func _init(index: int) -> void:
		_index = index
		for f in [0, 1]:
			_frames.append(CharacterFrames.frame(index, f))

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.45:
			_t = 0.0
			_f = (_f + 1) % _frames.size()
			queue_redraw()

	func _draw() -> void:
		var tex := _frames[_f]
		var s := tex.get_size()
		var k := minf(size.x / s.x, size.y / s.y) * 0.95
		var r := Rect2((size - s * k) / 2, s * k)
		draw_texture_rect(tex, r, false)
