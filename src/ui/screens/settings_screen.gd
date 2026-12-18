class_name SettingsScreen
extends MenuScreen
## Einstellungen: Musik/Soundeffekte (an/aus + Lautstaerke), Vollbild, Touch-Steuerung,
## Vibration, schnelle Animationen, FPS-Anzeige.

var _first: Control


func build_content() -> void:
	content.add_child(UiKit.title("Einstellungen", 50))
	var s := Game.settings
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	var controls: Array = []
	_first = _toggle(grid, "Musik", s.music_enabled, func(v: bool) -> void: s.music_enabled = v)
	controls.append(_first)
	controls.append(_slider(grid, "Musik-Lautstärke", s.music_volume, func(v: float) -> void: s.music_volume = v))
	controls.append(_toggle(grid, "Soundeffekte", s.sfx_enabled, func(v: bool) -> void: s.sfx_enabled = v))
	controls.append(_slider(grid, "Effekt-Lautstärke", s.sfx_volume, func(v: float) -> void:
		s.sfx_volume = v
		Audio.play("chip_place")))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		controls.append(_toggle(grid, "Vollbild", s.fullscreen, func(v: bool) -> void: s.fullscreen = v))
	var opt := OptionButton.new()
	opt.add_item("Automatisch", GameSettings.TouchMode.AUTO)
	opt.add_item("Immer an", GameSettings.TouchMode.ON)
	opt.add_item("Aus", GameSettings.TouchMode.OFF)
	opt.selected = s.touch_mode
	opt.custom_minimum_size = Vector2(240, 48)
	opt.item_selected.connect(func(i: int) -> void:
		s.touch_mode = i as GameSettings.TouchMode
		Game.save_settings())
	grid.add_child(UiKit.label("Touch-Steuerung", 22))
	grid.add_child(opt)
	controls.append(opt)
	if OS.has_feature("mobile"):
		controls.append(_toggle(grid, "Vibration", s.vibration, func(v: bool) -> void: s.vibration = v))
	controls.append(_toggle(grid, "Schnelle Animationen", s.fast_animations, func(v: bool) -> void: s.fast_animations = v))
	controls.append(_toggle(grid, "FPS anzeigen", s.show_fps, func(v: bool) -> void: s.show_fps = v))
	var hint := UiKit.label("Steuerung: WASD/Pfeiltasten laufen • E interagieren • Esc Pause\nGamepad/DPad: Steuerkreuz • A interagieren • Start Pause", 17, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(hint)
	var back := UiKit.button("Zurück", go_back, 220)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(back)
	controls.append(back)
	UiKit.chain_focus(controls)


func _toggle(grid: GridContainer, text: String, value: bool, setter: Callable) -> CheckButton:
	grid.add_child(UiKit.label(text, 22))
	var c := CheckButton.new()
	c.button_pressed = value
	c.text = "An" if value else "Aus"
	c.focus_mode = Control.FOCUS_ALL
	c.toggled.connect(func(v: bool) -> void:
		setter.call(v)
		c.text = "An" if v else "Aus"
		Audio.play("ui_click")
		Game.save_settings())
	grid.add_child(c)
	return c


func _slider(grid: GridContainer, text: String, value: float, setter: Callable) -> HSlider:
	grid.add_child(UiKit.label(text, 22))
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = value
	sl.custom_minimum_size = Vector2(240, 36)
	sl.focus_mode = Control.FOCUS_ALL
	sl.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		Game.save_settings())
	grid.add_child(sl)
	return sl


func first_focus() -> Control:
	return _first


func on_back() -> void:
	go_back()
