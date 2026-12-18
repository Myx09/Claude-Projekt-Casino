# ADR 0004 – Speichern über austauschbare Backends (Strategy)

**Status:** angenommen

## Kontext
Gespeichert werden muss lokal und dauerhaft auf Windows, Linux, Android und im Browser.
Im Browser ist `user://` an IndexedDB gebunden und wird nur asynchron synchronisiert; ein Schließen
des Tabs direkt nach dem Speichern kann Daten verlieren.

## Entscheidung
* Abstrakte Klasse **`SaveBackend`** mit `read(key)`, `write(key, text)`, `erase(key)`.
  * `FileSaveBackend` – Desktop/Android: `user://save/<key>.json`, atomar über Temp-Datei + Umbenennen.
  * `WebSaveBackend` – Browser: `localStorage` über `JavaScriptBridge` (synchron, sofort dauerhaft).
  * `MemorySaveBackend` – Tests und Autopilot (berührt keine echten Spielstände).
* `SaveManager` wählt das Backend nach Plattform und verpackt Daten als `{version, data}`.
  Beschädigte Dateien werden erkannt und ignoriert (Test vorhanden).
* Gespeichert wird: aktueller Run (Kontostand, Run-ID, Run-Statistik), Bestenliste, Einstellungen, Profil.
* Speicherzeitpunkte: nach jeder Runde (gebündelt, `request_save`) sowie sofort beim Schließen,
  bei Fokusverlust, bei der Android-Zurück-Taste und wenn die App pausiert/in den Hintergrund geht
  (`NOTIFICATION_APPLICATION_PAUSED`).

## Konsequenzen
* + Gleiches Verhalten auf allen Plattformen, plattformspezifisch nur eine kleine Klasse.
* + Tests laufen gegen `MemorySaveBackend`.
* − Zwei Implementierungen zu pflegen (Datei / localStorage).
