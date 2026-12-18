class_name SlotsOverlay
extends GameOverlay
## Spielautomat "Golden Reels" mit drei animierten Walzen.

var machine: SlotMachine
var rack: ChipRack
var reels: Array[ReelView] = []
var spin_btn: Button
var info: Label
var _spinning := false
var _result: Dictionary = {}


func _init() -> void:
	super()
	game_title = "Golden Reels"
	rules_key = "slots"


func build_game() -> void:
	machine = SlotMachine.new(Game.wallet)
	var cabinet := Cabinet.new()
	cabinet.position = Vector2(250, 20)
	body.add_child(cabinet)
	for r in 3:
		var rv := ReelView.new(machine, r)
		rv.position = Vector2(330 + r * 150, 110)
		body.add_child(rv)
		reels.append(rv)
	var pay := UiKit.panel(Vector2(250, 0))
	pay.position = Vector2(1000, 30)
	body.add_child(pay)
	var pv := UiKit.vbox(2)
	pay.add_child(pv)
	pv.add_child(UiKit.label("Gewinnplan", 22, UiTheme.GOLD))
	for row: Array in [["7 7 7", "x100"], ["Krone ×3", "x40"], ["Glocke ×3", "x20"], ["Pflaume ×3", "x12"],
			["Zitrone ×3", "x8"], ["Kirsche ×3", "x6"], ["Kirsche, Kirsche", "x4"], ["Kirsche (Walze 1)", "x2"]]:
		var h := UiKit.hbox(6)
		var a := UiKit.label(row[0], 17)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UiKit.label(row[1], 17, UiTheme.GOLD_LIGHT))
		pv.add_child(h)
	dealer_sprite.visible = false
	player_sprite.position = Vector2(140, 420)
	body.add_child(player_sprite)
	info = UiKit.label("Wähle einen Chip als Einsatz und drücke „Drehen“.", 20, UiTheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	info.position = Vector2(240, 420)
	info.size = Vector2(760, 30)
	body.add_child(info)
	spin_btn = UiKit.button("DREHEN", _spin, 220)
	spin_btn.position = Vector2(530, 456)
	spin_btn.add_theme_font_size_override("font_size", 28)
	body.add_child(spin_btn)
	rack = ChipRack.new()
	rack.position = Vector2(240, 540)
	rack.custom_minimum_size = Vector2(800, 84)
	body.add_child(rack)
	rack.selection_changed.connect(func(_a: int) -> void: _update())
	_update.call_deferred()


func first_focus() -> Control:
	return spin_btn


func can_leave() -> bool:
	return not _spinning


func _update() -> void:
	rack.refresh()
	var bet := rack.amount()
	spin_btn.text = "DREHEN (%s)" % Game.format_money(bet, false) if bet > 0 else "DREHEN"
	spin_btn.disabled = _spinning or bet <= 0 or not Game.wallet.can_bet(bet)
	leave_button.disabled = _spinning


func _spin() -> void:
	if _spinning:
		return
	var bet := rack.amount()
	if not Game.wallet.can_bet(bet):
		Audio.play("error")
		return
	Game.hold_display()
	_result = machine.spin(bet)
	if _result.is_empty():
		Game.release_display()
		Audio.play("error")
		return
	_spinning = true
	Game.profile.add("slots_spins")
	info.text = "Viel Glück!"
	_update()
	Audio.play("reel_spin")
	var sp := Game.anim_speed()
	for r in 3:
		reels[r].start()
	for r in 3:
		await get_tree().create_timer((0.7 + r * 0.45) / sp if r == 0 else 0.45 / sp, true).timeout
		reels[r].stop_at(machine.stops[r])
		Audio.play("reel_stop", 1.0 + r * 0.08)
	await get_tree().create_timer(0.35, true).timeout
	_spinning = false
	Game.release_display()
	var m: int = _result["multiplier"]
	var net: int = _result["total_return"] - _result["stake"]
	if m > 0:
		var names := (_result["line"] as Array).map(func(s: int) -> String: return SlotMachine.NAMES[s])
		info.text = "%s – Gewinn x%d" % [" · ".join(PackedStringArray(names)), m]
		for rv in reels:
			rv.highlight = true
		if m >= 40:
			Game.profile.add("slots_jackpots")
		Audio.play("coin")
	else:
		info.text = "Kein Gewinn – nochmal?"
	celebrate(net, _result["stake"])
	_update()
	main.after_round()


func _unhandled_input(event: InputEvent) -> void:
	if is_top() and not _spinning:
		if event.is_action_pressed("chip_prev"):
			rack.cycle(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("chip_next"):
			rack.cycle(1)
			get_viewport().set_input_as_handled()
			return
	super(event)


## Automatengehaeuse mit Lauflichtern.
class Cabinet extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(6, 10, 620, 380), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(0, 0, 620, 380), Color("5a0e1e"))
		draw_rect(Rect2(10, 10, 600, 360), Color("7a1428"))
		draw_rect(Rect2(0, 0, 620, 380), Color("e9b949"), false, 4.0)
		draw_rect(Rect2(60, 80, 500, 230), Color("1a0a0a"))
		draw_rect(Rect2(60, 80, 500, 230), Color("e9b949"), false, 3.0)
		var f := UiTheme.title_font
		var t := "GOLDEN REELS"
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		draw_string(f, Vector2(310 - w / 2, 58), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("f8dc8a"))
		for i in 28:
			var p: Vector2
			if i < 14:
				p = Vector2(22 + i * 44, 20 if i % 2 == 0 else 360)
			else:
				p = Vector2(22 + (i - 14) * 44, 360 if i % 2 == 0 else 20)
			var on := 0.5 + 0.5 * sin(_t * 6.0 + i * 0.9)
			draw_circle(p, 5, Color(1, 0.85 * on + 0.15, 0.3, 0.4 + 0.6 * on))
		draw_line(Vector2(60, 195), Vector2(560, 195), Color(1, 0.3, 0.3, 0.6), 2.0)


## Eine Walze: scrollt waehrend des Drehens, stoppt mit kleinem Rueckfedern auf dem Zielsymbol.
class ReelView extends Control:
	const SYM_H := 76.0
	var machine: SlotMachine
	var reel: int
	var offset := 0.0      # in Symbolen
	var speed := 0.0
	var highlight := false
	var _target := -1

	func _init(p_machine: SlotMachine, p_reel: int) -> void:
		machine = p_machine
		reel = p_reel
		size = Vector2(140, SYM_H * 3)
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		offset = machine.stops[reel]

	func start() -> void:
		highlight = false
		_target = -1
		speed = 18.0

	func stop_at(stop: int) -> void:
		var n: int = (machine.strips[reel] as Array).size()
		var base := ceilf(offset)
		var target := base + float(posmod(stop - int(base), n)) + n
		speed = 0.0
		var tw := create_tween()
		tw.tween_property(self, "offset", target, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		if speed > 0.0:
			offset += speed * delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("fbf3df"))
		var strip: Array = machine.strips[reel]
		var n := strip.size()
		var base := floorf(offset)
		var frac := offset - base
		for k in range(-2, 3):
			var idx := posmod(int(base) + k, n)
			var y := (k - frac + 1) * SYM_H + SYM_H / 2
			_symbol(strip[idx], Vector2(size.x / 2, y))
		draw_rect(Rect2(0, 0, size.x, 20), Color(0, 0, 0, 0.25))
		draw_rect(Rect2(0, size.y - 20, size.x, 20), Color(0, 0, 0, 0.25))
		if highlight:
			draw_rect(Rect2(2, SYM_H, size.x - 4, SYM_H), UiTheme.GOLD, false, 4.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color("9c7426"), false, 2.0)

	func _symbol(s: int, c: Vector2) -> void:
		match s:
			SlotMachine.Sym.SEVEN:
				var f := UiTheme.title_font
				draw_string(f, c + Vector2(-17, 22), "7", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color("c3202e"))
			SlotMachine.Sym.CROWN:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 16), c + Vector2(-26, -14), c + Vector2(-13, 0),
					c + Vector2(0, -22), c + Vector2(13, 0), c + Vector2(26, -14), c + Vector2(26, 16)]), Color("e9b949"))
				draw_circle(c + Vector2(0, 6), 5, Color("c3202e"))
			SlotMachine.Sym.BELL:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-24, 16), c + Vector2(-16, -8), c + Vector2(-8, -20),
					c + Vector2(8, -20), c + Vector2(16, -8), c + Vector2(24, 16)]), Color("f2c230"))
				draw_circle(c + Vector2(0, 20), 6, Color("b8860b"))
			SlotMachine.Sym.PLUM:
				draw_circle(c, 22, Color("6b2d8c"))
				draw_circle(c + Vector2(-7, -7), 6, Color(1, 1, 1, 0.35))
				draw_line(c + Vector2(0, -20), c + Vector2(6, -30), Color("3b6b1c"), 4.0)
			SlotMachine.Sym.LEMON:
				draw_colored_polygon(_ellipse(c, 28, 19), Color("f5d33c"))
				draw_circle(c + Vector2(-9, -6), 5, Color(1, 1, 1, 0.4))
			SlotMachine.Sym.CHERRY:
				draw_line(c + Vector2(-10, 6), c + Vector2(4, -24), Color("3b6b1c"), 3.0)
				draw_line(c + Vector2(12, 8), c + Vector2(4, -24), Color("3b6b1c"), 3.0)
				draw_circle(c + Vector2(-11, 12), 12, Color("c3202e"))
				draw_circle(c + Vector2(13, 13), 12, Color("a8162a"))
				draw_circle(c + Vector2(-15, 8), 3, Color(1, 1, 1, 0.5))

	func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in 20:
			var a := i * TAU / 20
			p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return p
