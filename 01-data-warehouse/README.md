# Data warehouse delle vendite su WideWorldImporters

## Analisi funzionale

L'azienda (grossista di articoli da regalo) vuole rispondere a queste domande:

- Quanto fatturiamo e con che margine, per mese, prodotto, cliente e territorio?
- Quali venditori e quali categorie di clienti crescono o calano?
- Quanto passa tra ordine e consegna prevista, e quanto dell'ordinato viene prelevato?

## Modello

| Tabella | Grana | Note |
|---|---|---|
| `dw.DT_Date` | un giorno | chiave `yyyymmdd` |
| `dw.DT_Customer` | una versione di un cliente | storicizzata (SCD tipo 2) su categoria, gruppo d'acquisto e città |
| `dw.DT_Product` | un articolo | sovrascritta (SCD tipo 1) |
| `dw.DT_Salesperson` | un venditore | SCD tipo 1 |
| `dw.FT_Sales` | una riga di fattura | importi, imposta, margine |
| `dw.FT_Orders` | una riga d'ordine | quantità ordinata e prelevata |

La riga `-1` di ogni dimensione raccoglie i valori non trovati.

## ETL incrementale

`etl.Watermark` conserva, per ogni fatto, l'ultimo `LastEditedWhen` caricato.
`etl.usp_Load_All` legge solo le righe modificate dopo quel valore, aggiorna quelle esistenti,
inserisce le nuove e sposta il watermark nella stessa transazione.
Le dimensioni sono piccole: lo staging le rilegge per intero.

Limite noto: le righe cancellate nella sorgente non vengono rimosse dal data warehouse.

## Come si esegue

> Collaudato su SQL Server 2025 Standard Developer: 228.265 righe di vendita e 231.412 righe d'ordine,
> quadratura con la sorgente a differenza zero. Una seconda esecuzione non ricarica righe.

1. Ripristinare `WideWorldImporters-Full.bak` (`sql/00_restore.sql`, da adattare nei percorsi).
2. Eseguire in ordine gli script da `01` a `05`.
3. `EXEC etl.usp_Load_All;`
4. Controllare con `sql/06_checks.sql`.
