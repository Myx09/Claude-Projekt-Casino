# ADR 0011 – Maßnahmen für eine flüssige Web-Version

**Status:** angenommen

## Kontext
Die Web-Version soll nicht ruckeln und sich flüssig steuern lassen. Browser liefern schwankende
Bildraten; Hintergrund-Tabs werden gedrosselt.

## Entscheidung
* Bewegung mit Beschleunigung und `delta` (bildratenunabhängig), **Physik-Interpolation** aktiv,
  Kamera im Physik-Takt mit Glättung.
* Statische Map-Teile werden einmal per `_draw` gezeichnet (kein Neuzeichnen pro Frame); animierte
  Lichter laufen im Shader (`TIME`), nicht per Skript.
* Lichtkegel als additive Verlaufstexturen statt Echtzeit-Lichtern.
* Wenige, kleine Audiodateien (OGG), Pool von 10 Playern statt Erzeugen pro Ton.
* Speichern gebündelt (verzögert) statt bei jeder Chip-Bewegung.

## Messung (Browser-Test in diesem Projekt)
* CPU-Zeit pro Frame im Spiel (gemessen über `requestAnimationFrame`): **Median ≈ 7 ms** → Reserve für 60 FPS.
* Die angezeigte Bildrate in der Test-Umgebung lag bei ≈ 30 FPS – eine leere WebGL-Vergleichsseite
  erreichte dort ebenfalls nur ≈ 25–33 FPS (Browserfenster im Hintergrund gedrosselt). Die Grenze lag
  also bei der Test-Umgebung, nicht beim Spiel.

## Konsequenzen
* + Flüssige Bewegung auch bei 30 FPS durch Interpolation.
* − Keine Echtzeit-Schatten oder Partikelstürme; Effekte bleiben bewusst sparsam.
