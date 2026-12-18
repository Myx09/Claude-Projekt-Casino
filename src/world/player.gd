class_name Player
extends CharacterBody2D
## Spielfigur in der Draufsicht: analoge/digitale Bewegung (Tastatur, Gamepad, DPad, Touch-Joystick),
## Lauf- und Idle-Animation, Drehung in Laufrichtung, Interaktion mit dem naechsten Tisch.

signal station_changed(station: TableStation)

const SPEED := 270.0
const ACCEL := 2200.0
const FRICTION := 2600.0

var sprite: AnimatedSprite2D
var camera: Camera2D
var nearby: Array[TableStation] = []
var current_station: TableStation
var _facing := PI          # Startblick nach oben
var _step_timer := 0.0
var frozen := false


func _init(character: int) -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20
	shape.shape = circle
	add_child(shape)
	var shadow := Shadow.new()
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = CharacterFrames.build(character)
	sprite.scale = Vector2.ONE * 0.58
	sprite.play("idle")
	sprite.rotation = _facing
	add_child(sprite)
	var reach := Area2D.new()
	reach.collision_layer = 0
	reach.collision_mask = 4
	var rs := CollisionShape2D.new()
	var rc := CircleShape2D.new()
	rc.radius = 46
	rs.shape = rc
	reach.add_child(rs)
	add_child(reach)
	reach.area_entered.connect(_on_area_entered)
	reach.area_exited.connect(_on_area_exited)
	camera = Camera2D.new()
	# Physik-Takt + Physik-Interpolation: ruckelfreie Kamera auch bei schwankender Bildrate (Web)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	add_child(camera)


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length() > 0.05:
		velocity = velocity.move_toward(input * SPEED, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	move_and_slide()
	var spd := velocity.length()
	if spd > 25.0:
		_facing = velocity.angle() - PI / 2
		if sprite.animation != "walk":
			sprite.play("walk")
		sprite.speed_scale = clampf(spd / SPEED, 0.4, 1.2)
		_step_timer -= delta * sprite.speed_scale
		if _step_timer <= 0.0:
			_step_timer = 0.34
			Audio.play("footstep", randf_range(0.9, 1.1), -14.0)
	elif sprite.animation == "walk":
		sprite.play("idle")
		sprite.speed_scale = 1.0
	sprite.rotation = lerp_angle(sprite.rotation, _facing, minf(1.0, delta * 12.0))
	_update_station()


func _update_station() -> void:
	var best: TableStation = null
	var best_d := INF
	for s in nearby:
		var d := global_position.distance_squared_to(s.interaction_point())
		if d < best_d:
			best_d = d
			best = s
	if best != current_station:
		current_station = best
		station_changed.emit(best)


func _on_area_entered(a: Area2D) -> void:
	var s := a.get_parent() as TableStation
	if s != null and not nearby.has(s):
		nearby.append(s)


func _on_area_exited(a: Area2D) -> void:
	nearby.erase(a.get_parent() as TableStation)


func _unhandled_input(event: InputEvent) -> void:
	if frozen or get_tree().paused:
		return
	if event.is_action_pressed("interact") and current_station != null:
		get_viewport().set_input_as_handled()
		velocity = Vector2.ZERO
		Audio.play("interact")
		current_station.interact()


func cheer() -> void:
	sprite.play("cheer")
	await get_tree().create_timer(1.6).timeout
	sprite.play("idle")


class Shadow extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2(4, 6), 26, Color(0, 0, 0, 0.22))
