extends SceneTree
## Startet alle Tests headless:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exit-Code 0 = alle Tests gruen. Ergebnis wird zusaetzlich nach tests/last_result.txt geschrieben.

const SUITES := [
	"res://tests/test_wallet.gd",
	"res://tests/test_roulette.gd",
	"res://tests/test_blackjack.gd",
	"res://tests/test_save_leaderboard.gd",
	"res://tests/test_slots.gd",
]


func _init() -> void:
	var total := 0
	var failed := 0
	var report: PackedStringArray = []
	for path: String in SUITES:
		if not ResourceLoader.exists(path):
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			total += 1
			report.append("  FAIL  %s konnte nicht geladen werden" % path)
			continue
		for m: Dictionary in script.get_script_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			var suite: TestCase = script.new()
			suite.current = "%s::%s" % [path.get_file().get_basename(), mname]
			suite.before_each()
			suite.call(mname)
			total += 1
			if suite.failures.is_empty():
				report.append("  OK    " + suite.current)
			else:
				failed += 1
				for f in suite.failures:
					report.append("  FAIL  " + f)
	report.append("")
	report.append("%d Tests, %d fehlgeschlagen" % [total, failed])
	var text := "\n".join(report)
	print(text)
	var f := FileAccess.open("res://tests/last_result.txt", FileAccess.WRITE)
	if f:
		f.store_string(Time.get_datetime_string_from_system(false, true) + "\n" + text + "\n")
	quit(1 if failed > 0 else 0)
