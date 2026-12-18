class_name WebSaveBackend
extends SaveBackend
## Browser: speichert im localStorage. Das ist synchron und ueberlebt Neuladen/Schliessen des Tabs,
## ohne auf die asynchrone IndexedDB-Synchronisierung von user:// angewiesen zu sein.

const PREFIX := "golden_lounge_casino/"


func _available() -> bool:
	return OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge")


func read(key: String) -> String:
	if not _available():
		return ""
	var v: Variant = JavaScriptBridge.eval("window.localStorage.getItem(%s)" % JSON.stringify(PREFIX + key), true)
	return v if v is String else ""


func write(key: String, data: String) -> bool:
	if not _available():
		return false
	JavaScriptBridge.eval("window.localStorage.setItem(%s, %s)" % [JSON.stringify(PREFIX + key), JSON.stringify(data)], true)
	return true


func erase(key: String) -> void:
	if _available():
		JavaScriptBridge.eval("window.localStorage.removeItem(%s)" % JSON.stringify(PREFIX + key), true)


func describe() -> String:
	return "Browser localStorage"
