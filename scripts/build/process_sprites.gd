extends SceneTree
## Zerschneidet die gelieferten Sprite-Sheets (art_source/*.webp) in einzelne PNGs
## mit transparentem Hintergrund. Aufruf (vom Projektordner aus):
##   godot --headless --path . --script res://scripts/build/process_sprites.gd

const BG_TOL := 16.0      # Farbabstand, ab dem ein Pixel nicht mehr Hintergrund ist
const SOFT_TOL := 40.0    # weicher Rand fuer Kantenglaettung

var bg := Color8(232, 234, 237)


func _init() -> void:
	_process_characters()
	_process_chips()
	_process_background()
	print("Sprites fertig.")
	quit()


func _load(path: String) -> Image:
	var img := Image.new()
	var err := img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	assert(err == OK)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() * 255.0


## Findet Gitterlinien: Zeilen/Spalten, deren Pixel ueberwiegend dunkler als der Hintergrund sind.
func _grid_lines(img: Image, vertical: bool, from: int, to: int) -> Array[int]:
	var size := img.get_width() if vertical else img.get_height()
	var result: Array[int] = []
	for i in size:
		var hits := 0
		var total := 0
		for j in range(from, to, 3):
			var c := img.get_pixel(i, j) if vertical else img.get_pixel(j, i)
			total += 1
			var d := _dist(c, bg)
			if d > 18.0 and d < 90.0 and absf(c.r - c.b) < 0.08:
				hits += 1
		if total > 0 and float(hits) / total > 0.7:
			if result.is_empty() or i - result[-1] > 4:
				result.append(i)
	return result


func _is_bg(c: Color) -> bool:
	return _dist(c, bg) < BG_TOL


## Flood-Fill vom Rand: entfernt nur zusammenhaengenden Hintergrund (weisse Hemden bleiben).
func _remove_bg(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var idx := p.y * w + p.x
		if seen[idx] == 1:
			continue
		var c := img.get_pixelv(p)
		if not _is_bg(c):
			continue
		seen[idx] = 1
		stack.append(p + Vector2i.RIGHT)
		stack.append(p + Vector2i.LEFT)
		stack.append(p + Vector2i.UP)
		stack.append(p + Vector2i.DOWN)
	for y in h:
		for x in w:
			if seen[y * w + x] == 1:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	# weiche Kante: Pixel neben entferntem Hintergrund, die noch bg-aehnlich sind
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if seen[y * w + x] == 1:
				continue
			var near := seen[y * w + x - 1] + seen[y * w + x + 1] + seen[(y - 1) * w + x] + seen[(y + 1) * w + x]
			if near == 0:
				continue
			var c := img.get_pixel(x, y)
			var d := _dist(c, bg)
			if d < SOFT_TOL:
				c.a = clampf((d - BG_TOL) / (SOFT_TOL - BG_TOL), 0.25, 1.0)
				img.set_pixel(x, y, c)


func _bbox(img: Image, r: Rect2i) -> Rect2i:
	var minp := Vector2i(1 << 20, 1 << 20)
	var maxp := Vector2i(-1, -1)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not _is_bg(img.get_pixel(x, y)):
				minp = Vector2i(mini(minp.x, x), mini(minp.y, y))
				maxp = Vector2i(maxi(maxp.x, x), maxi(maxp.y, y))
	if maxp.x < 0:
		return Rect2i()
	return Rect2i(minp, maxp - minp + Vector2i.ONE)


func _process_characters() -> void:
	var img := _load("res://art_source/character_sprites.webp")
	var cols := _grid_lines(img, true, 60, 700)
	var rows := _grid_lines(img, false, 200, 1300)
	print("Char-Spalten: ", cols, "  Zeilen: ", rows)
	assert(cols.size() >= 11 and rows.size() >= 6)
	var names := ["player1", "player2", "player3", "player4", "dealer"]
	for r in 5:
		var y0 := rows[r] + 4
		var y1 := rows[r + 1] - 3
		# gemeinsame Box ueber alle 9 Frames (relativ zur Zelle) -> Animation bleibt ausgerichtet
		var union := Rect2i()
		for c in 9:
			var x0 := cols[c + 1] + 4
			var x1 := cols[c + 2] - 3
			var bb := _bbox(img, Rect2i(x0, y0, x1 - x0, y1 - y0))
			bb.position -= Vector2i(x0, y0)
			union = bb if union.size == Vector2i.ZERO else union.merge(bb)
		union = union.grow(2)
		# Gleiche Groesse fuer alle Zeilen, damit die Spielfiguren gleich skaliert sind
		var sheet := Image.create(union.size.x * 9, union.size.y, false, Image.FORMAT_RGBA8)
		for c in 9:
			var x0 := cols[c + 1] + 4
			var frame := img.get_region(Rect2i(Vector2i(x0, y0) + union.position, union.size))
			_remove_bg(frame)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, union.size), Vector2i(c * union.size.x, 0))
		var out := "res://assets/sprites/characters/%s.png" % names[r]
		sheet.save_png(ProjectSettings.globalize_path(out))
		print(out, " frame=", union.size)


func _process_chips() -> void:
	var img := _load("res://art_source/chip_sprites.webp")
	var cols := _grid_lines(img, true, 60, 700)
	var rows := _grid_lines(img, false, 60, 1300)
	print("Chip-Spalten: ", cols, "  Zeilen: ", rows)
	var names := ["5", "10", "25", "50", "100", "250", "500", "1000", "10000", "own"]
	var i := 0
	for r in 2:
		for c in 5:
			var cell := Rect2i(cols[c] + 4, rows[r] + 4, cols[c + 1] - cols[c] - 8, int((rows[r + 1] - rows[r]) * 0.68))
			var bb := _bbox(img, cell)
			var side := maxi(bb.size.x, bb.size.y)
			var center := bb.get_center()
			var sq := Rect2i(center - Vector2i(side, side) / 2, Vector2i(side, side))
			var chip := img.get_region(sq)
			# runde Maske mit Antialiasing
			var rad := side / 2.0
			for y in side:
				for x in side:
					var d := Vector2(x + 0.5 - rad, y + 0.5 - rad).length()
					var a := clampf(rad - d, 0.0, 1.0)
					var col := chip.get_pixel(x, y)
					col.a *= a
					chip.set_pixel(x, y, col)
			if names[i] == "own":
				var icon := chip.duplicate()
				icon.resize(256, 256, Image.INTERPOLATE_LANCZOS)
				icon.save_png(ProjectSettings.globalize_path("res://assets/ui/icon.png"))
			chip.resize(128, 128, Image.INTERPOLATE_LANCZOS)
			var out := "res://assets/sprites/chips/chip_%s.png" % names[i]
			chip.save_png(ProjectSettings.globalize_path(out))
			i += 1
	print("Chips: ", i)


func _process_background() -> void:
	var img := _load("res://art_source/title_background.webp")
	img.save_png(ProjectSettings.globalize_path("res://assets/ui/title_background.png"))
	var splash := img.duplicate()
	splash.save_png(ProjectSettings.globalize_path("res://assets/ui/boot_splash.png"))
