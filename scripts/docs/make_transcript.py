"""Erzeugt docs/Transkript_Entwicklung.odt aus dem echten Sitzungsprotokoll (Claude-Code-JSONL).
Nichts wird erfunden: Der Text stammt 1:1 aus dem Protokoll; lange Ausgaben werden nur gekuerzt.

  python scripts/docs/make_transcript.py <sitzung.jsonl>

Schriften (siehe Legende im Dokument):
  * Eingaben des Auftraggebers  -> Liberation Serif, kursiv, blau hinterlegt
  * Ausgefuehrte Befehle        -> Liberation Mono, grau hinterlegt (Ausgabe kleiner darunter)
  * Ueberlegungen/Aktionen von Claude -> Liberation Sans, gruen
"""
import datetime as dt
import json
import pathlib
import re
import sys
import zipfile
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "Transkript_Entwicklung.odt"

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
CTRL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")
MAX_CMD = 1800
MAX_OUT_LINES = 10


def anonymize(s: str) -> str:
    s = re.sub(r"[A-Za-z]:\\Users\\[^\\\s\"']+\\AppData\\Local\\Temp\\claude\\[^\s\"']*", "<temp>", s)
    s = re.sub(r"[A-Za-z]:/Users/[^/\s\"']+/AppData/Local/Temp/claude/[^\s\"']*", "<temp>", s)
    s = re.sub(r"[A-Za-z]:\\Users\\[^\\\s\"']+", "%USERPROFILE%", s)
    s = re.sub(r"[A-Za-z]:/Users/[^/\s\"']+", "%USERPROFILE%", s)
    s = re.sub(r"[\w.+-]+@(?!users\.noreply\.github\.com|anthropic\.com)[\w-]+\.[\w.]+", "<e-mail>", s)
    return s


def clean(s: str) -> str:
    return CTRL.sub("", ANSI.sub("", anonymize(s)))


def inline(s: str) -> str:
    """Text -> ODF-Inline mit erhaltenen Leerzeichen und Tabs."""
    out = []
    for part in re.split(r"( {2,}|\t)", s):
        if part == "\t":
            out.append("<text:tab/>")
        elif part.startswith("  ") and part.strip() == "":
            out.append(f' <text:s text:c="{len(part) - 1}"/>')
        else:
            out.append(escape(part))
    return "".join(out)


class Doc:
    def __init__(self):
        self.body = []

    def p(self, style, text):
        for line in clean(text).split("\n"):
            self.body.append(f'<text:p text:style-name="{style}">{inline(line)}</text:p>')

    def block(self, style, text):
        """Mehrzeiliger Block als ein Absatz mit Zeilenumbruechen (z. B. Code)."""
        lines = clean(text).split("\n")
        self.body.append(f'<text:p text:style-name="{style}">' + "<text:line-break/>".join(inline(l) for l in lines) + "</text:p>")

    def h(self, level, text):
        self.body.append(f'<text:h text:style-name="H{level}" text:outline-level="{level}">{escape(clean(text))}</text:h>')


def local_time(ts: str) -> str:
    try:
        t = dt.datetime.fromisoformat(ts.replace("Z", "+00:00")) + dt.timedelta(hours=1)   # MEZ (Dezember)
        return t.strftime("%d.%m.%Y %H:%M")
    except Exception:
        return ""


def short_path(p: str) -> str:
    p = anonymize(p)
    for prefix in ("C:\\tmp\\projekt-claude-maxv\\Claude-Projekt-Casino\\", "C:/tmp/projekt-claude-maxv/Claude-Projekt-Casino/",
                   "C:\\tmp\\projekt-claude-maxv\\", "C:/tmp/projekt-claude-maxv/"):
        if p.startswith(prefix):
            return p[len(prefix):]
    return p


def user_text(content) -> tuple[str, int]:
    images = 0
    texts = []
    if isinstance(content, str):
        texts.append(content)
    else:
        for c in content:
            if c.get("type") == "text":
                texts.append(c["text"])
            elif c.get("type") == "image":
                images += 1
    t = "\n".join(texts)
    t = re.sub(r"</?pasted_content[^>]*>", "", t)
    t = re.sub(r"<system-reminder>.*?</system-reminder>", "", t, flags=re.S)
    return t.strip(), images


def describe_tool(name: str, inp: dict) -> tuple[str, str]:
    """-> (Art, Text). Art: 'cmd' (Befehl) oder 'act' (Aktion)."""
    if name in ("PowerShell", "Bash"):
        cmd = inp.get("command", "")
        if len(cmd) > MAX_CMD:
            cmd = cmd[:MAX_CMD] + " … [gekürzt]"
        return "cmd", cmd
    if name == "Write":
        n = inp.get("content", "").count("\n") + 1
        return "act", f"Datei geschrieben: {short_path(inp.get('file_path', ''))} ({n} Zeilen)"
    if name == "Edit":
        return "act", f"Datei geändert: {short_path(inp.get('file_path', ''))}"
    if name == "Read":
        return "act", f"Datei gelesen: {short_path(inp.get('file_path', ''))}"
    if name == "Grep":
        return "act", f"Code durchsucht nach „{inp.get('pattern', '')}“"
    if name == "Glob":
        return "act", f"Dateien gesucht: {inp.get('pattern', '')}"
    if name.endswith("javascript_tool"):
        code = inp.get("text", "")
        return "cmd", "// JavaScript im Browser\n" + (code[:MAX_CMD] + (" … [gekürzt]" if len(code) > MAX_CMD else ""))
    if name.endswith("browser_batch"):
        parts = []
        for a in inp.get("actions", []):
            parts.append(browser_step(a.get("name", ""), a.get("input", {})))
        return "act", "Browser: " + " → ".join(p for p in parts if p)
    if "Claude_Browser" in name:
        return "act", "Browser: " + browser_step(name.split("__")[-1], inp)
    if name in ("mcp__ccd_turn__update_plan", "mcp__ccd_turn__wrap_up", "ToolSearch"):
        return "", ""
    return "act", f"Werkzeug: {name.split('__')[-1]}"


def browser_step(name: str, inp: dict) -> str:
    if name == "navigate":
        return f"öffne {inp.get('url', '')}"
    if name == "computer":
        a = inp.get("action", "")
        if a == "screenshot":
            return "Screenshot"
        if a == "wait":
            return f"warte {inp.get('duration', '')} s"
        if a == "zoom":
            return "Ausschnitt vergrößert"
        return inp.get("action_summary") or a
    if name == "javascript_tool":
        return "JavaScript ausgeführt"
    if name == "resize_window":
        return "Fenstergröße 1280×720"
    if name == "preview_start":
        return f"Vorschau-Server „{inp.get('name', '')}“ gestartet"
    return name


def tool_output(content) -> str:
    if isinstance(content, list):
        content = "\n".join(c.get("text", "") for c in content if c.get("type") == "text")
    if not isinstance(content, str):
        return ""
    content = re.sub(r"<system-reminder>.*?</system-reminder>", "", content, flags=re.S)
    lines = [l for l in content.strip().split("\n") if l.strip()]
    if len(lines) > MAX_OUT_LINES:
        lines = lines[:MAX_OUT_LINES] + [f"… [{len(lines) - MAX_OUT_LINES} weitere Zeilen gekürzt]"]
    return "\n".join(l[:240] for l in lines)


def build(jsonl: pathlib.Path) -> Doc:
    d = Doc()
    d.h(1, "Transkript der Entwicklung – Golden Lounge Casino")
    d.p("Intro", "Dieses Dokument wurde automatisch aus dem echten Sitzungsprotokoll von Claude Code erzeugt "
                 "(scripts/docs/make_transcript.py). Inhalte stammen unverändert aus dem Protokoll; lange Befehle "
                 "und Ausgaben sind gekürzt, Benutzername und temporäre Pfade anonymisiert.")
    d.h(2, "Legende der Schriften")
    d.p("Nutzer", "Eingabe des Auftraggebers (Liberation Serif, kursiv, blau)")
    d.block("Befehl", "Ausgeführter Befehl (Liberation Mono, grau hinterlegt)")
    d.block("Ausgabe", "Ausgabe eines Befehls (gekürzt, kleiner)")
    d.p("Claude", "Wichtige Überlegungen und Aktionen von Claude (Liberation Sans, grün)")
    d.p("Aktion", "→ Datei- und Browser-Aktionen (Liberation Sans, klein, braun)")

    pending = {}   # tool_use_id -> art
    task_no = 0
    seen_summary = False
    with open(jsonl, encoding="utf-8") as f:
        for line in f:
            try:
                e = json.loads(line)
            except Exception:
                continue
            t = e.get("type")
            msg = e.get("message") or {}
            content = msg.get("content")
            if t == "user":
                if e.get("isCompactSummary"):
                    if not seen_summary:
                        d.p("Meta", "[Der Gesprächskontext wurde an dieser Stelle automatisch zusammengefasst; die Arbeit lief ohne Unterbrechung weiter.]")
                        seen_summary = True
                    continue
                if isinstance(content, list) and any(c.get("type") == "tool_result" for c in content):
                    for c in content:
                        if c.get("type") == "tool_result" and pending.get(c.get("tool_use_id")) == "cmd":
                            out = tool_output(c.get("content"))
                            if out:
                                d.block("Ausgabe", out)
                    continue
                if e.get("isMeta"):
                    continue
                text, images = user_text(content)
                if not text or text.startswith("<") or "This session is being continued" in text:
                    continue
                task_no += 1
                d.h(2, f"Auftrag {task_no} – {local_time(e.get('timestamp', ''))}")
                d.p("Nutzer", text + (f"\n[{images} Bilder angehängt]" if images else ""))
            elif t == "assistant" and isinstance(content, list):
                for c in content:
                    if c.get("type") == "text" and c.get("text", "").strip():
                        d.p("Claude", c["text"].strip())
                    elif c.get("type") == "tool_use":
                        art, text = describe_tool(c.get("name", ""), c.get("input", {}))
                        pending[c.get("id")] = art
                        if art == "cmd":
                            d.block("Befehl", text)
                        elif art == "act":
                            d.p("Aktion", "→ " + text)
    d.p("Meta", f"[Ende des Protokolls zum Zeitpunkt der Erzeugung: {dt.datetime.now().strftime('%d.%m.%Y %H:%M')}]")
    return d


FONTS = ('<office:font-face-decls>'
         '<style:font-face style:name="Liberation Serif" svg:font-family="&apos;Liberation Serif&apos;" style:font-family-generic="roman"/>'
         '<style:font-face style:name="Liberation Sans" svg:font-family="&apos;Liberation Sans&apos;" style:font-family-generic="swiss"/>'
         '<style:font-face style:name="Liberation Mono" svg:font-family="&apos;Liberation Mono&apos;" style:font-family-generic="modern" style:font-pitch="fixed"/>'
         '</office:font-face-decls>')

NS = ('xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" xmlns:style="urn:oasis:names:tc:opendocument:xmlns:style:1.0" '
      'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0" xmlns:fo="urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0" '
      'xmlns:svg="urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0" xmlns:meta="urn:oasis:names:tc:opendocument:xmlns:meta:1.0" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" office:version="1.3"')


def para(name, font, size, color="#000000", bg=None, italic=False, bold=False, before="0.1cm", after="0.1cm",
         border=None, left="0cm", display=None):
    bgp = f' fo:background-color="{bg}"' if bg else ""
    bd = f' fo:border-left="{border}" fo:padding-left="0.25cm"' if border else ""
    pad = ' fo:padding="0.12cm"' if bg and not border else ""
    it = ' fo:font-style="italic"' if italic else ""
    bo = ' fo:font-weight="bold"' if bold else ""
    disp = f' style:display-name="{display}"' if display else ""
    return (f'<style:style style:name="{name}"{disp} style:family="paragraph" style:class="text">'
            f'<style:paragraph-properties fo:margin-top="{before}" fo:margin-bottom="{after}" fo:margin-left="{left}"{bgp}{bd}{pad}/>'
            f'<style:text-properties style:font-name="{font}" fo:font-size="{size}pt" fo:color="{color}"{it}{bo}/></style:style>')


def styles_xml():
    s = "".join([
        para("Standard", "Liberation Sans", 10),
        para("Intro", "Liberation Sans", 10, "#333333", italic=True, display="Einleitung"),
        para("Nutzer", "Liberation Serif", 11.5, "#14327a", bg="#eaf0ff", italic=True, border="0.12cm solid #3b5fc0",
             before="0.25cm", after="0.2cm", display="Eingabe Auftraggeber"),
        para("Befehl", "Liberation Mono", 8.5, "#1d1d1d", bg="#eeeeee", before="0.12cm", after="0.02cm", left="0.3cm",
             display="Befehl"),
        para("Ausgabe", "Liberation Mono", 7.5, "#5a5a5a", before="0cm", after="0.12cm", left="0.6cm", display="Befehlsausgabe"),
        para("Claude", "Liberation Sans", 10.5, "#0f4d33", before="0.18cm", after="0.1cm", display="Claude – Überlegung"),
        para("Aktion", "Liberation Sans", 8.5, "#7a5600", before="0.02cm", after="0.02cm", left="0.3cm", display="Claude – Aktion"),
        para("Meta", "Liberation Sans", 9, "#777777", italic=True, display="Hinweis"),
        '<style:style style:name="H1" style:family="paragraph" style:display-name="Überschrift 1"><style:paragraph-properties fo:margin-top="0.4cm" fo:margin-bottom="0.3cm"/>'
        '<style:text-properties style:font-name="Liberation Sans" fo:font-size="20pt" fo:font-weight="bold" fo:color="#8a6a10"/></style:style>',
        '<style:style style:name="H2" style:family="paragraph" style:display-name="Überschrift 2"><style:paragraph-properties fo:margin-top="0.5cm" fo:margin-bottom="0.2cm" fo:break-before="auto"/>'
        '<style:text-properties style:font-name="Liberation Sans" fo:font-size="14pt" fo:font-weight="bold" fo:color="#0b231a"/></style:style>',
    ])
    return (f'<?xml version="1.0" encoding="UTF-8"?><office:document-styles {NS}>{FONTS}<office:styles>{s}</office:styles>'
            '<office:automatic-styles><style:page-layout style:name="pm1"><style:page-layout-properties fo:page-width="21cm" '
            'fo:page-height="29.7cm" fo:margin-top="1.6cm" fo:margin-bottom="1.6cm" fo:margin-left="1.8cm" fo:margin-right="1.8cm"/>'
            '</style:page-layout></office:automatic-styles><office:master-styles><style:master-page style:name="Standard" '
            'style:page-layout-name="pm1"/></office:master-styles></office:document-styles>')


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    d = build(pathlib.Path(sys.argv[1]))
    content = (f'<?xml version="1.0" encoding="UTF-8"?><office:document-content {NS}>{FONTS}<office:body><office:text>'
               + "".join(d.body) + "</office:text></office:body></office:document-content>")
    meta = (f'<?xml version="1.0" encoding="UTF-8"?><office:document-meta {NS}><office:meta><dc:title>Transkript der Entwicklung – '
            'Golden Lounge Casino</dc:title><meta:generator>scripts/docs/make_transcript.py</meta:generator></office:meta></office:document-meta>')
    manifest = ('<?xml version="1.0" encoding="UTF-8"?><manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0" manifest:version="1.3">'
                '<manifest:file-entry manifest:full-path="/" manifest:version="1.3" manifest:media-type="application/vnd.oasis.opendocument.text"/>'
                '<manifest:file-entry manifest:full-path="content.xml" manifest:media-type="text/xml"/>'
                '<manifest:file-entry manifest:full-path="styles.xml" manifest:media-type="text/xml"/>'
                '<manifest:file-entry manifest:full-path="meta.xml" manifest:media-type="text/xml"/></manifest:manifest>')
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr(zipfile.ZipInfo("mimetype"), "application/vnd.oasis.opendocument.text", compress_type=zipfile.ZIP_STORED)
        z.writestr("content.xml", content)
        z.writestr("styles.xml", styles_xml())
        z.writestr("meta.xml", meta)
        z.writestr("META-INF/manifest.xml", manifest)
    print("geschrieben:", OUT, f"({len(d.body)} Absätze, {OUT.stat().st_size / 1e3:.0f} kB)")


if __name__ == "__main__":
    main()
