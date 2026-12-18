# ADR 0002 – Zentrales Wallet mit Wettscheinen (BetTicket)

**Status:** angenommen

## Kontext
Drei Spiele (Roulette, Blackjack, Slots) setzen, erhöhen (Verdoppeln, Teilen, Versicherung) und zahlen aus.
Gefordert: zentrale Verwaltung von Kontostand, Einsätzen und Auszahlungen; keine ungültigen Einsätze,
kein negativer Kontostand, keine doppelten Auszahlungen.

## Entscheidung
* Eine Klasse **`Wallet`** (`src/core/wallet.gd`) ist die *einzige* Stelle, die den Kontostand ändert.
* Jeder Einsatz erzeugt einen **`BetTicket`** (`place_bet`). Der Betrag wird sofort abgebucht.
* `settle(ticket, total_return)` zahlt genau **einmal** aus; ein zweiter Aufruf wird abgelehnt
  (Zustand `SETTLED`). Negative Rückzahlungen werden abgelehnt.
* `raise_bet`/`lower_bet` für Verdoppeln, Teilen und Ändern offener Einsätze – immer mit Deckungsprüfung.
* Ungültige Beträge (≤ 0, größer als der Kontostand, über `MAX_BALANCE`) werden schon in `can_bet`
  abgewiesen; die Oberfläche deaktiviert zusätzlich zu große Chips und prüft die OWN-Eingabe.

```
place_bet(100) ──► Ticket#7 OPEN (Saldo −100)
settle(#7, 200) ─► Ticket#7 SETTLED (Saldo +200)
settle(#7, 200) ─► abgelehnt (keine Doppelauszahlung)
```

## Konsequenzen
* + Alle Geldregeln sind an einer Stelle testbar (`tests/test_wallet.gd`).
* + Spiele kennen nur Tickets, nicht den Kontostand-Mechanismus.
* − Jede Spiellogik muss ihre Tickets sauber abrechnen; offene Tickets werden beim Speichern
  berücksichtigt (siehe ADR 0005).
