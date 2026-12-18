class_name RulesDialog
extends Screen
## Regelwerk der Spiele (scrollbar). game: "roulette", "blackjack", "slots" oder "all".

const ROULETTE := """[b]Roulette (europäisch, eine Null)[/b]
Das Rad hat 37 Fächer: 1–36 (rot oder schwarz) und die grüne 0. Lege Chips auf das Tableau und drücke [b]Drehen[/b]. Der Croupier wirft die Kugel; landet sie in einem Fach, das deine Wette abdeckt, gewinnst du.

[b]Innenwetten[/b] (Feld, Kante oder Ecke antippen):
• Plein – eine Zahl: 35 : 1
• Cheval (Split) – zwei benachbarte Zahlen (Kante zwischen zwei Feldern): 17 : 1
• Transversale pleine (Straße) – drei Zahlen einer Spalte (unterer Rand): 11 : 1
• Trio – 0-1-2 oder 0-2-3 (Ecke an der Null): 11 : 1
• Carré – vier Zahlen (Ecke zwischen vier Feldern): 8 : 1
• Erste Vier – 0-1-2-3 (untere Ecke an der Null): 8 : 1
• Transversale simple – sechs Zahlen (unterer Rand zwischen zwei Spalten): 5 : 1

[b]Außenwetten[/b]:
• Kolonne (2 to 1) und Dutzend (1–12, 13–24, 25–36): 2 : 1
• Rot/Schwarz, Gerade/Ungerade, 1–18/19–36: 1 : 1
Fällt die 0, verlieren alle Außenwetten.

Ausgezahlt wird dein Einsatz plus Gewinn. Mit [b]Rückgängig[/b] nimmst du den letzten Chip zurück, [b]Nochmal[/b] setzt die Einsätze der letzten Runde erneut. Du kannst nie mehr setzen, als du besitzt.
"""

const BLACKJACK := """[b]Blackjack[/b]
Ziel: näher an 21 kommen als der Dealer, ohne 21 zu überschreiten.
• Zahlenkarten zählen ihren Wert, Bube/Dame/König 10, Ass 1 oder 11.
• Ass + Zehnerkarte als erste zwei Karten = [b]Blackjack[/b], zahlt 3 : 2 (abgerundet).
• Normaler Gewinn zahlt 1 : 1, Gleichstand (Push) gibt den Einsatz zurück.

[b]Ablauf[/b]: Einsatz wählen, [b]Austeilen[/b]. Du und der Dealer erhalten je zwei Karten, eine Dealerkarte liegt verdeckt.
• [b]Karte[/b] (Hit): eine weitere Karte ziehen.
• [b]Halten[/b] (Stand): keine weitere Karte.
• [b]Verdoppeln[/b]: Einsatz verdoppeln, genau eine Karte erhalten (nur mit den ersten zwei Karten).
• [b]Teilen[/b] (Split): zwei gleiche Karten in zwei Hände aufteilen (bis zu 4 Hände, zweiter Einsatz nötig). Geteilte Asse erhalten nur je eine Karte; 21 nach dem Teilen zählt nicht als Blackjack.
• [b]Versicherung[/b]: Zeigt der Dealer ein Ass, kannst du dich für den halben Einsatz versichern. Hat er Blackjack, zahlt die Versicherung 2 : 1.

[b]Dealer[/b]: Zeigt er ein Ass oder eine Zehn, prüft er sofort auf Blackjack. Danach zieht er bis mindestens 17 und bleibt auf allen 17 stehen (auch „Soft 17“). Gespielt wird mit 6 Decks, die neu gemischt werden, wenn die Schnittkarte erreicht ist.
Überschreitest du 21 (Bust), verlierst du sofort – auch wenn der Dealer danach ebenfalls überkauft.
"""

const SLOTS := """[b]Spielautomat „Golden Reels“[/b]
Wähle deinen Einsatz und drücke [b]Drehen[/b]. Gewertet wird die mittlere Linie.
• 3 × Sieben: 100-facher Einsatz
• 3 × Krone: 40-fach • 3 × Glocke: 20-fach • 3 × Pflaume: 12-fach
• 3 × Zitrone: 8-fach • 3 × Kirsche: 6-fach
• Kirsche auf Walze 1 und 2: 4-fach • Kirsche auf Walze 1: 2-fach
Die Auszahlung enthält den Einsatz bereits. Theoretische Auszahlungsquote: ca. 95 %.
"""

const GENERAL := """[b]Allgemein[/b]
Jeder Run startet mit 1.000 Talern (Spielgeld). Du kannst nie mehr setzen, als du besitzt – Chips, die zu teuer sind, sind ausgegraut. Mit [b]OWN[/b] gibst du einen eigenen Betrag ein.
Dein Kontostand wird automatisch gespeichert. Beende den Run an der Kasse oder im Pausemenü, um deinen Score in die Bestenliste einzutragen. Bei 0 Talern ist der Run vorbei.
Wird das Spiel mitten in einer laufenden Runde geschlossen (z. B. Karten sind schon ausgeteilt), gilt dieser Einsatz als verloren. Chips, die nur auf dem Tisch liegen, bekommst du zurück.
"""

var _game: String
var _back: Button
var _scroll: ScrollContainer


func _init(game: String = "all") -> void:
	super()
	_game = game


func build() -> void:
	add_child(UiKit.dim_background(0.7))
	var panel := UiKit.panel(Vector2(820, 560))
	add_child(UiKit.centered(panel))
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.title("Spielregeln", 42))
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(780, 400)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.custom_minimum_size = Vector2(750, 0)
	var parts: Array[String] = []
	match _game:
		"roulette": parts = [ROULETTE]
		"blackjack": parts = [BLACKJACK]
		"slots": parts = [SLOTS]
		_: parts = [GENERAL, ROULETTE, BLACKJACK, SLOTS]
	rt.text = "\n".join(parts)
	_scroll.add_child(rt)
	_back = UiKit.button("Schließen", close, 240)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_back)


func _unhandled_input(event: InputEvent) -> void:
	if is_top() and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		_scroll.scroll_vertical += 70 if event.is_action_pressed("ui_down") else -70
		get_viewport().set_input_as_handled()
		return
	super(event)


func first_focus() -> Control:
	return _back


func on_back() -> void:
	close()
