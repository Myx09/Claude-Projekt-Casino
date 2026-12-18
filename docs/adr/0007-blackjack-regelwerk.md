# ADR 0007 – Blackjack-Regelwerk

**Status:** angenommen

## Kontext
„Klassische Regeln“ sind nicht eindeutig; Casinos unterscheiden sich in Details. Es braucht ein
festes, dokumentiertes und getestetes Regelwerk.

## Entscheidung
| Regel | Festlegung |
|-------|-----------|
| Schuh | 6 Decks, neu gemischt ab 75 % Durchdringung (Cut-Karte) |
| Dealer | steht auf allen 17 (S17), prüft bei Ass/Zehn auf Blackjack (Peek) |
| Blackjack | zahlt 3:2, bei ungeraden Einsätzen **abgerundet** (ganze Taler) |
| Verdoppeln | auf die ersten zwei Karten, auch nach Teilen (nicht nach geteilten Assen) |
| Teilen | gleicher Rang, bis zu 4 Hände; geteilte Asse bekommen genau eine Karte; 21 nach Teilen ist kein Blackjack |
| Versicherung | bei Dealer-Ass, kostet den halben Einsatz (abgerundet), zahlt 2:1 |
| Push | Einsatz zurück |

## Konsequenzen
* + Alle Punkte sind in `tests/test_blackjack.gd` mit fest gelegten Karten (`Shoe.stack`) geprüft.
* + Die Spielregeln im Spiel (`RulesDialog`) beschreiben genau dieses Regelwerk.
* − „Teilen“ ist nur bei gleichem Rang möglich (z. B. nicht Bube + Dame), wie in vielen Casinos.
