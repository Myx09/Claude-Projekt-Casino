"""Erzeugt docs/Praesentation_Golden_Lounge_Casino.odp (OpenDocument, nur Standardbibliothek).
Inhalt: echte Screenshots (docs/screenshots), Diagramme (docs/diagrams), ADR-Auszuege, Gameplay-Video.
Aufruf:  python scripts/docs/make_presentation.py
"""
import pathlib
import struct
import zipfile
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parents[2]
SHOTS = ROOT / "docs" / "screenshots"
DIAG = ROOT / "docs" / "diagrams"
VIDEO = ROOT / "docs" / "video" / "gameplay.mp4"
OUT = ROOT / "docs" / "Praesentation_Golden_Lounge_Casino.odp"

W, H = 28.0, 15.75
GOLD = "#e8b94a"
CREAM = "#f3e6c4"
BG = "#0b231a"
FONT = "Liberation Sans"

pictures = {}   # Pfad im Paket -> Quelldatei


def png_size(p: pathlib.Path):
    with open(p, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def pic(path: pathlib.Path) -> str:
    name = "Pictures/" + path.name
    pictures[name] = path
    return name


class Slide:
    def __init__(self, name):
        self.name = name
        self.items = []

    def title(self, text, y=0.45, size=30):
        self.items.append(
            f'<draw:frame draw:style-name="gr_none" draw:layer="layout" svg:width="{W-2}cm" svg:height="1.6cm" svg:x="1cm" svg:y="{y}cm">'
            f'<draw:text-box><text:p text:style-name="P_title{size}">{escape(text)}</text:p></draw:text-box></draw:frame>')
        return self

    def text(self, text, x, y, w, h, style="P_body", frame="gr_none"):
        paras = "".join(f'<text:p text:style-name="{style}">{escape(t)}</text:p>' for t in text.split("\n"))
        self.items.append(
            f'<draw:frame draw:style-name="{frame}" draw:layer="layout" svg:width="{w}cm" svg:height="{h}cm" svg:x="{x}cm" svg:y="{y}cm">'
            f'<draw:text-box>{paras}</draw:text-box></draw:frame>')
        return self

    def image(self, path, x, y, w=None, h=None, frame="gr_img"):
        pw, ph = png_size(path)
        if w is None:
            w = h * pw / ph
        if h is None:
            h = w * ph / pw
        self.items.append(
            f'<draw:frame draw:style-name="{frame}" draw:layer="layout" svg:width="{w:.3f}cm" svg:height="{h:.3f}cm" svg:x="{x:.3f}cm" svg:y="{y:.3f}cm">'
            f'<draw:image xlink:href="{pic(path)}" xlink:type="simple" xlink:show="embed" xlink:actuate="onLoad"/></draw:frame>')
        return self

    def video(self, path, poster, x, y, w):
        h = w * 9 / 16
        self.items.append(
            f'<draw:frame draw:style-name="gr_img" draw:layer="layout" svg:width="{w}cm" svg:height="{h}cm" svg:x="{x}cm" svg:y="{y}cm">'
            f'<draw:plugin xlink:href="Media/{path.name}" xlink:type="simple" xlink:show="embed" xlink:actuate="onLoad" draw:mime-type="video/mp4">'
            '<draw:param draw:name="Loop" draw:value="false"/><draw:param draw:name="Mute" draw:value="false"/>'
            '<draw:param draw:name="VolumeDB" draw:value="0"/><draw:param draw:name="Zoom" draw:value="fit"/></draw:plugin>'
            f'<draw:image xlink:href="{pic(poster)}" xlink:type="simple" xlink:show="embed" xlink:actuate="onLoad"/></draw:frame>')
        return self

    def xml(self):
        return (f'<draw:page draw:name="{escape(self.name)}" draw:style-name="dp1" draw:master-page-name="Casino">'
                + "".join(self.items) + "</draw:page>")


def pair(slide, a, b):
    """Zwei Screenshots gross und versetzt ueberlappend (nutzt die Folie besser als ein Raster)."""
    slide.image(a, 1.0, 2.4, w=16.0)
    slide.image(b, 11.0, 6.15, w=16.0)


def grid(slide, paths, top=2.4, cols=2, gap=0.4, margin=1.2):
    rows = (len(paths) + cols - 1) // cols
    avail_w = W - 2 * margin - (cols - 1) * gap
    avail_h = H - top - 0.5 - (rows - 1) * gap
    cw = min(avail_w / cols, avail_h / rows * 16 / 9)
    ch = cw * 9 / 16
    total_w = cols * cw + (cols - 1) * gap
    x0 = (W - total_w) / 2
    for i, p in enumerate(paths):
        r, c = divmod(i, cols)
        slide.image(p, x0 + c * (cw + gap), top + r * (ch + gap), w=cw)


def s(name):
    return SHOTS / f"{name}.png"


def build_slides():
    slides = []
    t = Slide("Titel")
    t.image(s("01_intro"), 0, 0, w=W, frame="gr_none")
    t.text("Godot 4.8 · Windows · Linux · Android · Web", 0, 13.6, W, 1.2, "P_caption", "gr_band")
    slides.append(t)

    a = Slide("Lounge").title("Die Lounge")
    pair(a, s("05_casino_lauf"), s("06_interaktion_roulette"))
    a.text("Frei laufen · am Tisch E drücken", 1.0, 12.2, 9.6, 1.2, "P_caption")
    slides.append(a)

    r = Slide("Roulette").title("Roulette – europäisch")
    pair(r, s("07_roulette_einsaetze"), s("09_roulette_ergebnis"))
    slides.append(r)

    b = Slide("Blackjack").title("Blackjack")
    pair(b, s("12_blackjack_spielzug"), s("13_blackjack_ergebnis"))
    slides.append(b)

    sl = Slide("Slots").title("Golden Reels")
    pair(sl, s("16_slots_dreht"), s("17_slots_ergebnis"))
    slides.append(sl)

    m = Slide("Menues").title("Menüs & Runs")
    grid(m, [s("02_hauptmenue"), s("18_pause"), s("21_bestenliste"), s("24_game_over")], top=2.2)
    slides.append(m)

    ex = Slide("Extras").title("Extras")
    grid(ex, [s("04_casino_tutorial"), s("19_statistik"), s("20_run_beenden"), s("14_blackjack_regeln")], top=2.2)
    slides.append(ex)

    for name, title, file in [("Architektur", "Architektur", "architektur_schichten.png"),
                              ("Klassen", "Objektorientierung", "klassenmodell.png"),
                              ("Ablauf", "Eine Runde", "ablauf_roulette.png")]:
        d = Slide(name).title(title)
        d.image(DIAG / file, (W - 21.9) / 2, 2.2, w=21.9)
        slides.append(d)

    adr = Slide("ADR").title("Entscheidungen (ADR)")
    quotes = [
        ("ADR 0002", "Wallet ist die einzige Stelle,\ndie den Kontostand ändert."),
        ("ADR 0005", "Ein Run – ein Eintrag.\nGebundene Einsätze verfallen bei Abbruch."),
        ("ADR 0006", "Ergebnis steht fest,\nbevor die Kugel rollt."),
        ("ADR 0004", "Speichern per Strategy:\nDatei · localStorage · RAM"),
        ("ADR 0003", "Logik ohne Szenenbaum:\n60 automatische Tests."),
        ("ADR 0001", "GL Compatibility –\nein Renderer für alle Plattformen."),
    ]
    for i, (k, q) in enumerate(quotes):
        col, row = i % 3, i // 3
        x, y = 1.2 + col * 8.75, 2.6 + row * 6.3
        adr.text(k, x, y, 8.2, 1.0, "P_tag", "gr_tag")
        adr.text(q, x, y + 1.0, 8.2, 4.6, "P_quote", "gr_card")
    slides.append(adr)

    te = Slide("Tests").title("Qualität")
    te.text("60", 0, 3.2, W, 4.2, "P_huge")
    te.text("automatische Tests · 0 Fehler", 0, 7.6, W, 1.3, "P_caption")
    te.text("Wallet · Roulette · Blackjack · Speichern · Bestenliste · Slots", 0, 9.2, W, 1.2, "P_small")
    te.text("+ Browser-Test   + Autopilot", 0, 10.8, W, 1.2, "P_small")
    slides.append(te)

    pl = Slide("Plattformen").title("Plattformen")
    for i, (name, info) in enumerate([("Windows", "EXE + PCK"), ("Linux", "x86_64"), ("Android", "APK · Querformat"), ("Web", "WebAssembly")]):
        x = 1.2 + i * 6.5
        pl.text(name, x, 5.0, 6.0, 2.0, "P_tile", "gr_card")
        pl.text(info, x, 7.2, 6.0, 1.2, "P_small")
    slides.append(pl)

    tl = Slide("Weg").title("Entwicklungsweg")
    steps = ["Umgebung", "Assets", "Kern + Tests", "Welt + UI", "Browser-Test", "Builds", "Autopilot", "Doku"]
    for i, st in enumerate(steps):
        x = 0.8 + i * 3.32
        tl.text(str(i + 1), x + 1.05, 4.6, 1.2, 1.2, "P_num", "gr_dot")
        tl.text(st, x, 6.2, 3.3, 1.6, "P_small")
    tl.text("16.12.2026 – 18.12.2026", 0, 9.0, W, 1.2, "P_caption")
    slides.append(tl)

    v = Slide("Video").title("Gameplay")
    v.video(VIDEO, s("09_roulette_ergebnis"), (W - 20.0) / 2, 2.3, 20.0)
    slides.append(v)

    e = Slide("Ende")
    e.image(s("02_hauptmenue"), 0, 0, w=W, frame="gr_none")
    e.text("Viel Glück in der Lounge!", 0, 13.6, W, 1.2, "P_caption", "gr_band")
    slides.append(e)
    return slides


NS = ('xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
      'xmlns:style="urn:oasis:names:tc:opendocument:xmlns:style:1.0" '
      'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0" '
      'xmlns:draw="urn:oasis:names:tc:opendocument:xmlns:drawing:1.0" '
      'xmlns:fo="urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0" '
      'xmlns:xlink="http://www.w3.org/1999/xlink" '
      'xmlns:svg="urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0" '
      'xmlns:presentation="urn:oasis:names:tc:opendocument:xmlns:presentation:1.0" '
      'xmlns:meta="urn:oasis:names:tc:opendocument:xmlns:meta:1.0" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" office:version="1.3"')


def pstyle(name, size, color=CREAM, bold=False, align="center", italic=False):
    b = ' fo:font-weight="bold"' if bold else ""
    i = ' fo:font-style="italic"' if italic else ""
    return (f'<style:style style:name="{name}" style:family="paragraph"><style:paragraph-properties fo:text-align="{align}"/>'
            f'<style:text-properties fo:font-size="{size}pt" fo:color="{color}" style:font-name="{FONT}" fo:font-family="{FONT}"{b}{i}/></style:style>')


def gstyle(name, fill=None, stroke=None, radius=None, valign="middle"):
    f = f'draw:fill="solid" draw:fill-color="{fill}"' if fill else 'draw:fill="none"'
    st = f'draw:stroke="solid" svg:stroke-color="{stroke}" svg:stroke-width="0.05cm"' if stroke else 'draw:stroke="none"'
    rr = f' draw:corner-radius="{radius}"' if radius else ""
    return (f'<style:style style:name="{name}" style:family="graphic"><style:graphic-properties {f} {st}{rr} '
            f'draw:textarea-vertical-align="{valign}" draw:auto-grow-height="false" fo:padding="0.2cm"/></style:style>')


def content(slides):
    styles = "".join([
        '<style:style style:name="dp1" style:family="drawing-page"><style:drawing-page-properties draw:fill="solid" '
        f'draw:fill-color="{BG}" presentation:background-visible="true"/></style:style>',
        gstyle("gr_none"), gstyle("gr_img", stroke=GOLD),
        gstyle("gr_band", fill="#06140f"), gstyle("gr_card", fill="#123d2c", stroke=GOLD, radius="0.3cm"),
        gstyle("gr_tag", fill=GOLD, radius="0.2cm"), gstyle("gr_dot", fill="#7a1428", stroke=GOLD, radius="0.6cm"),
        pstyle("P_title30", 30, GOLD, True), pstyle("P_caption", 22, CREAM), pstyle("P_small", 16, CREAM),
        pstyle("P_body", 18, CREAM, align="start"), pstyle("P_quote", 19, CREAM, italic=True),
        pstyle("P_tag", 17, "#0b231a", True), pstyle("P_huge", 110, GOLD, True), pstyle("P_tile", 26, GOLD, True),
        pstyle("P_num", 22, CREAM, True),
    ])
    body = "".join(sl.xml() for sl in slides)
    return (f'<?xml version="1.0" encoding="UTF-8"?><office:document-content {NS}><office:automatic-styles>{styles}'
            f'</office:automatic-styles><office:body><office:presentation>{body}</office:presentation></office:body></office:document-content>')


def styles_xml():
    return (f'<?xml version="1.0" encoding="UTF-8"?><office:document-styles {NS}><office:styles/>'
            '<office:automatic-styles><style:page-layout style:name="PM1"><style:page-layout-properties '
            f'fo:margin-top="0cm" fo:margin-bottom="0cm" fo:margin-left="0cm" fo:margin-right="0cm" fo:page-width="{W}cm" '
            f'fo:page-height="{H}cm" style:print-orientation="landscape"/></style:page-layout>'
            '<style:style style:name="Mdp1" style:family="drawing-page"><style:drawing-page-properties draw:fill="solid" '
            f'draw:fill-color="{BG}"/></style:style></office:automatic-styles>'
            '<office:master-styles><style:master-page style:name="Casino" style:page-layout-name="PM1" draw:style-name="Mdp1"/>'
            '</office:master-styles></office:document-styles>')


def meta_xml():
    return (f'<?xml version="1.0" encoding="UTF-8"?><office:document-meta {NS}><office:meta>'
            '<dc:title>Golden Lounge Casino – Projektpräsentation</dc:title><meta:generator>scripts/docs/make_presentation.py</meta:generator>'
            '</office:meta></office:document-meta>')


def main():
    slides = build_slides()
    entries = ['<manifest:file-entry manifest:full-path="/" manifest:version="1.3" manifest:media-type="application/vnd.oasis.opendocument.presentation"/>',
               '<manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>',
               '<manifest:file-entry manifest:full-path="styles.xml" manifest:media-type="text/xml"/>',
               '<manifest:file-entry manifest:full-path="meta.xml" manifest:media-type="text/xml"/>']
    for name in pictures:
        entries.append(f'<manifest:file-entry manifest:full-path="{name}" manifest:media-type="image/png"/>')
    if VIDEO.exists():
        entries.append(f'<manifest:file-entry manifest:full-path="Media/{VIDEO.name}" manifest:media-type="video/mp4"/>')
    manifest = ('<?xml version="1.0" encoding="UTF-8"?><manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" manifest:version="1.3">'
                + "".join(entries) + "</manifest:manifest>")
    with zipfile.ZipFile(OUT, "w") as z:
        z.writestr(zipfile.ZipInfo("mimetype"), "application/vnd.oasis.opendocument.presentation", compress_type=zipfile.ZIP_STORED)
        z.writestr("content.xml", content(slides), compress_type=zipfile.ZIP_DEFLATED)
        z.writestr("styles.xml", styles_xml(), compress_type=zipfile.ZIP_DEFLATED)
        z.writestr("meta.xml", meta_xml(), compress_type=zipfile.ZIP_DEFLATED)
        z.writestr("META-INF/manifest.xml", manifest, compress_type=zipfile.ZIP_DEFLATED)
        for name, src in pictures.items():
            z.write(src, name, compress_type=zipfile.ZIP_STORED)
        if VIDEO.exists():
            z.write(VIDEO, f"Media/{VIDEO.name}", compress_type=zipfile.ZIP_STORED)
    print("geschrieben:", OUT, f"({len(slides)} Folien, {OUT.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
