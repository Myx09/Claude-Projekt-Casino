class_name SlotMachine
extends RefCounted
## Klassischer 3-Walzen-Automat, gewertet wird die Mittellinie.
## Walzenbelegung (je 32 Felder): Kirsche 7, Zitrone 7, Pflaume 6, Glocke 5, Krone 4, Sieben 3.
## Gewinnplan (Gesamtrueckzahlung als Vielfaches des Einsatzes):
##   777 x100, 3 Kronen x40, 3 Glocken x20, 3 Pflaumen x12, 3 Zitronen x8, 3 Kirschen x6,
##   Kirsche auf Walze 1+2 x4, Kirsche auf Walze 1 x2.  -> Auszahlungsquote ca. 95,4 %

enum Sym { CHERRY, LEMON, PLUM, BELL, CROWN, SEVEN }

const GAME_ID := "slots"
const WEIGHTS := {Sym.CHERRY: 7, Sym.LEMON: 7, Sym.PLUM: 6, Sym.BELL: 5, Sym.CROWN: 4, Sym.SEVEN: 3}
const TRIPLE := {Sym.SEVEN: 100, Sym.CROWN: 40, Sym.BELL: 20, Sym.PLUM: 12, Sym.LEMON: 8, Sym.CHERRY: 6}
const NAMES := {Sym.CHERRY: "Kirsche", Sym.LEMON: "Zitrone", Sym.PLUM: "Pflaume", Sym.BELL: "Glocke", Sym.CROWN: "Krone", Sym.SEVEN: "Sieben"}

var wallet: Wallet
var rng := RandomNumberGenerator.new()
var strips: Array = []    # 3 x Array[int]
var stops: Array[int] = [0, 0, 0]


func _init(p_wallet: Wallet, seed_value: int = -1) -> void:
	wallet = p_wallet
	var strip_rng := RandomNumberGenerator.new()
	strip_rng.seed = 1234
	for r in 3:
		var s: Array[int] = []
		for sym: int in WEIGHTS:
			for i in WEIGHTS[sym]:
				s.append(sym)
		for i in range(s.size() - 1, 0, -1):
			var j := strip_rng.randi_range(0, i)
			var tmp := s[i]
			s[i] = s[j]
			s[j] = tmp
		strips.append(s)
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


static func multiplier(line: Array) -> int:
	if line[0] == line[1] and line[1] == line[2]:
		return TRIPLE[line[0]]
	if line[0] == Sym.CHERRY and line[1] == Sym.CHERRY:
		return 4
	if line[0] == Sym.CHERRY:
		return 2
	return 0


func symbol_at(reel: int, offset: int) -> int:
	var s: Array = strips[reel]
	return s[posmod(stops[reel] + offset, s.size())]


func line() -> Array:
	return [symbol_at(0, 0), symbol_at(1, 0), symbol_at(2, 0)]


## Ein Spiel: Einsatz abbuchen, Walzen stoppen, Gewinn sofort gutschreiben.
## Liefert {} bei ungueltigem Einsatz, sonst {line, multiplier, total_return, stake}.
func spin(bet: int, forced_stops: Array = []) -> Dictionary:
	var t := wallet.place_bet(bet, GAME_ID, "Dreh")
	if t == null:
		return {}
	t.committed = true
	for r in 3:
		stops[r] = forced_stops[r] if forced_stops.size() == 3 else rng.randi_range(0, (strips[r] as Array).size() - 1)
	var l := line()
	var m := multiplier(l)
	var ret := bet * m
	wallet.settle(t, ret)
	return {"line": l, "multiplier": m, "total_return": ret, "stake": bet}


## Exakte theoretische Auszahlungsquote ueber alle Walzenstellungen.
func theoretical_rtp() -> float:
	var total := 0
	var n0: int = (strips[0] as Array).size()
	var n1: int = (strips[1] as Array).size()
	var n2: int = (strips[2] as Array).size()
	for a in n0:
		for b in n1:
			for c in n2:
				total += multiplier([strips[0][a], strips[1][b], strips[2][c]])
	return float(total) / float(n0 * n1 * n2)
