extends Node
## Autoload "Game": verbindet die testbare [CasinoSession] mit dem Szenenbaum
## (automatisches Speichern, Plattform-Ereignisse, Anzeige-Verzoegerung fuer Animationen).

signal displayed_balance_changed(value: int)
signal settings_changed

const CURRENCY := "Taler"

var session: CasinoSession
var wallet: Wallet:
	get: return session.wallet
var settings: GameSettings:
	get: return session.settings
var profile: PlayerProfile:
	get: return session.profile

## Solange > 0, zeigt das HUD den alten Kontostand (z.B. waehrend sich das Roulette-Rad dreht).
var _display_hold: int = 0
var _save_pending := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Der Autopilot (Doku-Screenshots/Video) spielt mit einem Speicher im RAM, echte Spielstaende bleiben unberuehrt
	session = CasinoSession.new(SaveManager.new(MemorySaveBackend.new()) if Autopilot.requested() else SaveManager.new())
	session.wallet.balance_changed.connect(_on_balance_changed)
	InputConfig.setup()
	apply_settings()
	get_tree().auto_accept_quit = false
	print("Speicherort: ", session.saves.backend.describe())


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			flush_save()
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST:
			flush_save()


func format_money(v: int, with_unit: bool = true) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = ("-" if v < 0 else "") + s + out
	return out + (" " + CURRENCY if with_unit else "")


# ------------------------------------------------------------ Anzeige
func hold_display() -> void:
	_display_hold += 1


func release_display() -> void:
	_display_hold = maxi(0, _display_hold - 1)
	if _display_hold == 0:
		displayed_balance_changed.emit(wallet.get_balance())


func is_display_held() -> bool:
	return _display_hold > 0


func _on_balance_changed(new_balance: int, _delta: int) -> void:
	request_save()
	if _display_hold == 0:
		displayed_balance_changed.emit(new_balance)


# ------------------------------------------------------------ Speichern
## Speichert gebuendelt am Ende des Frames (mehrere Buchungen = ein Schreibvorgang).
func request_save() -> void:
	if not _save_pending:
		_save_pending = true
		_do_save.call_deferred()


func _do_save() -> void:
	_save_pending = false
	session.save_run()
	session.save_profile()


func flush_save() -> void:
	_save_pending = false
	session.save_all()


# ------------------------------------------------------------ Einstellungen
func apply_settings() -> void:
	var s := settings
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if s.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	Engine.time_scale = 1.0
	settings_changed.emit()


func save_settings() -> void:
	session.save_settings()
	apply_settings()


func touch_controls_wanted() -> bool:
	match settings.touch_mode:
		GameSettings.TouchMode.ON:
			return true
		GameSettings.TouchMode.OFF:
			return false
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func anim_speed() -> float:
	return 1.8 if settings.fast_animations else 1.0


func vibrate(ms: int = 60) -> void:
	if settings.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
