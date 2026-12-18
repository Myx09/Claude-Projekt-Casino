# ADR 0009 – Eingabe über Aktionen: Tastatur, Gamepad/DPad, Touch

**Status:** angenommen

## Kontext
PC/Web: WASD + E. Android: Touch **oder** Bluetooth-DPad/Gamepad. Alle Menüs müssen ohne Maus bedienbar sein.

## Entscheidung
* `InputConfig.setup()` legt beim Start Aktionen an: `move_*`, `interact`, `pause`, `chip_prev/next`
  und ergänzt `ui_*` um Gamepad-Tasten und WASD.
* Spielfigur und Menüs lesen nur Aktionen, nie konkrete Tasten.
* Touch: `TouchControls` – schwebender Joystick links (speist `move_*` mit Stärke über
  `Input.action_press`) und runder Interaktionsknopf rechts (`TouchScreenButton` → `interact`).
  Multitouch: Laufen und Drücken gleichzeitig. Einstellung „Touch-Steuerung: Automatisch/An/Aus“.
* DPad in Menüs: Fokus-Navigation; beim ersten DPad-Druck erhält das Menü automatisch den Fokus.
  Roulette-Tableau: eigene Richtungssuche zum nächsten Setzfeld (auch Kanten und Ecken).
* `Esc`/`B` verlässt einen Spieltisch, `P`/`Start` öffnet das Pausemenü (Fehler aus dem Browser-Test behoben:
  Esc öffnete zunächst das Pausemenü statt den Tisch zu verlassen).

## Konsequenzen
* + Eine Steuerungslogik für alle Plattformen.
* − Touch-Bedienung auf echter Android-Hardware konnte auf dem Entwicklungsrechner nicht getestet werden
  (APK gebaut und geprüft: Signatur, Architekturen, Querformat).
