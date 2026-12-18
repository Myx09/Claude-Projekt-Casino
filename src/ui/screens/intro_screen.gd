class_name IntroScreen
extends Screen
## Intro: Titelbild mit animiertem Logo und fallenden Chips. Beliebige Taste/Beruehrung startet.

var _title: Label
var _hint: Label
var _chips: Array[Sprite2D] = []
var _speeds: Array[float] = []
var _done := false


func build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/title_background.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var chip_layer := Control.new()
	chip_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	chip_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chip_layer)
	var names := ["5", "10", "25", "50", "100", "250", "500", "1000", "10000"]
	for i in 18:
		var s := Sprite2D.new()
		s.texture = UiKit.chip_texture(names[i % names.size()])
		s.scale = Vector2.ONE * randf_range(0.3, 0.55)
		s.position = Vector2(randf_range(0, 1280), randf_range(-900, -60))
		s.rotation = randf() * TAU
		chip_layer.add_child(s)
		_chips.append(s)
		_speeds.append(randf_range(90, 190))
	var box := UiKit.vbox(6)
	box.anchor_left = 0.33
	box.anchor_right = 0.95
	box.anchor_top = 0.24
	box.anchor_bottom = 0.8
	add_child(box)
	var small := UiKit.label("WILLKOMMEN IN DER", 26, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	small.add_theme_font_override("font", UiTheme.title_font)
	box.add_child(small)
	_title = UiKit.title("Golden Lounge", 92)
	box.add_child(_title)
	var sub := UiKit.title("CASINO", 54)
	sub.add_theme_color_override("font_color", UiTheme.CREAM)
	box.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 50)
	box.add_child(spacer)
	_hint = UiKit.label("Drücke eine Taste oder tippe auf den Bildschirm", 26, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_hint)
	var info := UiKit.label("Nur Spielgeld – kein Echtgeld, keine Gewinne in der realen Welt.", 18, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(info)
	_title.pivot_offset = Vector2(300, 50)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 1.0)
	var pulse := create_tween().set_loops()
	pulse.tween_property(_hint, "modulate:a", 0.35, 0.9)
	pulse.tween_property(_hint, "modulate:a", 1.0, 0.9)
	Audio.play_music("menu", 2.0)


func _process(delta: float) -> void:
	var h := get_viewport_rect().size.y
	var w := get_viewport_rect().size.x
	for i in _chips.size():
		var c := _chips[i]
		c.position.y += _speeds[i] * delta
		c.rotation += delta * 0.8
		if c.position.y > h + 60:
			c.position = Vector2(randf_range(0, w), -60)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_continue()


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_continue()
	elif event is InputEventScreenTouch and event.pressed:
		_continue()


func _continue() -> void:
	if _done:
		return
	_done = true
	Audio.play("chip_stack")
	main.show_screen(MainMenu.new())
