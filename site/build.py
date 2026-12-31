"""Genera il sito in docs/: una pagina in italiano e una in inglese.

Uso: python site/build.py   (serve Pillow, per convertire le immagini del report)
"""
import json
import math
import random
import shutil
from html import escape
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DOCS = ROOT / "docs"
SHOTS = ROOT / "02-tabular-powerbi" / "img"
PHONE = HERE / "report-telefono"            # le stesse schede del report rimesse in colonna, per gli schermi stretti

BASE = "https://diegov-code.github.io/data-portfolio/"
MAIL = "vianello.diego99@gmail.com"
LINKEDIN = "https://www.linkedin.com/in/diego-vianello-41790b291"
REPO = "https://github.com/DiegoV-code/data-portfolio"

# Ordini del 2015 in WWI_DWH: consegnati, in ritardo, in ritardo ma non residui di un backorder
ORDERS = [(1755, 121, 1), (1667, 109, 1), (1813, 113, 0), (2016, 117, 1), (1856, 103, 0), (1881, 128, 0),
          (2151, 124, 0), (1647, 109, 0), (1951, 108, 0), (1850, 89, 0), (1710, 84, 0), (1828, 83, 0)]
assert [sum(c) for c in zip(*ORDERS)] == [22125, 1288, 3]

# Bandierine disegnate: le emoji delle bandiere su Windows non si vedono
FLAGS = {
    "it": '<path fill="#008c45" d="M0 0h10v30H0z"/><path fill="#fff" d="M10 0h10v30H10z"/><path fill="#cd212a" d="M20 0h10v30H20z"/>',
    "en": '<path fill="#012169" d="M0 0h30v30H0z"/><path stroke="#fff" stroke-width="6" d="m0 0 30 30M30 0 0 30"/>'
          '<path stroke="#c8102e" stroke-width="2.4" d="m0 0 30 30M30 0 0 30"/><path stroke="#fff" stroke-width="10" d="M15 0v30M0 15h30"/>'
          '<path stroke="#c8102e" stroke-width="6" d="M15 0v30M0 15h30"/>',
}

PORTRAIT = "(max-width: 47.99rem) and (orientation: portrait)"      # la stessa condizione è in style.css e site.js

T = {
"it": {
    "path": "", "other": "en", "other_label": "English", "locale": "it_IT", "thousands": ".",
    "shots": ["1-sintesi", "2-prodotti", "3-clienti", "4-venditori", "5-consegne", "6-dettaglio"], "phone": "telefono",
    "title": "Diego Vianello, data analyst a Venezia",
    "description": "Costruisco report in Power BI e in Excel, metto in ordine database SQL e automatizzo il lavoro ripetitivo. "
                   "Qui c'è un progetto completo, dal database al report.",
    "job": "Data analyst",
    "skip": "Vai al contenuto",
    "nav_label": "Sezioni",
    "nav": [("progetto", "Progetto"), ("servizi", "Cosa faccio"), ("chi-sono", "Chi sono")],
    "write": "Scrivimi",
    "h1": "Trasformo dati sparsi in risposte chiare",
    "intro": "Sono Diego Vianello, data analyst a Venezia. Costruisco report in Power BI e in Excel, "
             "metto in ordine database SQL e automatizzo il lavoro ripetitivo.",
    "see": "Guarda il progetto",
    "months": ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"],
    "keys": ["22.125 ordini in disordine. Scorri e li metto in fila.",
             "Un punto vale 20 ordini consegnati",
             [("late", "in ritardo"), ("ok", "puntuali")],
             [("late", "1.285 per merce che mancava"), ("odd", "3 per altri motivi")]],
    "tip": ["consegnati", "in ritardo"],
    "table": ("Ordini consegnati nel 2015, per mese", "Mese", "Consegnati", "In ritardo", "In ritardo per altri motivi"),
    "steps": [("Prima li metto in ordine",
               "Sono le consegne di un anno di un grossista: 22.125 ordini presi dal gestionale, ripuliti e messi in "
               "fila per mese. I dati sono un esempio pubblico di Microsoft."),
              ("Poi cerco cosa non va",
               "In giallo le consegne in ritardo: una su 17. Non è stato un mese storto, succede tutto l'anno."),
              ("E trovo il perché",
               "Ora ogni punto è un ordine in ritardo. Su 1.288, in 1.285 casi la merce mancava in magazzino al primo "
               "invio. Il corriere non c'entra: adesso si sa cosa sistemare.")],
    "report_title": "Sei domande, sei risposte",
    "report_text": "Il lavoro finito è un report Power BI: ogni pagina risponde a una domanda che un'azienda si fa davvero.",
    "report_label": "Pagine del report",
    "zoom": "Ingrandisci", "close": "Chiudi",
    "report": [("Come sta andando?",
                "54 milioni di dollari nel 2015, l'8,1% in più dell'anno prima. Il margine tiene, al 49,9%.",
                "Pagina Sintesi direzionale: fatturato, margine, andamento mensile, categorie e territori"),
               ("Quali prodotti contano?",
                "67 prodotti su 219 fanno l'80% del fatturato. Gli altri 152 si dividono il resto.",
                "Pagina Prodotti: i primi 15 per fatturato e la curva di Pareto"),
               ("Dipendiamo da pochi clienti?",
                "No. I primi dieci pesano il 2,6% e i clienti attivi sono 657: perderne uno non sposta i conti.",
                "Pagina Clienti: fatturato e margine di ogni cliente, primi dieci e gruppi d'acquisto"),
               ("Chi sta crescendo?",
                "Tutti e dieci i venditori, ma con passi molto diversi: da +1,0% a +18,1%.",
                "Pagina Venditori: fatturato e variazione sull'anno precedente"),
               ("Consegniamo in tempo?",
                "Nel 94,2% dei casi. E i ritardi nascono quasi tutti dalla merce che manca, non dal trasporto.",
                "Pagina Ordini e consegne: puntualità per mese, giorni di ritardo e territori"),
               ("E un singolo cliente?",
                "Un clic destro sul nome apre la sua scheda: cosa compra, quanto rende, se riceve in tempo.",
                "Pagina Dettaglio cliente: fatturato, margine, categorie e prodotti acquistati")],
    "under_title": "Cosa c'è sotto",
    "under_text": "Un report vale quanto i dati che ha sotto. Per questo la parte più grande del lavoro non si vede.",
    "under": [("SQL Server", "Un data warehouse a stella con caricamento incrementale, 16 controlli di qualità e 15 prove automatiche."),
              ("Analysis Services", "Un modello con 79 misure DAX e accessi per territorio. 46 risultati confrontati uno a uno con il database."),
              ("Power BI", "Sei pagine, in italiano e in inglese, salvate come codice e versionate su Git insieme a tutto il resto.")],
    "code": "Leggi il codice su GitHub",
    "do_title": "Cosa posso fare per te",
    "do": [("Un report che si capisce subito",
            "Parto dalle domande che ti servono davvero e ci costruisco sopra il report, in Power BI o in Excel. "
            "Se ne hai già uno lento o confuso, lo rimetto a posto."),
           ("Un Excel che non si rompe",
            "Un modello dati in Power Pivot con misure DAX, dentro il file che usi già. Si aggiorna con un clic, "
            "senza copiare formule da un foglio all'altro."),
           ("I dati in un posto solo",
            "Riunisco gestionale, Excel e file sparsi in un unico database SQL, con controlli che avvisano quando un numero non torna."),
           ("Meno lavoro a mano",
            "Se ogni settimana qualcuno copia, incolla e rinomina file, lo affido a uno script. Python, PowerShell o AI, secondo il caso.")],
    "me_title": "Chi sono",
    "me": ["Faccio il data analyst a tempo pieno. Seguo ogni lavoro dalla prima richiesta al report finito: analizzo grandi "
           "volumi di dati su SQL Server e Oracle, costruisco i modelli in Tabular o in Power Pivot e scrivo le misure DAX. "
           "I clienti sono internazionali, quindi lavoro in italiano e in inglese.",
           "Costruisco anche server MCP e plugin: collegano l'AI ai database e agli strumenti di lavoro, così può svolgere "
           "attività che oggi si fanno a mano. Su questi temi ho fatto anche lezione nell'academy della mia azienda, per "
           "spiegare come funzionano i modelli e cosa sono gli MCP."],
    "facts": [("Dati", "SQL Server, Oracle, modellazione dimensionale"),
              ("Report", "Power BI, DAX avanzato, cubi Tabular"),
              ("Excel", "Excel avanzato, modelli dati in Power Pivot"),
              ("Automazione", "Python, PowerShell"),
              ("AI", "Claude, server MCP, plugin e skill, basi di machine learning"),
              ("In squadra", "Azure DevOps, Wrike, ticketing"),
              ("Web", "HTML, CSS, JavaScript, PHP con Laravel"),
              ("Lingue", "Italiano madrelingua. Inglese ogni giorno al lavoro: B2 in lettura e ascolto, B1 scritto e parlato")],
    "path_title": "Percorso",
    "stages": [("2023-2024", "Web developer full stack",
                "Accademia delle Professioni, Padova. HTML, CSS, JavaScript, PHP con Laravel, database SQL e NoSQL."),
               ("2024-2026", "AI and Data Specialist",
                "ITS Mario Volpato, 97/100. Tesi sui server MCP e i plugin che collegano Claude ai database e agli strumenti di lavoro."),
               ("Dal 2025", "Data analyst",
                "Entrato in stage, assunto mentre studiavo. Modelli dati, report in Power BI e in Excel, automazioni in Python e PowerShell.")],
    "end_title": "Hai dati da mettere in ordine?",
    "end_text": "Raccontami in due righe cosa ti serve, per un progetto o per una proposta di lavoro.",
    "copy": "Copia l'indirizzo", "copied": "Copiato",
    "note": "I dati del progetto vengono da WideWorldImporters, il database di esempio di Microsoft: è una dimostrazione, "
            "non il lavoro per un cliente.",
},
"en": {
    "path": "en/", "other": "it", "other_label": "Italiano", "locale": "en_US", "thousands": ",",
    "shots": ["1-summary", "2-products", "3-customers", "4-salespeople", "5-deliveries", "6-customer-detail"], "phone": "phone",
    "title": "Diego Vianello, data analyst in Venice, Italy",
    "description": "I build reports in Power BI and Excel, tidy up SQL databases and automate repetitive work. "
                   "See a complete project, from database to report.",
    "job": "Data analyst",
    "skip": "Skip to content",
    "nav_label": "Sections",
    "nav": [("project", "Project"), ("services", "What I do"), ("about", "About")],
    "write": "Email me",
    "h1": "I turn scattered data into clear answers",
    "intro": "I'm Diego Vianello, a data analyst in Venice, Italy. I build reports in Power BI and Excel, "
             "tidy up SQL databases and automate repetitive work.",
    "see": "See the project",
    "months": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
    "keys": ["22,125 orders, out of order. Scroll and I'll line them up.",
             "One dot is 20 delivered orders",
             [("late", "late"), ("ok", "on time")],
             [("late", "1,285 because of missing stock"), ("odd", "3 for other reasons")]],
    "tip": ["delivered", "late"],
    "table": ("Orders delivered in 2015, by month", "Month", "Delivered", "Late", "Late for other reasons"),
    "steps": [("First I put them in order",
               "This is one year of deliveries for a wholesaler: 22,125 orders pulled from its business system, cleaned "
               "up and lined up by month. It is public sample data from Microsoft."),
              ("Then I look for what's wrong",
               "Late deliveries are in yellow: one in 17. It wasn't one bad month, it happens all year round."),
              ("And I find out why",
               "Now every dot is one late order. In 1,285 cases out of 1,288 the goods were missing from the warehouse on "
               "the first shipment. The courier isn't the problem, so now you know what to fix.")],
    "report_title": "Six questions, six answers",
    "report_text": "The finished work is a Power BI report: each page answers a question a business really asks.",
    "report_label": "Report pages",
    "zoom": "Enlarge", "close": "Close",
    "report": [("How are we doing?",
                "$54 million in 2015, up 8.1% on the year before. Margin holds steady at 49.9%.",
                "Executive summary page: revenue, margin, monthly trend, categories and territories"),
               ("Which products matter?",
                "67 products out of 219 bring in 80% of revenue. The other 152 share the rest.",
                "Products page: top 15 by revenue and the Pareto curve"),
               ("Do we rely on a few customers?",
                "No. The top ten make up 2.6% of revenue and 657 customers are active: losing one wouldn't hurt.",
                "Customers page: revenue and margin of each customer, top ten and buying groups"),
               ("Who is growing?",
                "All ten salespeople, at very different speeds: from +1.0% to +18.1%.",
                "Salespeople page: revenue and change on the previous year"),
               ("Do we deliver on time?",
                "94.2% of the time. Almost every delay comes from missing stock, not from transport.",
                "Orders and deliveries page: punctuality by month, days late and territories"),
               ("What about one customer?",
                "Right-click a name to open their page: what they buy, what they earn you, whether orders arrive on time.",
                "Customer detail page: revenue, margin, categories and products bought")],
    "under_title": "What's underneath",
    "under_text": "A report is only as good as the data below it. That's why most of the work is out of sight.",
    "under": [("SQL Server", "A star-schema data warehouse with incremental loads, 16 quality checks and 15 automated tests."),
              ("Analysis Services", "A model with 79 DAX measures and access by territory. 46 results checked one by one against the database."),
              ("Power BI", "Six pages, in Italian and English, saved as code and versioned in Git with everything else.")],
    "code": "Read the code on GitHub",
    "do_title": "What I can do for you",
    "do": [("A report people get at a glance",
            "I start from the questions you actually need answered and build the report around them, in Power BI or Excel. "
            "If you already have one that is slow or confusing, I fix it."),
           ("An Excel file that doesn't break",
            "A Power Pivot data model with DAX measures, inside the file you already use. It refreshes with one click, "
            "with no formulas to copy from sheet to sheet."),
           ("Your data in one place",
            "I bring your business software, Excel sheets and stray files into one SQL database, with checks that warn you when a number doesn't add up."),
           ("Less manual work",
            "If someone copies, pastes and renames files every week, I hand that to a script. Python, PowerShell or AI, whichever fits.")],
    "me_title": "About me",
    "me": ["I'm a full-time data analyst. I follow each job from the first request to the finished report: I analyse large "
           "volumes of data on SQL Server and Oracle, build the models in Tabular or Power Pivot and write the DAX measures. "
           "The clients are international, so I work in Italian and English.",
           "I also build MCP servers and plugins: they connect AI to databases and work tools, so it can take on tasks that "
           "people do by hand today. I've taught these topics at my company's academy too, explaining how the models work and "
           "what MCP is."],
    "facts": [("Data", "SQL Server, Oracle, dimensional modelling"),
              ("Reports", "Power BI, advanced DAX, Tabular cubes"),
              ("Excel", "Advanced Excel, Power Pivot data models"),
              ("Automation", "Python, PowerShell"),
              ("AI", "Claude, MCP servers, plugins and skills, machine learning basics"),
              ("Teamwork", "Azure DevOps, Wrike, ticketing"),
              ("Web", "HTML, CSS, JavaScript, PHP with Laravel"),
              ("Languages", "Italian, native. English every day at work: B2 reading and listening, B1 writing and speaking")],
    "path_title": "Path",
    "stages": [("2023-2024", "Full stack web developer",
                "Accademia delle Professioni, Padua. HTML, CSS, JavaScript, PHP with Laravel, SQL and NoSQL databases."),
               ("2024-2026", "AI and Data Specialist",
                "ITS Mario Volpato, 97/100. Thesis on the MCP servers and plugins that connect Claude to databases and work tools."),
               ("Since 2025", "Data analyst",
                "Joined as an intern, hired while still studying. Data models, Power BI and Excel reports, automations in Python and PowerShell.")],
    "end_title": "Got data that needs sorting out?",
    "end_text": "Tell me in a couple of lines what you need, whether it's a project or a job offer.",
    "copy": "Copy address", "copied": "Copied",
    "note": "The project uses WideWorldImporters, Microsoft's sample database: it is a demonstration, not client work.",
},
}


def glyph(start, end, box="0 0 120 120", radius=5.6, sun=(), extra="", name=""):
    """Disegno a punti: ogni punto va da start a end quando entra nello schermo."""
    dots = "".join(
        f'<circle r="{radius}" style="--a:{a[0]:.0f}px;--b:{a[1]:.0f}px;--c:{b[0]:.0f}px;--d:{b[1]:.0f}px;--i:{i}"'
        f'{' class="sun"' if i in sun else ""}/>' for i, (a, b) in enumerate(zip(start, end)))
    return f'<svg class="glyph {name}" viewBox="{box}" aria-hidden="true">{dots}{extra}</svg>'


def scattered(n, width, height, seed):
    draw = random.Random(seed)
    return [(draw.uniform(0, width), draw.uniform(0, height)) for _ in range(n)]


def offer_glyphs():
    step = 18
    bars = [(6 + c * 2 * step, 114 - r * step) for c, h in enumerate([2, 3, 5, 7]) for r in range(h)]
    square = [(6 + c * step, 24 + r * step) for r in range(5) for c in range(5)]
    piles = [(x + (k % 3) * 13 + k, y + (k // 3) * 13) for x, y, n in [(4, 4, 9), (86, 30, 8), (30, 88, 8)] for k in range(n)]
    ring = [(60 + 54 * math.sin(k * math.tau / 14), 60 - 54 * math.cos(k * math.tau / 14)) for k in range(14)]
    row = [(6 + 8.3 * k, 60) for k in range(14)]
    cells = range(7)
    star = [(6 + c * step, 6 + r * step) for r in cells for c in cells if (c in (2, 3, 4)) == (r in (2, 3, 4))]
    facts = [i for i, (x, y) in enumerate(star) if 40 < x < 80]
    runner = '<g class="runner"><circle class="sun" cx="60" cy="6" r="9.5"/></g>'
    return [glyph(scattered(len(bars), 114, 114, 4), bars, sun=range(10, 17)),
            glyph(scattered(len(star), 114, 114, 6), star, sun=facts),      # schema a stella, il fatto al centro
            glyph(piles, square), glyph(row, ring, extra=runner)]


def bubble():
    """Fumetto della sezione contatti: il contorno si compone, i tre punti al centro aspettano una risposta."""
    cells = ([(x, 0) for x in range(1, 14)] + [(14, y) for y in range(1, 9)] + [(x, 9) for x in range(13, 5, -1)]
             + [(5, 10), (4, 11), (3, 12), (3, 11), (3, 10)] + [(x, 9) for x in range(3, 0, -1)] + [(0, y) for y in range(8, 0, -1)])
    typing = "".join(f'<circle class="wait" cx="{x * 16}" cy="72" r="10.5" style="--i:{i}"/>' for i, x in enumerate([4, 7, 10]))
    return glyph(scattered(len(cells), 224, 200, 9), [(x * 16, y * 16) for x, y in cells], box="-8 -8 240 208", extra=typing, name="bubble")


def number(value, t):
    return f"{value:,}".replace(",", t["thousands"])


def orders_table(t):
    caption, *head = t["table"]
    rows = "".join(f"<tr><th scope=row>{m}</th>" + "".join(f"<td>{number(v, t)}</td>" for v in row) + "</tr>"
                   for m, row in zip(t["months"], ORDERS))
    return (f'<div class="visually-hidden"><table id="ordini"><caption>{caption}</caption><thead><tr>'
            + "".join(f"<th scope=col>{h}</th>" for h in head) + f"</tr></thead><tbody>{rows}</tbody></table></div>")


def page(lang):
    t = T[lang]
    other = T[t["other"]]
    root = "../" if t["path"] else ""
    project, services, about = (i for i, _ in t["nav"])
    swap = f'{root}{other["path"]}index.html'

    nav = "".join(f'<a href="#{i}">{n}</a>' for i, n in t["nav"])
    burger = "".join(f'<circle cx="{x}" cy="{y}" r="2.7"/>' for y in (4, 12, 20) for x in (4, 12, 20))
    keys = "".join('<p class="key">' + (k if isinstance(k, str) else "".join(f'<span><i class="{c}"></i>{v}</span>' for c, v in k))
                   + "</p>" for k in t["keys"])
    steps = "".join(f'<article class="scene step"><div class="copy"><h2>{h}</h2><p>{p}</p></div></article>' for h, p in t["steps"])
    tabs = "".join(f'<button role="tab" id="tab-{i}" aria-controls="page-{i}" aria-selected="{"true" if i == 0 else "false"}"'
                   f'{"" if i == 0 else " tabindex=-1"}>{q}</button>' for i, (q, _, _) in enumerate(t["report"]))
    panels = "".join(
        f'<div class="panel{" on" if i == 0 else ""}" role="tabpanel" id="page-{i}" aria-labelledby="tab-{i}">'
        f'<h3>{q}</h3><p class="answer">{a}</p>'
        f'<a class="shot" href="img/{shot}.webp"><picture>'
        f'<source media="{PORTRAIT}" srcset="img/{shot}-{t["phone"]}.webp" width="1200" height="1320">'
        f'<img src="img/{shot}.webp" width="2560" height="1440" loading="lazy" decoding="async" alt="{escape(alt)}"></picture>'
        f'<span>{t["zoom"]}</span></a></div>'
        for i, (shot, (q, a, alt)) in enumerate(zip(t["shots"], t["report"])))
    under = "".join(f"<div><dt>{h}</dt><dd>{d}</dd></div>" for h, d in t["under"])
    offers = "".join(f"<li>{g}<h3>{h}</h3><p>{d}</p></li>" for g, (h, d) in zip(offer_glyphs(), t["do"]))
    facts = "".join(f"<div><dt>{h}</dt><dd>{d}</dd></div>" for h, d in t["facts"])
    path = "".join(f'<li><p class="when">{w}</p><h4>{h}</h4><p>{d}</p></li>' for w, h, d in t["stages"])
    me = "".join(f"<p>{p}</p>" for p in t["me"])
    person = json.dumps({"@context": "https://schema.org", "@type": "Person", "name": "Diego Vianello", "jobTitle": t["job"],
                         "url": BASE, "image": f"{BASE}assets/diego.webp", "email": f"mailto:{MAIL}", "sameAs": [LINKEDIN, "https://github.com/DiegoV-code"],
                         "address": {"@type": "PostalAddress", "addressLocality": "Venezia", "addressCountry": "IT"}},
                        ensure_ascii=False)

    return f"""<!DOCTYPE html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{t["title"]}</title>
<meta name="description" content="{t["description"]}">
<link rel="canonical" href="{BASE}{t["path"]}">
<link rel="alternate" hreflang="it" href="{BASE}">
<link rel="alternate" hreflang="en" href="{BASE}en/">
<link rel="alternate" hreflang="x-default" href="{BASE}en/">
<meta property="og:type" content="website">
<meta property="og:url" content="{BASE}{t["path"]}">
<meta property="og:site_name" content="Diego Vianello">
<meta property="og:locale" content="{t["locale"]}">
<meta property="og:title" content="{t["title"]}">
<meta property="og:description" content="{t["description"]}">
<meta property="og:image" content="{BASE}assets/og-{lang}.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#2536cf">
<link rel="icon" href="{root}assets/favicon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="{root}assets/touch-icon.png">
<link rel="preload" href="{root}assets/mona-sans.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{root}assets/style.css">
<script type="application/ld+json">{person}</script>
<script>document.documentElement.className = "js"; setTimeout(function () {{ if (!window.siteReady) document.documentElement.className = ""; }}, 4000);</script>
</head>
<body>
<a class="skip" href="#{project}">{t["skip"]}</a>
<header class="top">
<a class="brand" href="#top"><img src="{root}assets/diego-piccola.webp" width="112" height="112" alt="">Diego Vianello</a>
<nav id="menu" aria-label="{t["nav_label"]}">{nav}<a href="#contact">{t["write"]}</a></nav>
<a class="lang" href="{swap}" hreflang="{t["other"]}" lang="{t["other"]}"><svg viewBox="0 0 30 30" aria-hidden="true">{FLAGS[t["other"]]}</svg><span>{t["other_label"]}</span></a>
<button class="burger" type="button" aria-label="Menu" aria-expanded="false" aria-controls="menu"><svg viewBox="0 0 24 24" aria-hidden="true">{burger}</svg></button>
</header>
<main>
<section class="story" id="top">
<div class="stage" aria-hidden="true"><canvas></canvas><div class="plot"></div>{keys}<p class="tip" data-words="{"|".join(t["tip"])}"></p></div>
<div class="scenes">
<div class="scene hero"><div class="copy"><h1>{t["h1"]}</h1><p>{t["intro"]}</p>
<p class="actions"><a class="button" href="#contact">{t["write"]}</a><a class="plain" href="#{project}">{t["see"]}</a></p></div></div>
{steps}
</div>
{orders_table(t)}
</section>
<section class="report" id="{project}">
<div class="wrap">
<div class="head"><h2>{t["report_title"]}</h2><p>{t["report_text"]}</p></div>
<div class="tabs" role="tablist" aria-label="{t["report_label"]}">{tabs}</div>
<div class="panels">{panels}</div>
</div>
</section>
<section class="under">
<div class="wrap">
<div><h2>{t["under_title"]}</h2><p>{t["under_text"]}</p><a class="plain" href="{REPO}">{t["code"]}</a></div>
<dl>{under}</dl>
</div>
</section>
<section class="offer" id="{services}">
<div class="wrap"><h2>{t["do_title"]}</h2><ul>{offers}</ul></div>
</section>
<section class="me" id="{about}">
<div class="wrap"><div class="bio"><div class="hello"><img class="face" src="{root}assets/diego.webp" width="640" height="640" loading="lazy" alt="Diego Vianello"><h2>{t["me_title"]}</h2></div>{me}</div><dl>{facts}</dl>
<div class="path"><h3 class="visually-hidden">{t["path_title"]}</h3><ol>{path}</ol></div></div>
</section>
</main>
<footer class="end" id="contact">
<div class="wrap">
{bubble()}
<h2>{t["end_title"]}</h2>
<p>{t["end_text"]}</p>
<p class="mail"><a href="mailto:{MAIL}">{MAIL}</a></p>
<p class="actions"><button class="button" type="button" data-copy="{MAIL}" data-done="{t["copied"]}" hidden>{t["copy"]}</button><span><a class="plain" href="{LINKEDIN}">LinkedIn</a><a class="plain" href="{REPO}">GitHub</a></span></p>
<p class="note">{t["note"]}</p>
</div>
</footer>
<dialog class="zoom"><button type="button" class="button">{t["close"]}</button><div><img alt=""></div></dialog>
<script src="{root}assets/gsap.min.js" defer></script>
<script src="{root}assets/ScrollTrigger.min.js" defer></script>
<script src="{root}assets/SplitText.min.js" defer></script>
<script src="{root}assets/site.js" defer></script>
</body>
</html>
"""


def build():
    shutil.copytree(HERE / "assets", DOCS / "assets", dirs_exist_ok=True)
    extra = {f.name for f in (DOCS / "assets").iterdir()} - {f.name for f in (HERE / "assets").iterdir()}
    if extra:
        print("in docs/assets ma non più in site/assets:", ", ".join(sorted(extra)))
    for lang, t in T.items():
        place = DOCS / t["path"]
        (place / "img").mkdir(parents=True, exist_ok=True)
        for shot in t["shots"]:
            for source, target in ((SHOTS / t["path"] / f"{shot}.png", place / "img" / f"{shot}.webp"),
                                   (PHONE / t["path"] / f"{shot}.png", place / "img" / f"{shot}-{t['phone']}.webp")):
                if not target.exists() or target.stat().st_mtime < source.stat().st_mtime:
                    Image.open(source).convert("RGB").save(target, lossless=True, method=6)
        (place / "index.html").write_text(page(lang), encoding="utf-8", newline="\n")
    (DOCS / ".nojekyll").touch()          # GitHub Pages serve i file così come sono
    print("sito generato in", DOCS)


if __name__ == "__main__":
    build()
