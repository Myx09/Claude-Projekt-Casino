class_name MenuScreen
extends Screen
## Vollbild-Menue mit dem Titel-Hintergrundbild. Inhalte kommen in [member content]
## (rechte, gruene Flaeche des Bildes).

var content: VBoxContainer
var _bg: TextureRect


func build() -> void:
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/ui/title_background.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var sparkles := Sparkles.new()
	sparkles.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sparkles)
	# Bereich rechts von Roulette-Rad: ca. 34%..93% der Breite
	var area := Control.new()
	area.anchor_left = 0.36
	area.anchor_right = 0.92
	area.anchor_top = 0.1
	area.anchor_bottom = 0.92
	add_child(area)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.add_child(center)
	# Halbtransparente Tafel hinter dem Inhalt: Text bleibt vor dem detailreichen Bild lesbar
	var plate := PanelContainer.new()
	var plate_style := UiTheme.box(Color(0.02, 0.07, 0.05, 0.72), Color(0.91, 0.73, 0.29, 0.55), 2, 16)
	plate_style.set_content_margin_all(22)
	plate.add_theme_stylebox_override("panel", plate_style)
	center.add_child(plate)
	content = UiKit.vbox(10)
	content.custom_minimum_size = Vector2(520, 0)
	plate.add_child(content)
	build_content()


func build_content() -> void:
	pass


## Kleine Lichtfunken ueber dem Hintergrund (ein Node, ein Draw-Aufruf pro Frame).
class Sparkles extends Control:
	var _pts: Array[Vector3] = []
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 26:
			_pts.append(Vector3(rng.randf(), rng.randf(), rng.randf() * TAU))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var s := size
		for p in _pts:
			var a := 0.5 + 0.5 * sin(_t * 1.7 + p.z)
			var pos := Vector2(p.x * s.x, p.y * s.y)
			var r := 2.0 + 3.0 * a
			var c := Color(1.0, 0.88, 0.55, a * 0.8)
			draw_line(pos - Vector2(r * 2, 0), pos + Vector2(r * 2, 0), c, 1.5)
			draw_line(pos - Vector2(0, r * 2), pos + Vector2(0, r * 2), c, 1.5)
			draw_circle(pos, r * 0.6, Color(1, 1, 0.9, a))
