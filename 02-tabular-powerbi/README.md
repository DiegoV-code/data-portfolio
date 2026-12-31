# Tabular e Power BI

Modello Analysis Services Tabular sulle viste `rpt` del [data warehouse](../01-data-warehouse/),
con un report Power BI in connessione dinamica.

## Il modello

| Tabella | Contenuto |
|---|---|
| `Vendite` | una riga per riga di fattura |
| `Ordini` | una riga per riga d'ordine |
| `Data` | calendario, con gerarchia anno, trimestre, mese |
| `Cliente` | clienti con storico, gerarchia territorio, stato, città |
| `Prodotto`, `Venditore` | anagrafiche |

- `Ordini` ha due relazioni con il calendario: data ordine (attiva) e consegna prevista (usata con `USERELATIONSHIP`).
- Il modello è tutto in [`model/model.bim`](model/model.bim), le chiavi tecniche sono nascoste.
- Ruolo di esempio `Territorio Southwest`: sicurezza a livello di riga sui clienti.

## Misure DAX

| Gruppo | Misure |
|---|---|
| Vendite | fatturato netto e lordo, imposta, margine, margine %, quantità, fatture, valore medio |
| Tempo | da inizio anno, anno precedente, variazione % |
| Analisi | clienti attivi, quota sul totale, classifica prodotto |
| Ordini | ordinato, prelevato, % prelevata, numero ordini, giorni alla consegna prevista, quantità per data di consegna |

Il confronto con l'anno precedente si ferma all'ultima data venduta, per non paragonare
un anno parziale con uno intero, ed è vuoto se sono selezionati più anni.

## Il report

Progetto in formato PBIP: [`report/WWI_Vendite.pbip`](report/WWI_Vendite.pbip).
Cinque pagine, filtri anno e territorio condivisi, drill-through sul cliente.

![Sintesi](img/1-sintesi.png)
![Prodotti e clienti](img/2-prodotti-clienti.png)
![Venditori](img/3-venditori.png)
![Ordini](img/4-ordini.png)

## Come si esegue

Serve SQL Server con Analysis Services in modalità Tabular, SSMS 22 (per le librerie usate dagli script)
e Power BI Desktop.

```powershell
sqlcmd -S localhost -E -C -i scripts/01_permessi.sql   # lettura delle viste per Analysis Services
./scripts/02_pubblica.ps1                              # crea ed elabora il modello WWI_Vendite
./scripts/03_verifica.ps1                              # confronta le misure DAX con SQL
```

Poi aprire `report/WWI_Vendite.pbip`.

## Verifiche

`03_verifica.ps1` esegue 16 confronti tra DAX e SQL (totali, filtri per anno e territorio,
confronti temporali, ordini, ruolo di sicurezza): tutti superati.
