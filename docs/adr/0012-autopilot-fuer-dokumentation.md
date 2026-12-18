# ADR 0012 – Autopilot für echte Screenshots und Video

**Status:** angenommen

## Kontext
Dokumentation und Präsentation sollen echte Screenshots und ein echtes Gameplay-Video zeigen.
Manuelle Aufnahmen sind nicht reproduzierbar.

## Entscheidung
* `src/debug/autopilot.gd` spielt eine feste Sequenz mit **echten Eingabe-Ereignissen**
  (Mausklicks, Tasten, Laufen über Aktionen) – also über dieselben Wege wie ein Mensch.
* Start: `godot --path . -- --autopilot` → 24 PNGs in `docs/screenshots/`.
  Video: Godot Movie Maker (`--write-movie … --fixed-fps 30`) → ffmpeg → `docs/video/gameplay.mp4`.
* Der Autopilot nutzt `MemorySaveBackend` und verändert keine echten Spielstände.
* Spielergebnisse sind echt zufällig (keine manipulierten Ausgänge).

## Konsequenzen
* + Medien jederzeit neu erzeugbar; zugleich ein grober End-to-End-Test der Oberfläche.
* + Der erste Lauf deckte einen echten Fehler auf: Das Tutorial verdeckte das Roulette-Tableau und
  schluckte Klicks → behoben (Tutorial am Tisch nur als schmale, nicht klickbare Leiste).
