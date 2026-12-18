# ADR 0001 – Godot 4.8 mit GL-Compatibility-Renderer, Web ohne Threads

**Status:** angenommen

## Kontext
Das Spiel muss als Windows-EXE, Linux-Build, Android-APK und im Browser laufen. Die Web-Version ist die
einzige, die auf dem Entwicklungsrechner einfach getestet werden kann, und soll nicht ruckeln.
Threads im Web erfordern Cross-Origin-Isolation (COOP/COEP-Header), die viele Hoster nicht liefern.

## Entscheidung
* Godot 4.8 (Vorgabe) mit dem **GL-Compatibility-Renderer** für alle Plattformen.
* Web-Export mit der Vorlage **ohne Thread-Unterstützung** (`variant/thread_support=false`).
* Ein Rendering-Pfad für alles: reines 2D (Sprites, `_draw`, wenige kleine Shader).

## Konsequenzen
* + Läuft auf WebGL 2, älteren Android-Geräten und Integrierter Grafik.
* + Web-Build funktioniert auf jedem statischen Webserver (kein Header-Setup nötig).
* − Kein Forward+/Mobile-Renderer-Feature (z. B. 2D-Licht mit Schatten); Lichter werden mit additiven
  Verlaufstexturen nachgebildet.
* − Audio-Mischung läuft im Web im Hauptthread; deshalb wenige, kurze OGG-Dateien.
