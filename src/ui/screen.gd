class_name Screen
extends Control
## Basisklasse aller Menue-Bildschirme und Overlays.
## Unterklassen bauen ihre Oberflaeche in [method build] und liefern in [method first_focus]
## das Element, das fuer Tastatur/DPad den Fokus erhaelt.

signal closed

var main: Main
## true, wenn der Bildschirm ueber dem laufenden Spiel liegt (z.B. aus dem Pausemenue geoeffnet)
var as_overlay := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	main = Main.instance
	build()
	focus_default.call_deferred()


func build() -> void:
	pass


func first_focus() -> Control:
	return null


func focus_default() -> void:
	var f := first_focus()
	if f != null and f.is_visible_in_tree():
		f.grab_focus()


## Zurueck-Taste (Esc / Gamepad B / Android-Zurueck)
func on_back() -> void:
	pass


func is_top() -> bool:
	return main == null or main.top_layer_control() == self


func _unhandled_input(event: InputEvent) -> void:
	if not is_top() or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		on_back()
		return
	# Hat noch nichts den Fokus, holt die erste DPad-Eingabe ihn ins Menue
	if get_viewport().gui_get_focus_owner() == null:
		for a in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]:
			if event.is_action_pressed(a):
				focus_default()
				get_viewport().set_input_as_handled()
				return


func close() -> void:
	closed.emit()
	if main != null:
		main.remove_layer_control(self)
	else:
		queue_free()


## Zurueck zum vorherigen Menue: als Overlay schliessen, sonst ins Hauptmenue.
func go_back() -> void:
	if as_overlay:
		close()
	else:
		main.show_screen(MainMenu.new())
