class_name Npc
extends CharacterBody2D
## Dekorative Figuren: Dealer (stehen am Tisch, Idle/Austeilen/Gesten) und Gaeste (spazieren
## zwischen Wegpunkten, bleiben stehen, jubeln gelegentlich).

enum Role { DEALER, GUEST }

var role: Role
var sprite: AnimatedSprite2D
var waypoints: Array[Vector2] = []
var _target := Vector2.ZERO
var _wait := 0.0
var _stuck := 0.0
var _action_timer := 0.0
var _facing := 0.0
const GUEST_SPEED := 85.0


func _init(p_role: Role, character: int, facing: float = 0.0) -> void:
	role = p_role
	_facing = facing
	collision_layer = 0
	collision_mask = 1 if role == Role.GUEST else 0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 16
	cs.shape = c
	add_child(cs)
	add_child(Player.Shadow.new())
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = CharacterFrames.build(character)
	sprite.scale = Vector2.ONE * 0.58
	sprite.rotation = facing
	sprite.play("idle")
	sprite.frame = randi() % 2
	sprite.speed_scale = randf_range(0.85, 1.15)
	add_child(sprite)
	sprite.animation_finished.connect(func() -> void: sprite.play("idle"))
	_action_timer = randf_range(3.0, 9.0)


func _ready() -> void:
	if role == Role.GUEST and not waypoints.is_empty():
		_target = waypoints.pick_random()


func _physics_process(delta: float) -> void:
	if role == Role.DEALER:
		_action_timer -= delta
		if _action_timer <= 0.0:
			_action_timer = randf_range(5.0, 11.0)
			sprite.play("deal" if randf() < 0.7 else "gesture")
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_target = waypoints.pick_random()
		return
	var to := _target - global_position
	if to.length() < 12.0:
		velocity = Vector2.ZERO
		_wait = randf_range(1.5, 5.0)
		sprite.play("cheer" if randf() < 0.18 else "idle")
		sprite.speed_scale = 1.0
		return
	velocity = to.normalized() * GUEST_SPEED
	var before := global_position
	move_and_slide()
	if global_position.distance_to(before) < GUEST_SPEED * delta * 0.25:
		_stuck += delta
		if _stuck > 0.8:
			_stuck = 0.0
			_target = waypoints.pick_random()
	else:
		_stuck = 0.0
	if sprite.animation != "walk":
		sprite.play("walk")
	sprite.speed_scale = 0.75
	sprite.rotation = lerp_angle(sprite.rotation, velocity.angle() - PI / 2, minf(1.0, delta * 8.0))
