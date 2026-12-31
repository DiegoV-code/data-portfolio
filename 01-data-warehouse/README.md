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

```mermaid
erDiagram
    DT_Date ||--o{ FT_Sales : DateKey
    DT_Customer ||--o{ FT_Sales : CustomerKey
    DT_Product ||--o{ FT_Sales : ProductKey
    DT_Salesperson ||--o{ FT_Sales : SalespersonKey
    DT_Date ||--o{ FT_Orders : "OrderDateKey, ExpectedDeliveryDateKey"
    DT_Customer ||--o{ FT_Orders : CustomerKey
    DT_Product ||--o{ FT_Orders : ProductKey
    DT_Salesperson ||--o{ FT_Orders : SalespersonKey
```

## ETL incrementale

`etl.Watermark` conserva, per ogni fatto, l'ultimo `LastEditedWhen` caricato.
`etl.usp_Load_All` legge solo le righe modificate dopo quel valore, aggiorna quelle esistenti,
inserisce le nuove e sposta il watermark nella stessa transazione.
Le dimensioni sono piccole: lo staging le rilegge per intero.

Limiti noti: le righe cancellate nella sorgente non vengono rimosse dal data warehouse;
l'incrementale si basa su `LastEditedWhen`, che chi modifica la sorgente deve aggiornare.
Il calendario arriva al 2030.

## Come si esegue

> Collaudato su SQL Server 2025 Standard Developer: 228.265 righe di vendita e 231.412 righe d'ordine,
> quadratura con la sorgente a differenza zero. Una seconda esecuzione non ricarica righe.

1. Ripristinare `WideWorldImporters-Full.bak` (`sql/00_restore.sql`, da adattare nei percorsi).
2. Eseguire in ordine gli script da `01` a `05` (con `sqlcmd` usare `-I`).
3. `EXEC etl.usp_Load_All;`
4. Controllare con `sql/06_checks.sql`: ogni differenza deve essere 0.

## Prove

`sql/07_test.sql` modifica la sorgente e verifica il risultato (va eseguito su una copia locale, poi si ripristina il backup):

| # | Prova | Esito |
|---|---|---|
| 1 | Cambio di categoria: nuova versione del cliente, la vecchia chiusa a ieri | superata |
| 2 | Secondo cambio nello stesso giorno: nessuna terza versione | superata |
| 3 | Cambio del nome: sovrascritto su tutte le versioni | superata |
| 4 | Nuova fattura sulla versione corrente, vendite passate invariate | superata |
| 5 | Modifica di una riga: ricaricata solo quella | superata |
| 6 | Modifica della testata: ricaricate le righe della fattura | superata |
| 7 | Nessuna modifica: zero righe | superata |
| 8 | Errore durante il caricamento: dati e watermark invariati | superata |
