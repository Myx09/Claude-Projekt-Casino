# Golden Lounge Casino

Ein 2D-Top-Down-Casino in **Godot 4.8**: Du läufst frei durch die Lounge, setzt dich an Roulette-,
Blackjack- und Spielautomaten-Tische und versuchst, aus **1.000 Talern** (reines Spielgeld) möglichst viel
zu machen. Beende deinen Run an der Kasse und trage dich in die Bestenliste ein – oder gehe pleite.

> Nur Spielgeld. Kein Echtgeld, keine Käufe, keine Gewinne in der realen Welt.

![Hauptmenü](docs/screenshots/02_hauptmenue.png)

| Roulette | Blackjack | Casino |
|---|---|---|
| ![Roulette](docs/screenshots/09_roulette_ergebnis.png) | ![Blackjack](docs/screenshots/13_blackjack_ergebnis.png) | ![Casino](docs/screenshots/06_interaktion_roulette.png) |

Gameplay-Video (echte Aufnahme, 83 s): [`docs/video/gameplay.mp4`](docs/video/gameplay.mp4)

## Downloads / Builds

| Plattform | Datei | Start |
|-----------|-------|-------|
| Windows | `builds/GoldenLoungeCasino-windows.zip` | entpacken, `GoldenLoungeCasino.exe` starten |
| Linux | `builds/GoldenLoungeCasino-linux.zip` | entpacken, `chmod +x GoldenLoungeCasino.x86_64`, starten |
| Android | `builds/GoldenLoungeCasino.apk` | auf das Gerät kopieren und installieren („Unbekannte Quellen“ erlauben) |
| Web | `builds/GoldenLoungeCasino-web.zip` | entpacken und über einen Webserver ausliefern, z. B. `python -m http.server` im Ordner, dann `http://localhost:8000` |

Die APK ist mit einem Entwicklungs-(Debug-)Schlüssel signiert und für die Installation per Datei gedacht.

## Steuerung

| Aktion | Tastatur (PC/Web) | Gamepad / Bluetooth-DPad | Touch (Android) |
|--------|------------------|---------------------------|-----------------|
| Laufen | WASD / Pfeiltasten | Steuerkreuz / linker Stick | Joystick links (erscheint, wo du tippst) |
| Tisch benutzen | E / Enter | A | runder E-Knopf rechts |
| Tisch verlassen | Esc | B | „Verlassen“ |
| Pause | Esc (in der Lounge) / P | Start | II-Knopf oben links |
| Chip wechseln | Q / R | L / R | Chip antippen |

## Funktionen

* **Roulette** (europäisch, eine Null): animiertes Rad mit Kugel, alle Wetten inkl. Cheval, Transversale,
  Carré, Sixain, Dutzende, Kolonnen, einfache Chancen; Rückgängig, Löschen, Nochmal; Verlauf der letzten Zahlen.
* **Blackjack**: 6 Decks, Dealer steht auf 17, Blackjack 3:2, Verdoppeln, Teilen (bis 4 Hände), Versicherung,
  animierte Karten.
* **Spielautomat „Golden Reels“** (Zusatz): 3 Walzen, Gewinnplan, Auszahlungsquote ≈ 95 %.
* Chips 5 · 10 · 25 · 50 · 100 · 250 · 500 · 1.000 · 10.000 und **OWN** (eigener Betrag mit Ziffernblock).
  Ungültige Einsätze sind nicht möglich.
* Regeln jedes Spiels im Spiel abrufbar, Dealer-NPCs, Gäste, Neon-Schilder, Lauflichter, Brunnen.
* Automatisches Speichern (Desktop/Android: Datei, Web: localStorage), Fortsetzen, Run beenden mit Namenseingabe,
  lokale Bestenliste (Top 10), Game-Over-Bildschirm.
* Musik (abschaltbar), Soundeffekte, Einstellungen, Credits, Intro.
* Zusätze: Tutorial beim ersten Start, Statistik & Rekorde, freischaltbare Spielfiguren.

## Projekt bauen und testen

Voraussetzungen: Godot 4.8 mit Export-Vorlagen; für Android zusätzlich JDK 17 und Android-SDK.

```powershell
# Tests (60 Stück, ohne Fenster)
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd

# Exporte nach builds/
powershell -File scripts/build/export.ps1 Web Windows Linux Android

# Echte Screenshots / Gameplay-Video erzeugen (Autopilot)
godot --path . --resolution 1280x720 -- --autopilot
godot --path . --resolution 1280x720 --write-movie gameplay.avi --fixed-fps 30 -- --autopilot --movie
```

## Architektur in Kürze

```
src/
  core/        Wallet, BetTicket, CasinoSession, Leaderboard, Profil, Einstellungen, Speichern (Strategy)
  games/       roulette/ blackjack/ slots/ – jeweils reine Logik + Overlay (Darstellung)
  world/       Casino-Map, Spieler, NPCs, Tische, Dekoration, Shader
  ui/          Theme, Bausteine, Bildschirme, HUD, Touch-Steuerung, Tutorial
  autoload/    Game (Sitzung, Speichern), Audio (Busse, Musik)
  debug/       Autopilot für Doku-Medien
tests/         Test-Runner und Tests (Wallet, Roulette, Blackjack, Speichern/Bestenliste, Slots)
scripts/build/ Sprite-Aufbereitung, Audio-Synthese, Icons, Export
docs/          ADRs, Screenshots, Video, Diagramme, Transkript (.odt), Präsentation (.odp)
```

Wichtige Entscheidungen stehen als ADRs in [`docs/adr/`](docs/adr/README.md).

Dokumentation zur Entwicklung:

- [`docs/Transkript_Entwicklung.odt`](docs/Transkript_Entwicklung.odt): Transkript aus dem echten Sitzungsprotokoll (`python scripts/docs/make_transcript.py <sitzung.jsonl>`)
- [`docs/Praesentation_Golden_Lounge_Casino.odp`](docs/Praesentation_Golden_Lounge_Casino.odp): Präsentation mit Screenshots, Diagrammen, ADR-Auszügen und Video (`python scripts/docs/make_presentation.py`)
- [`docs/diagrams/`](docs/diagrams): Klassenmodell, Schichten, Ablauf einer Roulette-Runde (`python scripts/docs/make_diagrams.py`)

## Credits

* Idee, Auftrag, Spielfiguren-, Chip- und Hintergrundgrafiken: **Myx09**
* Programmierung, Spieldesign, prozedurale Grafiken, Sounds und Musik: **Claude (Anthropic)** mit Claude Code
* Engine: [Godot Engine](https://godotengine.org) 4.8 (MIT)
* Schriften: Cinzel, Nunito (SIL Open Font License 1.1, siehe `assets/fonts/`)
