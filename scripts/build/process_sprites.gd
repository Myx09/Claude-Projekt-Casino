extends SceneTree
## Zerschneidet die gelieferten Sprite-Sheets (art_source/*.webp) in einzelne PNGs
## mit transparentem Hintergrund. Aufruf (vom Projektordner aus):
##   godot --headless --path . --script res://scripts/build/process_sprites.gd

const BG_TOL := 16.0      # Farbabstand, ab dem ein Pixel nicht mehr Hintergrund ist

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


## Das Figuren-Sheet ist ein regelmaessiges Gitter: 1 Beschriftungsspalte + 9 Frames, 5 Zeilen.
## Einzelne Gitterlinien werden wegen der verlustbehafteten WebP-Kompression nicht immer erkannt,
## deshalb wird das Raster aus der ersten und letzten Linie mit festem Abstand berechnet.
const CHAR_COLS := 10
const CHAR_ROWS := 5


func _process_characters() -> void:
	var img := _load("res://art_source/character_sprites.webp")
	var cols := _grid_lines(img, true, 60, 700)
	var rows := _grid_lines(img, false, 200, 1300)
	var cx0 := float(cols[0])
	var cpitch := (cols[-1] - cx0) / CHAR_COLS
	var ry0 := float(rows[0])
	var rpitch := (rows[-1] - ry0) / CHAR_ROWS
	print("Char-Raster: x ab ", cx0, " Abstand ", cpitch, "  y ab ", ry0, " Abstand ", rpitch)
	assert(cpitch > 100.0 and rpitch > 100.0)
	var names := ["player1", "player2", "player3", "player4", "dealer"]
	for r in CHAR_ROWS:
		var y0 := roundi(ry0 + rpitch * r) + 4
		var y1 := roundi(ry0 + rpitch * (r + 1)) - 2
		var frames: Array[Image] = []
		var union := Rect2i()
		for c in 9:
			var x0 := roundi(cx0 + cpitch * (c + 1)) + 4
			var x1 := roundi(cx0 + cpitch * (c + 2)) - 2
			var cell := img.get_region(Rect2i(x0, y0, x1 - x0, y1 - y0))
			_matte(cell)
			frames.append(cell)
			var bb := cell.get_used_rect()
			union = bb if union.size == Vector2i.ZERO else union.merge(bb)
		# gemeinsame Box ueber alle 9 Frames -> Animation bleibt ausgerichtet, kein leerer Rand
		union = union.grow(1).intersection(Rect2i(Vector2i.ZERO, frames[0].get_size()))
		var sheet := Image.create(union.size.x * 9, union.size.y, false, Image.FORMAT_RGBA8)
		for c in 9:
			sheet.blit_rect(frames[c], union, Vector2i(c * union.size.x, 0))
		var out := "res://assets/sprites/characters/%s.png" % names[r]
		sheet.save_png(ProjectSettings.globalize_path(out))
		print(out, " frame=", union.size)


## Hintergrundfarbe einer Zelle: Mittelwert der Randpixel.
func _cell_bg(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for x in w:
		sum += img.get_pixel(x, 0) + img.get_pixel(x, h - 1)
		n += 2
	for y in h:
		sum += img.get_pixel(0, y) + img.get_pixel(w - 1, y)
		n += 2
	return Color(sum.r / n, sum.g / n, sum.b / n, 1.0)


## Erzeugt eine saubere Alpha-Maske fuer eine Figurenzelle:
## 1. Hintergrund = vom Rand erreichbare, hintergrundaehnliche Pixel (weisse Hemden sind heller
##    als der Hintergrund und bleiben erhalten).
## 2. Eingeschlossene Hintergrundflaechen (z. B. zwischen Arm und Koerper) werden ebenfalls entfernt.
## 3. Randpixel (1-2 px) bekommen eine weiche Alpha aus der Mischung Figur/Hintergrund, ihre Farbe
##    wird vom Hintergrund befreit -> kein heller Saum auf dunklem Untergrund.
## 4. Vereinzelte Kompressionsreste (Mini-Inseln) werden entfernt.
func _matte(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var n := w * h
	var bgc := _cell_bg(img)
	var cols := PackedColorArray()
	cols.resize(n)
	var cand := PackedByteArray()
	cand.resize(n)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			cols[y * w + x] = c
			var lum := (c.r + c.g + c.b) / 3.0 * 255.0
			cand[y * w + x] = 1 if _dist(c, bgc) < 26.0 and lum < 241.0 else 0
	# Kern = nur Kandidaten, deren ganze 3x3-Nachbarschaft Kandidat ist (Erosion). So dringt der
	# Hintergrund nicht in duenne, hintergrundfarbene Linien ein (Falten in weissen Aermeln).
	var core := PackedByteArray()
	core.resize(n)
	for y in h:
		for x in w:
			var ok := cand[y * w + x] == 1
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := x + dx
					var yy := y + dy
					if ok and xx >= 0 and yy >= 0 and xx < w and yy < h and cand[yy * w + xx] == 0:
						ok = false
			core[y * w + x] = 1 if ok else 0
	# 1. Flood-Fill vom Zellrand ueber den Kern
	var bgcore := PackedByteArray()
	bgcore.resize(n)
	var stack := PackedInt32Array()
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i: int = stack[-1]
		stack.remove_at(stack.size() - 1)
		if bgcore[i] == 1 or core[i] == 0:
			continue
		bgcore[i] = 1
		var x := i % w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if i >= w: stack.append(i - w)
		if i < n - w: stack.append(i + w)
	# 2. eingeschlossene Hintergrundinseln (Kern nah an der Hintergrundfarbe). Inseln auf der
	# Mittelachse der Figur sind Kleidung (helles Hemd zwischen den Revers) und bleiben erhalten.
	var fx0 := w
	var fx1 := 0
	for i in n:
		if bgcore[i] == 0:
			fx0 = mini(fx0, i % w)
			fx1 = maxi(fx1, i % w)
	var axis := (fx0 + fx1) / 2.0
	var seen := bgcore.duplicate()
	for start in n:
		if seen[start] == 1 or core[start] == 0 or _dist(cols[start], bgc) >= 22.0:
			continue
		var comp := PackedInt32Array()
		stack.append(start)
		seen[start] = 1
		while not stack.is_empty():
			var i: int = stack[-1]
			stack.remove_at(stack.size() - 1)
			comp.append(i)
			var x := i % w
			for j: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w]:
				if j >= 0 and j < n and seen[j] == 0 and core[j] == 1:
					seen[j] = 1
					stack.append(j)
		var mx := 0.0
		for i in comp:
			mx += i % w
		mx /= comp.size()
		if comp.size() >= 2 and absf(mx - axis) > w * 0.1:
			for i in comp:
				bgcore[i] = 1
	# Kern um 1 Pixel zurueck ausdehnen (nur auf Kandidaten) -> Hintergrundmaske
	var bg := PackedByteArray()
	bg.resize(n)
	for y in h:
		for x in w:
			var i := y * w + x
			if cand[i] == 0:
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := x + dx
					var yy := y + dy
					if xx >= 0 and yy >= 0 and xx < w and yy < h and bgcore[yy * w + xx] == 1:
						bg[i] = 1
	# Abstand zum Hintergrund (Schachbrett-Metrik, max. 3)
	var dist := PackedByteArray()
	dist.resize(n)
	for i in n:
		dist[i] = 0 if bg[i] == 1 else 3
	for _pass in 2:
		for y in h:
			for x in w:
				var i := y * w + x
				if dist[i] == 0:
					continue
				var best := 3
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var xx := x + dx
						var yy := y + dy
						if xx < 0 or yy < 0 or xx >= w or yy >= h:
							continue
						best = mini(best, dist[yy * w + xx] + 1)
				dist[i] = mini(dist[i], best)
	# 3. Alpha + Farbbereinigung am Rand
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var out := PackedColorArray()
	out.resize(n)
	var bgv := Vector3(bgc.r, bgc.g, bgc.b)
	for y in h:
		for x in w:
			var i := y * w + x
			var c := cols[i]
			if dist[i] == 0:
				alpha[i] = 0.0
				continue
			if dist[i] >= 3:
				alpha[i] = 1.0
				out[i] = c
				continue
			# Figurfarbe aus dem Inneren der Nachbarschaft schaetzen
			var fg := Vector3.ZERO
			var cnt := 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var xx := x + dx
					var yy := y + dy
					if xx < 0 or yy < 0 or xx >= w or yy >= h:
						continue
					var j := yy * w + xx
					if dist[j] >= 3 or (dist[j] == 2 and dist[i] == 1):
						var cj := cols[j]
						fg += Vector3(cj.r, cj.g, cj.b)
						cnt += 1
			var cv := Vector3(c.r, c.g, c.b)
			var a := 1.0
			if cnt > 0:
				fg /= cnt
				var dir := fg - bgv
				var len2 := dir.length_squared()
				if len2 > 0.006:   # Figurfarbe unterscheidet sich deutlich vom Hintergrund
					a = clampf((cv - bgv).dot(dir) / len2, 0.0, 1.0)
			else:
				fg = cv
			if a < 0.1:
				alpha[i] = 0.0
				continue
			var dec := (bgv + (cv - bgv) / a).clamp(Vector3.ZERO, Vector3.ONE)
			var col := fg.lerp(dec, 0.5)
			alpha[i] = a
			out[i] = Color(col.x, col.y, col.z)
	# 3b. 1-Pixel-Kerben am Rand schliessen (transparente Pixel, die ueberwiegend von Figur umgeben sind)
	for _pass in 2:
		var fill := PackedInt32Array()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				if alpha[i] > 0.0:
					continue
				var k := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if alpha[i + dy * w + dx] > 0.5:
							k += 1
				if k >= 5:
					fill.append(i)
		for i in fill:
			var sum := Vector4.ZERO
			var k := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var j := i + dy * w + dx
					if alpha[j] > 0.5:
						var o := out[j]
						sum += Vector4(o.r, o.g, o.b, alpha[j])
						k += 1
			sum /= k
			out[i] = Color(sum.x, sum.y, sum.z)
			alpha[i] = sum.w
	# 4. kleine Inseln (< 6 Pixel) entfernen
	var vis := PackedByteArray()
	vis.resize(n)
	for start in n:
		if vis[start] == 1 or alpha[start] <= 0.0:
			continue
		var comp := PackedInt32Array()
		stack.append(start)
		vis[start] = 1
		while not stack.is_empty():
			var i: int = stack[-1]
			stack.remove_at(stack.size() - 1)
			comp.append(i)
			var x := i % w
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if x + dx < 0 or x + dx >= w:
						continue
					var j := i + dy * w + dx
					if j >= 0 and j < n and vis[j] == 0 and alpha[j] > 0.0:
						vis[j] = 1
						stack.append(j)
		if comp.size() < 6:
			for i in comp:
				alpha[i] = 0.0
	for y in h:
		for x in w:
			var i := y * w + x
			var o := out[i]
			img.set_pixel(x, y, Color(o.r, o.g, o.b, alpha[i]) if alpha[i] > 0.0 else Color(0, 0, 0, 0))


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
