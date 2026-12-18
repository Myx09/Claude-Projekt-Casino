class_name Main
extends Node
## Hauptszene und Navigations-Router: verwaltet Menue-Bildschirme, die Casino-Welt,
## HUD/Touch-Steuerung und Overlays (Spieltische, Pause, Dialoge).

static var instance: Main

var world_root: Node2D
var hud_layer: CanvasLayer
var touch_layer: CanvasLayer
var overlay_layer: CanvasLayer
var menu_layer: CanvasLayer
var fade_layer: CanvasLayer
var _fade: ColorRect
var _fps: Label

var world: CasinoWorld
var hud: Hud
var touch: TouchControls
var current_screen: Screen
var overlays: Array[Screen] = []
var tutorial: Tutorial


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Eigenes Theme in das Standard-Theme mischen: gilt dann auch unter CanvasLayern
	ThemeDB.get_default_theme().merge_with(UiTheme.build())
	ThemeDB.get_default_theme().default_font = UiTheme.body_font
	ThemeDB.get_default_theme().default_font_size = 22
	ThemeDB.fallback_font = UiTheme.body_font
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	world_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_root)
	hud_layer = _layer("HUD", 5)
	touch_layer = _layer("Touch", 8)
	overlay_layer = _layer("Overlays", 10)
	menu_layer = _layer("Menus", 20)
	fade_layer = _layer("Fade", 50)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(_fade)
	_fps = UiKit.label("", 16, UiTheme.MUTED)
	_fps.position = Vector2(8, 690)
	fade_layer.add_child(_fps)
	Game.settings_changed.connect(_apply_settings)
	_apply_settings()
	get_tree().root.go_back_requested.connect(_on_go_back)
	show_screen(IntroScreen.new(), false)
	if Autopilot.requested():
		add_child(Autopilot.new())


func _layer(n: String, idx: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.name = n
	l.layer = idx
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(l)
	return l


func _process(_d: float) -> void:
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _apply_settings() -> void:
	_fps.visible = Game.settings.show_fps
	if touch != null:
		touch.visible = Game.touch_controls_wanted()


func _on_go_back() -> void:
	# Android-Zurueck-Taste wie Esc behandeln
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)


# ------------------------------------------------------------ Bildschirme
func show_screen(s: Screen, fade: bool = true) -> void:
	if fade:
		await _fade_to(1.0, 0.18)
	if current_screen != null:
		current_screen.queue_free()
	current_screen = s
	if s != null:
		menu_layer.add_child(s)
	if fade:
		_fade_to(0.0, 0.25)


func _fade_to(alpha: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, time)
	await tw.finished


func top_layer_control() -> Control:
	if not overlays.is_empty():
		return overlays[-1]
	return current_screen


func remove_layer_control(c: Screen) -> void:
	if overlays.has(c):
		overlays.erase(c)
		c.queue_free()
		_update_pause()
		if not overlays.is_empty():
			overlays[-1].focus_default.call_deferred()
		elif hud != null:
			get_viewport().gui_release_focus()
	elif c == current_screen:
		current_screen = null
		c.queue_free()
	else:
		c.queue_free()


func open_overlay(o: Screen) -> void:
	overlays.append(o)
	overlay_layer.add_child(o)
	_update_pause()


func _update_pause() -> void:
	get_tree().paused = world != null and not overlays.is_empty()
	if touch != null:
		touch.set_active(overlays.is_empty())
	if hud != null:
		hud.visible = overlays.is_empty() or not (overlays[-1] is GameOverlay)


func close_all_overlays() -> void:
	for o in overlays.duplicate():
		if o is GameOverlay:
			(o as GameOverlay).on_leave_table()
		o.queue_free()
	overlays.clear()
	_update_pause()


# ------------------------------------------------------------ Spielablauf
func goto_main_menu() -> void:
	Game.flush_save()
	leave_casino()
	Audio.play_music("menu")
	show_screen(MainMenu.new())


func start_new_run(character: int) -> void:
	Game.session.new_run(character)
	enter_casino()


func continue_run() -> void:
	if Game.session.continue_run():
		enter_casino()
	else:
		show_screen(GameOverScreen.new())


func enter_casino() -> void:
	await _fade_to(1.0, 0.25)
	if current_screen != null:
		current_screen.queue_free()
		current_screen = null
	leave_casino()
	world = CasinoWorld.new()
	world_root.add_child(world)
	hud = Hud.new()
	hud_layer.add_child(hud)
	touch = TouchControls.new()
	touch_layer.add_child(touch)
	touch.visible = Game.touch_controls_wanted()
	Audio.play_music("casino")
	_update_pause()
	if not Game.profile.tutorial_done:
		tutorial = Tutorial.new()
		fade_layer.add_child(tutorial)
	_fade_to(0.0, 0.35)


func leave_casino() -> void:
	close_all_overlays()
	for n: Node in [world, hud, touch, tutorial]:
		if n != null:
			n.queue_free()
	world = null
	hud = null
	touch = null
	tutorial = null
	get_tree().paused = false


## Oeffnet ein Untermenue: im Spiel als Overlay, sonst als Vollbild-Menue.
func open_submenu(s: Screen) -> void:
	if world != null:
		s.as_overlay = true
		open_overlay(s)
	else:
		show_screen(s)


func open_pause_menu() -> void:
	if world == null:
		return
	for o in overlays:
		if o is PauseMenu:
			return
	Audio.play("whoosh", 1.2, -6)
	open_overlay(PauseMenu.new())


func open_station(kind: String) -> void:
	match kind:
		"roulette":
			open_overlay(RouletteOverlay.new())
		"blackjack":
			open_overlay(BlackjackOverlay.new())
		"slots":
			open_overlay(SlotsOverlay.new())
		"cashier":
			open_overlay(EndRunScreen.new())
	if tutorial != null:
		tutorial.notify("table_opened")


## Wird nach jeder abgeschlossenen Spielrunde aufgerufen.
func after_round() -> void:
	Game.request_save()
	if Game.session.check_bankruptcy():
		await get_tree().create_timer(1.2, true).timeout
		show_game_over()


func show_game_over() -> void:
	leave_casino()
	Audio.play_music("gameover")
	show_screen(GameOverScreen.new())


func end_run_finished(rank: int) -> void:
	leave_casino()
	Audio.play("cash_out")
	Audio.play_music("menu")
	var lb := LeaderboardScreen.new()
	lb.highlight_rank = rank
	show_screen(lb)


func quit_game() -> void:
	Game.flush_save()
	get_tree().quit()
