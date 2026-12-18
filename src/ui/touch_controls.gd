class_name TouchControls
extends Control
## Touch-Steuerung fuer Android/Browser auf Tablets: schwebender Joystick (linke Bildschirmhaelfte)
## und ein Interaktionsknopf rechts. Multitouch: Joystick und Knopf funktionieren gleichzeitig.
## Der Joystick speist dieselben Eingabe-Aktionen wie Tastatur/DPad (Input.action_press mit Staerke).

const RADIUS := 80.0
const DEAD := 0.18

var _touch_index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _btn: TouchScreenButton
var _btn_label: Label
var _active := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn = TouchScreenButton.new()
	_btn.texture_normal = _circle_texture(64, Color(0.48, 0.08, 0.16, 0.85), Color(0.91, 0.73, 0.29))
	_btn.texture_pressed = _circle_texture(64, Color(0.75, 0.55, 0.15, 0.95), Color(1, 0.9, 0.6))
	_btn.action = "interact"
	_btn.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	add_child(_btn)
	_btn_label = UiKit.title("E", 46)
	_btn_label.size = Vector2(128, 128)
	_btn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_btn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn.add_child(_btn_label)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var vs := get_viewport_rect().size
	_btn.position = Vector2(vs.x - 128 - 48, vs.y - 128 - 60)


static func _circle_texture(r: int, fill: Color, border: Color) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var c := fill if d < r - 5 else border
			c.a *= clampf(r - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func set_active(on: bool) -> void:
	_active = on
	_btn.visible = on
	if not on:
		_release()


func pulse_interact() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.tween_property(_btn, "scale", Vector2.ONE * 1.15, 0.12)
	tw.tween_property(_btn, "scale", Vector2.ONE, 0.18)


func _input(event: InputEvent) -> void:
	if not visible or not _active:
		return
	var vs := get_viewport_rect().size
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch_index < 0 and t.position.x < vs.x * 0.5 and t.position.y > 90:
			_touch_index = t.index
			_origin = t.position
			_knob = Vector2.ZERO
			queue_redraw()
		elif not t.pressed and t.index == _touch_index:
			_release()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch_index:
			_knob = (d.position - _origin).limit_length(RADIUS)
			_apply()
			queue_redraw()


func _apply() -> void:
	var v := _knob / RADIUS
	_set_axis("move_left", "move_right", v.x)
	_set_axis("move_up", "move_down", v.y)


func _set_axis(neg: String, pos: String, value: float) -> void:
	if value < -DEAD:
		Input.action_press(neg, minf(1.0, -value))
		Input.action_release(pos)
	elif value > DEAD:
		Input.action_press(pos, minf(1.0, value))
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _release() -> void:
	_touch_index = -1
	_knob = Vector2.ZERO
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var vs := get_viewport_rect().size
	var base := _origin if _touch_index >= 0 else Vector2(150, vs.y - 160)
	var alpha := 0.55 if _touch_index >= 0 else 0.28
	draw_circle(base, RADIUS, Color(0, 0, 0, alpha * 0.6))
	draw_arc(base, RADIUS, 0, TAU, 48, Color(0.91, 0.73, 0.29, alpha + 0.2), 3.0, true)
	draw_circle(base + _knob, 34, Color(0.91, 0.73, 0.29, alpha + 0.25))
	draw_circle(base + _knob, 26, Color(0.48, 0.08, 0.16, alpha + 0.3))
