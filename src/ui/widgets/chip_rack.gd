class_name ChipRack
extends HBoxContainer
## Chip-Auswahl (5 ... 10000 + OWN). Chips, die das verfuegbare Guthaben uebersteigen,
## sind gesperrt; die Auswahl springt automatisch auf den groessten noch moeglichen Chip.

signal selection_changed(amount: int)
## Wird ausgeloest, wenn im OWN-Dialog ein Betrag bestaetigt wurde.
signal own_confirmed(amount: int)

const VALUES := [5, 10, 25, 50, 100, 250, 500, 1000, 10000]

var selected_amount := 5
var custom_amount := 0
var _buttons: Array[ChipButton] = []
var _own: ChipButton
var _available := 0
var _own_selected := false


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_CENTER
	for v: int in VALUES:
		var b := ChipButton.new(str(v), v)
		b.pressed.connect(_pick.bind(b))
		add_child(b)
		_buttons.append(b)
	_own = ChipButton.new("own", 0)
	_own.pressed.connect(_on_own)
	add_child(_own)
	_buttons.append(_own)
	refresh()


func buttons() -> Array[ChipButton]:
	return _buttons


func first_button() -> ChipButton:
	for b in _buttons:
		if b.button_pressed:
			return b
	return _buttons[0]


## Aktualisiert gesperrte Chips anhand des aktuell verfuegbaren Guthabens.
func refresh(available: int = -1) -> void:
	_available = Game.wallet.get_balance() if available < 0 else available
	for b in _buttons:
		if b == _own:
			b.disabled = _available <= 0
		else:
			b.disabled = b.value > _available
	if _own_selected and (custom_amount <= 0 or custom_amount > _available):
		_own_selected = false
		custom_amount = 0
	if not _own_selected and selected_amount > _available:
		selected_amount = 0
		for v: int in VALUES:
			if v <= _available:
				selected_amount = v
	if not _own_selected and selected_amount == 0 and _available > 0 and _available < VALUES[0]:
		# Rest unter 5 Talern: automatisch als eigener Einsatz anbieten
		custom_amount = _available
		_own_selected = true
	_own.value = custom_amount
	_update_pressed()


func amount() -> int:
	return custom_amount if _own_selected else selected_amount


func _pick(b: ChipButton) -> void:
	if b.disabled:
		return
	_own_selected = false
	selected_amount = b.value
	Audio.play("chip_place")
	_update_pressed()
	selection_changed.emit(amount())


func cycle(dir: int) -> void:
	var enabled := _buttons.filter(func(b: ChipButton) -> bool: return not b.disabled and b != _own)
	if enabled.is_empty():
		return
	var idx := 0
	for i in enabled.size():
		if enabled[i].value == selected_amount:
			idx = i
	_pick(enabled[clampi(idx + dir, 0, enabled.size() - 1)])


func _on_own() -> void:
	var dlg := OwnBetDialog.new(_available, custom_amount)
	dlg.confirmed.connect(func(a: int) -> void:
		custom_amount = a
		_own_selected = true
		_own.value = a
		_update_pressed()
		own_confirmed.emit(a)
		selection_changed.emit(amount()))
	Main.instance.open_overlay(dlg)
	_update_pressed()


func _update_pressed() -> void:
	for b in _buttons:
		b.set_pressed_no_signal(b == _own if _own_selected else (b != _own and b.value == selected_amount))
		b.queue_redraw()


## Ein einzelner Chip als fokussierbarer Button.
class ChipButton extends Button:
	var chip_name: String
	var value: int
	var _tex: Texture2D

	func _init(p_name: String, p_value: int) -> void:
		chip_name = p_name
		value = p_value
		_tex = UiKit.chip_texture(p_name)
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(74, 80)
		flat = true
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		tooltip_text = "Eigener Betrag" if p_name == "own" else "%s Taler" % p_name
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2 - Vector2(0, 4)
		var r := 32.0
		var lift := -6.0 if button_pressed else 0.0
		if button_pressed:
			draw_circle(c + Vector2(0, lift), r + 5, Color(1.0, 0.86, 0.4, 0.9))
		if has_focus():
			draw_arc(c + Vector2(0, lift), r + 8, 0, TAU, 40, Color(1, 1, 1, 0.95), 3.0, true)
		draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.35))
		var mod := Color(0.35, 0.35, 0.35, 0.7) if disabled else Color.WHITE
		draw_texture_rect(_tex, Rect2(c + Vector2(-r, -r + lift), Vector2(r, r) * 2), false, mod)
		if chip_name == "own" and value > 0:
			var f := UiTheme.body_font
			var txt := Game.format_money(value, false)
			var fs := 15
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_rect(Rect2(Vector2(c.x - w / 2 - 4, size.y - 20), Vector2(w + 8, 18)), Color(0, 0, 0, 0.7))
			draw_string(f, Vector2(c.x - w / 2, size.y - 6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.GOLD_LIGHT)
