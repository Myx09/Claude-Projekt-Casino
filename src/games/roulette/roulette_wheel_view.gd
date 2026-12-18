class_name RouletteWheelView
extends Control
## Animiertes europaeisches Roulette-Rad. Rad und Kugel sind eigene Nodes; die Zahlen werden
## nur einmal gezeichnet, danach wird nur noch die Rotation veraendert (sehr guenstig).
## Das Ergebnis steht vorher fest; die Kugelbahn wird so berechnet, dass sie exakt im Zielfach landet.

signal spin_finished(result: int)

const POCKETS := 37
const SPIN_TIME := 5.6

var radius := 150.0
var _disk: Disk
var _ball: Node2D
var _t := -1.0
var _w0 := 0.0
var _b0 := 0.0
var _ball_travel := 0.0
var _result := 0
var _duration := SPIN_TIME
var _drop_played := false
var _wheel_angle := 0.0
var _idle_speed := 0.25


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim := Rim.new()
	rim.view = self
	add_child(rim)
	_disk = Disk.new()
	_disk.view = self
	add_child(_disk)
	_ball = Ball.new()
	add_child(_ball)
	resized.connect(_layout)
	_layout()
	_place_ball(-PI / 2, radius * 0.86)


func _layout() -> void:
	var c := size / 2
	for n: Node in get_children():
		(n as Node2D).position = c
	radius = minf(size.x, size.y) / 2 - 4
	for n: Node in get_children():
		n.queue_redraw()


func pocket_angle(number: int) -> float:
	return RouletteRules.pocket_index(number) * TAU / POCKETS


func is_spinning() -> bool:
	return _t >= 0.0


func spin_to(result: int) -> void:
	_result = result
	_duration = SPIN_TIME / Game.anim_speed()
	_t = 0.0
	_drop_played = false
	_w0 = _wheel_angle
	_b0 = fposmod(_ball.get_meta("angle", -PI / 2), TAU)
	# Zielwinkel der Kugel am Ende (absolut): Radwinkel am Ende + Fachwinkel (Fach 0 zeigt bei Radwinkel 0 nach oben)
	var target := _wheel_at(_duration) + pocket_angle(result) - PI / 2
	_ball_travel = fposmod(_b0 - target, TAU) + 6.0 * TAU   # Kugel laeuft gegen den Uhrzeigersinn
	Audio.play("wheel_spin", 1.0 / clampf(Game.anim_speed(), 1.0, 1.25))


func _wheel_at(t: float) -> float:
	# Rad: Startgeschwindigkeit 2.2 rad/s, wird langsamer
	var T := _duration
	return _w0 + 2.2 * t - 0.9 * t * t / T


func _process(delta: float) -> void:
	if _t < 0.0:
		_wheel_angle += _idle_speed * delta
		_disk.rotation = _wheel_angle
		if _ball.has_meta("locked"):
			_place_ball(_wheel_angle + pocket_angle(_result) - PI / 2, radius * 0.6)
		return
	_t += delta
	var u := clampf(_t / _duration, 0.0, 1.0)
	_wheel_angle = _wheel_at(minf(_t, _duration))
	_disk.rotation = _wheel_angle
	var eased := 1.0 - pow(1.0 - u, 3.0)
	var ang := _b0 - _ball_travel * eased
	var r_track := radius * 0.86
	var r_pocket := radius * 0.6
	var drop := smoothstep(0.62, 0.93, u)
	var r := lerpf(r_track, r_pocket, drop)
	if u > 0.62 and u < 0.97:
		r += absf(sin(u * 70.0)) * 10.0 * (1.0 - u) * 3.0
	_place_ball(ang, r)
	if u > 0.8 and not _drop_played:
		_drop_played = true
		Audio.play("ball_drop")
	if u >= 1.0:
		_t = -1.0
		_idle_speed = 2.2 - 0.9 * 2.0   # Restgeschwindigkeit, laeuft aus
		_ball.set_meta("locked", true)
		var tw := create_tween()
		tw.tween_property(self, "_idle_speed", 0.15, 3.0)
		spin_finished.emit(_result)


func unlock_ball() -> void:
	_ball.remove_meta("locked")


func _place_ball(angle: float, r: float) -> void:
	_ball.set_meta("angle", angle)
	_ball.position = size / 2 + Vector2(cos(angle), sin(angle)) * r


## Statischer Holzrand mit Kugelbahn.
class Rim extends Node2D:
	var view: RouletteWheelView

	func _draw() -> void:
		var r := view.radius
		draw_circle(Vector2(0, 6), r + 6, Color(0, 0, 0, 0.35))
		draw_circle(Vector2.ZERO, r + 4, Color("4a2a14"))
		draw_circle(Vector2.ZERO, r, Color("7a4a24"))
		draw_arc(Vector2.ZERO, r - 2, 0, TAU, 96, Color("c9963c"), 3.0, true)
		draw_circle(Vector2.ZERO, r * 0.93, Color("3b2010"))
		draw_circle(Vector2.ZERO, r * 0.9, Color("5c3418"))
		draw_arc(Vector2.ZERO, r * 0.9, 0, TAU, 96, Color("d8b060"), 2.0, true)
		# Rauten (Hindernisse) auf der Kugelbahn
		for i in 8:
			var a := i * TAU / 8
			var p := Vector2(cos(a), sin(a)) * r * 0.82
			var d := Vector2(cos(a), sin(a))
			var n := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([p + d * 7, p + n * 4, p - d * 7, p - n * 4]), Color("e9c46a"))


## Drehende Scheibe mit 37 Faechern und Zahlen.
class Disk extends Node2D:
	var view: RouletteWheelView

	func _draw() -> void:
		var r := view.radius
		var r_out := r * 0.78
		var r_num_in := r * 0.6
		var r_in := r * 0.5
		var step := TAU / POCKETS
		var font := UiTheme.body_font
		for i in POCKETS:
			var n: int = RouletteRules.WHEEL_ORDER[i]
			var a0 := i * step - step / 2 - PI / 2
			var a1 := a0 + step
			var col := Color("0e8a4f") if n == 0 else (Color("c3202e") if RouletteRules.is_red(n) else Color("1c1c22"))
			var pts := PackedVector2Array()
			for k in 5:
				var a := lerpf(a0, a1, k / 4.0)
				pts.append(Vector2(cos(a), sin(a)) * r_out)
			for k in 5:
				var a := lerpf(a1, a0, k / 4.0)
				pts.append(Vector2(cos(a), sin(a)) * r_in)
			draw_colored_polygon(pts, col)
			draw_line(Vector2(cos(a0), sin(a0)) * r_in, Vector2(cos(a0), sin(a0)) * r_out, Color("d9b25e"), 1.5, true)
			# Zahl radial ausgerichtet
			var am := i * step - PI / 2
			var pos := Vector2(cos(am), sin(am)) * (r_out - 12)
			draw_set_transform(pos, am + PI / 2, Vector2.ONE)
			var s := str(n)
			var fs := maxi(10, int(r * 0.085))
			var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(-w / 2, fs * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		draw_arc(Vector2.ZERO, r_out, 0, TAU, 96, Color("d9b25e"), 2.0, true)
		draw_arc(Vector2.ZERO, r_num_in, 0, TAU, 96, Color("d9b25e"), 1.5, true)
		# Kegel in der Mitte
		draw_circle(Vector2.ZERO, r_in, Color("6b3d1c"))
		draw_circle(Vector2.ZERO, r_in * 0.82, Color("8c5426"))
		draw_arc(Vector2.ZERO, r_in * 0.82, 0, TAU, 64, Color("c9963c"), 2.0, true)
		for k in 4:
			var a := k * PI / 2
			draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * r_in * 0.75, Color("e9c46a"), 6.0, true)
			draw_circle(Vector2(cos(a), sin(a)) * r_in * 0.75, 6, Color("f6dc8c"))
		draw_circle(Vector2.ZERO, r_in * 0.22, Color("e9c46a"))
		draw_circle(Vector2(-3, -3), r_in * 0.09, Color("fff4c8"))


class Ball extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2(2, 3), 7, Color(0, 0, 0, 0.35))
		draw_circle(Vector2.ZERO, 7, Color("f4f4f4"))
		draw_circle(Vector2(-2, -2), 3, Color.WHITE)
