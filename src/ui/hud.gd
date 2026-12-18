class_name Hud
extends Control
## Anzeige im Casino: Kontostand (zaehlt animiert), Pause-Knopf, Interaktions-Hinweis.

var _balance: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _shown := 0
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var top := PanelContainer.new()
	top.position = Vector2(14, 12)
	add_child(top)
	var h := UiKit.hbox(10)
	top.add_child(h)
	var chip := TextureRect.new()
	chip.texture = UiKit.chip_texture("1000")
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.custom_minimum_size = Vector2(40, 40)
	h.add_child(chip)
	_balance = UiKit.label("", 30, UiTheme.GOLD_LIGHT)
	h.add_child(_balance)
	var pause := UiKit.button("II", func() -> void: Main.instance.open_pause_menu(), 64)
	pause.focus_mode = Control.FOCUS_NONE
	pause.tooltip_text = "Pause (Esc)"
	pause.custom_minimum_size = Vector2(56, 44)
	h.add_child(pause)
	_prompt = PanelContainer.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y = -96
	_prompt.visible = false
	add_child(_prompt)
	_prompt_label = UiKit.label("", 24, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.add_child(_prompt_label)
	_shown = Game.wallet.get_balance()
	_balance.text = Game.format_money(_shown)
	Game.displayed_balance_changed.connect(_on_balance)


func _on_balance(v: int) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_shown, float(_shown), float(v), 0.6)


func _set_shown(x: float) -> void:
	_shown = int(round(x))
	_balance.text = Game.format_money(_shown)


func set_prompt(s: TableStation) -> void:
	if s == null:
		_prompt.visible = false
		return
	var key := "Tippe auf (E):" if Game.touch_controls_wanted() else "[E]"
	if Input.get_connected_joypads().size() > 0 and not Game.touch_controls_wanted():
		key = "[E / A]"
	_prompt_label.text = "%s  %s" % [key, s.title]
	_prompt.visible = true
	_prompt.reset_size()
	_prompt.position.x = (get_viewport_rect().size.x - _prompt.size.x) / 2
	_prompt.position.y = get_viewport_rect().size.y - 110
	if Main.instance.touch != null:
		Main.instance.touch.pulse_interact()


func _unhandled_input(event: InputEvent) -> void:
	if Main.instance == null or not Main.instance.overlays.is_empty():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Main.instance.open_pause_menu()
