# ADR 0003 – Spiellogik als reine Klassen, getrennt von der Darstellung

**Status:** angenommen

## Kontext
Roulette-Auszahlungen, Blackjack-Regeln, Einsätze, Speichern und Bestenliste sollen automatisiert
getestet werden – ohne Fenster, ohne Szenenbaum, ohne Zufall im Test.

## Entscheidung
* Regeln und Zustand liegen in **`RefCounted`-Klassen ohne Szenenbaum-Abhängigkeit**:
  `RouletteRules`, `RouletteTable`, `Shoe`, `BlackjackHand`, `BlackjackGame`, `SlotMachine`,
  `Wallet`, `Leaderboard`, `CasinoSession`.
* Die Darstellung (`*Overlay`, `CardView`, `RouletteWheelView` …) beobachtet die Logik über Signale
  (z. B. `BlackjackGame.event(kind, data)`) und spielt daraus Animationen ab.
* Zufall ist injizierbar: `Shoe.stack()` legt Karten fest, `RouletteTable.spin(forced)` erzwingt eine Zahl.
* Tests: eigener kleiner Test-Runner (`tests/run_tests.gd`), läuft headless:
  `godot --headless --path . --script res://tests/run_tests.gd`.

## Konsequenzen
* + 60 Tests laufen in wenigen Sekunden, auch ohne Grafik.
* + Animationen können nie das Spielergebnis verändern.
* − Zwei Ebenen pro Spiel (Logik + Overlay) – mehr Dateien, aber klar getrennte Verantwortung.
