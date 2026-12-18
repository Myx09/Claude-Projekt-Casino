class_name CreditsScreen
extends MenuScreen
## Credits: Mitwirkende, verwendete Werkzeuge und Ressourcen mit Lizenzen. Scrollt automatisch.

var _scroll: ScrollContainer
var _back: Button
var _auto := true

const TEXT := """[center][b]Golden Lounge Casino[/b]
Version 1.0 • 2026

[b]Idee, Auftrag & Spielfiguren-/Chip-/Hintergrund-Grafiken[/b]
Myx09

[b]Programmierung, Spieldesign, Karten- und Kartengrafik, Map, Sounds & Musik[/b]
Claude (Anthropic) – entwickelt mit Claude Code

[b]Engine[/b]
Godot Engine 4.8 – MIT-Lizenz
© 2014-present Godot Engine contributors, © 2007-2014 Juan Linietsky, Ariel Manzur

[b]Schriftarten[/b]
Cinzel – © The Cinzel Project Authors, SIL Open Font License 1.1
Nunito – © The Nunito Project Authors, SIL Open Font License 1.1

[b]Soundeffekte & Musik[/b]
Prozedural synthetisiert mit Python (scripts/build/gen_audio.py),
konvertiert mit FFmpeg (LGPL/GPL)

[b]Werkzeuge[/b]
Git • Node.js • FFmpeg • Godot MCP Toolkit • LibreOffice (Dokumentation)

[b]Hinweis[/b]
Dieses Spiel verwendet ausschließlich Spielgeld („Taler“).
Es gibt keine Echtgeld-Einsätze und keine realen Gewinne.
Glücksspiel kann süchtig machen – spiele verantwortungsvoll.

Danke fürs Spielen![/center]
"""


func build_content() -> void:
	content.add_child(UiKit.title("Credits", 52))
	var panel := UiKit.panel(Vector2(640, 400))
	content.add_child(panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.text = TEXT
	rt.custom_minimum_size = Vector2(600, 0)
	rt.add_theme_color_override("default_color", UiTheme.CREAM)
	_scroll.add_child(rt)
	_scroll.gui_input.connect(func(_e: InputEvent) -> void: _auto = false)
	_back = UiKit.button("Zurück", go_back, 220)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_back)


func _process(delta: float) -> void:
	if _auto and _scroll != null:
		_scroll.scroll_vertical += int(ceil(delta * 30.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		_auto = false
		_scroll.scroll_vertical += 60 if event.is_action_pressed("ui_down") else -60
		get_viewport().set_input_as_handled()
		return
	super(event)


func first_focus() -> Control:
	return _back


func on_back() -> void:
	go_back()
