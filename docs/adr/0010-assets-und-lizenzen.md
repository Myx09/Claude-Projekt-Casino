# ADR 0010 – Assets: gelieferte Sprites, synthetisierte Audios, OFL-Schriften

**Status:** angenommen

## Kontext
Gelieferte Grafiken: Spielfiguren-Sheet (5 × 9), Chip-Sheet, Titelbild. Sounds, Musik und Schriften
fehlten. Fremd-Assets mit unklarer Lizenz sollen vermieden werden.

## Entscheidung
* Die Sheets (tatsächlich WEBP-Daten mit `.png`-Endung) werden mit `scripts/build/process_sprites.gd`
  automatisch zerlegt: Rastererkennung, Hintergrund-Entfernung per Flood-Fill, Ausgabe als PNG.
  Originale liegen unverändert in `art_source/`.
* **Nachtrag (Rückmeldung des Auftraggebers: weiße Ränder/Balken an den Figuren):** Die Figuren werden
  jetzt mit einer echten Alpha-Maske freigestellt (`_matte`):
  * festes Raster aus erster/letzter Gitterlinie, weil die verlustbehaftete WebP-Kompression einzelne
    Linien unkenntlich macht (vorher wurden die Frames 8–9 aus zu breiten Zellen geschnitten → graue Balken),
  * Hintergrund = vom Zellrand erreichbare, mindestens 3 px dicke hintergrundfarbene Fläche
    (dünne Falten in weißen Ärmeln bleiben erhalten), eingeschlossene Lücken neben der Mittelachse
    werden ebenfalls transparent (das helle Hemd auf der Mittelachse bleibt),
  * weiche Kante: Alpha aus der Mischung Figur/Hintergrund, Farbe vom Hintergrund bereinigt → kein heller Saum,
  * 1-px-Kerben werden geschlossen, Kompressionsreste unter 6 px entfernt.
* Kartengrafik, Roulette-Rad, Tische, Map-Dekoration: prozedural (`_draw`, kleine Shader).
* **Alle Sounds und die drei Musikstücke** werden mit `scripts/build/gen_audio.py` (nur Python-Standardbibliothek)
  synthetisiert und mit ffmpeg zu OGG Vorbis konvertiert – keine Fremdrechte.
* Schriften: **Cinzel** und **Nunito** (SIL Open Font License, Lizenztexte in `assets/fonts/`).

## Konsequenzen
* + Alle Rechte geklärt; Credits listen Quellen und Beteiligte.
* + Assets reproduzierbar per Skript.
* − Synthetische Sounds klingen einfacher als Studioaufnahmen.
