class_name Decor
extends RefCounted
## Grafische Bausteine der Casino-Map im einheitlichen, flachen "Low-Poly"-Stil der Sprites.
## Alles wird einmal mit _draw gezeichnet (Godot cached die Zeichenbefehle); Animationen
## laufen ueber Shader (Lauflichter, Wasser) oder billige Modulate-Aenderungen.

const WOOD := Color("5a3418")
const WOOD_LIGHT := Color("8a5428")
const GOLD := Color("e0b04a")
const FELT := Color("12754b")
const FELT_DARK := Color("0b5235")

static var _glow_tex: Texture2D
static var _marquee_mat: ShaderMaterial


static func glow_texture() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.35))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_glow_tex = t
	return _glow_tex


static func marquee_material() -> ShaderMaterial:
	if _marquee_mat == null:
		_marquee_mat = ShaderMaterial.new()
		_marquee_mat.shader = load("res://src/world/shaders/marquee.gdshader")
	return _marquee_mat


## Additiver Lichtkegel (simuliert Deckenlampen ohne teure 2D-Lichter).
static func light_pool(pos: Vector2, radius: float, color: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = glow_texture()
	s.position = pos
	s.scale = Vector2.ONE * (radius / 128.0)
	s.modulate = color
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	return s


static func ellipse(c: Vector2, rx: float, ry: float, from_a: float = 0.0, to_a: float = TAU, segs: int = 40) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in segs + 1:
		var a := lerpf(from_a, to_a, float(i) / segs)
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


# ---------------------------------------------------------------- Roulette-Tisch
class RouletteTableGfx extends Node2D:
	const W := 400.0
	const H := 180.0

	func _draw() -> void:
		var r := Rect2(-W / 2, -H / 2, W, H)
		draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.3))
		_round_rect(r, 26, WOOD)
		_round_rect(r.grow(-12), 18, FELT)
		draw_rect(r.grow(-12), Color(GOLD, 0.5), false, 2.0)
		# Rad links
		var wc := Vector2(-W / 2 + 92, 0)
		draw_circle(wc, 70, WOOD_LIGHT)
		draw_circle(wc, 62, Color("3b2010"))
		for i in 37:
			var a0 := i * TAU / 37
			var a1 := a0 + TAU / 37
			var col := Color("0e8a4f") if i == 0 else (Color("c3202e") if i % 2 == 1 else Color("1c1c22"))
			draw_colored_polygon(PackedVector2Array([wc + Vector2(cos(a0), sin(a0)) * 58, wc + Vector2(cos(a1), sin(a1)) * 58,
				wc + Vector2(cos(a1), sin(a1)) * 40, wc + Vector2(cos(a0), sin(a0)) * 40]), col)
		draw_circle(wc, 36, WOOD_LIGHT)
		draw_circle(wc, 10, GOLD)
		draw_line(wc - Vector2(28, 0), wc + Vector2(28, 0), GOLD, 4.0)
		draw_line(wc - Vector2(0, 28), wc + Vector2(0, 28), GOLD, 4.0)
		# Mini-Tableau rechts
		var bx := wc.x + 90
		var cw := 16.0
		var ch := 22.0
		for c in 12:
			for rr in 3:
				var n := c * 3 + (2 - rr) + 1
				var cell := Rect2(bx + c * cw, -48 + rr * ch, cw, ch)
				draw_rect(cell.grow(-2), Color("c3202e") if RouletteRules.is_red(n) else Color("1c1c22"))
				draw_rect(cell, Color(1, 1, 1, 0.5), false, 1.0)
		draw_rect(Rect2(bx - 16, -48, 16, 66), Color("0e8a4f"))
		for k in 3:
			draw_rect(Rect2(bx + k * 4 * cw, 20, 4 * cw, 18), Color(1, 1, 1, 0.5), false, 1.0)

	func _round_rect(r: Rect2, rad: float, col: Color) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(int(rad))
		draw_style_box(sb, r)


# ---------------------------------------------------------------- Blackjack-Tisch
class BlackjackTableGfx extends Node2D:
	const W := 380.0
	const H := 190.0

	func _draw() -> void:
		var top := -H / 2
		var c := Vector2(0, top)
		var outer := Decor.ellipse(c, W / 2, H, 0, PI, 48)
		var shadow := PackedVector2Array()
		for p in outer:
			shadow.append(p + Vector2(6, 10))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.3))
		draw_colored_polygon(outer, WOOD)
		draw_colored_polygon(Decor.ellipse(c, W / 2 - 14, H - 14, 0, PI, 48), FELT)
		draw_polyline(Decor.ellipse(c, W / 2 - 50, H - 50, 0.15, PI - 0.15, 40), Color(GOLD, 0.6), 2.0, true)
		for i in 5:
			var a := lerpf(0.35, PI - 0.35, i / 4.0)
			var p := c + Vector2(cos(a) * (W / 2 - 40), sin(a) * (H - 38))
			draw_arc(p, 15, 0, TAU, 24, Color(1, 1, 1, 0.65), 2.0, true)
		# Kartenschlitten und Chipablage
		draw_rect(Rect2(W / 2 - 110, top + 8, 50, 34), Color("7a1428"))
		draw_rect(Rect2(W / 2 - 110, top + 8, 50, 34), GOLD, false, 2.0)
		for k in 6:
			draw_rect(Rect2(-75 + k * 25, top + 10, 20, 26), [Color("c62833"), Color("2a62c9"), Color("1f8a4c"), Color("f07c1c"), Color("1b1b22"), Color("7d3cc9")][k])
		draw_rect(Rect2(-80, top + 6, 155, 34), GOLD, false, 2.0)
		# zwei offen liegende Karten
		for k in 2:
			var cr := Rect2(-30 + k * 24, top + 60 + k * 4, 26, 36)
			draw_rect(cr, Color("fdfaf2"))
			draw_rect(cr, Color("c9b98f"), false, 1.0)


# ---------------------------------------------------------------- Spielautomaten
class SlotRowGfx extends Node2D:
	var count := 5

	func _draw() -> void:
		for i in count:
			var x := i * 90.0
			draw_rect(Rect2(x + 4, 8, 78, 96), Color(0, 0, 0, 0.3))
			draw_rect(Rect2(x, 0, 78, 96), Color("7a1428"))
			draw_rect(Rect2(x + 6, 6, 66, 30), Color("1a0a0a"))
			for r in 3:
				draw_rect(Rect2(x + 9 + r * 21, 9, 18, 24), Color("fbf3df"))
				draw_circle(Vector2(x + 18 + r * 21, 21), 5, [Color("c3202e"), Color("e9b949"), Color("6b2d8c")][(i + r) % 3])
			draw_rect(Rect2(x + 10, 44, 58, 14), Color("e9b949"))
			draw_rect(Rect2(x + 14, 66, 50, 22), Color("2a0810"))
			draw_rect(Rect2(x, 0, 78, 96), Color("e9b949"), false, 2.0)
			draw_line(Vector2(x + 78, 30), Vector2(x + 88, 18), Color("c0c0c0"), 4.0)
			draw_circle(Vector2(x + 88, 16), 6, Color("c3202e"))


# ---------------------------------------------------------------- Bar, Kasse, Moebel
class BarGfx extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(6, 10, 300, 70), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(0, 0, 300, 70), WOOD)
		draw_rect(Rect2(8, 8, 284, 30), WOOD_LIGHT)
		draw_rect(Rect2(0, 0, 300, 70), GOLD, false, 3.0)
		for k in 7:
			var bx := 24 + k * 38
			draw_circle(Vector2(bx, 22), 8, [Color("3d8b4a"), Color("b0302f"), Color("d9a441"), Color("5aa0c8")][k % 4])
			draw_circle(Vector2(bx, 22), 3, Color(1, 1, 1, 0.6))
		for k in 5:
			var sx := 30 + k * 60
			draw_circle(Vector2(sx, 104), 18, Color("2a1a10"))
			draw_circle(Vector2(sx, 104), 14, Color("8a1d30"))


class CashierGfx extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(6, 10, 260, 70), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(0, 0, 260, 70), Color("2b2b33"))
		draw_rect(Rect2(8, 8, 244, 54), Color("3c3c48"))
		for k in 9:
			draw_line(Vector2(14 + k * 29, 0), Vector2(14 + k * 29, 30), GOLD, 3.0)
		draw_rect(Rect2(0, 0, 260, 70), GOLD, false, 3.0)
		draw_rect(Rect2(80, 40, 100, 26), Color("e9b949"))
		var f := UiTheme.title_font
		draw_string(f, Vector2(92, 60), "KASSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("3a2208"))


class SofaGfx extends Node2D:
	var color := Color("6b1530")

	func _draw() -> void:
		draw_rect(Rect2(4, 8, 180, 80), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(0, 0, 180, 80), color.darkened(0.3))
		draw_rect(Rect2(0, 0, 180, 24), color.darkened(0.45))
		for k in 3:
			draw_rect(Rect2(8 + k * 56, 28, 52, 46), color)
			draw_circle(Vector2(34 + k * 56, 50), 3, GOLD)
		draw_rect(Rect2(0, 0, 180, 80), GOLD, false, 2.0)


class PlantGfx extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2(4, 6), 34, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, 26, Color("8a5428"))
		draw_circle(Vector2.ZERO, 22, Color("3b2010"))
		for i in 9:
			var a := i * TAU / 9
			var tip := Vector2(cos(a), sin(a)) * 40
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip.rotated(0.25) * 0.6, tip, tip.rotated(-0.25) * 0.6]),
				Color("2f8a4a") if i % 2 == 0 else Color("23703b"))
		draw_circle(Vector2.ZERO, 8, Color("3d9c55"))


class ColumnGfx extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2(5, 7), 36, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, 34, GOLD.darkened(0.2))
		draw_circle(Vector2.ZERO, 28, Color("efe6d2"))
		draw_arc(Vector2.ZERO, 20, 0, TAU, 32, Color("d8cdb5"), 3.0, true)
		draw_circle(Vector2.ZERO, 10, GOLD)


## Brunnen mit animiertem Wasser (Shader) und sich drehendem Gold-Chip.
class FountainGfx extends Node2D:
	var _chip: Sprite2D

	func _ready() -> void:
		var water := Polygon2D.new()
		water.polygon = Decor.ellipse(Vector2.ZERO, 104, 104, 0, TAU, 48)
		var m := ShaderMaterial.new()
		m.shader = load("res://src/world/shaders/water.gdshader")
		water.material = m
		add_child(water)
		var ped := Pedestal.new()
		add_child(ped)
		_chip = Sprite2D.new()
		_chip.texture = UiKit.chip_texture("own")
		_chip.scale = Vector2.ONE * 0.62
		add_child(_chip)

	func _process(delta: float) -> void:
		_chip.rotation += delta * 0.6

	func _draw() -> void:
		draw_circle(Vector2(6, 8), 128, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, 126, Color("d8cdb5"))
		draw_circle(Vector2.ZERO, 116, Color("efe6d2"))
		draw_arc(Vector2.ZERO, 121, 0, TAU, 64, GOLD, 3.0, true)

	class Pedestal extends Node2D:
		func _draw() -> void:
			draw_circle(Vector2.ZERO, 50, Color("efe6d2"))
			draw_arc(Vector2.ZERO, 50, 0, TAU, 48, GOLD, 3.0, true)


## Leuchtreklame mit Lauflicht-Rahmen und Flackern.
class NeonSign extends Node2D:
	var text := ""
	var color := Color("ff4f9a")
	var width := 300.0
	var _label: Label
	var _t := 0.0
	var _flicker := 0.0

	func _init(p_text: String, p_color: Color, p_width: float) -> void:
		text = p_text
		color = p_color
		width = p_width

	func _ready() -> void:
		add_child(Decor.light_pool(Vector2(0, 30), width * 0.7, Color(color, 0.35)))
		var bulbs := Bulbs.new()
		bulbs.rect = Rect2(-width / 2, -34, width, 68)
		bulbs.material = Decor.marquee_material()
		add_child(bulbs)
		_label = Label.new()
		_label.text = text
		_label.add_theme_font_override("font", UiTheme.title_font)
		_label.add_theme_font_size_override("font_size", 34)
		_label.add_theme_color_override("font_color", color.lightened(0.55))
		_label.add_theme_color_override("font_outline_color", color)
		_label.add_theme_constant_override("outline_size", 10)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.size = Vector2(width, 60)
		_label.position = Vector2(-width / 2, -30)
		add_child(_label)
		_t = randf() * 10.0

	func _process(delta: float) -> void:
		_t += delta
		_flicker -= delta
		if _flicker <= 0.0:
			_flicker = randf_range(2.0, 7.0)
			var tw := create_tween()
			tw.tween_property(_label, "modulate:a", 0.35, 0.05)
			tw.tween_property(_label, "modulate:a", 1.0, 0.05)
			tw.tween_property(_label, "modulate:a", 0.5, 0.04)
			tw.tween_property(_label, "modulate:a", 1.0, 0.06)

	func _draw() -> void:
		draw_rect(Rect2(-width / 2, -34, width, 68), Color(0.03, 0.02, 0.05, 0.92))
		draw_rect(Rect2(-width / 2, -34, width, 68), color.darkened(0.3), false, 2.0)

	class Bulbs extends Node2D:
		var rect: Rect2

		func _draw() -> void:
			var step := 18.0
			var x := rect.position.x + 6
			while x < rect.end.x - 4:
				draw_circle(Vector2(x, rect.position.y + 5), 3.2, Color("ffe08a"))
				draw_circle(Vector2(x, rect.end.y - 5), 3.2, Color("ffe08a"))
				x += step


## Lauflicht-Kette entlang einer Linie (z.B. Teppichkante).
class MarqueeStrip extends Node2D:
	var from: Vector2
	var to: Vector2
	var color := Color("ffd27a")

	func _init(p_from: Vector2, p_to: Vector2, p_color: Color = Color("ffd27a")) -> void:
		from = p_from
		to = p_to
		color = p_color
		material = Decor.marquee_material()

	func _draw() -> void:
		var n := int(from.distance_to(to) / 26.0)
		for i in n + 1:
			var p := from.lerp(to, float(i) / maxf(1, n))
			draw_circle(p, 4.5, color)
			draw_circle(p, 2.0, Color.WHITE)
