"""Genera il sito in docs/: una pagina in italiano e una in inglese.

Uso: python site/build.py   (serve Pillow, per le immagini del report)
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
    "description": "Faccio report in Power BI e in Excel, sistemo database SQL e automatizzo i lavori che si ripetono. "
                   "Qui trovi un progetto completo, dal database al report.",
    "job": "Data analyst",
    "skip": "Vai al contenuto",
    "nav_label": "Sezioni",
    "nav": [("progetto", "Progetto"), ("servizi", "Cosa faccio"), ("chi-sono", "Chi sono")],
    "write": "Scrivimi",
    "h1": "Sono Diego e metto in ordine i dati",
    "intro": "Faccio il data analyst a Venezia. Costruisco report in Power BI e in Excel, sistemo database SQL "
             "e automatizzo i lavori che si ripetono.",
    "see": "Guarda il progetto",
    "months": ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"],
    "keys": ["22.125 ordini in disordine. Scorri e li metto in fila.",
             "Un punto vale 20 ordini consegnati",
             [("late", "in ritardo"), ("ok", "puntuali")],
             [("late", "1.285 per merce che mancava"), ("odd", "3 per altri motivi")]],
    "tip": ["consegnati", "in ritardo"],
    "table": ("Ordini consegnati nel 2015, per mese", "Mese", "Consegnati", "In ritardo", "In ritardo per altri motivi"),
    "steps": [("Un anno di ordini, mese per mese",
               "Sono le consegne di un grossista nel 2015. Le ho prese dal gestionale, ripulite e contate: 22.125. "
               "Il grossista è inventato, i dati sono un esempio pubblico di Microsoft."),
              ("Uno su 17 arriva in ritardo",
               "Sono quelli in giallo. Non è stato un mese storto: ce ne sono sempre, dal 6,9% di gennaio al 4,5% di dicembre."),
              ("Quasi sempre mancava la merce",
               "Qui ogni punto è un ordine in ritardo, 1.288 in tutto. In 1.285 casi il magazzino non aveva tutto al primo "
               "invio. Il corriere non c'entra: da sistemare sono le scorte.")],
    "report_title": "E questo è il report",
    "report_text": "L'ho fatto in Power BI: sei pagine, dalla visione d'insieme al singolo cliente. "
                   "In giallo ho segnato dove guardare.",
    "report_label": "Pagine del report",
    "zoom": "Ingrandisci", "close": "Chiudi",
    "report": [("Sintesi",
                "Il 2015 chiude a 54 milioni di dollari, l'8,1% in più dell'anno prima. Il margine resta al 49,9%.",
                "Pagina Sintesi direzionale: fatturato, margine, andamento mensile, categorie e territori"),
               ("Prodotti",
                "67 prodotti su 219 fanno l'80% del fatturato. Gli altri 152 si dividono il resto.",
                "Pagina Prodotti: i primi 15 per fatturato e la curva di Pareto"),
               ("Clienti",
                "I primi dieci clienti valgono solo il 2,6% del fatturato: se se ne va uno, i conti tengono.",
                "Pagina Clienti: fatturato e margine di ogni cliente, primi dieci e gruppi d'acquisto"),
               ("Venditori",
                "Crescono tutti e dieci, ma chi dell'1% e chi del 18%.",
                "Pagina Venditori: fatturato e variazione sull'anno precedente"),
               ("Consegne",
                "Quando un ordine tarda, spesso tarda parecchio: 608 ritardi su 1.288 superano la settimana.",
                "Pagina Ordini e consegne: puntualità per mese, giorni di ritardo e territori"),
               ("Dettaglio cliente",
                "Clic destro su un cliente e si apre la sua scheda. Il primo per fatturato compra il 68,5% in più, "
                "ma un ordine su nove gli arriva tardi: è da chiamare.",
                "Pagina Dettaglio cliente: fatturato, margine, categorie e prodotti acquistati")],
    "check_title": "I numeri li controllo due volte",
    "check_text": ["Una volta con il modello del report, una con una query scritta a parte sul database. Se i due risultati "
                   "sono diversi, c'è un errore da trovare. I confronti sono 46 e tornano tutti.",
                   "Sotto ci sono un data warehouse in SQL Server, che a ogni caricamento prende solo le novità, e un modello "
                   "Analysis Services con 79 misure DAX e accessi per territorio."],
    "check_head": ("Cinque dei 46 confronti", "Risultato", "Modello", "Database"),
    "checks": [("Fatturato 2015", "53.991.490,45"), ("Crescita sul 2014", "8,14%"), ("Consegne puntuali nel 2015", "94,18%"),
               ("Ritardi per merce che mancava", "1.285"), ("Cosa vede il responsabile Southwest", "23.924.720,30")],
    "code": "Guarda il codice su GitHub",
    "do_title": "Cosa faccio",
    "do": [("Report in Power BI",
            "Mi dici quali decisioni devi prendere e costruisco il report intorno a quelle. Se ne hai già uno lento o "
            "difficile da leggere, lo sistemo."),
           ("Excel e Power Pivot",
            "Metto un modello dati dentro il file che usi già, con le misure in DAX. Si aggiorna con un clic e non ci sono "
            "più formule da ricopiare da un foglio all'altro."),
           ("Database SQL",
            "Porto in un solo database quello che oggi è sparso tra gestionale, Excel e altri file, con controlli che "
            "avvisano quando un numero non torna."),
           ("Automazioni e AI",
            "Copiare, incollare e rinominare file ogni settimana è un lavoro da script: lo scrivo in Python o in PowerShell. "
            "Se serve l'AI, la collego ai tuoi dati con un server MCP.")],
    "me_title": "Chi sono",
    "me": ["Lavoro come data analyst a tempo pieno e seguo le richieste dall'inizio alla fine: analizzo i dati su SQL Server "
           "e Oracle, costruisco il modello in Tabular o in Power Pivot, scrivo le misure DAX e consegno il report. "
           "I clienti sono internazionali, quindi lavoro in italiano e in inglese.",
           "Mi occupo anche di AI. Costruisco server MCP e plugin che la collegano ai database e agli strumenti di lavoro, "
           "per automatizzare attività che oggi si fanno a mano. Ho fatto anche lezione all'academy della mia azienda, "
           "per spiegare ai colleghi come funzionano questi modelli e cosa sono gli MCP.",
           "Ho cominciato dal web, con un corso da sviluppatore full stack all'Accademia delle Professioni di Padova "
           "(2023-2024). Poi l'ITS Mario Volpato, AI and Data Specialist, chiuso nel 2026 con 97/100 e una tesi sui server "
           "MCP. In azienda sono entrato in stage nel 2025 e mi hanno assunto mentre studiavo."],
    "tools_title": "Con cosa lavoro",
    "tools": [("Report", ["Power BI", "DAX avanzato", "Cubi Tabular"]),
              ("Excel", ["Excel avanzato", "Power Pivot", "Modelli dati"]),
              ("Dati", ["SQL Server", "Oracle", "Modelli dimensionali"]),
              ("AI", ["Claude", "Server MCP", "Plugin e skill", "Basi di machine learning"]),
              ("Automazioni", ["Python", "PowerShell"]),
              ("Web", ["HTML, CSS, JavaScript", "PHP con Laravel"]),
              ("In squadra", ["Azure DevOps", "Wrike", "Ticketing"]),
              ("Lingue", ["Italiano madrelingua", "Inglese B2 in lettura e ascolto, B1 scritto e parlato"])],
    "arrows": ("Indietro", "Avanti"),
    "end_title": "Scrivimi",
    "end_text": "Per un progetto, per una proposta di lavoro o per una domanda. Bastano due righe.",
    "copy": "Copia l'indirizzo", "copied": "Copiato",
    "note": "I dati del progetto vengono da WideWorldImporters, il database di esempio di Microsoft: è una dimostrazione, "
            "non il lavoro per un cliente.",
},
"en": {
    "path": "en/", "other": "it", "other_label": "Italiano", "locale": "en_US", "thousands": ",",
    "shots": ["1-summary", "2-products", "3-customers", "4-salespeople", "5-deliveries", "6-customer-detail"], "phone": "phone",
    "title": "Diego Vianello, data analyst in Venice, Italy",
    "description": "I build reports in Power BI and Excel, sort out SQL databases and automate the jobs that keep coming back. "
                   "See a complete project, from database to report.",
    "job": "Data analyst",
    "skip": "Skip to content",
    "nav_label": "Sections",
    "nav": [("project", "Project"), ("services", "What I do"), ("about", "About me")],
    "write": "Email me",
    "h1": "I'm Diego and I put data in order",
    "intro": "I'm a data analyst in Venice, Italy. I build reports in Power BI and Excel, sort out SQL databases "
             "and automate the jobs that keep coming back.",
    "see": "See the project",
    "months": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
    "keys": ["22,125 orders, out of order. Scroll and I'll line them up.",
             "One dot is 20 delivered orders",
             [("late", "late"), ("ok", "on time")],
             [("late", "1,285 because of missing stock"), ("odd", "3 for other reasons")]],
    "tip": ["delivered", "late"],
    "table": ("Orders delivered in 2015, by month", "Month", "Delivered", "Late", "Late for other reasons"),
    "steps": [("A year of orders, month by month",
               "These are a wholesaler's deliveries in 2015. I pulled them from its business system, cleaned them up and "
               "counted them: 22,125. The wholesaler is made up, the data is a public sample from Microsoft."),
              ("One in 17 arrives late",
               "Those are the yellow ones. It wasn't one bad month: they turn up all year, from 6.9% in January to 4.5% in December."),
              ("Nearly always, stock was missing",
               "Here every dot is a late order, 1,288 in all. In 1,285 cases the warehouse didn't have everything for the "
               "first shipment. The courier isn't to blame: it's the stock that needs fixing.")],
    "report_title": "And this is the report",
    "report_text": "I built it in Power BI: six pages, from the big picture down to a single customer. "
                   "I've marked in yellow where to look.",
    "report_label": "Report pages",
    "zoom": "Enlarge", "close": "Close",
    "report": [("Summary",
                "2015 closes at $54 million, up 8.1% on the year before. Margin stays at 49.9%.",
                "Executive summary page: revenue, margin, monthly trend, categories and territories"),
               ("Products",
                "67 products out of 219 bring in 80% of revenue. The other 152 share the rest.",
                "Products page: top 15 by revenue and the Pareto curve"),
               ("Customers",
                "The top ten customers are only 2.6% of revenue: if one leaves, the numbers hold.",
                "Customers page: revenue and margin of each customer, top ten and buying groups"),
               ("Salespeople",
                "All ten are growing, but some by 1% and some by 18%.",
                "Salespeople page: revenue and change on the previous year"),
               ("Deliveries",
                "When an order is late, it's often very late: 608 of the 1,288 delays are longer than a week.",
                "Orders and deliveries page: punctuality by month, days late and territories"),
               ("Customer detail",
                "Right-click a customer and their page opens. The biggest one buys 68.5% more than last year, "
                "yet one order in nine reaches them late. Worth a call.",
                "Customer detail page: revenue, margin, categories and products bought")],
    "check_title": "I check the numbers twice",
    "check_text": ["Once with the report's model, once with a separate query on the database. If the two results differ, "
                   "there's a mistake to find. There are 46 comparisons and they all match.",
                   "Underneath there's a data warehouse in SQL Server, which only picks up what's new at each load, and an "
                   "Analysis Services model with 79 DAX measures and access by territory."],
    "check_head": ("Five of the 46 comparisons", "Result", "Model", "Database"),
    "checks": [("Revenue in 2015", "53,991,490.45"), ("Growth on 2014", "8.14%"), ("On-time deliveries in 2015", "94.18%"),
               ("Delays caused by missing stock", "1,285"), ("What the Southwest manager sees", "23,924,720.30")],
    "code": "See the code on GitHub",
    "do_title": "What I do",
    "do": [("Power BI reports",
            "Tell me which decisions you need to make and I build the report around them. If you already have one that's slow "
            "or hard to read, I fix it."),
           ("Excel and Power Pivot",
            "I put a data model inside the file you already use, with the measures in DAX. One click refreshes it, and there "
            "are no more formulas to copy from sheet to sheet."),
           ("SQL databases",
            "I bring what's now spread across business software, Excel and other files into one database, with checks that "
            "warn you when a number doesn't add up."),
           ("Automation and AI",
            "Copying, pasting and renaming files every week is a job for a script: I write it in Python or PowerShell. "
            "If AI helps, I connect it to your data with an MCP server.")],
    "me_title": "About me",
    "me": ["I work full time as a data analyst and follow each request from start to finish: I analyse the data on SQL Server "
           "and Oracle, build the model in Tabular or Power Pivot, write the DAX measures and deliver the report. "
           "The clients are international, so I work in Italian and English.",
           "I also work with AI. I build MCP servers and plugins that connect it to databases and work tools, to automate "
           "things people do by hand today. I've taught at my company's academy too, explaining to colleagues how these "
           "models work and what MCP is.",
           "I started on the web, with a full stack developer course at the Accademia delle Professioni in Padua (2023-2024). "
           "Then came ITS Mario Volpato, AI and Data Specialist, finished in 2026 with 97/100 and a thesis on MCP servers. "
           "I joined my company as an intern in 2025 and was hired while still studying."],
    "tools_title": "What I work with",
    "tools": [("Reports", ["Power BI", "Advanced DAX", "Tabular cubes"]),
              ("Excel", ["Advanced Excel", "Power Pivot", "Data models"]),
              ("Data", ["SQL Server", "Oracle", "Dimensional models"]),
              ("AI", ["Claude", "MCP servers", "Plugins and skills", "Machine learning basics"]),
              ("Automation", ["Python", "PowerShell"]),
              ("Web", ["HTML, CSS, JavaScript", "PHP with Laravel"]),
              ("Teamwork", ["Azure DevOps", "Wrike", "Ticketing"]),
              ("Languages", ["Italian, native", "English B2 reading and listening, B1 writing and speaking"])],
    "arrows": ("Back", "Next"),
    "end_title": "Email me",
    "end_text": "For a project, a job offer or a question. A couple of lines is enough.",
    "copy": "Copy address", "copied": "Copied",
    "note": "The project uses WideWorldImporters, Microsoft's sample database: it is a demonstration, not client work.",
},
}

# Dove guardare in ogni pagina del report: zone (sinistra, alto, destra, basso) sull'immagine larga e su quella del telefono
CARD = [(.02 + .1968 * i, .172, .195 + .1968 * i, .238) for i in range(5)]                  # il numero in una riga di cinque schede
QUARTER = [(.02 + .246 * i, .172, .235 + .246 * i, .238) for i in range(4)]                 # e in una di quattro
HALF = [(.03, .16, .47, .25), (.53, .16, .97, .25)]                                         # le due schede sul telefono
LOOK = [([CARD[0], CARD[2]], HALF), ([QUARTER[3]], HALF[:1]), ([QUARTER[2]], HALF[:1]),
        ([(.94, .183, .988, .212), (.654, .474, .70, .502)], [(.825, .185, .96, .225), (.448, .868, .56, .908)]),
        ([(.88, .365, .94, .402)], [(.70, .472, .80, .512)]), ([QUARTER[3]], [(.53, .245, .97, .32)])]


def marks(source, zones, kind):
    """Evidenziatore sui numeri citati nel testo: in ogni zona cerca la scritta e ci passa sopra."""
    image = Image.open(source).convert("L")
    width, height = image.size
    out = ""
    for left, top, right, bottom in zones:
        x, y = round(left * width), round(top * height)
        zone = image.crop((x, y, round(right * width), round(bottom * height)))
        paper = zone.getpixel((0, 0))
        box = zone.point(lambda v: 255 if abs(v - paper) > 60 else 0).getbbox()
        assert box and box[0] and box[1] and box[2] < zone.width and box[3] < zone.height, f"zona da rivedere in {source.name}: {box}"
        side, over = (box[3] - box[1]) * .35, (box[3] - box[1]) * .28
        place = zip("xywh", ((x + box[0] - side) / width, (y + box[1] - over) / height,
                             (box[2] - box[0] + 2 * side) / width, (box[3] - box[1] + 2 * over) / height))
        out += f'<i class="mark {kind}" style="{";".join(f"--{k}:{v:.2%}" for k, v in place)}"></i>'
    return out


def gallery(t, label, shots, pages, zones, prefix=""):
    """Pagine di un report: linguette sul computer, da sfogliare con il dito sul telefono."""
    tabs = panels = ""
    for i, (shot, (name, finding, alt), (wide, tall)) in enumerate(zip(shots, pages, zones)):
        tab, panel = f"tab-{prefix}{i}", f"page-{prefix}{i}"
        tabs += (f'<button role="tab" id="{tab}" aria-controls="{panel}" aria-selected="{"false" if i else "true"}"'
                 f'{" tabindex=-1" if i else ""}>{name}</button>')
        panels += (
            f'<div class="panel{"" if i else " on"}" role="tabpanel" id="{panel}" aria-labelledby="{tab}"><h3>{name}</h3><p class="finding">{finding}</p>'
            f'<a class="shot" href="img/{shot}.webp"><picture>'
            f'<source media="{PORTRAIT}" srcset="img/{shot}-{t["phone"]}.webp" width="1200" height="1320">'
            f'<img src="img/{shot}.webp" width="2560" height="1440" loading="lazy" decoding="async" alt="{escape(alt)}"></picture>'
            f'{marks(SHOTS / t["path"] / f"{shot}.png", wide, "wide")}{marks(PHONE / t["path"] / f"{shot}.png", tall, "tall")}'
            f'<span>{t["zoom"]}</span></a></div>')
    return (f'<div class="gallery"><div class="tabs" role="tablist" aria-label="{label}">{tabs}</div>'
            f'<div class="panels">{panels}</div></div>')


def checks(t):
    caption, what, model, database = t["check_head"]
    rows = "".join(f'<tr role="row"><th role="rowheader" scope="row">{name}</th><td role="cell">{value}</td>'
                   f'<td role="cell" class="same"><i>=</i></td><td role="cell">{value}</td></tr>' for name, value in t["checks"])
    return (f'<table class="checks" role="table"><caption>{caption}</caption><thead role="rowgroup"><tr role="row">'
            f'<th role="columnheader" scope="col">{what}</th><th role="columnheader" scope="col">{model}</th><td role="cell"></td>'
            f'<th role="columnheader" scope="col">{database}</th></tr></thead><tbody role="rowgroup">{rows}</tbody></table>')


def drawing(points, width, height, sun=(), extra="", name="", seed=9):
    """Disegno a punti: sparsi all'inizio, ognuno va al suo posto quando il disegno entra nello schermo."""
    draw = random.Random(seed)
    dots = "".join(f'<circle class="dot{" sun" if i in sun else ""}" r="5.6" style="--a:{draw.uniform(0, width):.0f}px;'
                   f'--b:{draw.uniform(0, height):.0f}px;--c:{x:.0f}px;--d:{y:.0f}px;--i:{i}"/>' for i, (x, y) in enumerate(points))
    return f'<svg class="dots {name}" viewBox="-8 -8 {width + 16} {height + 16}" aria-hidden="true">{dots}{extra}</svg>'


def job_drawings():
    """I disegni delle quattro card: barre, tabelle collegate, archivio, lavoro che gira da solo. In giallo dove guardare."""
    step, width, height = 18, 180, 126
    grid = lambda cells: [(c * step, r * step) for c, r in cells]
    bars = [(b * 3 + c, 7 - r) for b, h in enumerate([3, 5, 4, 8]) for r in range(h) for c in (0, 1)]
    side = [(c, r) for c in (0, 1, 9, 10) for r in (0, 1, 2, 5, 6, 7)]
    fact = [(c, r) for c in (4, 5, 6) for r in range(8)]
    links = [(c, r) for r in (1, 6) for c in (2, 3, 7, 8)]
    turn = lambda angle: (math.cos(angle), math.sin(angle))
    front = [(81 * x, 18 * math.sqrt(1 - x * x)) for x in (.985, .86, .66, .44, .22, 0, -.22, -.44, -.66, -.86, -.985)]     # a distanze uguali
    drum = [(90 + x, 20 + y) for x, y in front] + [(90 + x, 20 - y) for x, y in front[1:-1]]
    for top in (56, 92):
        drum += [(90 + x, top + y) for x, y in front]
    ring = [(63 + 57 * x, 63 + 57 * y) for x, y in (turn(math.tau * (k - 5) / 20) for k in range(20))]
    return [drawing(grid(bars), width, height, sun=range(len(bars) - 16, len(bars)), seed=4),
            drawing(grid(side + fact + links), width, height, sun=range(len(side + fact), len(side + fact + links)), seed=6),
            drawing(drum, width, height, sun=[len(drum) - 17], seed=2),
            drawing(ring, width, height, extra='<circle class="runner sun" cx="63" cy="6" r="11"/>', seed=5)]


def rail(kind, label, inner):
    """Card da scorrere di lato: con il dito, trascinando con il mouse, con le frecce."""
    return f'<div class="rail {kind}" role="group" aria-label="{label}" tabindex="0">{inner}</div>'


def arrows(t):
    chevron = "".join(f'<circle cx="{x}" cy="{y}" r="2.1"/>' for x, y in ((9, 4), (13, 8), (17, 12), (13, 16), (9, 20)))
    return '<div class="arrows" hidden>' + "".join(
        f'<button type="button" aria-label="{name}"><svg viewBox="0 0 24 24" aria-hidden="true">{chevron}</svg></button>' for name in t["arrows"]) + "</div>"


def bubble():
    """Fumetto dei contatti: i punti si mettono in fila nel contorno, i tre al centro aspettano una risposta."""
    outline = ([(x, 0) for x in range(1, 14)] + [(14, y) for y in range(1, 9)] + [(x, 9) for x in range(13, 5, -1)]
               + [(5, 10), (4, 11), (3, 12), (3, 11), (3, 10)] + [(x, 9) for x in range(3, 0, -1)] + [(0, y) for y in range(8, 0, -1)])
    waiting = "".join(f'<circle class="wait" cx="{x * 16}" cy="72" r="10.5" style="--i:{i}"/>' for i, x in enumerate([4, 7, 10]))
    return drawing([(x * 16, y * 16) for x, y in outline], 224, 192, extra=waiting, name="bubble")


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
    jobs = "".join(f'<li class="card" style="--n:{i}">{art}<div><h3>{h}</h3><p>{d}</p></div></li>'
                   for i, (art, (h, d)) in enumerate(zip(job_drawings(), t["do"])))
    tools = "".join(f'<div class="card" style="--n:{i}"><dt>{h}</dt>{"".join(f"<dd>{name}</dd>" for name in names)}</div>'
                    for i, (h, names) in enumerate(t["tools"]))
    paragraphs = lambda texts: "".join(f"<p>{p}</p>" for p in texts)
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
<section class="project" id="{project}">
<div class="wrap">
<h2>{t["report_title"]}</h2>
<p class="lead">{t["report_text"]}</p>
{gallery(t, t["report_label"], t["shots"], t["report"], LOOK)}
<div class="twice">
<div><h2>{t["check_title"]}</h2>{paragraphs(t["check_text"])}<a class="plain" href="{REPO}">{t["code"]}</a></div>
{checks(t)}
</div>
</div>
</section>
<section class="work" id="{services}">
<div class="wrap head"><h2>{t["do_title"]}</h2>{arrows(t)}</div>
{rail("jobs", t["do_title"], f"<ul>{jobs}</ul>")}
</section>
<section class="me" id="{about}">
<div class="wrap who"><img src="{root}assets/diego.webp" width="840" height="941" loading="lazy" alt="Diego Vianello">
<div><h2>{t["me_title"]}</h2>{paragraphs(t["me"])}</div></div>
<div class="tools">
<div class="wrap head"><h3>{t["tools_title"]}</h3>{arrows(t)}</div>
{rail("names", t["tools_title"], f"<dl>{tools}</dl>")}
</div>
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
