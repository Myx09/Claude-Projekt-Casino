class_name GameSettings
extends RefCounted
## Einstellungen mit Standardwerten; wird als Dictionary gespeichert.

enum TouchMode { AUTO, ON, OFF }

var music_enabled: bool = true
var music_volume: float = 0.6
var sfx_enabled: bool = true
var sfx_volume: float = 0.8
var fullscreen: bool = false
var touch_mode: TouchMode = TouchMode.AUTO
var vibration: bool = true
var show_fps: bool = false
var fast_animations: bool = false


func to_dict() -> Dictionary:
	return {
		"music_enabled": music_enabled, "music_volume": music_volume,
		"sfx_enabled": sfx_enabled, "sfx_volume": sfx_volume,
		"fullscreen": fullscreen, "touch_mode": touch_mode, "vibration": vibration,
		"show_fps": show_fps, "fast_animations": fast_animations,
	}


func from_dict(d: Dictionary) -> void:
	music_enabled = bool(d.get("music_enabled", music_enabled))
	music_volume = clampf(float(d.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_enabled = bool(d.get("sfx_enabled", sfx_enabled))
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(d.get("fullscreen", fullscreen))
	touch_mode = clampi(int(d.get("touch_mode", touch_mode)), 0, 2) as TouchMode
	vibration = bool(d.get("vibration", vibration))
	show_fps = bool(d.get("show_fps", show_fps))
	fast_animations = bool(d.get("fast_animations", fast_animations))
