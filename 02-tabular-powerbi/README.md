# Modello Tabular e report Power BI delle vendite

Modello Analysis Services Tabular sulle viste `rpt` del [data warehouse](../01-data-warehouse/) e report Power BI
in connessione dinamica, salvato come progetto PBIP (testo, quindi leggibile nelle differenze di Git).

![Pagina di sintesi del report: indicatori con il confronto sull'anno precedente, andamento mensile, categorie e territori](img/1-sintesi.png)

| | |
|---|---|
| Dati | 2 tabelle dei fatti, 4 dimensioni, 10 relazioni |
| Misure DAX | 79, in cartelle e con descrizione ([elenco completo](docs/misure-dax.md)) |
| Confronti temporali | un gruppo di calcolo, valido per qualsiasi misura |
| Sicurezza | dinamica per territorio, letta dal data warehouse |
| Verifiche | 46 confronti tra DAX e SQL, tutti superati |
| Best Practice Analyzer | 0 violazioni |

## Il report

| Pagina | Domanda a cui risponde |
|---|---|
| Sintesi | Quanto fatturiamo, con che margine, e come va rispetto all'anno prima? |
| Prodotti | Quali prodotti fanno il fatturato? Curva di Pareto e classi ABC |
| Clienti | Quanto è concentrato il fatturato? Fatturato e margine cliente per cliente |
| Venditori | Chi cresce e chi no? |
| Consegne | Consegniamo in tempo? Da dove vengono i ritardi? |
| Dettaglio cliente | Drill-through dalla pagina Clienti |

Scelte di lettura:

- l'anno scelto è in blu e l'anno precedente in grigio, sempre su un solo asse;
- ogni scheda mostra il confronto con l'anno precedente, con freccia, segno e colore;
- verde e rosso vogliono dire solo «meglio» e «peggio» (per il backorder, un aumento è rosso);
- i filtri anno e territorio valgono su tutte le pagine; senza un anno scelto, le schede lo dicono.

### Prodotti

![Pagina Prodotti: primi 15 prodotti e curva di Pareto con le classi ABC](img/2-prodotti.png)

### Clienti

![Pagina Clienti: fatturato e margine per cliente, primi 10 clienti e gruppi d'acquisto](img/3-clienti.png)

### Venditori

![Pagina Venditori: fatturato e variazione sull'anno precedente per venditore](img/4-venditori.png)

### Consegne

![Pagina Consegne: puntualità per mese, giorni di ritardo e consegne per territorio](img/5-consegne.png)

### Dettaglio cliente

![Pagina di drill-through con i risultati di un singolo cliente](img/6-dettaglio.png)

### In inglese

`report/WWI_Sales.pbip` è lo stesso report in inglese, collegato allo stesso modello.

![Pagina di sintesi del report in inglese, con gli stessi numeri](img/en/1-summary.png)

Non è una copia fatta a mano: `python tools/report_en.py` lo genera da quello italiano. Lo script traduce titoli,
intestazioni e testi alternativi, trasforma in misure del report le etichette calcolate («▲ 8.1% vs previous year»)
e si ferma se trova un testo senza traduzione, così le due versioni restano allineate. Mesi, gruppi d'acquisto e
fasce di ritardo hanno nel modello una colonna in inglese. I separatori dei numeri seguono il formato di Windows di
chi apre il report, unità e totali la lingua di Power BI.

### Cosa dicono i dati (2015)

- Fatturato netto di 54,0 milioni di dollari, +8,1% sul 2014, con un margine del 49,9%.
- Il fatturato dipende poco dai singoli clienti (i primi 10 valgono il 2,6%) e molto da pochi prodotti:
  67 sui 219 venduti fanno l'80%.
- Consegne puntuali al 94,2%. Il 99,8% degli ordini in ritardo è il residuo di un backorder:
  il problema è la merce che manca al primo ordine, non la spedizione.

## Il modello

| Tabella | Contenuto |
|---|---|
| `Vendite` | una riga per riga di fattura |
| `Ordini` | una riga per riga d'ordine, con evasione, puntualità e fascia di ritardo |
| `Calendario` | un giorno per riga, gerarchia anno, trimestre, mese |
| `Cliente` | clienti con storico, gerarchia geografica |
| `Prodotto`, `Venditore` | anagrafiche; sul prodotto la classe ABC |
| `Confronto temporale` | gruppo di calcolo: valore, anno precedente, variazione, da inizio anno, ultimi 12 mesi |

- `Ordini` ha tre relazioni con il calendario: data dell'ordine (attiva), consegna prevista e consegna
  effettiva, usate con `USERELATIONSHIP`.
- Il confronto con l'anno precedente si ferma all'ultima data venduta, per non paragonare un anno parziale
  con uno intero, ed è vuoto se sono selezionati più anni.
- Chiavi e colonne tecniche sono nascoste; il modello è tutto in [`model/model.bim`](model/model.bim).

### Sicurezza

| Ruolo | Cosa vede |
|---|---|
| `Direzione` | tutti i dati |
| `Responsabile di territorio` | solo i territori assegnati al proprio utente Windows |

Le assegnazioni stanno nella tabella `dw.SecurityUserTerritory`: per cambiarle non si tocca il modello.
Gli utenti caricati (`CONTOSO\…`) sono di esempio. Un utente senza assegnazioni non vede nulla.

## Come si esegue

Servono il data warehouse del [progetto 1](../01-data-warehouse/), Analysis Services in modalità Tabular,
SSMS 22 (per le librerie usate dagli script) e Power BI Desktop.

```powershell
./scripts/02_pubblica.ps1   # dà i permessi di lettura, crea il modello WWI_Vendite e lo elabora
./scripts/03_verifica.ps1   # confronta le misure DAX con SQL
./scripts/04_aggiorna.ps1   # ricarica i dati in un'unica transazione
```

Poi aprire `report/WWI_Vendite.pbip`, oppure `report/WWI_Sales.pbip` per la versione inglese.

## Verifiche

`03_verifica.ps1` confronta 46 risultati DAX con le stesse domande scritte in SQL: totali, confronti temporali,
analisi di Pareto, relazioni inattive, ritardi e sicurezza (assegna per prova un territorio all'utente corrente
e poi lo toglie).

Il modello è controllato con [Tabular Editor](https://github.com/TabularEditor/TabularEditor) e le
[regole di buona pratica](https://github.com/microsoft/Analysis-Services/tree/master/BestPracticeRules)
di Microsoft. Le eccezioni volute sono annotate nel modello, accanto all'oggetto.

## Limiti

- Sviluppato su Analysis Services Standard Developer: niente partizioni multiple, quindi l'elaborazione è completa.
  Le prospettive non sono usate: su questa istanza la pubblicazione fallisce con un errore interno.
- Nomi di prodotti, categorie e territori restano in inglese, come nella sorgente.
