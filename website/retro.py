"""Schlanke Fassung der Anleitung fuer Amiga-Browser: dist/retro/*.html.

HTML 3.2 ohne CSS, reines ASCII, keine eingebetteten Bilder. Jedes Bild wird
zu einem Link auf ein kleines GIF, damit eine Seite auch ueber eine langsame
Netzwerkkarte sofort da ist. src/.htaccess leitet Amiga-Browser hierher.
Farben und Schmuck-GIFs (/retro/*.gif) wie auf der Hauptseite, dort steht auch
die Erkennung der Browser; aendert sie sich, hier mitziehen.
"""
import html
import html.entities
import html.parser
import re
import subprocess

FARBE = {"hg": "#000011", "feld": "#111133", "kasten": "#222244", "grau": "#8888AA", "hell": "#BBBBDD",
         "text": "#EEEEFF", "link": "#66DDFF", "vlink": "#AA88FF", "akzent": "#FFBB55"}
SCHRIFT = '<font face="Verdana,Arial,Helvetica,sans-serif">'
ERSATZ = {"–": "-", "—": "-", "„": '"', "“": '"', "”": '"', "‚": "'", "‘": "'", "’": "'", "…": "...",
          "→": "-&gt;", "←": "&lt;-", "↔": "&lt;-&gt;", "›": "&gt;", "€": "EUR", "•": "*", "✓": "ja", "≥": "&gt;=",
          "≤": "&lt;=", "−": "-", "≠": "!=", "\u202f": " ", "\u2009": " ", "\u2192": "-&gt;", "\u00ad": "",
          "─": "-", "│": "|", "┌": "+", "┐": "+", "└": "+", "┘": "+", "├": "+", "▸": "&gt;", "►": "&gt;",
          "▼": "v", "◄": "&lt;"}
unbekannt = set()


def ascii_html(text):
    aus = []
    for z in text:
        if z in "&<>\"":
            aus.append(html.escape(z))
        elif ord(z) < 128:
            aus.append(z)
        elif z in ERSATZ:
            aus.append(ERSATZ[z])
        elif ord(z) < 256:
            aus.append("&%s;" % html.entities.codepoint2name[ord(z)])
        else:
            unbekannt.add(z)
            aus.append("?")
    return "".join(aus)


class Retro(html.parser.HTMLParser):
    WEG = {"svg", "script", "style", "noscript", "head"}
    EINFACH = {"p", "ul", "ol", "li", "dl", "dt", "dd", "b", "strong", "em", "i", "code", "pre", "small", "blockquote",
               "h4", "sub", "sup"}
    UMBRUCH = {"p", "ul", "ol", "li", "dl", "dt", "dd", "pre", "h4", "blockquote"}

    def __init__(self, gross):
        super().__init__(convert_charrefs=True)
        self.gross = gross      # Bildname -> KB des GIFs
        self.aus, self.offen, self.skip, self.bild = [], [], None, None

    def handle_starttag(self, tag, attrs):
        if self.skip:
            if tag == self.skip[0]:
                self.skip[1] += 1
            return
        a = dict(attrs)
        cls = (a.get("class") or "").split()
        if tag in self.WEG or "ami-bar" in cls or "fuss" in cls:
            self.skip = [tag, 1]
            return
        F = FARBE
        if a.get("id"):
            self.aus.append(f'<a name="{html.escape(a["id"])}"></a>')
        if tag == "img":
            if a.get("src", "").startswith("img/"):
                name = re.sub(r"\.\w+$", "", a["src"][4:])
                self.bild = name
            return
        if tag in ("br", "hr"):
            self.aus.append("<br>" if tag == "br" else "<hr noshade size=1>")
            return
        auf = zu = ""
        if tag == "a":
            h = a.get("href", "")
            if h.startswith("img/"):
                pass                                    # der Link steht in der Bildunterschrift
            elif h:
                if h in ("/", "/impressum.html", "/disclaimer.html"):
                    h = "/retro" + h
                auf, zu = f'<a href="{html.escape(h)}">', "</a>"
                if "download" in cls:
                    auf, zu = "<b>" + auf, "</a></b>"
        elif tag == "figure":
            zu = "\n"
        elif tag == "figcaption":
            name, self.bild = self.bild, None
            if name:
                auf = f'<p><font size="-1">[<a href="img/{name}.gif">Bild, {self.gross[name]} KB</a>] <font color="{F["hell"]}">'
                zu = "</font></font></p>"
        elif tag == "h1":
            auf, zu = f'<h1><font color="{F["link"]}">', "</font></h1>\n"
        elif tag in ("h2", "h3"):
            auf, zu = f'<{tag}><font color="{F["akzent"] if tag == "h2" else F["text"]}">', f"</font></{tag}>\n"
        elif "hinweis" in cls or "callout" in cls or "handbuch-marke" in cls:
            auf = f'<table width="100%" border="0" cellspacing="0" cellpadding="6"><tr><td bgcolor="{F["kasten"]}">{SCHRIFT}'
            zu = "</font></td></tr></table><br>\n"
        elif tag == "table":
            auf, zu = '<table border="1" cellspacing="0" cellpadding="4">\n', "</table><br>\n"
        elif tag == "tr":
            auf, zu = "<tr>", "</tr>\n"
        elif tag in ("td", "th"):
            span = "".join(f' {k}="{a[k]}"' for k in ("colspan", "rowspan") if a.get(k))
            auf, zu = f'<{tag} valign="top"{span}>{SCHRIFT}', f"</font></{tag}>"
        elif tag == "kbd":
            auf, zu = "<b>", "</b>"
        elif "bereich" in cls or "platform-tag" in cls:
            auf, zu = "(", ") "
        elif "versionsmarke" in cls or "platforms" in cls:
            zu = " &nbsp; "
        elif "card" in cls:
            zu = "<hr noshade size=1>\n"
        elif tag in self.EINFACH:
            auf, zu = f"<{tag}>", f"</{tag}>" + ("\n" if tag in self.UMBRUCH else "")
        elif tag in ("div", "section", "main", "nav", "details", "summary"):
            zu = "\n"
        self.aus.append(auf)
        if tag not in ("meta", "link", "input", "source", "col"):
            self.offen.append((tag, zu))

    def handle_endtag(self, tag):
        if self.skip:
            if tag == self.skip[0]:
                self.skip[1] -= 1
                if not self.skip[1]:
                    self.skip = None
            return
        if not any(t == tag for t, _ in self.offen):
            return
        while self.offen:
            t, zu = self.offen.pop()
            self.aus.append(zu)
            if t == tag:
                break

    def handle_data(self, data):
        if not self.skip:
            self.aus.append(ascii_html(data))

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)

    def ergebnis(self):
        text = re.sub(r"<a href=[^>]*>\s*</a>", "", "".join(self.aus))   # Link um ein weggelassenes Bild
        text = text.replace("</a><a href", "</a> | <a href")
        # nur ausserhalb von <pre> zusammenziehen
        teile = re.split(r"(<pre>.*?</pre>)", text, flags=re.S)
        return "".join(t if t.startswith("<pre>") else re.sub(r"\s*\n\s*", "\n", t) for t in teile).strip()


def gif(png, ziel):
    """Hoechstens 640 Pixel breit, 32 Farben. Amiga-Aufnahmen bleiben so unskaliert, das haelt sie klein."""
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(png), "-filter_complex",
                    "scale='min(640,iw)':-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=32:reserve_transparent=0[p];"
                    "[b][p]paletteuse=dither=none", "-frames:v", "1", str(ziel)], check=True)


def baue(dist, img, projekte, lha, versionen):
    ziel = dist / "retro"
    (ziel / "img").mkdir(parents=True)
    seiten = {p: p.read_text(encoding="utf-8") for p in sorted(dist.glob("*.html"))}
    gross = {}
    for name in sorted(set(re.findall(r'src="img/([\w-]+)\.', "".join(seiten.values())))):
        gif(img / f"{name}.png", ziel / "img" / f"{name}.gif")
        gross[name] = max(1, round((ziel / "img" / f"{name}.gif").stat().st_size / 1024))
    F = FARBE
    laden = "<br>\n".join(f'<b><a href="{lha[k]}">{projekte[k][0]}.lha</a></b> &nbsp;Version {versionen[k]} - {ascii_html(projekte[k][1])}'
                          for k in projekte)
    nav = ' | '.join(['<a href="/retro/">planet-RK</a>', '<a href="index.html">&Uuml;bersicht</a>']
                     + [f'<a href="{k}.html">{v[0]}</a>' for k, v in projekte.items()])
    for p, text in seiten.items():
        titel = html.unescape(re.search(r"<title>(.*?)</title>", text, re.S).group(1))
        r = Retro(gross)
        r.feed(re.search(r"<body[^>]*>(.*)</body>", text, re.S).group(1))
        r.close()
        inhalt = r.ergebnis()
        if p.stem == "index":
            inhalt = (f'<h2><font color="{F["akzent"]}">Direkt laden</font></h2>\n<p>{laden}</p>\n<hr noshade size=1>\n') + inhalt
        (ziel / p.name).write_text(f"""<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 3.2 Final//EN">
<html>
<head>
<meta http-equiv="Content-Type" content="text/html; charset=iso-8859-1">
<title>{ascii_html(titel)}</title>
<meta name="robots" content="noindex,follow">
<link rel="canonical" href="https://planet-rk.de/ami/{"" if p.stem == "index" else p.name}">
</head>
<body bgcolor="{F["hg"]}" text="{F["text"]}" link="{F["link"]}" vlink="{F["vlink"]}" alink="{F["akzent"]}">
<table width="100%" border="0" cellspacing="0" cellpadding="8"><tr><td bgcolor="{F["kasten"]}">{SCHRIFT}<font size="-1">{nav}</font></font></td></tr></table>
{SCHRIFT}
{inhalt}
<hr noshade size=1>
<font size="-1" color="{F["grau"]}">&copy; Ronny Kr&uuml;ger | <a href="/retro/impressum.html">Impressum</a> | <a href="datenschutz.html">Datenschutz</a> | <a href="/retro/disclaimer.html">Haftung</a> | <a href="/ami/{p.name}?ansicht=voll">Normale Ansicht mit Bildern</a></font>
</font>
</body>
</html>
""", encoding="ascii")
    if unbekannt:
        print("Retro: Zeichen ohne Ersatz:", " ".join(sorted(f"U+{ord(z):04X}" for z in unbekannt)))
