class_name Autopilot
extends Node
## Spielt eine feste Demo-Sequenz mit ECHTEN Eingabe-Ereignissen ab (Mausklicks, Tasten, Laufen).
## Damit entstehen die Screenshots und das Gameplay-Video der Dokumentation aus dem echten Spiel.
##
##   Screenshots:  godot --path . -- --autopilot
##   Video:        godot --path . --write-movie docs/video/gameplay.avi --fixed-fps 30 -- --autopilot --movie
##
## Der Autopilot benutzt einen Speicher im Arbeitsspeicher (siehe Game._ready) und veraendert
## daher keine echten Spielstaende. Gespielt wird mit zufaelligen, echten Spielergebnissen.

var shot_dir := ""
var movie := false
var _shots := 0


static func requested() -> bool:
	return "--autopilot" in OS.get_cmdline_user_args()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	movie = "--movie" in OS.get_cmdline_user_args()
	shot_dir = ProjectSettings.globalize_path("res://docs/screenshots")
	if not movie:
		DirAccess.make_dir_recursive_absolute(shot_dir)
	_run.call_deferred()


# ------------------------------------------------------------------ Hilfen
func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func shot(name: String) -> void:
	if movie:
		return
	await RenderingServer.frame_post_draw
	_shots += 1
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shot_dir, name])
	print("Screenshot: ", name)


func click(pos: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)
	await wait(0.12)
	for pressed: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.position = pos
		b.global_position = pos
		Input.parse_input_event(b)
		await get_tree().process_frame
	await wait(0.15)


func click_control(c: Control) -> void:
	if c == null:
		push_warning("Autopilot: Element nicht gefunden")
		return
	await click(c.get_global_rect().get_center())


func press(action: String) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.1)


func type_text(text: String) -> void:
	for i in 16:
		await _key(KEY_BACKSPACE, 0)
	for ch in text:
		await _key(OS.find_keycode_from_string(ch.to_upper()), ch.unicode_at(0))


func _key(code: Key, uni: int) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = uni if pressed else 0
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait(0.06)


func find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text.begins_with(text) and (root as Button).is_visible_in_tree():
		return root
	for c in root.get_children():
		var b := find_button(c, text)
		if b != null:
			return b
	return null


func find_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for c in root.get_children():
		var n := find_type(c, type_name)
		if n != null:
			return n
	return null


func top() -> Node:
	if not Main.instance.overlays.is_empty():
		return Main.instance.overlays[-1]
	return Main.instance.current_screen


func walk_to(target: Vector2, timeout: float = 8.0) -> void:
	var p := Main.instance.world.player
	var t := 0.0
	while t < timeout:
		var d := target - p.global_position
		if d.length() < 16.0:
			break
		_set_dir(d.normalized())
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_set_dir(Vector2.ZERO)
	await wait(0.25)


func _set_dir(v: Vector2) -> void:
	for pair: Array in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		var s: float = pair[1]
		if s > 0.05:
			Input.action_press(pair[0], minf(1.0, s))
		else:
			Input.action_release(pair[0])


# ------------------------------------------------------------------ Ablauf
func _run() -> void:
	await wait(2.8)
	await shot("01_intro")
	await click(Vector2(640, 600))
	await wait(1.6)
	await shot("02_hauptmenue")
	await click_control(find_button(top(), "Neues Spiel"))
	await wait(1.2)
	await shot("03_neues_spiel")
	await click_control(find_button(top(), "Run starten"))
	await wait(2.2)
	await shot("04_casino_tutorial")
	# --- Laufen: zum unteren Roulette-Tisch
	await walk_to(Vector2(1280, 1300))
	await shot("05_casino_lauf")
	await walk_to(Vector2(1000, 1290))
	await walk_to(Vector2(520, 1290))
	await wait(0.4)
	await shot("06_interaktion_roulette")
	await press("interact")
	await wait(1.2)
	await _roulette()
	await press("ui_cancel")
	await wait(0.8)
	# --- Blackjack
	await walk_to(Vector2(1280, 1290))
	await walk_to(Vector2(2040, 1290), 10.0)
	await press("interact")
	await wait(1.2)
	await _blackjack()
	await press("ui_cancel")
	await wait(0.8)
	# --- Slots
	await walk_to(Vector2(1640, 1290))
	await walk_to(Vector2(1640, 980))
	await walk_to(Vector2(1460, 640))
	await walk_to(Vector2(1460, 300))
	await walk_to(Vector2(1280, 240))
	await shot("15_casino_slots_bereich")
	await press("interact")
	await wait(1.2)
	await _slots()
	await press("ui_cancel")
	await wait(0.8)
	if movie:
		await wait(1.0)
		get_tree().quit()
		return
	# --- Pause, Statistik, Run beenden, Bestenliste
	await press("pause")
	await wait(0.8)
	await shot("18_pause")
	await click_control(find_button(top(), "Statistik"))
	await wait(0.8)
	await shot("19_statistik")
	await press("ui_cancel")
	await wait(0.6)
	await click_control(find_button(top(), "Run beenden"))
	await wait(0.8)
	await click_control(find_type(top(), "LineEdit") as Control)
	await type_text("Demo")
	await wait(0.3)
	await shot("20_run_beenden")
	await click_control(find_button(top(), "Eintragen"))
	await wait(1.2)
	await shot("21_bestenliste")
	await press("ui_cancel")
	await wait(1.0)
	await click_control(find_button(top(), "Einstellungen"))
	await wait(0.8)
	await shot("22_einstellungen")
	await press("ui_cancel")
	await wait(0.6)
	await click_control(find_button(top(), "Credits"))
	await wait(0.8)
	await shot("23_credits")
	await press("ui_cancel")
	await wait(0.6)
	await _game_over()
	print("Autopilot fertig: %d Screenshots" % _shots)
	get_tree().quit()


func _roulette() -> void:
	var o: RouletteOverlay = top()
	await click_control(o.rack.buttons()[2])        # 25er-Chip
	await click(Vector2(774, 184))                  # Plein 17
	await click(Vector2(802, 152))                  # Carre
	await click_control(o.rack.buttons()[1])        # 10er-Chip
	await click(Vector2(746, 347))                  # Rouge
	await click(Vector2(586, 301))                  # 1. Dutzend
	await wait(0.4)
	await shot("07_roulette_einsaetze")
	await click_control(o.spin_btn)
	await wait(2.0)
	await shot("08_roulette_kugel_rollt")
	await wait(7.5)
	await shot("09_roulette_ergebnis")
	await click_control(find_button(o, "Regeln"))
	await wait(0.8)
	await shot("10_roulette_regeln")
	await press("ui_cancel")
	await wait(0.6)


func _blackjack() -> void:
	var o: BlackjackOverlay = top()
	await click_control(o.rack.buttons()[3])        # 50er-Chip
	await click_control(o.rack.buttons()[3])
	await wait(0.3)
	await shot("11_blackjack_einsatz")
	for round_i in 2:
		await click_control(find_button(o, "AUSTEILEN"))
		var guard := 0.0
		var shot_taken := false
		while (o.game.is_round_running() or o._playing) and guard < 30.0:
			await wait(0.5)
			guard += 0.5
			if o._playing:
				continue
			if o.game.phase == BlackjackGame.Phase.INSURANCE:
				await click_control(find_button(o, "Keine Versicherung"))
			elif o.game.phase == BlackjackGame.Phase.PLAYER:
				if not shot_taken and round_i == 0:
					await shot("12_blackjack_spielzug")
					shot_taken = true
				var h := o.game.active_hand()
				if h.cards.size() == 2 and h.cards[0].rank == h.cards[1].rank and o.game.can_split() and h.total() != 20:
					await click_control(find_button(o, "Teilen"))
				elif h.total() < 17:
					await click_control(find_button(o, "Karte"))
				else:
					await click_control(find_button(o, "Halten"))
		await wait(1.5)
		if round_i == 0:
			await shot("13_blackjack_ergebnis")
	await click_control(find_button(o, "Regeln"))
	await wait(0.8)
	await shot("14_blackjack_regeln")
	await press("ui_cancel")
	await wait(0.5)


func _slots() -> void:
	var o: SlotsOverlay = top()
	await click_control(o.rack.buttons()[2])
	for i in 3:
		await click_control(o.spin_btn)
		await wait(0.9)
		if i == 0:
			await shot("16_slots_dreht")
		await wait(2.6)
	await shot("17_slots_ergebnis")


## Echtes Game Over: neuer Run, alles auf die Null, bis das Geld weg ist.
func _game_over() -> void:
	await click_control(find_button(top(), "Neues Spiel"))
	await wait(1.0)
	await click_control(find_button(top(), "Run starten"))
	await wait(2.0)
	if Main.instance.tutorial != null:
		await click_control(find_button(Main.instance.tutorial, "Überspringen"))
	await walk_to(Vector2(1280, 1300))
	await walk_to(Vector2(520, 1290))
	await press("interact")
	await wait(1.0)
	var o: RouletteOverlay = top()
	for attempt in 12:
		if not (top() is RouletteOverlay):
			break
		await click_control(o.rack.buttons()[o.rack.buttons().size() - 1])   # OWN
		await wait(0.5)
		await click_control(find_button(top(), "MAX"))
		await click_control(find_button(top(), "Setzen"))
		await click(Vector2(438, 184))                                       # Null
		await click_control(o.spin_btn)
		await wait(10.0)
	await wait(1.0)
	await shot("24_game_over")
