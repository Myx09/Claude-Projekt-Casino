class_name TableStation
extends Node2D
## Interaktionspunkt im Casino (Spieltisch, Automat, Kasse). Der Spieler betritt die Zone
## (Physik-Ebene 3) und kann dann mit E / A-Taste / Touch-Knopf interagieren.

var kind: String
var title: String
var zone_rect: Rect2
var _label: Label
var _highlight := false


func _init(p_kind: String, p_title: String, p_zone: Rect2) -> void:
	kind = p_kind
	title = p_title
	zone_rect = p_zone
	var area := Area2D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitorable = true
	area.monitoring = false
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = p_zone.size
	cs.shape = rs
	cs.position = p_zone.get_center()
	area.add_child(cs)
	add_child(area)


func interaction_point() -> Vector2:
	return to_global(zone_rect.get_center())


func set_highlight(on: bool) -> void:
	_highlight = on
	queue_redraw()


func _draw() -> void:
	if _highlight:
		var r := zone_rect.grow(-6)
		draw_rect(r, Color(1, 0.85, 0.4, 0.10))
		draw_rect(r, Color(1, 0.85, 0.4, 0.55), false, 2.0)


func interact() -> void:
	Main.instance.open_station(kind)
