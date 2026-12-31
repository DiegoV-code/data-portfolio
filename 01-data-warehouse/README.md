# Data warehouse delle vendite su WideWorldImporters

[![data-warehouse](https://github.com/DiegoV-code/data-portfolio/actions/workflows/data-warehouse.yml/badge.svg)](https://github.com/DiegoV-code/data-portfolio/actions/workflows/data-warehouse.yml)

Data warehouse a stella in SQL Server, caricato in modo incrementale dal database transazionale, con controlli di qualità contro la sorgente, prove automatiche in CI e documentazione generata dal database.

| | |
|---|---|
| Fatti | 228.265 righe di vendita, 231.412 righe d'ordine (2013-2016) |
| Caricamento completo | circa 7 secondi |
| Incrementale senza novità | circa 1 secondo |
| Controlli di qualità | 16, confrontati con la sorgente |
| Prove di integrazione | 15 scenari |

*Tempi misurati su un PC di sviluppo con SQL Server 2025 Developer.*

## Architettura

```mermaid
flowchart LR
    OLTP[("WideWorldImporters<br/>OLTP")] -->|sinonimi src| STG["stg<br/>estrazione"]
    STG --> DW["dw<br/>DT_ e FT_"]
    DW --> RPT["rpt<br/>viste"]
    RPT --> SSAS["Analysis Services<br/>Tabular"]
    SSAS --> PBI["Power BI"]
    ETL["etl<br/>procedure, watermark,<br/>registro, controlli"] -.-> STG
    ETL -.-> DW
```

## Modello

```mermaid
erDiagram
    DT_Date ||--o{ FT_Sales : "data fattura"
    DT_Date ||--o{ FT_Orders : "ordine, consegna"
    DT_Customer ||--o{ FT_Sales : ""
    DT_Customer ||--o{ FT_Orders : ""
    DT_Product ||--o{ FT_Sales : ""
    DT_Product ||--o{ FT_Orders : ""
    DT_Salesperson ||--o{ FT_Sales : ""
    DT_Salesperson ||--o{ FT_Orders : ""
    DT_Customer {
        int CustomerKey PK
        int CustomerID "chiave di business"
        nvarchar SalesTerritory "SCD 2"
        date ValidFrom
        date ValidTo
    }
    DT_Product {
        int ProductKey PK
        nvarchar CategoryName
        nvarchar Brand
    }
    FT_Sales {
        int InvoiceLineID PK
        int DateKey FK
        int CustomerKey FK
        decimal TotalAmount
        decimal Profit
    }
    FT_Orders {
        int OrderLineID PK
        int OrderDateKey FK
        int DeliveryDateKey FK
        int PickedQuantity
        bit HasBackorder
        bit IsBackorderResidual
    }
```

## Scelte di progetto

| Scelta | Perché |
|---|---|
| SCD 2 sul cliente, SCD 1 su prodotto e venditore | Il territorio di un cliente cambia il significato delle vendite passate; il resto no |
| Incrementale su `LastEditedWhen`, con finestra di 5 minuti | Recupera le transazioni confermate dopo il caricamento precedente |
| Un solo istante limite per tutto il caricamento, preso prima delle dimensioni | Nessun fatto può arrivare prima del suo cliente o prodotto |
| Cancellazioni rilevate per confronto delle chiavi | La sorgente non ha CDC né flag di cancellazione |
| Columnstore sui fatti, chiave primaria nonclustered | Compressione e scansioni veloci; 23 MB per 460.000 righe |
| Sinonimi nello schema `src` | Il nome della sorgente sta in un solo file: le prove usano una copia |
| Viste `rpt` a colonne esplicite | Contratto stabile verso i consumatori, che non leggono le tabelle |
| Registro in `etl.LoadLog`, `TRY/CATCH`, blocco applicativo | Ogni esecuzione è tracciata, un errore annulla il passo, niente caricamenti sovrapposti |

## Come si esegue

Servono SQL Server (provato con 2025 Developer) e `sqlcmd` ODBC. Il backup è quello [ufficiale di Microsoft](https://github.com/Microsoft/sql-server-samples/releases/tag/wide-world-importers-v1.0) (`WideWorldImporters-Full.bak`).

```powershell
./deploy.ps1 -BackupFile C:\percorso\WideWorldImporters-Full.bak   # la prima volta
./deploy.ps1                    # aggiorna gli oggetti e carica le novità
./deploy.ps1 -Rebuild           # ricrea il data warehouse da zero
./deploy.ps1 -CreateAgentJob    # aggiunge il job notturno di SQL Server Agent
./tests/run_tests.ps1           # prove di integrazione
```

Gli script in `sql/` sono rieseguibili e vanno in ordine; `deploy.ps1` passa le variabili `SourceDb`, `DwhDb` e `BackupFile`.

## Qualità e prove

`etl.usp_Check_Quality` confronta con la sorgente righe, importi, imposta, margine, quantità e residui di backorder; verifica dimensioni non trovate, validità delle versioni cliente e continuità del calendario. Lo storico resta in `etl.QualityCheckResult` e uno scarto fa fallire il job.

`tests/run_tests.ps1` ripristina una copia della sorgente, costruisce un data warehouse a parte, esegue il deploy due volte e poi verifica:

0. Caricamento iniziale e controlli di qualità
1. SCD 2: nuova versione, versione precedente chiusa
2. Secondo cambio nello stesso giorno senza una terza versione
3. Attributo di tipo 1 sovrascritto
4. Fattura nuova sulla versione corrente, storico invariato, calendario esteso
5. Categoria prodotto
6. Incrementale: si ricaricano solo le righe modificate
7. Modifica della testata: si ricaricano le sue righe
8. Nessuna modifica: zero righe
9. Modifica confermata in ritardo recuperata dalla finestra
10. Riga cancellata in sorgente rimossa
11. Consegna, puntualità e fattura annullata riportate sull'ordine
12. Residuo di backorder marcato e smarcato anche se le sue righe non cambiano
13. Errore a metà caricamento: dati e watermark invariati, errore registrato
14. I controlli di qualità intercettano un dato mancante

La stessa prova gira in [GitHub Actions](../.github/workflows/data-warehouse.yml) su un SQL Server Linux pulito, a ogni modifica del warehouse.

## Esercizio

```sql
SELECT TOP (20) * FROM etl.LoadLog ORDER BY LoadId DESC;             -- esito e righe di ogni passo
SELECT * FROM etl.QualityCheckResult WHERE Passed = 0;               -- scarti rilevati
```

## Documentazione

- [Analisi funzionale](docs/analisi-funzionale.md): destinatari, processi, glossario dei KPI, regole
- [Dizionario dati](docs/dizionario-dati.md): generato dal database con `tools/export_dictionary.ps1`

## Limiti noti

- Il rilevamento delle modifiche ai fatti si fida di `LastEditedWhen`: un aggiornamento che non lo tocca non viene visto (lo segnalano i controlli di qualità).
- Il confronto delle chiavi per le cancellazioni scorre tutti i fatti: su volumi molto più grandi converrebbe Change Tracking o CDC.
- Un cliente o un prodotto cancellato in sorgente resta in dimensione, perché la storia lo richiede.
- Il job di Agent è stato creato e controllato, non eseguito su pianificazione.
