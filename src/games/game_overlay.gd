class_name GameOverlay
extends Screen
## Gemeinsame Basis aller Spieltisch-Bildschirme: Filz-Hintergrund, Kopfzeile mit Kontostand,
## Regeln- und Verlassen-Knopf, Ergebnis-Einblendungen und animierte Figuren (Dealer/Spieler).

var game_title := "Spiel"
var rules_key := "all"
var body: Control
var balance_label: Label
var rules_button: Button
var leave_button: Button
var dealer_sprite: AnimatedSprite2D
var player_sprite: AnimatedSprite2D
var _shown_balance := 0
var _balance_tween: Tween


func build() -> void:
	var bg := FeltBackground.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiTheme.box(Color(0.03, 0.08, 0.06, 0.96), UiTheme.GOLD_DARK, 0, 0, 6))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size = Vector2(0, 64)
	add_child(top)
	var bar := UiKit.hbox(14)
	top.add_child(bar)
	var t := UiKit.title(game_title, 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bar.add_child(t)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var chip := TextureRect.new()
	chip.texture = UiKit.chip_texture("1000")
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.custom_minimum_size = Vector2(38, 38)
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bar.add_child(chip)
	balance_label = UiKit.label("", 28, UiTheme.GOLD_LIGHT)
	balance_label.custom_minimum_size = Vector2(220, 0)
	bar.add_child(balance_label)
	rules_button = UiKit.button("Regeln", func() -> void: main.open_overlay(RulesDialog.new(rules_key)), 130)
	bar.add_child(rules_button)
	leave_button = UiKit.button("Verlassen", _try_leave, 160)
	bar.add_child(leave_button)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 64
	add_child(body)
	dealer_sprite = _make_figure(CharacterFrames.DEALER)
	player_sprite = _make_figure(Game.session.run.character)
	_shown_balance = Game.wallet.get_balance()
	balance_label.text = Game.format_money(_shown_balance)
	Game.displayed_balance_changed.connect(_on_displayed_balance)
	build_game()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _make_figure(index: int) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = CharacterFrames.build(index)
	s.play("idle")
	s.scale = Vector2.ONE * 0.9
	return s


func build_game() -> void:
	pass


func _on_displayed_balance(v: int) -> void:
	if _balance_tween != null:
		_balance_tween.kill()
	_balance_tween = create_tween()
	_balance_tween.tween_method(_set_shown_balance, float(_shown_balance), float(v), 0.6)


func _set_shown_balance(x: float) -> void:
	_shown_balance = int(round(x))
	balance_label.text = Game.format_money(_shown_balance)


## Darf der Tisch gerade verlassen werden? (z.B. nicht waehrend sich das Rad dreht)
func can_leave() -> bool:
	return true


func _try_leave() -> void:
	if not can_leave():
		Audio.play("error")
		flash_message("Bitte warte, bis die Runde beendet ist.", UiTheme.CREAM)
		return
	on_leave_table()
	close()


## Raeumt beim Verlassen auf: nicht gestartete Einsaetze gehen zurueck aufs Konto.
func on_leave_table() -> void:
	Game.wallet.refund_uncommitted()


func on_back() -> void:
	main.open_pause_menu()


func _unhandled_input(event: InputEvent) -> void:
	if not is_top():
		return
	# Esc/B verlaesst den Tisch (wichtiger als Pause); P/Start oeffnet das Pausemenue
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_try_leave()
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		main.open_pause_menu()
		return
	super(event)


## Zeigt eine grosse Nachricht in der Bildmitte (Gewinn/Verlust/Hinweis).
func flash_message(text: String, color: Color = UiTheme.GOLD_LIGHT, size: int = 46, pos_y: float = 0.42) -> void:
	var l := UiKit.title(text, size)
	l.add_theme_color_override("font_color", color)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position.y = get_viewport_rect().size.y * pos_y
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.pivot_offset = Vector2(get_viewport_rect().size.x / 2, 30)
	l.scale = Vector2(0.6, 0.6)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4 / Game.anim_speed())
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


## Gewinn-/Verlust-Feedback inkl. Jubel-Animation der Spielfigur und Geste des Dealers.
func celebrate(net: int, stake: int) -> void:
	if net > 0:
		var big := net >= maxi(stake * 5, 500)
		Audio.play("big_win" if big else "win")
		flash_message("+ %s" % Game.format_money(net), UiTheme.WIN, 58 if big else 48)
		player_sprite.play("cheer")
		dealer_sprite.play("gesture")
		Game.vibrate(120 if big else 50)
		if big:
			ChipBurst.spawn(self, get_viewport_rect().size / 2, 26)
		await get_tree().create_timer(1.8, true).timeout
		if is_instance_valid(player_sprite):
			player_sprite.play("idle")
	elif net == 0:
		Audio.play("push")
		flash_message("Unentschieden – Einsatz zurück", UiTheme.CREAM, 38)
	else:
		Audio.play("lose")
		flash_message("Verloren: %s" % Game.format_money(-net), UiTheme.LOSE, 40)
	await get_tree().create_timer(0.8, true).timeout
	if is_instance_valid(dealer_sprite):
		dealer_sprite.play("idle")


## Filz-Hintergrund mit Vignette (einmal gezeichnet, danach gecacht).
class FeltBackground extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.FELT_DARK)
		var c := size / 2
		for i in 14:
			var k := 1.0 - i / 14.0
			draw_circle(c, maxf(size.x, size.y) * 0.62 * k, UiTheme.FELT.lerp(UiTheme.FELT_DARK, k * 0.9).lightened(0.02 * (14 - i) / 14.0))
		# dezentes Rautenmuster
		var step := 48.0
		var col := Color(1, 1, 1, 0.025)
		var y := 0.0
		while y < size.y + step:
			var x := fmod(y / step, 2.0) * step * 0.5
			while x < size.x + step:
				draw_colored_polygon(PackedVector2Array([Vector2(x, y - 8), Vector2(x + 8, y), Vector2(x, y + 8), Vector2(x - 8, y)]), col)
				x += step
			y += step * 0.5


## Kurzer Chip-Regen bei grossen Gewinnen.
class ChipBurst extends Node2D:
	var _chips: Array[Sprite2D] = []
	var _vel: Array[Vector2] = []
	var _t := 0.0

	static func spawn(parent: Node, at: Vector2, count: int) -> void:
		var b := ChipBurst.new()
		b.position = at
		parent.add_child(b)
		var names := ["25", "100", "500", "1000", "10000"]
		for i in count:
			var s := Sprite2D.new()
			s.texture = UiKit.chip_texture(names[i % names.size()])
			s.scale = Vector2.ONE * randf_range(0.25, 0.45)
			b.add_child(s)
			b._chips.append(s)
			b._vel.append(Vector2(randf_range(-420, 420), randf_range(-760, -380)))

	func _process(delta: float) -> void:
		_t += delta
		for i in _chips.size():
			_vel[i].y += 1400 * delta
			_chips[i].position += _vel[i] * delta
			_chips[i].rotation += delta * 6.0
		modulate.a = clampf(2.2 - _t, 0.0, 1.0)
		if _t > 2.2:
			queue_free()
