class_name TestCase
extends RefCounted
## Minimales Test-Framework: jede Methode, die mit "test_" beginnt, ist ein Testfall.

var failures: Array[String] = []
var current := ""


func check(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg if msg else "Bedingung nicht erfuellt"])


func eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: %s erwartet %s, erhalten %s" % [current, msg, str(expected), str(actual)])


func before_each() -> void:
	pass
