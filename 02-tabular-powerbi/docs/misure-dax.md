# Misure DAX

Generato da `tools/document_measures.ps1` a partire da `model/model.bim`. Le misure della cartella *Report* sono nascoste: servono ai visual.

## Gruppo di calcolo: Confronto temporale

| Voce | Descrizione |
|---|---|
| Valore | La misura così com'è |
| Anno precedente | Stesso periodo dell'anno prima, fino all'ultima data venduta |
| Variazione | Differenza sull'anno precedente |
| Variazione % | Crescita sull'anno precedente |
| Da inizio anno | Progressivo dal 1° gennaio |
| Ultimi 12 mesi | Dodici mesi mobili |

## Tabella Vendite

### Vendite

| Misura | Descrizione |
|---|---|
| Fatturato netto | Vendite al netto dell'imposta |
| Imposta totale | Imposta fatturata |
| Fatturato lordo | Vendite imposta inclusa |
| Costo del venduto | Fatturato netto meno margine |
| Margine | Margine delle righe di fattura |
| Margine % | Margine sul fatturato netto |
| Quantità venduta | Pezzi fatturati |
| Numero fatture | Fatture emesse |
| Valore medio fattura | Fatturato netto per fattura |

<details><summary>Formule</summary>

```dax
Fatturato netto = SUM ( Vendite[Netto] )

Imposta totale = SUM ( Vendite[Imposta] )

Fatturato lordo = SUM ( Vendite[Totale] )

Costo del venduto = SUM ( Vendite[Costo] )

Margine = SUM ( Vendite[Utile] )

Margine % = DIVIDE ( [Margine], [Fatturato netto] )

Quantità venduta = SUM ( Vendite[Quantità] )

Numero fatture = DISTINCTCOUNT ( Vendite[Fattura] )

Valore medio fattura = DIVIDE ( [Fatturato netto], [Numero fatture] )
```

</details>

### Clienti

| Misura | Descrizione |
|---|---|
| Clienti attivi | Clienti con almeno una vendita |
| Fatturato per cliente | Fatturato netto medio per cliente attivo |
| Quota primi 10 clienti | Concentrazione: peso dei dieci clienti maggiori |
| Clienti per l'80% del fatturato | Quanti clienti, dal maggiore, servono per fare l'80% del fatturato |

<details><summary>Formule</summary>

```dax
Clienti attivi = CALCULATE ( DISTINCTCOUNT ( Cliente[CodiceCliente] ), Vendite )

Fatturato per cliente = DIVIDE ( [Fatturato netto], [Clienti attivi] )

Quota primi 10 clienti =
    VAR Primi = TOPN ( 10, ALLSELECTED ( Cliente[Cliente] ), [Fatturato netto] )
    RETURN
        DIVIDE (
            CALCULATE ( [Fatturato netto], KEEPFILTERS ( Primi ) ),
            CALCULATE ( [Fatturato netto], ALLSELECTED ( Cliente[Cliente] ) )
        )

Clienti per l'80% del fatturato =
    VAR Valori = ADDCOLUMNS ( ALLSELECTED ( Cliente[Cliente] ), "@v", [Fatturato netto] )
    VAR Soglia = 0.8 * SUMX ( Valori, [@v] )
    VAR Ordinati =
        ADDCOLUMNS ( FILTER ( Valori, NOT ISBLANK ( [@v] ) ), "@prima", VAR v = [@v] RETURN SUMX ( FILTER ( Valori, [@v] > v ), [@v] ) )
    RETURN
        COUNTROWS ( FILTER ( Ordinati, [@prima] < Soglia ) )
```

</details>

### Confronto

| Misura | Descrizione |
|---|---|
| Fatturato anno precedente | Stesso periodo dell'anno prima, fino all'ultima data venduta; vuoto se sono selezionati più anni |
| Variazione anno precedente | Differenza di fatturato sull'anno precedente |
| Variazione % anno precedente | Crescita del fatturato sullo stesso periodo |
| Margine anno precedente | Margine dello stesso periodo |
| Variazione % margine | Crescita del margine |
| Margine % anno precedente | Margine % dello stesso periodo |
| Variazione margine % (punti) | Differenza di margine % in punti percentuali |
| Clienti attivi anno precedente | Clienti attivi dello stesso periodo |
| Variazione % clienti attivi | Crescita dei clienti attivi |
| Valore medio fattura anno precedente | Valore medio dello stesso periodo |
| Variazione % valore medio fattura | Crescita del valore medio |
| Fatturato da inizio anno | Progressivo annuo |
| Fatturato ultimi 12 mesi | Dodici mesi che finiscono all'ultima data venduta del periodo |

<details><summary>Formule</summary>

```dax
Fatturato anno precedente = CALCULATE ( [Fatturato netto], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione anno precedente =
    VAR Attuale = [Fatturato netto]
    VAR Prec = [Fatturato anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), Attuale - Prec )

Variazione % anno precedente =
    VAR Attuale = [Fatturato netto]
    VAR Prec = [Fatturato anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), DIVIDE ( Attuale - Prec, Prec ) )

Margine anno precedente = CALCULATE ( [Margine], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione % margine =
    VAR Attuale = [Margine]
    VAR Prec = [Margine anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), DIVIDE ( Attuale - Prec, Prec ) )

Margine % anno precedente = CALCULATE ( [Margine %], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione margine % (punti) =
    VAR Attuale = [Margine %]
    VAR Prec = [Margine % anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), ( Attuale - Prec ) * 100 )

Clienti attivi anno precedente = CALCULATE ( [Clienti attivi], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione % clienti attivi =
    VAR Attuale = [Clienti attivi]
    VAR Prec = [Clienti attivi anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), DIVIDE ( Attuale - Prec, Prec ) )

Valore medio fattura anno precedente = CALCULATE ( [Valore medio fattura], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione % valore medio fattura =
    VAR Attuale = [Valore medio fattura]
    VAR Prec = [Valore medio fattura anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), DIVIDE ( Attuale - Prec, Prec ) )

Fatturato da inizio anno = CALCULATE ( [Fatturato netto], 'Confronto temporale'[Confronto] = "Da inizio anno" )

Fatturato ultimi 12 mesi = CALCULATE ( [Fatturato netto], 'Confronto temporale'[Confronto] = "Ultimi 12 mesi" )
```

</details>

### Analisi

| Misura | Descrizione |
|---|---|
| Quota sul totale | Peso sul totale selezionato |
| Classifica prodotto | Posizione del prodotto per fatturato |
| Quota cumulata prodotti | Curva di Pareto: peso cumulato dal prodotto più venduto |
| Prodotti per l'80% del fatturato | Quanti prodotti, dal più venduto, servono per fare l'80% del fatturato |

<details><summary>Formule</summary>

```dax
Quota sul totale = DIVIDE ( [Fatturato netto], CALCULATE ( [Fatturato netto], ALLSELECTED () ) )

Classifica prodotto =
    IF (
        HASONEVALUE ( Prodotto[Prodotto] ) && NOT ISBLANK ( [Fatturato netto] ),
        RANKX ( ALLSELECTED ( Prodotto[Prodotto] ), [Fatturato netto] )
    )

Quota cumulata prodotti =
    VAR Corrente = [Fatturato netto]
    VAR Elenco = ALLSELECTED ( Prodotto[Prodotto] )
    RETURN
        IF (
            HASONEVALUE ( Prodotto[Prodotto] ) && NOT ISBLANK ( Corrente ),
            DIVIDE (
                SUMX ( FILTER ( Elenco, [Fatturato netto] >= Corrente ), [Fatturato netto] ),
                CALCULATE ( [Fatturato netto], Elenco )
            )
        )

Prodotti per l'80% del fatturato =
    VAR Valori = ADDCOLUMNS ( ALLSELECTED ( Prodotto[Prodotto] ), "@v", [Fatturato netto] )
    VAR Soglia = 0.8 * SUMX ( Valori, [@v] )
    VAR Ordinati =
        ADDCOLUMNS ( FILTER ( Valori, NOT ISBLANK ( [@v] ) ), "@prima", VAR v = [@v] RETURN SUMX ( FILTER ( Valori, [@v] > v ), [@v] ) )
    RETURN
        COUNTROWS ( FILTER ( Ordinati, [@prima] < Soglia ) )
```

</details>

### Report

| Misura | Descrizione |
|---|---|
| Cliente selezionato | Nome mostrato nella pagina di dettaglio |
| Aggiornato al | Ultima data di vendita caricata |
| Etichetta fatturato | Testo di confronto per la scheda del fatturato |
| Etichetta margine | Testo di confronto del margine |
| Etichetta margine % | Testo di confronto del margine % |
| Etichetta valore medio | Testo di confronto del valore medio |
| Etichetta clienti | Testo di confronto dei clienti attivi |
| Colore fatturato | Verde se cresce |
| Colore margine | Verde se cresce |
| Colore margine % | Verde se cresce |
| Colore valore medio | Verde se cresce |
| Colore clienti | Verde se cresce |

<details><summary>Formule</summary>

```dax
Cliente selezionato = SELECTEDVALUE ( Cliente[Cliente], "Scegli un cliente dalla pagina Clienti" )

Aggiornato al =
    VAR k = CALCULATE ( MAX ( Vendite[ChiaveData] ), REMOVEFILTERS () )
    RETURN
        "Dati aggiornati al "
            & FORMAT ( DATE ( INT ( k / 10000 ), MOD ( INT ( k / 100 ), 100 ), MOD ( k, 100 ) ), "dd/MM/yyyy" )

Etichetta fatturato =
    VAR v = [Variazione % anno precedente]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0%" ) & " sull'anno precedente"
        )

Etichetta margine =
    VAR v = [Variazione % margine]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0%" ) & " sull'anno precedente"
        )

Etichetta margine % =
    VAR v = [Variazione margine % (punti)]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0" ) & " pp" & " sull'anno precedente"
        )

Etichetta valore medio =
    VAR v = [Variazione % valore medio fattura]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0%" ) & " sull'anno precedente"
        )

Etichetta clienti =
    VAR v = [Variazione % clienti attivi]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0%" ) & " sull'anno precedente"
        )

Colore fatturato =
    VAR v = [Variazione % anno precedente]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore margine =
    VAR v = [Variazione % margine]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore margine % =
    VAR v = [Variazione margine % (punti)]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore valore medio =
    VAR v = [Variazione % valore medio fattura]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore clienti =
    VAR v = [Variazione % clienti attivi]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )
```

</details>

## Tabella Ordini

### Ordini

| Misura | Descrizione |
|---|---|
| Numero ordini | Ordini ricevuti |
| Righe d'ordine | Righe ordinate |
| Quantità ordinata | Pezzi ordinati |
| Valore ordinato | Ordinato a prezzo d'ordine, senza imposta |

<details><summary>Formule</summary>

```dax
Numero ordini = DISTINCTCOUNT ( Ordini[Ordine] )

Righe d'ordine = COUNTROWS ( Ordini )

Quantità ordinata = SUM ( Ordini[Quantità] )

Valore ordinato = SUMX ( Ordini, Ordini[Quantità] * Ordini[Prezzo unitario] )
```

</details>

### Evasione

| Misura | Descrizione |
|---|---|
| Quantità prelevata | Pezzi prelevati dal magazzino |
| % quantità evasa | Quota dell'ordinato già prelevata |
| Quantità non evasa | Pezzi ancora da prelevare |
| Righe non evase | Righe senza alcun prelievo |
| Ordini con backorder | Ordini il cui residuo è passato a un nuovo ordine |
| % ordini con backorder | Quota di ordini non evasi per intero |

<details><summary>Formule</summary>

```dax
Quantità prelevata = SUM ( Ordini[Prelevata] )

% quantità evasa = DIVIDE ( [Quantità prelevata], [Quantità ordinata] )

Quantità non evasa = [Quantità ordinata] - [Quantità prelevata]

Righe non evase = CALCULATE ( [Righe d'ordine], Ordini[Prelevata] = 0 )

Ordini con backorder = CALCULATE ( [Numero ordini], Ordini[ConBackorder] = 1 )

% ordini con backorder = DIVIDE ( [Ordini con backorder], [Numero ordini] )
```

</details>

### Consegne

| Misura | Descrizione |
|---|---|
| Ordini consegnati | Ordini con consegna confermata |
| Ordini in orario | Consegnati entro la data prevista |
| Ordini in ritardo | Consegnati dopo la data prevista |
| Ritardi da residuo di backorder | Ordini in ritardo che spediscono merce mancante a un ordine precedente |
| % ritardi da backorder | Quota dei ritardi dovuta a merce mancante al primo ordine |
| Puntualità consegne | Quota di ordini consegnati entro la data prevista |
| Giorni medi di consegna | Dall'ordine alla consegna confermata, media per ordine |
| Giorni medi di ritardo | Solo gli ordini in ritardo |
| Quantità in consegna prevista | Pezzi per data di consegna prevista |
| Quantità consegnata | Pezzi per data di consegna confermata |

<details><summary>Formule</summary>

```dax
Ordini consegnati = CALCULATE ( [Numero ordini], Ordini[Consegnata] = 1 )

Ordini in orario = CALCULATE ( [Numero ordini], Ordini[InOrario] = 1 )

Ordini in ritardo = [Ordini consegnati] - [Ordini in orario]

Ritardi da residuo di backorder = CALCULATE ( [Numero ordini], Ordini[ResiduoBackorder] = 1, Ordini[Consegnata] = 1, Ordini[InOrario] = 0 )

% ritardi da backorder = DIVIDE ( [Ritardi da residuo di backorder], [Ordini in ritardo] )

Puntualità consegne = DIVIDE ( [Ordini in orario], [Ordini consegnati] )

Giorni medi di consegna = AVERAGEX ( SUMMARIZE ( Ordini, Ordini[Ordine], Ordini[GiorniConsegna] ), Ordini[GiorniConsegna] )

Giorni medi di ritardo =
    AVERAGEX (
        FILTER ( SUMMARIZE ( Ordini, Ordini[Ordine], Ordini[GiorniRitardo] ), Ordini[GiorniRitardo] > 0 ),
        Ordini[GiorniRitardo]
    )

Quantità in consegna prevista = CALCULATE ( [Quantità ordinata], USERELATIONSHIP ( Ordini[ChiaveConsegnaPrevista], Calendario[ChiaveData] ) )

Quantità consegnata = CALCULATE ( [Quantità prelevata], Ordini[Consegnata] = 1, USERELATIONSHIP ( Ordini[ChiaveConsegna], Calendario[ChiaveData] ) )
```

</details>

### Confronto

| Misura | Descrizione |
|---|---|
| Puntualità anno precedente | Puntualità dello stesso periodo |
| Variazione puntualità (punti) | Differenza di puntualità in punti percentuali |
| % quantità evasa anno precedente | Evasione dello stesso periodo |
| Variazione evasione (punti) | Differenza di evasione in punti percentuali |
| % ordini con backorder anno precedente | Backorder dello stesso periodo |
| Variazione backorder (punti) | Differenza di backorder in punti percentuali |
| Numero ordini anno precedente | Ordini dello stesso periodo |
| Variazione % ordini | Crescita degli ordini |

<details><summary>Formule</summary>

```dax
Puntualità anno precedente = CALCULATE ( [Puntualità consegne], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione puntualità (punti) =
    VAR Attuale = [Puntualità consegne]
    VAR Prec = [Puntualità anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), ( Attuale - Prec ) * 100 )

% quantità evasa anno precedente = CALCULATE ( [% quantità evasa], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione evasione (punti) =
    VAR Attuale = [% quantità evasa]
    VAR Prec = [% quantità evasa anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), ( Attuale - Prec ) * 100 )

% ordini con backorder anno precedente = CALCULATE ( [% ordini con backorder], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione backorder (punti) =
    VAR Attuale = [% ordini con backorder]
    VAR Prec = [% ordini con backorder anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), ( Attuale - Prec ) * 100 )

Numero ordini anno precedente = CALCULATE ( [Numero ordini], 'Confronto temporale'[Confronto] = "Anno precedente" )

Variazione % ordini =
    VAR Attuale = [Numero ordini]
    VAR Prec = [Numero ordini anno precedente]
    RETURN
        IF ( NOT ISBLANK ( Attuale ) && NOT ISBLANK ( Prec ), DIVIDE ( Attuale - Prec, Prec ) )
```

</details>

### Report

| Misura | Descrizione |
|---|---|
| Etichetta ordini | Testo di confronto degli ordini |
| Etichetta puntualità | Testo di confronto della puntualità |
| Etichetta evasione | Testo di confronto dell'evasione |
| Etichetta backorder | Testo di confronto del backorder |
| Nota ritardi | Testo sopra il grafico dei ritardi |
| Colore ordini | Verde se cresce |
| Colore puntualità | Verde se migliora |
| Colore evasione | Verde se migliora |
| Colore backorder | Verde se diminuisce |

<details><summary>Formule</summary>

```dax
Etichetta ordini =
    VAR v = [Variazione % ordini]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0%" ) & " sull'anno precedente"
        )

Etichetta puntualità =
    VAR v = [Variazione puntualità (punti)]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0" ) & " pp" & " sull'anno precedente"
        )

Etichetta evasione =
    VAR v = [Variazione evasione (punti)]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0" ) & " pp" & " sull'anno precedente"
        )

Etichetta backorder =
    VAR v = [Variazione backorder (punti)]
    RETURN
        IF (
            ISBLANK ( v ),
            "Scegli un anno per il confronto",
            IF ( v >= 0, "▲ ", "▼ " ) & FORMAT ( ABS ( v ), "0.0" ) & " pp" & " sull'anno precedente"
        )

Nota ritardi =
    VAR v = [% ritardi da backorder]
    RETURN
        IF (
            ISBLANK ( v ),
            "Nessun ordine in ritardo nel periodo",
            FORMAT ( v, "0.0%" ) & " sono residui di un backorder"
        )

Colore ordini =
    VAR v = [Variazione % ordini]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore puntualità =
    VAR v = [Variazione puntualità (punti)]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore evasione =
    VAR v = [Variazione evasione (punti)]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v >= 0, "#0E7A0D", "#C4262E" )

Colore backorder =
    VAR v = [Variazione backorder (punti)]
    RETURN
        SWITCH ( TRUE (), ISBLANK ( v ), "#605E5C", v <= 0, "#0E7A0D", "#C4262E" )
```

</details>
