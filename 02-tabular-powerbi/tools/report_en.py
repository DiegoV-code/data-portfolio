"""Versione inglese del report: legge WWI_Vendite.Report e scrive WWI_Sales.Report, con lo stesso modello.

Grafici, posizioni e numeri restano quelli del report italiano: cambiano solo le parole. Le etichette calcolate,
come "▲ 8,1% sull'anno precedente", diventano misure del report ricavate da quelle del modello. Un testo senza
traduzione ferma lo script, che lo indica: così le due versioni non si allontanano.

    python tools/report_en.py
"""
import json
import re
import shutil
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
MODEL = HERE / "model" / "model.bim"

PAGES = {"sintesi": "summary", "prodotti": "products", "clienti": "customers", "venditori": "salespeople",
         "consegne": "deliveries", "dettaglio": "customer_detail"}

# Valori in italiano che arrivano dai dati: nel modello hanno accanto una colonna "(EN)"
COLUMNS = {"Mese breve", "Gruppo d'acquisto", "Fascia di ritardo"}

# Misure di testo del modello, che nel report inglese diventano misure del report
LABELS = {
    "Aggiornato al": "Data as of",
    "Cliente selezionato": "Selected customer",
    "Etichetta fatturato": "Revenue label",
    "Etichetta margine": "Margin label",
    "Etichetta margine %": "Margin % label",
    "Etichetta valore medio": "Average invoice label",
    "Etichetta clienti": "Customers label",
    "Etichetta ordini": "Orders label",
    "Etichetta puntualità": "On-time label",
    "Etichetta evasione": "Fulfilment label",
    "Etichetta backorder": "Backorder label",
    "Nota ritardi": "Late orders note",
}
DAX = {
    '"Dati aggiornati al "': '"Data as of "',
    '"dd/MM/yyyy"': '"d mmmm yyyy", "en-US"',
    '"Scegli un cliente dalla pagina Clienti"': '"Pick a customer on the Customers page"',
    '"Scegli un anno per il confronto"': '"Pick a year to compare"',
    '" sull\'anno precedente"': '" vs previous year"',
    '"Nessun ordine in ritardo nel periodo"': '"No late orders in the period"',
    '" sono residui di un backorder"': '" come from a backorder"',
    '"0.0%"': '"0.0%", "en-US"',
    '"0.0"': '"0.0", "en-US"',
}

TEXTS = {
    # pagine e comandi
    "Sintesi": "Summary",
    "Sintesi direzionale": "Executive summary",
    "Prodotti": "Products",
    "Clienti": "Customers",
    "Venditori": "Salespeople",
    "Consegne": "Deliveries",
    "Ordini e consegne": "Orders and deliveries",
    "Dettaglio cliente": "Customer detail",
    "Navigazione tra le pagine": "Page navigation",
    "Torna alla pagina precedente": "Back to the previous page",
    "Data di aggiornamento dei dati": "Date of the latest data",
    "Filtro Anno": "Year filter",
    "Filtro Territorio": "Territory filter",
    # campi
    "Anno": "Year",
    "Mese breve": "Month",
    "Territorio": "Territory",
    "Territori": "Territories",
    "Cliente": "Customer",
    "Categoria cliente": "Customer category",
    "Gruppo d'acquisto": "Buying group",
    "Gruppi d'acquisto": "Buying groups",
    "Prodotto": "Product",
    "Categoria prodotto": "Product category",
    "Classe ABC": "ABC class",
    "ABC": "ABC",
    "Venditore": "Salesperson",
    "Fascia di ritardo": "Days late",
    # misure
    "Fatturato": "Revenue",
    "Fatturato netto": "Net revenue",
    "Fatturato anno precedente": "Previous year revenue",
    "Margine": "Margin",
    "Margine %": "Margin %",
    "Valore medio": "Average value",
    "Valore medio fattura": "Average invoice value",
    "Clienti attivi": "Active customers",
    "Cliente selezionato": "Selected customer",
    "Aggiornato al": "Data as of",
    "Periodo scelto": "Selected period",
    "Anno precedente": "Previous year",
    "Var. %": "% change",
    "Var. % anno prec.": "% vs prev. year",
    "Var. punti": "Change (pp)",
    "Variazione %": "% change",
    "Variazione % anno precedente": "% change on the previous year",
    "Variazione % sull'anno precedente": "% change on the previous year",
    "Variazione puntualità (punti)": "On-time change (points)",
    "Quota": "Share",
    "Quota sul totale": "Share of total",
    "Quota cumulata": "Cumulative share",
    "Quota cumulata prodotti": "Cumulative share",
    "Quota primi 10 clienti": "Share of the top 10 customers",
    "Pezzi": "Units",
    "Pezzi venduti": "Units sold",
    "Quantità venduta": "Units sold",
    "Fatture": "Invoices",
    "Numero fatture": "Invoices",
    "Per cliente": "Per customer",
    "Fatturato per cliente": "Revenue per customer",
    "Ordini": "Orders",
    "Numero ordini": "Orders",
    "Puntuali": "On time",
    "Puntualità": "On time",
    "Puntualità consegne": "On-time deliveries",
    "Puntualità anno precedente": "On-time deliveries, previous year",
    "Consegne puntuali": "On-time deliveries",
    "Quantità evasa": "Quantity fulfilled",
    "% quantità evasa": "Quantity fulfilled",
    "Righe non evase": "Unfulfilled lines",
    "Con backorder": "With backorders",
    "% ordini con backorder": "Orders with backorders",
    "Ordini con backorder": "Orders with backorders",
    "Giorni medi di consegna": "Average delivery days",
    "Giorni medi di ritardo": "Average days late",
    "Consegna media (gg)": "Avg. delivery (days)",
    "Ritardo medio (gg)": "Avg. delay (days)",
    # titoli e sottotitoli
    "Fatturato netto per mese": "Net revenue by month",
    "Fatturato netto per mese: periodo scelto e anno precedente": "Net revenue by month: selected period and previous year",
    "Fatturato netto per venditore": "Net revenue by salesperson",
    "Fatturato per categoria di prodotto": "Revenue by product category",
    "Fatturato per categoria di cliente": "Revenue by customer category",
    "Fatturato medio per cliente": "Average revenue per customer",
    "Unità fatturate nel periodo": "Units invoiced in the period",
    "Analisi di Pareto": "Pareto analysis",
    "Prodotti che fanno l'80% del fatturato": "Products making up 80% of revenue",
    "Prodotti per l'80% del fatturato": "Products making up 80% of revenue",
    "Clienti che fanno l'80% del fatturato": "Customers making up 80% of revenue",
    "Clienti per l'80% del fatturato": "Customers making up 80% of revenue",
    "Primi 15 prodotti per fatturato": "Top 15 products by revenue",
    "Curva di Pareto: tutti i prodotti dal più venduto": "Pareto curve: all products, best sellers first",
    "Clienti con almeno una fattura": "Customers with at least one invoice",
    "Peso dei primi 10 clienti": "Share of the top 10 customers",
    "Quota sul fatturato del periodo": "Share of revenue in the period",
    "Clienti: fatturato e margine % (un punto per cliente)": "Customers: revenue and margin % (one dot per customer)",
    "Primi 10 clienti (clic destro per il dettaglio)": "Top 10 customers (right-click for details)",
    "Risultati per venditore": "Results by salesperson",
    "Dall'ordine alla consegna": "From order to delivery",
    "Consegne puntuali per mese dell'ordine": "On-time deliveries by order month",
    "Consegne per territorio": "Deliveries by territory",
    "Ordini in ritardo per giorni di ritardo": "Late orders by days late",
    "Prodotti acquistati": "Products bought",
    # fasce di ritardo
    "1-3 giorni": "1-3 days",
    "4-7 giorni": "4-7 days",
    "Oltre 7 giorni": "Over 7 days",
}
UNCHANGED = set()                                           # nomi propri scritti nel report, se ce ne sono


class Translator:
    def __init__(self, texts=TEXTS, pages=PAGES):
        self.texts, self.pages, self.missing, self.used = texts, pages, set(), {}

    def text(self, value):
        if value in self.texts:
            return self.texts[value]
        if value not in UNCHANGED:
            self.missing.add(value)
        return value

    def field(self, name):
        """Nome del campo da usare nel report inglese."""
        return f"{name} (EN)" if name in COLUMNS else LABELS.get(name, name)

    def name(self, value):
        """Nomi interni di pagine e oggetti: sintesi_v01 diventa summary_v01."""
        page, _, rest = value.partition("_v")
        if page in self.pages and (not rest or rest.isdigit()):
            return self.pages[page] + ("_v" + rest if rest else "")
        table, dot, field = value.partition(".")
        return f"{table}.{self.field(field)}" if dot and (field in COLUMNS or field in LABELS) else value

    def literal(self, value, key):
        found = re.fullmatch(r"'(.*)'", value, re.S)
        if not found:
            return value
        plain = found.group(1).replace("''", "'")
        if plain not in self.texts and key not in ("text", "altText"):
            return value                                    # colori, stili e altre parole di Power BI
        return "'" + self.text(plain).replace("'", "''") + "'"

    def convert(self, node, key=""):
        """key è l'ultima proprietà incontrata: dice se un valore è un testo da leggere."""
        if isinstance(node, list):
            return [self.convert(x, key) for x in node]
        if isinstance(node, str):
            return self.name(node)
        if not isinstance(node, dict):
            return node
        if "Property" in node and "Expression" in node:
            name = node["Property"]
            if name in LABELS:
                entity = node["Expression"]["SourceRef"]["Entity"]
                self.used[name] = entity
                return {"Expression": {"SourceRef": {"Schema": "extension", "Entity": entity}}, "Property": LABELS[name]}
            return {**node, "Property": self.field(name)}
        if set(node) == {"Literal"}:
            return {"Literal": {"Value": self.literal(node["Literal"]["Value"], key)}}
        out = {}
        for k, v in node.items():
            if k in ("displayName", "value") and isinstance(v, str):
                out[k] = self.text(v)
            elif k == "nativeQueryRef":
                out[k] = self.field(v)
            else:
                out[k] = self.convert(v, k if k not in ("expr", "Value") else key)
        if "queryRef" in node and "displayName" not in node:   # senza un nome scelto Power BI mostra quello del modello
            out["displayName"] = self.text(node["nativeQueryRef"])
        return out


def measures(used):
    """Le misure di testo in inglese, scritte partendo dalle formule del modello."""
    model = json.loads(MODEL.read_text(encoding="utf-8"))["model"]
    entities = {}
    for table in model["tables"]:
        for m in table.get("measures", []):
            if m["name"] not in used:
                continue
            dax = m["expression"] if isinstance(m["expression"], str) else "\n".join(m["expression"])
            for italian, english in DAX.items():
                dax = dax.replace(italian, english)
            references = [{"entity": t["name"], "name": x["name"]} for t in model["tables"] for x in t.get("measures", [])
                          if f"[{x['name']}]" in dax]
            entities.setdefault(table["name"], []).append({
                "name": LABELS[m["name"]], "dataType": "Text", "expression": dax, "hidden": True,
                **({"references": {"measures": references}} if references else {}),
            })
    return {
        "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/reportExtension/1.0.0/schema.json",
        "name": "extension",
        "entities": [{"name": name, "measures": found} for name, found in entities.items()],
    }


def build(source, target, texts=TEXTS, pages=PAGES):
    """Converte il report nella cartella source e scrive target e il file .pbip che lo apre."""
    t, files = Translator(texts, pages), {}
    for path in sorted((source / "definition").rglob("*.json")):
        relative = path.relative_to(source / "definition")
        place = Path(*(t.name(part) for part in relative.parts))
        files[place] = t.convert(json.loads(path.read_text(encoding="utf-8")))
    if t.missing:
        raise SystemExit("Testi senza traduzione in tools/report_en.py:\n  " + "\n  ".join(sorted(t.missing)))
    files[Path("reportExtensions.json")] = measures(t.used)

    shutil.copytree(source / "StaticResources", target / "StaticResources", dirs_exist_ok=True)
    shutil.copyfile(source / "definition.pbir", target / "definition.pbir")
    for place, content in files.items():
        path = target / "definition" / place
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(content, ensure_ascii=False, indent=2), encoding="utf-8", newline="\n")
    name = target.name.removesuffix(".Report")
    platform = json.loads((source / ".platform").read_text(encoding="utf-8"))
    platform["metadata"]["displayName"] = name
    platform["config"]["logicalId"] = str(uuid.uuid5(uuid.UUID(platform["config"]["logicalId"]), name))
    (target / ".platform").write_text(json.dumps(platform, indent=2), encoding="utf-8", newline="\n")
    project = json.loads(source.with_name(source.name.replace(".Report", ".pbip")).read_text(encoding="utf-8"))
    project["artifacts"][0]["report"]["path"] = target.name
    target.with_name(name + ".pbip").write_text(json.dumps(project, indent=2), encoding="utf-8", newline="\n")
    old = [p for p in (target / "definition").rglob("*.json") if p.relative_to(target / "definition") not in files]
    print(f"{target.name}: {len(files)} file, {len(t.used)} etichette in inglese")
    if old:
        print("da togliere, non ci sono più nel report italiano:", *old, sep="\n  ")


if __name__ == "__main__":
    build(HERE / "report" / "WWI_Vendite.Report", HERE / "report" / "WWI_Sales.Report")
