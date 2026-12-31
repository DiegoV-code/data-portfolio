# Analisi funzionale

## Contesto

Wide World Importers è il grossista di articoli da regalo del database di esempio Microsoft: vende a rivenditori negli Stati Uniti. I dati coprono gennaio 2013 - maggio 2016; gli importi sono in dollari.

## Chi usa i dati e per cosa

| Destinatario | Domande |
|---|---|
| Direzione commerciale | Quanto fatturiamo e con che margine? Come va rispetto all'anno prima, per territorio e categoria? |
| Responsabili di territorio | Le stesse domande, limitate al proprio territorio |
| Vendite | Quali venditori, clienti e prodotti contano di più? Quanto è concentrato il fatturato? |
| Logistica | Consegniamo nei tempi promessi? Quanto resta inevaso o finisce in backorder? |

## Processi e dimensioni

| Processo | Tabella | Grana | Date | Cliente | Prodotto | Venditore |
|---|---|---|---|:-:|:-:|:-:|
| Vendite | `dw.FT_Sales` | riga di fattura | fattura | ✓ | ✓ | ✓ |
| Ordini e consegne | `dw.FT_Orders` | riga d'ordine | ordine, consegna prevista, prelievo, fattura, consegna | ✓ | ✓ | ✓ |

## Glossario dei KPI

### Vendite

| KPI | Definizione | Calcolo |
|---|---|---|
| Fatturato netto | Venduto senza imposta | Σ (TotalAmount − TaxAmount) |
| Imposta | Imposta sulle vendite | Σ TaxAmount |
| Fatturato lordo | Venduto con imposta | Σ TotalAmount |
| Margine | Margine di riga calcolato dalla sorgente | Σ Profit |
| Costo del venduto | | Fatturato netto − Margine |
| Margine % | | Margine / Fatturato netto |
| Quantità venduta | Pezzi fatturati | Σ Quantity |
| Numero fatture | | InvoiceID distinti |
| Valore medio fattura | | Fatturato netto / Numero fatture |
| Clienti attivi | Clienti con almeno una fattura nel periodo | CustomerID distinti |

### Ordini e consegne

| KPI | Definizione | Calcolo |
|---|---|---|
| Numero ordini | | OrderID distinti |
| % quantità evasa | Quanto dell'ordinato è stato prelevato | Σ PickedQuantity / Σ Quantity |
| Righe non evase | Righe d'ordine senza alcun prelievo | righe con PickedQuantity = 0 |
| % ordini con backorder | Ordini non evasi per intero: il residuo è passato a un nuovo ordine | ordini con backorder / ordini |
| % ritardi da backorder | Ordini in ritardo che sono il residuo di un backorder | residui consegnati in ritardo / ordini in ritardo |
| Puntualità consegne | Ordini consegnati entro la data prevista, sui consegnati | ordini puntuali / ordini consegnati |
| Giorni medi di consegna | Dall'ordine alla consegna confermata | media per ordine di DaysToDelivery |

## Regole

- **Storia del cliente.** Categoria, gruppo d'acquisto, città e territorio si storicizzano (SCD 2): una vendita resta attribuita al cliente com'era in quel momento. La ragione sociale invece si sovrascrive.
- **Territorio.** È quello della città di consegna del cliente.
- **Ritardi di consegna.** Il residuo di un backorder conserva la data di consegna prevista dell'ordine di partenza. Quasi tutti gli ordini in ritardo sono residui (4.455 su 4.470): la causa è la merce mancante al primo ordine, non la spedizione.
- **Categoria prodotto.** La sorgente assegna un articolo a più gruppi: vale il più specifico, cioè quello con meno articoli.
- **Consegna.** Fa fede la consegna confermata in fattura. Gli ordini non ancora consegnati non contano né come puntuali né come in ritardo.
- **Non trovato.** Un fatto senza cliente, prodotto o venditore finisce sulla riga `-1` e i controlli di qualità lo segnalano: non si perde.
