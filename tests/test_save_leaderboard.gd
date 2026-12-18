extends TestCase

var mem: MemorySaveBackend
var session: CasinoSession


func before_each() -> void:
	mem = MemorySaveBackend.new()
	session = CasinoSession.new(SaveManager.new(mem))


func test_new_run_starts_with_1000() -> void:
	session.new_run(1)
	eq(session.wallet.get_balance(), 1000)
	check(session.has_saved_run())
	eq(session.saved_run_balance(), 1000)


func test_continue_restores_balance() -> void:
	session.new_run(0)
	var t := session.wallet.place_bet(300, "x")
	session.wallet.settle(t, 900)
	session.save_run()
	var s2 := CasinoSession.new(SaveManager.new(mem))
	check(s2.continue_run())
	eq(s2.wallet.get_balance(), 1600)
	eq(s2.run.run_id, session.run.run_id)


func test_open_uncommitted_bet_is_not_lost_on_save() -> void:
	session.new_run(0)
	session.wallet.place_bet(200, "roulette")   # Chips liegen, Rad noch nicht gedreht
	session.save_run()
	var s2 := CasinoSession.new(SaveManager.new(mem))
	s2.continue_run()
	eq(s2.wallet.get_balance(), 1000)


func test_running_round_is_lost_on_save() -> void:
	session.new_run(0)
	var t := session.wallet.place_bet(200, "blackjack")
	t.committed = true
	session.save_run()
	var s2 := CasinoSession.new(SaveManager.new(mem))
	s2.continue_run()
	eq(s2.wallet.get_balance(), 800)


func test_corrupt_save_is_ignored() -> void:
	mem.data["run"] = "{kaputt"
	check(not session.has_saved_run())
	check(not session.continue_run())


func test_end_run_adds_leaderboard_once() -> void:
	session.new_run(2)
	var rank := session.end_run("  Anna  ")
	eq(rank, 1)
	eq(session.leaderboard.entries.size(), 1)
	eq(session.leaderboard.entries[0]["name"], "Anna")
	eq(session.leaderboard.entries[0]["score"], 1000)
	eq(session.end_run("Anna"), -1, "zweites Eintragen desselben Runs")
	eq(session.leaderboard.entries.size(), 1)
	check(not session.has_saved_run(), "Run ist beendet")


func test_leaderboard_rejects_duplicate_run_id_directly() -> void:
	var lb := Leaderboard.new()
	check(lb.submit("abc", "A", 500) > 0)
	eq(lb.submit("abc", "B", 900), -1)
	eq(lb.entries.size(), 1)


func test_leaderboard_sorted_and_capped() -> void:
	var lb := Leaderboard.new()
	for i in 15:
		lb.submit("run%d" % i, "P%d" % i, i * 100)
	eq(lb.entries.size(), Leaderboard.MAX_ENTRIES)
	eq(lb.entries[0]["score"], 1400)
	eq(lb.entries[9]["score"], 500)
	eq(lb.submit("low", "L", 1), 0, "nicht in den Top 10")
	eq(lb.submit("run3", "X", 99999), -1, "Run-ID bleibt gesperrt, auch wenn aus Top 10 gefallen")


func test_leaderboard_ties_keep_older_first() -> void:
	var lb := Leaderboard.new()
	lb.submit("a", "Erster", 500)
	lb.submit("b", "Zweiter", 500)
	eq(lb.entries[0]["name"], "Erster")


func test_leaderboard_persists() -> void:
	session.new_run(0)
	session.end_run("Bob")
	var s2 := CasinoSession.new(SaveManager.new(mem))
	eq(s2.leaderboard.entries.size(), 1)
	eq(s2.leaderboard.entries[0]["name"], "Bob")
	check(s2.leaderboard.was_submitted(session.run.run_id))


func test_run_stats_survive_continue() -> void:
	session.new_run(0)
	var t := session.wallet.place_bet(400, "x")
	session.wallet.settle(t, 1200)
	var t2 := session.wallet.place_bet(500, "x")
	session.wallet.settle(t2, 0)
	session.save_run()
	var s2 := CasinoSession.new(SaveManager.new(mem))
	check(s2.continue_run())
	eq(s2.wallet.get_balance(), 1300)
	eq(s2.wallet.peak_balance, 1800)
	eq(s2.wallet.total_wagered, 900)


func test_profile_total_wagered_counted_once() -> void:
	session.new_run(0)
	var t := session.wallet.place_bet(100, "x")
	session.wallet.settle(t, 0)
	session.save_profile()
	session.save_profile()
	eq(session.profile.stats["total_wagered"], 100)
	var t2 := session.wallet.place_bet(50, "x")
	session.wallet.settle(t2, 100)
	session.sync_profile()
	eq(session.profile.stats["total_wagered"], 150)
	eq(session.profile.stats["biggest_win"], 50)


func test_name_sanitizing() -> void:
	eq(Leaderboard.sanitize_name(""), "Spieler")
	eq(Leaderboard.sanitize_name("   "), "Spieler")
	eq(Leaderboard.sanitize_name("Ein sehr sehr langer Name"), "Ein sehr sehr la")


func test_bankruptcy_detected_and_run_cleared() -> void:
	session.new_run(0)
	var t := session.wallet.place_bet(1000, "x")
	check(not session.check_bankruptcy(), "offener Einsatz -> noch nicht pleite")
	session.wallet.settle(t, 0)
	check(session.check_bankruptcy())
	check(not session.has_saved_run())
	eq(session.end_run("Pleite"), -1, "pleite Runs koennen nicht mehr eingetragen werden")


func test_settings_roundtrip() -> void:
	session.settings.music_enabled = false
	session.settings.sfx_volume = 0.25
	session.save_settings()
	var s2 := CasinoSession.new(SaveManager.new(mem))
	eq(s2.settings.music_enabled, false)
	eq(s2.settings.sfx_volume, 0.25)


func test_file_backend_roundtrip() -> void:
	var fb := FileSaveBackend.new("user://test_saves")
	check(fb.write("probe", "{\"a\":1}"))
	eq(fb.read("probe"), "{\"a\":1}")
	fb.erase("probe")
	eq(fb.read("probe"), "")


func test_profile_unlocks() -> void:
	var p := PlayerProfile.new()
	check(p.is_character_unlocked(0))
	check(not p.is_character_unlocked(2))
	p.add("roulette_spins", 15)
	check(p.is_character_unlocked(2))
	check(not p.is_character_unlocked(3))
	p.record_max("highest_balance", 2600)
	check(p.is_character_unlocked(3))
