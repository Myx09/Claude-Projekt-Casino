class_name CasinoSession
extends RefCounted
## Fachlogik einer Spielsitzung ohne Szenenbaum-Abhaengigkeit (dadurch testbar):
## Run starten/fortsetzen/beenden, Pleite erkennen, Bestenliste, Statistiken, Speichern.

signal run_started
signal run_ended(rank: int)
signal went_bankrupt

var saves: SaveManager
var wallet := Wallet.new(0)
var run := RunState.new()
## Bereits in das Profil uebernommener Gesamteinsatz dieses Runs (verhindert Doppelzaehlung)
var _wagered_synced := 0
var leaderboard := Leaderboard.new()
var profile := PlayerProfile.new()
var settings := GameSettings.new()


func _init(p_saves: SaveManager) -> void:
	saves = p_saves
	load_persistent()
	wallet.balance_changed.connect(_on_balance_changed)


func load_persistent() -> void:
	leaderboard.from_dict(saves.load_dict(SaveManager.KEY_LEADERBOARD))
	profile.from_dict(saves.load_dict(SaveManager.KEY_PROFILE))
	settings.from_dict(saves.load_dict(SaveManager.KEY_SETTINGS))


# ------------------------------------------------------------------ Run
func has_saved_run() -> bool:
	var probe := RunState.new()
	return probe.from_dict(saves.load_dict(SaveManager.KEY_RUN)) >= 0


func saved_run_balance() -> int:
	var probe := RunState.new()
	return probe.from_dict(saves.load_dict(SaveManager.KEY_RUN))


func new_run(character: int) -> void:
	run.start(character)
	wallet.reset(RunState.START_BALANCE)
	_wagered_synced = 0
	profile.add("runs_started")
	profile.last_character = character
	save_all()
	run_started.emit()


func continue_run() -> bool:
	var balance := run.from_dict(saves.load_dict(SaveManager.KEY_RUN))
	if balance < 0:
		return false
	wallet.reset(balance)
	wallet.stats_from_dict(run.loaded_stats)
	_wagered_synced = wallet.total_wagered
	if is_bankrupt():
		_declare_bankrupt()
		return false
	run_started.emit()
	return true


func is_run_active() -> bool:
	return run.active


func is_bankrupt() -> bool:
	return run.active and wallet.get_balance() <= 0 and not wallet.has_open_tickets()


## Prueft nach jeder Abrechnung, ob der Spieler pleite ist. Liefert true bei Game Over.
func check_bankruptcy() -> bool:
	if is_bankrupt():
		_declare_bankrupt()
		return true
	return false


func _declare_bankrupt() -> void:
	run.active = false
	profile.add("bankruptcies")
	saves.erase(SaveManager.KEY_RUN)
	save_profile()
	went_bankrupt.emit()


## Beendet den Run freiwillig und traegt ihn in die Bestenliste ein.
## Liefert Platz (>=1), 0 (nicht in Top 10) oder -1 (abgelehnt, z.B. bereits eingetragen).
func end_run(player_name: String) -> int:
	if not run.active:
		return -1
	wallet.refund_uncommitted()
	wallet.forfeit_committed()
	var score := wallet.get_balance()
	var rank := leaderboard.submit(run.run_id, player_name, score, run.character)
	if rank < 0:
		return -1
	run.active = false
	profile.add("runs_finished")
	profile.record_max("best_score", score)
	saves.erase(SaveManager.KEY_RUN)
	saves.save_dict(SaveManager.KEY_LEADERBOARD, leaderboard.to_dict())
	save_profile()
	run_ended.emit(rank)
	return rank


# ------------------------------------------------------------------ Speichern
func save_run() -> void:
	if run.active:
		saves.save_dict(SaveManager.KEY_RUN, run.to_dict(wallet.get_saveable_balance(), wallet.stats_to_dict()))


## Uebernimmt Rekorde und den neuen Einsatz des laufenden Runs in das Profil (idempotent).
func sync_profile() -> void:
	profile.record_max("highest_balance", wallet.peak_balance)
	profile.record_max("biggest_win", wallet.biggest_win)
	var delta := wallet.total_wagered - _wagered_synced
	if delta > 0:
		profile.add("total_wagered", delta)
		_wagered_synced = wallet.total_wagered


func save_profile() -> void:
	sync_profile()
	saves.save_dict(SaveManager.KEY_PROFILE, profile.to_dict())


func save_settings() -> void:
	saves.save_dict(SaveManager.KEY_SETTINGS, settings.to_dict())


func save_all() -> void:
	save_run()
	save_profile()
	save_settings()
	saves.save_dict(SaveManager.KEY_LEADERBOARD, leaderboard.to_dict())


func _on_balance_changed(_b: int, _d: int) -> void:
	if run.active:
		profile.record_max("highest_balance", wallet.peak_balance)
