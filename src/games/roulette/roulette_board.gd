class_name RouletteBoard
extends Control
## Roulette-Tableau. Jede moegliche Wette ist ein "Spot" mit Ankerpunkt:
## Feldmitte = Plein, Kante = Cheval, Ecke = Carre, unterer Rand = Strasse/Sechser, plus Aussenfelder.
## Bedienung: Maus/Touch (Trefferpruefung nach Feld-Anteilen) oder Pfeiltasten/DPad (Cursor
## springt zum naechsten Spot in Richtung) + Enter/A zum Setzen.

signal spot_activated(spot: Spot)
signal spot_hovered(spot: Spot)

const CW := 56.0      # Zellbreite
const CH := 62.0      # Zellhoehe
const ZW := 56.0      # Breite der Null
const COLW := 64.0    # Breite der 2-to-1-Felder
const ROWH := 48.0    # Hoehe Dutzend-/Aussenreihe
const EDGE := 0.22    # Anteil der Zelle, der als Kante zaehlt

var spots: Dictionary = {}          # id -> Spot
var cursor: Spot
var hover: Spot
var table: RouletteTable
var winning_number := -1
var winners: Array[String] = []
var locked := false
var _chip_tex: Dictionary = {}


class Spot:
	var id: String
	var type: RouletteRules.BetType
	var numbers: Array
	var anchor: Vector2
	var rect: Rect2       # nur Aussenfelder
	var label: String

	func _init(p_id: String, p_type: RouletteRules.BetType, p_numbers: Array, p_anchor: Vector2, p_label: String, p_rect: Rect2 = Rect2()) -> void:
		id = p_id
		type = p_type
		numbers = p_numbers
		anchor = p_anchor
		label = p_label
		rect = p_rect


func _init(p_table: RouletteTable) -> void:
	table = p_table
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(ZW + 12 * CW + COLW, 3 * CH + 2 * ROWH)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_spots()
	cursor = spots["g1_5"]   # Zahl 1
	for n in ["5", "10", "25", "50", "100", "250", "500", "1000", "10000", "own"]:
		_chip_tex[n] = UiKit.chip_texture(n)
	table.bets_changed.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_exited.connect(func() -> void:
		hover = null
		queue_redraw())


func _sr_to_r(sr: int) -> int:
	return 2 - sr


func _add(s: Spot) -> void:
	spots[s.id] = s


func _build_spots() -> void:
	var T := RouletteRules.BetType
	_add(Spot.new("z", T.STRAIGHT, [0], Vector2(ZW / 2, 1.5 * CH), "Plein 0"))
	for gx in range(0, 24):
		for gy in range(1, 7):
			var pos := Vector2(ZW + gx * CW / 2.0, gy * CH / 2.0)
			var id := "g%d_%d" % [gx, gy]
			var nums: Array = []
			var type: int = -1
			if gx == 0:
				if gy % 2 == 1:
					nums = [0, RouletteRules.number_at(0, _sr_to_r((gy - 1) / 2))]
				elif gy == 2:
					nums = [0, 2, 3]
				elif gy == 4:
					nums = [0, 1, 2]
				else:
					nums = [0, 1, 2, 3]
			elif gx % 2 == 1:
				var c := (gx - 1) / 2
				if gy % 2 == 1:
					nums = [RouletteRules.number_at(c, _sr_to_r((gy - 1) / 2))]
				elif gy < 6:
					nums = [RouletteRules.number_at(c, _sr_to_r(gy / 2 - 1)), RouletteRules.number_at(c, _sr_to_r(gy / 2))]
				else:
					nums = [RouletteRules.number_at(c, 0), RouletteRules.number_at(c, 1), RouletteRules.number_at(c, 2)]
			else:
				var c2 := gx / 2
				if gy % 2 == 1:
					var r := _sr_to_r((gy - 1) / 2)
					nums = [RouletteRules.number_at(c2 - 1, r), RouletteRules.number_at(c2, r)]
				elif gy < 6:
					var r1 := _sr_to_r(gy / 2 - 1)
					var r2 := _sr_to_r(gy / 2)
					nums = [RouletteRules.number_at(c2 - 1, r1), RouletteRules.number_at(c2, r1),
						RouletteRules.number_at(c2 - 1, r2), RouletteRules.number_at(c2, r2)]
				else:
					for r in 3:
						nums.append(RouletteRules.number_at(c2 - 1, r))
						nums.append(RouletteRules.number_at(c2, r))
			type = RouletteRules.classify_inside(nums)
			if type < 0:
				continue
			nums.sort()
			var label := "%s %s" % [RouletteRules.TYPE_NAMES[type], "/".join(PackedStringArray(nums.map(func(n: int) -> String: return str(n))))]
			_add(Spot.new(id, type, nums, pos, label))
	var y3 := 3 * CH
	for sr in 3:
		var idx := 2 - sr
		var rect := Rect2(ZW + 12 * CW, sr * CH, COLW, CH)
		_add(Spot.new("col%d" % idx, T.COLUMN, RouletteRules.numbers_for(T.COLUMN, idx), rect.get_center(), "%d. Kolonne" % (idx + 1), rect))
	for i in 3:
		var rect := Rect2(ZW + i * 4 * CW, y3, 4 * CW, ROWH)
		_add(Spot.new("doz%d" % i, T.DOZEN, RouletteRules.numbers_for(T.DOZEN, i), rect.get_center(), "%d. Dutzend (%d–%d)" % [i + 1, i * 12 + 1, i * 12 + 12], rect))
	var outs := [[T.LOW, "1–18"], [T.EVEN, "Gerade"], [T.RED, "Rot"], [T.BLACK, "Schwarz"], [T.ODD, "Ungerade"], [T.HIGH, "19–36"]]
	for i in outs.size():
		var rect := Rect2(ZW + i * 2 * CW, y3 + ROWH, 2 * CW, ROWH)
		var t: int = outs[i][0]
		_add(Spot.new("out%d" % t, t, RouletteRules.numbers_for(t), rect.get_center(), RouletteRules.TYPE_NAMES[t], rect))


## Trefferpruefung: welche Wette liegt unter dem Punkt?
func spot_at(p: Vector2) -> Spot:
	var y3 := 3 * CH
	var in_grid_x := p.x >= ZW - CW * EDGE and p.x < ZW + 12 * CW
	if p.x < ZW - CW * EDGE and p.y >= 0 and p.y < y3:
		return spots["z"]
	if in_grid_x and p.y >= 0 and p.y < y3 + CH * EDGE * 0.8:
		var u := (p.x - ZW) / CW
		var v := p.y / CH
		var gx := _axis(u)
		var gy := _axis(v)
		gx = clampi(gx, 0, 23)
		if gy <= 0:
			gy = 1
		gy = mini(gy, 6)
		if p.y >= y3 - CH * EDGE:
			gy = 6
		return spots.get("g%d_%d" % [gx, gy])
	for s: Spot in spots.values():
		if s.rect.has_area() and s.rect.has_point(p):
			return s
	return null


func _axis(u: float) -> int:
	var f: Variant = u - floor(u)
	var base := int(floor(u)) * 2
	if f < EDGE:
		return base
	if f > 1.0 - EDGE:
		return base + 2
	return base + 1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var s := spot_at(event.position)
		if s != hover:
			hover = s
			if s != null:
				cursor = s
				spot_hovered.emit(s)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var s := spot_at(event.position)
		if s != null:
			cursor = s
			hover = s
			spot_hovered.emit(s)
			spot_activated.emit(s)
			queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		spot_activated.emit(cursor)
		accept_event()
	else:
		for dir: String in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			if event.is_action_pressed(dir, true):
				var d: Vector2 = {"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT, "ui_up": Vector2.UP, "ui_down": Vector2.DOWN}[dir]
				var n := _neighbor(cursor, d)
				if n != null:
					cursor = n
					hover = null
					spot_hovered.emit(n)
					Audio.play("ui_move", 1.3, -14.0)
					queue_redraw()
					accept_event()
				return


func _neighbor(from: Spot, d: Vector2) -> Spot:
	var best: Spot = null
	var best_score := INF
	for s: Spot in spots.values():
		if s == from:
			continue
		var delta := s.anchor - from.anchor
		var along := delta.dot(d)
		if along < 4.0:
			continue
		var perp := absf(delta.dot(Vector2(-d.y, d.x)))
		if perp > along * 2.5 + 30:
			continue
		var score := along + perp * 2.2
		if score < best_score:
			best_score = score
			best = s
	return best


# ------------------------------------------------------------ Zeichnen
func _cell_rect(n: int) -> Rect2:
	if n == 0:
		return Rect2(0, 0, ZW, 3 * CH)
	var c := (n - 1) / 3
	var r := (n - 1) % 3
	return Rect2(ZW + c * CW, (2 - r) * CH, CW, CH)


func _draw() -> void:
	var font := UiTheme.body_font
	var line := Color(0.96, 0.92, 0.8, 0.85)
	draw_rect(Rect2(Vector2(-8, -8), size + Vector2(16, 16)), Color(0.02, 0.2, 0.12, 0.65))
	# Null (Spitze links)
	var zr := _cell_rect(0)
	var zpoly := PackedVector2Array([Vector2(ZW, 0), Vector2(14, 0), Vector2(0, 1.5 * CH), Vector2(14, 3 * CH), Vector2(ZW, 3 * CH)])
	draw_colored_polygon(zpoly, Color("0e8a4f"))
	zpoly.append(Vector2(ZW, 0))
	draw_polyline(zpoly, line, 2.0, true)
	_text("0", zr.get_center(), 26, Color.WHITE, font)
	for n in range(1, 37):
		var rc := _cell_rect(n)
		draw_rect(rc, Color("0f6b45"))
		var inner := rc.grow(-7)
		draw_rect(inner, Color("c3202e") if RouletteRules.is_red(n) else Color("1c1c22"))
		draw_rect(rc, line, false, 1.5)
		_text(str(n), rc.get_center(), 22, Color.WHITE, font)
	for s: Spot in spots.values():
		if s.rect.has_area():
			var col := Color("0f6b45")
			if s.type == RouletteRules.BetType.RED:
				col = Color("c3202e")
			elif s.type == RouletteRules.BetType.BLACK:
				col = Color("1c1c22")
			draw_rect(s.rect, col)
			draw_rect(s.rect, line, false, 1.5)
			var txt := "2 to 1" if s.type == RouletteRules.BetType.COLUMN else s.label.split(" (")[0]
			if s.type == RouletteRules.BetType.DOZEN:
				txt = ["1st 12", "2nd 12", "3rd 12"][int(s.id.substr(3))]
			if s.type == RouletteRules.BetType.RED or s.type == RouletteRules.BetType.BLACK:
				draw_colored_polygon(_diamond(s.rect.get_center(), 34, 16), col.lightened(0.15))
				txt = ""
			_text(txt, s.rect.get_center(), 18, UiTheme.CREAM, font)
	# Gewinnzahl hervorheben
	if winning_number >= 0:
		var wr := _cell_rect(winning_number)
		draw_rect(wr.grow(2), UiTheme.GOLD_LIGHT, false, 5.0)
		draw_rect(wr, Color(1, 0.9, 0.4, 0.25))
	# Abgedeckte Zahlen des Cursors
	var sel := hover if hover != null else (cursor if has_focus() else null)
	if sel != null and not locked:
		for n: int in sel.numbers:
			draw_rect(_cell_rect(n).grow(-2), Color(1, 1, 0.8, 0.28))
		if sel.rect.has_area():
			draw_rect(sel.rect, Color(1, 1, 0.8, 0.22))
	# Chips
	for id: String in table.bets.keys():
		if not spots.has(id):
			continue
		var stake := table.stake_on(id)
		var p: Vector2 = spots[id].anchor
		_draw_chip(p, stake, winners.has(id))
	if sel != null and not locked:
		draw_arc(sel.anchor, 15, 0, TAU, 28, Color.WHITE, 3.0, true)
		draw_arc(sel.anchor, 19, 0, TAU, 28, UiTheme.GOLD, 2.0, true)
	if has_focus():
		draw_rect(Rect2(Vector2(-6, -6), size + Vector2(12, 12)), UiTheme.GOLD_LIGHT, false, 2.0)


func _diamond(c: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -h), c + Vector2(w, 0), c + Vector2(0, h), c + Vector2(-w, 0)])


func _draw_chip(p: Vector2, stake: int, won: bool) -> void:
	var chip_name := "5"
	for v: int in ChipRack.VALUES:
		if stake >= v:
			chip_name = str(v)
	var r := 15.0
	draw_circle(p + Vector2(1, 3), r, Color(0, 0, 0, 0.45))
	if won:
		draw_circle(p, r + 5, Color(1, 0.9, 0.3, 0.8))
	draw_texture_rect(_chip_tex[chip_name], Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false)
	var txt := _short(stake)
	var f := UiTheme.body_font
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_rect(Rect2(p + Vector2(-w / 2 - 3, 9), Vector2(w + 6, 15)), Color(0, 0, 0, 0.75))
	draw_string(f, p + Vector2(-w / 2, 21), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.GOLD_LIGHT)


func _short(v: int) -> String:
	if v >= 1_000_000:
		return "%.1fM" % (v / 1_000_000.0)
	if v >= 10_000:
		return "%dk" % (v / 1000)
	return str(v)


func _text(t: String, center: Vector2, fs: int, col: Color, font: Font) -> void:
	if t.is_empty():
		return
	var sz := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, center + Vector2(-sz.x / 2, sz.y * 0.32), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
