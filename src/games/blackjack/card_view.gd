class_name CardView
extends Control
## Gezeichnete Spielkarte (Vorder- und Rueckseite) im Stil der UI. Farbsymbole sind Vektorformen,
## dadurch sind keine Sonderzeichen in der Schrift noetig.

const SIZE := Vector2(92, 128)

var card: Card
## Logischer Zustand (sofort gesetzt); face_up wechselt erst in der Mitte der Animation.
var revealed := false
var face_up := false


func _init(p_card: Card, p_face_up: bool = false) -> void:
	card = p_card
	face_up = p_face_up
	revealed = p_face_up
	size = SIZE
	custom_minimum_size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Umdrehen mit Animation (horizontal zusammenklappen, Seite wechseln, aufklappen).
func flip(to_face_up: bool, time: float = 0.22) -> void:
	if revealed == to_face_up:
		return
	revealed = to_face_up
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, time / 2)
	tw.tween_callback(func() -> void:
		face_up = to_face_up
		queue_redraw())
	tw.tween_property(self, "scale:x", 1.0, time / 2)
	Audio.play_varied("card_flip")


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	draw_style_box(_box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0), Rect2(Vector2(3, 5), SIZE))
	if not face_up:
		draw_style_box(_box(Color("7a1428"), Color("f3e6c4"), 4), r)
		var inner := r.grow(-10)
		draw_rect(inner, Color("5a0e1e"))
		var c := inner.get_center()
		for i in 5:
			var k := 1.0 - i * 0.18
			draw_colored_polygon(_diamond(c, 30 * k, 44 * k), Color("e9b949") if i % 2 == 0 else Color("5a0e1e"))
		draw_rect(inner, Color("e9b949"), false, 1.5)
		return
	draw_style_box(_box(Color("fdfaf2"), Color("c9b98f"), 2), r)
	var col := Color("c3202e") if card.is_red() else Color("1c1c22")
	var font := UiTheme.title_font
	var rank: String = Card.RANK_NAMES[card.rank]
	draw_string(font, Vector2(8, 26), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
	_suit(Vector2(18, 40), 8, col)
	draw_set_transform(SIZE, PI, Vector2.ONE)
	draw_string(font, Vector2(8, 26), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
	_suit(Vector2(18, 40), 8, col)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var mid := SIZE / 2 + Vector2(0, 4)
	if card.rank >= 11:
		var fr := Rect2(22, 22, SIZE.x - 44, SIZE.y - 44)
		draw_rect(fr, Color("f6e7b8"))
		draw_rect(fr, col, false, 1.5)
		var crown := PackedVector2Array([mid + Vector2(-14, -10), mid + Vector2(-14, -26), mid + Vector2(-7, -18),
			mid + Vector2(0, -30), mid + Vector2(7, -18), mid + Vector2(14, -26), mid + Vector2(14, -10)])
		draw_colored_polygon(crown, Color("e9b949"))
		var w := font.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string(font, mid + Vector2(-w / 2, 14), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, col)
		_suit(mid + Vector2(0, 26), 7, col)
	elif card.rank == 1:
		_suit(mid, 24, col)
	else:
		_suit(mid, 18, col)


func _box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(9)
	s.anti_aliasing = true
	return s


func _diamond(c: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -h / 2), c + Vector2(w / 2, 0), c + Vector2(0, h / 2), c + Vector2(-w / 2, 0)])


## Zeichnet das Farbsymbol (Pik, Herz, Karo, Kreuz) als Vektorform.
func _suit(c: Vector2, s: float, col: Color) -> void:
	match card.suit:
		0:  # Pik: umgedrehtes Herz + Stiel
			draw_circle(c + Vector2(-s * 0.45, s * 0.15), s * 0.5, col)
			draw_circle(c + Vector2(s * 0.45, s * 0.15), s * 0.5, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.93, s * 0.05), c + Vector2(0, -s), c + Vector2(s * 0.93, s * 0.05)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.2), c + Vector2(s * 0.35, s * 0.95), c + Vector2(-s * 0.35, s * 0.95)]), col)
		1:  # Herz
			draw_circle(c + Vector2(-s * 0.45, -s * 0.25), s * 0.5, col)
			draw_circle(c + Vector2(s * 0.45, -s * 0.25), s * 0.5, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.93, -s * 0.12), c + Vector2(s * 0.93, -s * 0.12), c + Vector2(0, s * 0.95)]), col)
		2:  # Karo
			draw_colored_polygon(_diamond(c, s * 1.5, s * 2.0), col)
		3:  # Kreuz
			draw_circle(c + Vector2(0, -s * 0.45), s * 0.42, col)
			draw_circle(c + Vector2(-s * 0.48, s * 0.15), s * 0.42, col)
			draw_circle(c + Vector2(s * 0.48, s * 0.15), s * 0.42, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, 0), c + Vector2(s * 0.35, s * 0.95), c + Vector2(-s * 0.35, s * 0.95)]), col)
