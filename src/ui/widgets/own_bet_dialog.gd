class_name OwnBetDialog
extends Screen
## Eingabe eines eigenen Einsatzes ("OWN") mit Ziffernblock - bedienbar per Touch, Maus,
## Tastatur (Ziffern, Rueckschritt, Enter) und DPad. Ungueltige Betraege koennen nicht bestaetigt werden.

signal confirmed(amount: int)

const MAX_DIGITS := 12

var max_amount: int
var _value := ""
var _display: Label
var _msg: Label
var _ok: Button
var _first: Button


func _init(p_max: int, start_value: int = 0) -> void:
	super()
	max_amount = p_max
	_value = str(start_value) if start_value > 0 else ""


func build() -> void:
	add_child(UiKit.dim_background(0.7))
	var panel := UiKit.panel(Vector2(420, 0))
	add_child(UiKit.centered(panel))
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.title("Eigener Einsatz", 36))
	_display = UiKit.title("", 44)
	_display.add_theme_color_override("font_color", UiTheme.CREAM)
	v.add_child(_display)
	_msg = UiKit.label("", 18, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_msg)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for k in ["7", "8", "9", "4", "5", "6", "1", "2", "3", "<", "0", "MAX"]:
		var b := UiKit.button(k, _press.bind(k), 120)
		b.custom_minimum_size.y = 58
		grid.add_child(b)
		if k == "5":
			_first = b
	var row := UiKit.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	row.add_child(UiKit.button("Abbrechen", close, 170))
	_ok = UiKit.button("Setzen", _confirm, 170)
	row.add_child(_ok)
	_refresh()


func first_focus() -> Control:
	return _first


func _press(k: String) -> void:
	match k:
		"<":
			_value = _value.substr(0, maxi(0, _value.length() - 1))
		"MAX":
			_value = str(max_amount)
		_:
			if _value.length() < MAX_DIGITS:
				_value = (_value + k).lstrip("0")
	_refresh()


func amount() -> int:
	return int(_value) if _value.is_valid_int() else 0


static func validate(value: int, max_value: int) -> String:
	if value <= 0:
		return "Mindestens 1 Taler"
	if value > max_value:
		return "Höchstens %s verfügbar" % Game.format_money(max_value)
	return ""


func _refresh() -> void:
	var a := amount()
	_display.text = Game.format_money(a) if a > 0 else "0 Taler"
	var err := validate(a, max_amount)
	_msg.text = err if err != "" else "Verfügbar: %s" % Game.format_money(max_amount)
	_msg.add_theme_color_override("font_color", UiTheme.LOSE if err != "" and a > 0 else UiTheme.MUTED)
	_ok.disabled = err != ""


func _confirm() -> void:
	if validate(amount(), max_amount) != "":
		Audio.play("error")
		return
	confirmed.emit(amount())
	close()


func _unhandled_input(event: InputEvent) -> void:
	if is_top() and event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_0 and k <= KEY_9:
			_press(str(k - KEY_0))
			get_viewport().set_input_as_handled()
			return
		if k >= KEY_KP_0 and k <= KEY_KP_9:
			_press(str(k - KEY_KP_0))
			get_viewport().set_input_as_handled()
			return
		if k == KEY_BACKSPACE:
			_press("<")
			get_viewport().set_input_as_handled()
			return
	super(event)


func on_back() -> void:
	close()
