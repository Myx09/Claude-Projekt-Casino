"""Erzeugt die Architektur-Diagramme (SVG) fuer Doku und Praesentation aus dem echten Klassenaufbau.
Aufruf:  python scripts/docs/make_diagrams.py  ->  docs/diagrams/*.svg
"""
import pathlib
from xml.sax.saxutils import escape

OUT = pathlib.Path(__file__).resolve().parents[2] / "docs" / "diagrams"
BG = "#0b231a"
GOLD = "#e8b94a"
CREAM = "#f3e6c4"
FONT = "DejaVu Sans, Arial, sans-serif"

COLORS = {
    "core": ("#123d2c", "#7dd3a6"),
    "game": ("#3b1420", "#ff8fa3"),
    "ui": ("#13304a", "#8cc8ff"),
    "world": ("#3a2a10", "#ffcc66"),
    "save": ("#2a1f45", "#c3a6ff"),
}


class Svg:
    def __init__(self, w, h, title):
        self.w, self.h = w, h
        self.parts = [
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">',
            '<defs><marker id="arr" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="9" markerHeight="9" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{CREAM}"/></marker>'
            '<marker id="tri" viewBox="0 0 12 12" refX="11" refY="6" markerWidth="14" markerHeight="14" orient="auto">'
            f'<path d="M0,0 L12,6 L0,12 z" fill="{BG}" stroke="{CREAM}" stroke-width="1.4"/></marker>'
            '<marker id="dia" viewBox="0 0 14 10" refX="1" refY="5" markerWidth="16" markerHeight="12" orient="auto">'
            f'<path d="M1,5 L7,1 L13,5 L7,9 z" fill="{CREAM}"/></marker></defs>',
            f'<rect width="{w}" height="{h}" fill="{BG}"/>',
            f'<text x="{w/2}" y="48" text-anchor="middle" font-family="{FONT}" font-size="30" font-weight="bold" fill="{GOLD}">{escape(title)}</text>',
        ]

    def box(self, x, y, w, h, title, lines=(), kind="core"):
        fill, stroke = COLORS[kind]
        self.parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{fill}" stroke="{stroke}" stroke-width="2"/>')
        fs = min(19.0, (w - 16) / (len(title) * 0.62))   # Titel passt immer in die Box
        self.parts.append(f'<text x="{x + w/2}" y="{y + 26}" text-anchor="middle" font-family="{FONT}" font-size="{fs:.1f}" font-weight="bold" fill="{stroke}">{escape(title)}</text>')
        if lines:
            self.parts.append(f'<line x1="{x+8}" y1="{y+36}" x2="{x+w-8}" y2="{y+36}" stroke="{stroke}" stroke-opacity="0.5"/>')
        for i, ln in enumerate(lines):
            self.parts.append(f'<text x="{x + 12}" y="{y + 58 + i*20}" font-family="{FONT}" font-size="15" fill="{CREAM}">{escape(ln)}</text>')
        return (x, y, w, h)

    def line(self, x1, y1, x2, y2, label="", marker="arr", dash=False, start=None):
        d = ' stroke-dasharray="7,5"' if dash else ""
        ms = f' marker-start="url(#{start})"' if start else ""
        me = f' marker-end="url(#{marker})"' if marker else ""
        self.parts.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{CREAM}" stroke-width="2"{d}{ms}{me}/>')
        if label:
            self.parts.append(f'<text x="{(x1+x2)/2 + 6}" y="{(y1+y2)/2 - 6}" font-family="{FONT}" font-size="14" fill="{GOLD}">{escape(label)}</text>')

    def text(self, x, y, s, size=16, color=CREAM, anchor="start", bold=False):
        b = ' font-weight="bold"' if bold else ""
        self.parts.append(f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="{FONT}" font-size="{size}" fill="{color}"{b}>{escape(s)}</text>')

    def save(self, name):
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / name).write_text("\n".join(self.parts + ["</svg>"]), encoding="utf-8")
        print("geschrieben:", OUT / name)


def classes():
    s = Svg(1600, 900, "Klassenmodell – Kern und Spiele")
    s.box(620, 80, 360, 150, "CasinoSession", ["new_run() / continue_run()", "end_run(name) → Rang", "check_bankruptcy()", "save_run() / sync_profile()"], "core")
    s.box(110, 320, 330, 190, "Wallet", ["place_bet(stake) → BetTicket", "raise_bet / lower_bet", "settle(ticket, return)", "refund_uncommitted()", "forfeit_committed()", "balance ≥ 0, MAX_BALANCE"], "core")
    s.box(110, 590, 330, 110, "BetTicket", ["id, game, stake, payout", "state OPEN → SETTLED", "committed"], "core")
    s.box(520, 320, 250, 110, "RunState", ["run_id (eindeutig)", "character, balance", "Run-Statistik"], "core")
    s.box(800, 320, 250, 110, "Leaderboard", ["Top 10, stabil sortiert", "submit(run_id, …) → Rang", "lehnt 2. Eintrag ab"], "core")
    s.box(1080, 320, 230, 90, "PlayerProfile", ["Rekorde, Freischaltungen"], "core")
    s.box(1080, 425, 230, 70, "GameSettings", [], "core")
    s.box(1340, 300, 240, 110, "SaveManager", ["{version, data} als JSON", "erkennt defekte Daten"], "save")
    s.box(1340, 470, 240, 70, "«abstract» SaveBackend", [], "save")
    s.box(1220, 600, 170, 60, "FileSaveBackend", [], "save")
    s.box(1410, 600, 170, 60, "WebSaveBackend", [], "save")
    s.box(1315, 690, 170, 60, "MemorySaveBackend", [], "save")
    # Spiele
    s.box(520, 560, 250, 130, "RouletteTable", ["place / undo / rebet", "spin() → rechnet sofort ab"], "game")
    s.box(520, 740, 250, 90, "RouletteRules", ["Quoten, legale Wetten"], "game")
    s.box(800, 560, 250, 130, "BlackjackGame", ["deal / hit / stand", "double / split / insurance", "Signal event(kind, data)"], "game")
    s.box(800, 740, 120, 60, "Shoe", [], "game")
    s.box(930, 740, 160, 60, "BlackjackHand", [], "game")
    s.box(1080, 560, 120, 90, "SlotMachine", ["RTP ≈ 95 %"], "game")
    # Beziehungen
    s.line(700, 230, 300, 318, "besitzt", marker="arr", start="dia")
    s.line(760, 230, 645, 318, "", start="dia")
    s.line(840, 230, 925, 318, "", start="dia")
    s.line(900, 230, 1190, 318, "", start="dia")
    s.line(980, 160, 1338, 340, "speichert über", start="dia")
    s.line(275, 510, 275, 588, "erzeugt")
    s.line(1460, 410, 1460, 468, "")
    s.line(1305, 600, 1400, 542, "", marker="tri")
    s.line(1495, 600, 1475, 542, "", marker="tri")
    s.line(1400, 690, 1440, 542, "", marker="tri")
    # Alle Spiele buchen ueber das Wallet: gemeinsame Sammelleitung oberhalb der Spiele
    for gx in (645, 925, 1140):
        s.parts.append(f'<line x1="{gx}" y1="558" x2="{gx}" y2="535" stroke="{CREAM}" stroke-width="2"/>')
    s.parts.append(f'<polyline points="1140,535 470,535 470,480 444,480" fill="none" stroke="{CREAM}" stroke-width="2" marker-end="url(#arr)"/>')
    s.text(560, 528, "nutzt (bucht nur über Tickets)", 14, GOLD)
    s.line(645, 690, 645, 738, "")
    s.line(860, 690, 860, 738, "")
    s.line(980, 690, 1010, 738, "")
    s.text(40, 870, "Alle Klassen sind RefCounted – ohne Szenenbaum, vollständig per Test prüfbar (60 Tests).", 18, GOLD)
    s.save("klassenmodell.svg")


def layers():
    s = Svg(1600, 900, "Architektur – Schichten und Verantwortungen")
    rows = [
        (90, "Präsentation (Godot-Nodes)", "ui", [
            ("Main (Router)", "Bildschirme, Overlays, Pause, Überblendung"),
            ("Screen / MenuScreen", "Hauptmenü, Einstellungen, Bestenliste …"),
            ("GameOverlay", "Roulette-, Blackjack-, Slots-Overlay"),
            ("Hud · TouchControls · Tutorial", "Anzeige, Joystick, Hinweise")]),
        (300, "Spielwelt (Godot-Nodes)", "world", [
            ("CasinoWorld", "Map, Shader, Licht, Dekoration"),
            ("Player", "CharacterBody2D, Kamera, Interaktion"),
            ("Npc", "Dealer, Gäste mit Wegpunkten"),
            ("TableStation", "Interaktionszone → open_station()")]),
        (510, "Spiellogik (RefCounted, testbar)", "game", [
            ("RouletteTable / RouletteRules", "europäisch, 37 Fächer"),
            ("BlackjackGame / Shoe / Hand", "S17, 3:2, Split, Double, Insurance"),
            ("SlotMachine", "3 Walzen, Gewinnplan"),
            ("Leaderboard / PlayerProfile", "Top 10, Rekorde")]),
        (720, "Kern & Plattform", "core", [
            ("Wallet / BetTicket", "einzige Stelle für Geld"),
            ("CasinoSession", "Run-Lebenszyklus"),
            ("SaveManager → SaveBackend", "Datei · localStorage · RAM"),
            ("Autoloads Game / Audio", "Speicherzeitpunkte, Musik, Busse")]),
    ]
    for y, title, kind, boxes in rows:
        fill, stroke = COLORS[kind]
        s.parts.append(f'<rect x="30" y="{y}" width="1540" height="170" rx="14" fill="none" stroke="{stroke}" stroke-opacity="0.45" stroke-width="2" stroke-dasharray="8,6"/>')
        s.text(50, y + 28, title, 19, stroke, bold=True)
        for i, (name, desc) in enumerate(boxes):
            x = 50 + i * 380
            s.box(x, y + 42, 360, 110, name, [desc], kind)
    for y in (260, 470, 680):
        s.line(800, y, 800, y + 38, "")
    s.text(830, 288, "Interaktion öffnet Overlay", 15, GOLD)
    s.text(830, 498, "Overlays beobachten Logik über Signale", 15, GOLD)
    s.text(830, 708, "Logik bucht nur über Wallet-Tickets", 15, GOLD)
    s.save("architektur_schichten.svg")


def sequence():
    s = Svg(1600, 900, "Ablauf einer Roulette-Runde")
    actors = [("Spieler", "ui"), ("RouletteOverlay", "ui"), ("RouletteTable", "game"), ("Wallet", "core"), ("RouletteWheelView", "ui"), ("Game (Autoload)", "core")]
    xs = []
    for i, (name, kind) in enumerate(actors):
        x = 80 + i * 250
        xs.append(x + 100)
        s.box(x, 80, 200, 50, name, [], kind)
        s.parts.append(f'<line x1="{x+100}" y1="130" x2="{x+100}" y2="860" stroke="{CREAM}" stroke-opacity="0.35" stroke-dasharray="6,6"/>')
    msgs = [
        (0, 1, "Chip wählen, Feld antippen"),
        (1, 2, "place(spot, 25)"),
        (2, 3, "place_bet(25) → BetTicket (Saldo −25)"),
        (0, 1, "DREHEN"),
        (1, 5, "hold_display()  (Anzeige anhalten)"),
        (1, 2, "spin()"),
        (2, 2, "Zufallszahl 0–36"),
        (2, 3, "settle(ticket, Einsatz × (Quote+1)) – genau einmal"),
        (1, 4, "spin_to(ergebnis) – Kugelbahn rückwärts berechnet"),
        (4, 1, "spin_finished"),
        (1, 5, "release_display() → Saldo zählt hoch, request_save()"),
    ]
    y = 175
    for a, b, label in msgs:
        if a == b:
            s.parts.append(f'<path d="M{xs[a]},{y} h50 v24 h-48" fill="none" stroke="{CREAM}" stroke-width="2" marker-end="url(#arr)"/>')
            s.text(xs[a] + 60, y + 16, label, 15, GOLD)
        else:
            s.line(xs[a], y, xs[b] - (8 if b > a else -8), y)
            s.text(min(xs[a], xs[b]) + 10, y - 8, label, 15, GOLD)
        y += 60
    s.text(40, 870, "Das Ergebnis steht fest, bevor die Animation beginnt – Abbruch oder Ruckler können nichts verfälschen (ADR 0006).", 18, GOLD)
    s.save("ablauf_roulette.svg")


if __name__ == "__main__":
    classes()
    layers()
    sequence()
