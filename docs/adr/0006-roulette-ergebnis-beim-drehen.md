# ADR 0006 – Roulette: Ergebnis beim Drehen, Animation zeigt es nur an

**Status:** angenommen

## Kontext
Das Roulette-Rad soll „wirklich animiert“ sein (Rad dreht, Kugel läuft gegen die Drehrichtung und fällt
in ein Fach). Gleichzeitig darf die Physik der Animation das Ergebnis nicht bestimmen (nicht testbar,
plattformabhängig) und ein Abbruch während der Animation darf nichts verfälschen.

## Entscheidung
* `RouletteTable.spin()` zieht die Gewinnzahl (gleichverteilt 0–36) und **rechnet sofort ab**.
* `RouletteWheelView.spin_to(result)` berechnet die Kugelbahn rückwärts so, dass sie im Fach der
  bereits feststehenden Zahl landet (Rad-Reihenfolge `WHEEL_ORDER`).
* Die Anzeige des Kontostands wird während der Animation angehalten (`Game.hold_display()` /
  `release_display()`), damit der Gewinn erst nach dem Einrasten der Kugel hochzählt.
* Auszahlung: Einsatz × (Quote + 1); europäische Quoten 35/17/11/8/5/2/1:1, keine La-Partage-Regel.

## Konsequenzen
* + Auszahlungen sind vollständig per Test prüfbar (`tests/test_roulette.gd`, u. a. Erwartungswert 36/37 über alle 37 möglichen Ergebnisse).
* + Animation und Logik sind entkoppelt; Abbruch während der Animation ist unschädlich.
* − Die Animation ist „inszeniert“ – fachlich korrekt, physikalisch nicht simuliert.
