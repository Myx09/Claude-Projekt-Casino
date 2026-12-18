# ADR 0005 – Run-Integrität: ein Eintrag pro Run, Abbruch verfällt Einsätze

**Status:** angenommen

## Kontext
Gefordert: kein doppeltes Eintragen desselben Runs, keine Doppelauszahlungen, kein negativer Kontostand.
Außerdem darf man sich durch Neuladen mitten in einer Runde keinen Vorteil verschaffen
(z. B. Blackjack-Hand ansehen, Spiel schließen, Einsatz zurückbekommen).

## Entscheidung
* Jeder Run bekommt eine zufällige **Run-ID**. Die Bestenliste merkt sich eingetragene IDs und lehnt
  eine zweite Einreichung ab (`Leaderboard.submit` → `-1`).
* Nach dem Eintragen bzw. bei Pleite wird der gespeicherte Run gelöscht – „Fortsetzen“ ist dann nicht mehr möglich.
* Ein Wettschein hat das Flag **`committed`**: Sobald eine Runde läuft (Karten ausgeteilt, Rad dreht),
  ist der Einsatz gebunden.
  * Beim Speichern werden **nicht gebundene** Einsätze dem Kontostand gutgeschrieben (Chips lagen nur auf dem Tisch).
  * **Gebundene** Einsätze gelten bei Abbruch als verloren.
* Roulette rechnet beim Drehen sofort ab (ADR 0006), daher gibt es dort keinen „offenen“ Zustand.

## Konsequenzen
* + Kein Ausnutzen durch Neuladen; im Browser-Test geprüft (Blackjack-Einsatz nach Reload verfallen).
* + Bestenliste kann nicht mit demselben Run gefüllt werden (Test vorhanden).
* − Wer mitten in einer Blackjack-Hand den Browser schließt, verliert den Einsatz – bewusst so
  gewählt und in den Spielregeln erwähnt.
