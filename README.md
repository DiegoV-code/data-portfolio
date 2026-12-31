# Portfolio dati: dal database al report, fino all'AI

[![data-warehouse](https://github.com/DiegoV-code/data-portfolio/actions/workflows/data-warehouse.yml/badge.svg)](https://github.com/DiegoV-code/data-portfolio/actions/workflows/data-warehouse.yml)

Quattro progetti collegati sullo stesso caso, due finiti e due in programma: le vendite di **WideWorldImporters**,
il database di esempio di Microsoft per un grossista. Ogni progetto usa quello che ha costruito il precedente.

**Il sito che li racconta:** [in italiano](https://diegov-code.github.io/data-portfolio/) e
[in inglese](https://diegov-code.github.io/data-portfolio/en/).

> **In English.** Two finished projects on Microsoft's WideWorldImporters sample database: a SQL Server data warehouse
> (star schema, SCD type 2, incremental ETL, tests running in CI) and an Analysis Services Tabular model with a Power BI
> report (79 DAX measures, dynamic row-level security, 46 checks of DAX against SQL). The report also comes
> [in English](02-tabular-powerbi/img/en/); the documentation is in Italian. The
> [website](https://diegov-code.github.io/data-portfolio/en/) tells the whole story in English.

```mermaid
flowchart LR
    SRC[("WideWorldImporters<br/>database transazionale")] -->|ETL incrementale| DWH[("WWI_DWH<br/>data warehouse a stella")]
    DWH -->|viste rpt| TAB["Modello Tabular<br/>misure DAX, sicurezza"]
    TAB --> PBI["Report Power BI"]
    DWH -.-> N8N["Automazioni n8n<br/>(in programma)"]
    TAB -.-> AI["Server MCP, skill, plugin<br/>(in programma)"]
```

| # | Progetto | Cosa mostra | Stato |
|---|---|---|---|
| 1 | [Data warehouse](01-data-warehouse/) | Modellazione a stella, SCD 2, ETL incrementale, controlli di qualità, prove automatiche in CI, documentazione generata | completato |
| 2 | [Tabular e Power BI](02-tabular-powerbi/) | 79 misure DAX, gruppo di calcolo, sicurezza dinamica, verifiche DAX contro SQL, report in PBIP in italiano e in inglese | completato |
| 3 | [Automazioni n8n](03-automazioni-n8n/) | KPI via mail, avvisi scorte, import ordini da Excel | in programma |
| 4 | [AI](04-ai-mcp/) | Server MCP in Python, skill, plugin | in programma |

[![Report Power BI, pagina di sintesi](02-tabular-powerbi/img/1-sintesi.png)](02-tabular-powerbi/)

## Come si verifica quello che c'è scritto

Ogni numero è controllabile con uno script del repository:

| Cosa | Comando |
|---|---|
| Il data warehouse coincide con la sorgente (16 controlli) | `01-data-warehouse/deploy.ps1` |
| L'ETL si comporta bene nei casi difficili (15 prove) | `01-data-warehouse/tests/run_tests.ps1` |
| Le misure DAX coincidono con SQL (46 confronti) | `02-tabular-powerbi/scripts/03_verifica.ps1` |

La prima e la seconda riga girano anche in GitHub Actions, su SQL Server per Linux.

## Il sito

La pagina che presenta questi lavori, in italiano e in inglese, è HTML statico: i sorgenti stanno in [`site/`](site/) e
`python site/build.py` la genera in [`docs/`](docs/).

I dati sono di esempio: non descrivono aziende o persone reali.
