class_name RouletteRules
extends RefCounted
## Europaeisches Roulette (eine Null). Reine Regel-/Auszahlungslogik ohne Darstellung.
##
## Auszahlungsquoten: Plein 35:1, Cheval (Split) 17:1, Transversale pleine (Strasse/Trio) 11:1,
## Carre (Ecke/erste Vier) 8:1, Transversale simple (Sechser) 5:1, Dutzend/Kolonne 2:1,
## einfache Chancen (Rot/Schwarz, Gerade/Ungerade, 1-18/19-36) 1:1.
## Bei Null verlieren alle Einsaetze ausser denen, die die Null enthalten (keine "La Partage"-Regel).

enum BetType { STRAIGHT, SPLIT, STREET, TRIO, CORNER, FIRST_FOUR, SIX_LINE, COLUMN, DOZEN, RED, BLACK, EVEN, ODD, LOW, HIGH }

const WHEEL_ORDER: Array[int] = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
	5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const RED_NUMBERS: Array[int] = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

const PAYOUT := {
	BetType.STRAIGHT: 35, BetType.SPLIT: 17, BetType.STREET: 11, BetType.TRIO: 11,
	BetType.CORNER: 8, BetType.FIRST_FOUR: 8, BetType.SIX_LINE: 5, BetType.COLUMN: 2,
	BetType.DOZEN: 2, BetType.RED: 1, BetType.BLACK: 1, BetType.EVEN: 1, BetType.ODD: 1,
	BetType.LOW: 1, BetType.HIGH: 1,
}

const TYPE_NAMES := {
	BetType.STRAIGHT: "Plein", BetType.SPLIT: "Cheval", BetType.STREET: "Transversale pleine",
	BetType.TRIO: "Trio", BetType.CORNER: "Carré", BetType.FIRST_FOUR: "Erste Vier",
	BetType.SIX_LINE: "Transversale simple", BetType.COLUMN: "Kolonne", BetType.DOZEN: "Dutzend",
	BetType.RED: "Rouge (Rot)", BetType.BLACK: "Noir (Schwarz)", BetType.EVEN: "Pair (Gerade)",
	BetType.ODD: "Impair (Ungerade)", BetType.LOW: "Manque (1-18)", BetType.HIGH: "Passe (19-36)",
}

static var _legal: Dictionary = {}


static func is_red(n: int) -> bool:
	return RED_NUMBERS.has(n)


static func color_of(n: int) -> String:
	if n == 0:
		return "green"
	return "red" if is_red(n) else "black"


## Zahl in Spalte c (0..11) und Reihe r (0 = unten: 1,4,7..; 2 = oben: 3,6,9..)
static func number_at(c: int, r: int) -> int:
	return c * 3 + r + 1


static func numbers_for(type: BetType, index: int = 0) -> Array[int]:
	var out: Array[int] = []
	match type:
		BetType.COLUMN:   # index 0..2: 1.,2.,3. Kolonne
			for n in range(1, 37):
				if (n - 1) % 3 == index:
					out.append(n)
		BetType.DOZEN:    # index 0..2
			for n in range(index * 12 + 1, index * 12 + 13):
				out.append(n)
		BetType.RED:
			out.assign(RED_NUMBERS)
		BetType.BLACK:
			for n in range(1, 37):
				if not is_red(n):
					out.append(n)
		BetType.EVEN:
			for n in range(2, 37, 2):
				out.append(n)
		BetType.ODD:
			for n in range(1, 37, 2):
				out.append(n)
		BetType.LOW:
			for n in range(1, 19):
				out.append(n)
		BetType.HIGH:
			for n in range(19, 37):
				out.append(n)
	return out


static func _key(numbers: Array) -> String:
	var s := numbers.duplicate()
	s.sort()
	return ",".join(PackedStringArray(s.map(func(n: Variant) -> String: return str(int(n)))))


## Alle erlaubten Wettkombinationen (Schluessel = sortierte Zahlen) -> BetType
static func legal_bets() -> Dictionary:
	if not _legal.is_empty():
		return _legal
	var d := {}
	for n in range(0, 37):
		d[_key([n])] = BetType.STRAIGHT
	for c in 12:
		for r in 3:
			var n := number_at(c, r)
			if c < 11:
				d[_key([n, number_at(c + 1, r)])] = BetType.SPLIT
			if r < 2:
				d[_key([n, number_at(c, r + 1)])] = BetType.SPLIT
			if c < 11 and r < 2:
				d[_key([n, number_at(c + 1, r), number_at(c, r + 1), number_at(c + 1, r + 1)])] = BetType.CORNER
		d[_key([number_at(c, 0), number_at(c, 1), number_at(c, 2)])] = BetType.STREET
		if c < 11:
			var six: Array = []
			for r in 3:
				six.append(number_at(c, r))
				six.append(number_at(c + 1, r))
			d[_key(six)] = BetType.SIX_LINE
	for n in [1, 2, 3]:
		d[_key([0, n])] = BetType.SPLIT
	d[_key([0, 1, 2])] = BetType.TRIO
	d[_key([0, 2, 3])] = BetType.TRIO
	d[_key([0, 1, 2, 3])] = BetType.FIRST_FOUR
	for i in 3:
		d["col%d" % i] = BetType.COLUMN
		d["doz%d" % i] = BetType.DOZEN
	for t in [BetType.RED, BetType.BLACK, BetType.EVEN, BetType.ODD, BetType.LOW, BetType.HIGH]:
		d["out%d" % t] = t
	_legal = d
	return d


## Prueft, ob eine Zahlenkombination eine erlaubte Innenwette ist; liefert den Typ oder -1.
static func classify_inside(numbers: Array) -> int:
	var k := _key(numbers)
	var d := legal_bets()
	return d[k] if d.has(k) else -1


## Gesamtrueckzahlung (Einsatz + Gewinn) fuer einen Einsatz; 0 bei Verlust.
static func total_return(type: BetType, numbers: Array, stake: int, result: int) -> int:
	if stake <= 0 or result < 0 or result > 36:
		return 0
	if not numbers.has(result):
		return 0
	return stake * (PAYOUT[type] + 1)


static func pocket_index(number: int) -> int:
	return WHEEL_ORDER.find(number)
