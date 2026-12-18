class_name Tutorial
extends PanelContainer
## Kurzes Tutorial beim ersten Spielen (4 Schritte, jederzeit ueberspringbar).
## Im Casino erscheint es oben; an einem Spieltisch nur als schmale, nicht klickbare Leiste
## am unteren Rand (es darf nie Tableau oder Knoepfe verdecken). Waehrend Pause und Dialogen
## ist es ausgeblendet.

const STEP_CHIPS := 2
const LAST_SHOWN_SECONDS := 9.0

var _step := 0
var _label: Label
var _head: HBoxContainer
var _start_pos := Vector2.ZERO
var _steps: Array[String] = []
var _compact := false
var _laid_out := false
var _last_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var touch := Game.touch_controls_wanted()
	_steps = [
		"Willkommen in der Golden Lounge!\nLaufe mit %s." % ("dem Joystick links unten" if touch else "WASD, den Pfeiltasten oder dem Steuerkreuz"),
		"Gehe zu einem Spieltisch – der Bereich davor leuchtet golden.\nDrücke dann %s." % ("den runden E-Knopf" if touch else "E (Gamepad: A)"),
		"Wähle unten einen Chip und setze ihn. Mit OWN gibst du einen eigenen Betrag ein. Die Spielregeln findest du oben über „Regeln“.",
		"Super! Deinen Run beendest du an der KASSE (links unten) oder im Pausemenü.\nDein Kontostand wird automatisch gespeichert. Viel Glück!",
	]
	add_theme_stylebox_override("panel", UiTheme.box(Color(0.03, 0.1, 0.07, 0.93), UiTheme.GOLD, 2, 14, 8))
	var v := UiKit.vbox(6)
	add_child(v)
	_head = UiKit.hbox(10)
	v.add_child(_head)
	var t := UiKit.label("Tutorial", 20, UiTheme.GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(t)
	var skip := UiKit.button("Überspringen", _finish, 0)
	skip.custom_minimum_size = Vector2(0, 36)
	skip.add_theme_font_size_override("font_size", 16)
	skip.focus_mode = Control.FOCUS_NONE
	_head.add_child(skip)
	_label = UiKit.label("", 20)
	_label.custom_minimum_size = Vector2(640, 0)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_label)
	_show()
	await get_tree().process_frame
	if Main.instance.world != null:
		_start_pos = Main.instance.world.player.global_position


func _show() -> void:
	_label.text = _steps[_step]
	_last_timer = 0.0
	_laid_out = false   # Groesse neu berechnen
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	Audio.play("interact", 1.3, -8)


func _process(delta: float) -> void:
	var overlays := Main.instance.overlays
	var at_table := not overlays.is_empty() and overlays[-1] is GameOverlay
	if overlays.is_empty():
		visible = true
		_set_compact(false)
	elif at_table and _step == STEP_CHIPS:
		visible = true
		_set_compact(true)
	else:
		visible = false   # Pause, Dialoge, oder Schritt passt nicht zum Tisch
	if _step == 0 and Main.instance.world != null:
		var p := Main.instance.world.player
		if _start_pos != Vector2.ZERO and p.global_position.distance_to(_start_pos) > 160:
			_next()
	if _step == _steps.size() - 1 and visible:
		_last_timer += delta
		if _last_timer > LAST_SHOWN_SECONDS:
			_finish()


func _set_compact(on: bool) -> void:
	if on == _compact and _laid_out:
		return
	_laid_out = true
	_compact = on
	_head.visible = not on
	mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	_label.add_theme_font_size_override("font_size", 16 if on else 20)
	_label.custom_minimum_size = Vector2(900 if on else 640, 0)
	reset_size()
	var vs := get_viewport_rect().size
	if on:
		position = Vector2((vs.x - size.x) / 2, vs.y - size.y - 2)
		self_modulate.a = 0.85
	else:
		position = Vector2((vs.x - size.x) / 2, 84)
		self_modulate.a = 1.0


func notify(what: String) -> void:
	if (_step == 1 and what == "table_opened") or (_step == STEP_CHIPS and what == "bet_placed"):
		_next()


func _next() -> void:
	_step += 1
	if _step >= _steps.size():
		_finish()
		return
	_show()


func _finish() -> void:
	Game.profile.tutorial_done = true
	Game.session.save_profile()
	if Main.instance.tutorial == self:
		Main.instance.tutorial = null
	queue_free()
