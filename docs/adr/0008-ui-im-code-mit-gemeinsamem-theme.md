# ADR 0008 – Benutzeroberfläche im Code mit gemeinsamem Theme

**Status:** angenommen

## Kontext
Gefordert ist ein einheitlicher Casino-Stil über alle Menüs und Spiele. Die Oberfläche wird ohne
Editor-GUI (nur Kommandozeile) entwickelt; `.tscn`-Dateien von Hand zu pflegen wäre fehleranfällig.

## Entscheidung
* Bildschirme sind Klassen (`Screen` → `MenuScreen` / `GameOverlay`), die ihren Inhalt in `build()` erzeugen.
* Ein zentrales Theme (`UiTheme.build()`) wird in das Standard-Theme gemischt und gilt damit auch in
  allen `CanvasLayer`n. Bausteine in `UiKit` (Knopf mit Klick-Ton, Panel, Titel …).
* Navigation über einen Router (`Main`): `show_screen`, `open_overlay`, Pausenlogik, Überblendung.
* Ebenen: Welt → HUD (5) → Touch (8) → Spieltische (10) → Menüs (20) → Überblendung (50).

## Konsequenzen
* + Jede Änderung am Stil wirkt überall; Fehler wurden im Browser-Test sofort sichtbar
  (z. B. Theme griff anfangs nicht in CanvasLayern → Lösung: Standard-Theme mischen).
* + Gut versionierbar und reviewbar (reiner GDScript-Code).
* − Kein visueller Editor für Layouts; Positionen wurden über echte Screenshots geprüft.
