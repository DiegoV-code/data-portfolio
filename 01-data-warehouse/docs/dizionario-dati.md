# Dizionario dati

Generato da `tools/export_dictionary.ps1` dalle proprietà estese del database: si modifica in `sql/08_documentation.sql`, non qui.

## dw.DT_Customer

Clienti storicizzati (SCD 2): una riga per versione. La riga -1 raccoglie i non trovati.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| CustomerKey | int |  | PK | Chiave surrogata della versione. |
| CustomerID | int |  |  | Sales.Customers.CustomerID (chiave di business). |
| CustomerName | nvarchar(100) |  |  | Sales.Customers.CustomerName. Tipo 1: si sovrascrive. |
| CategoryName | nvarchar(50) |  |  | Sales.CustomerCategories.CustomerCategoryName. Tipo 2. |
| BuyingGroupName | nvarchar(50) |  |  | Sales.BuyingGroups.BuyingGroupName, "Nessuno" se assente. Tipo 2. |
| CityName | nvarchar(50) |  |  | Application.Cities.CityName della città di consegna. Tipo 2. |
| StateProvinceName | nvarchar(50) |  |  | Application.StateProvinces.StateProvinceName. Tipo 2. |
| SalesTerritory | nvarchar(50) |  |  | Application.StateProvinces.SalesTerritory. Tipo 2. |
| CountryName | nvarchar(60) |  |  | Application.Countries.CountryName. Tipo 2. |
| ValidFrom | date |  |  | Primo giorno di validità (1900-01-01 per la prima versione). |
| ValidTo | date |  |  | Ultimo giorno di validità (9999-12-31 per la versione corrente). |
| IsCurrent | bit |  |  | Versione corrente. |
| InsertedLoadId | int | sì |  | etl.LoadLog del caricamento che ha inserito la riga. |
| UpdatedLoadId | int | sì |  | etl.LoadLog dell'ultimo aggiornamento. |

## dw.DT_Date

Calendario, un giorno per riga. Copre anni interi sulle date presenti nella sorgente.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| DateKey | int |  | PK | Chiave AAAAMMGG. |
| Date | date |  |  | Data. |
| Year | smallint |  |  | Anno. |
| Quarter | tinyint |  |  | Trimestre (1-4). |
| Month | tinyint |  |  | Numero del mese. |
| MonthName | nvarchar(10) |  |  | Nome del mese. |
| MonthShortName | nchar(3) |  |  | Nome breve del mese. |
| YearMonth | char(7) |  |  | Anno e mese, AAAA-MM. |
| YearMonthName | nvarchar(8) |  |  | Anno e mese leggibili, es. gen 2015. |
| ISOWeek | tinyint |  |  | Settimana ISO 8601. |
| WeekDayNumber | tinyint |  |  | Giorno della settimana, 1 = lunedì. |
| WeekDayName | nvarchar(10) |  |  | Nome del giorno. |
| IsWeekend | bit |  |  | Sabato o domenica. |

## dw.DT_Product

Articoli (SCD 1).

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| ProductKey | int |  | PK | Chiave surrogata. |
| StockItemID | int |  |  | Warehouse.StockItems.StockItemID. |
| ProductName | nvarchar(100) |  |  | Warehouse.StockItems.StockItemName. |
| CategoryName | nvarchar(50) |  |  | Gruppo più specifico dell'articolo (Warehouse.StockGroups): quello con meno articoli. |
| Color | nvarchar(20) |  |  | Warehouse.Colors.ColorName. |
| Brand | nvarchar(50) |  |  | Warehouse.StockItems.Brand. |
| Size | nvarchar(20) |  |  | Warehouse.StockItems.Size. |
| SupplierName | nvarchar(100) |  |  | Purchasing.Suppliers.SupplierName. |
| ListPrice | decimal(18,2) |  |  | Warehouse.StockItems.UnitPrice. |
| InsertedLoadId | int | sì |  | Caricamento che ha inserito la riga. |
| UpdatedLoadId | int | sì |  | Ultimo aggiornamento. |

## dw.DT_Salesperson

Venditori (SCD 1).

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| SalespersonKey | int |  | PK | Chiave surrogata. |
| PersonID | int |  |  | Application.People.PersonID con IsSalesperson = 1. |
| FullName | nvarchar(50) |  |  | Application.People.FullName. |
| InsertedLoadId | int | sì |  | Caricamento che ha inserito la riga. |
| UpdatedLoadId | int | sì |  | Ultimo aggiornamento. |

## dw.FT_Orders

Ordini. Grana: una riga d'ordine, con spedizione e consegna della fattura collegata.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| OrderLineID | int |  | PK | Sales.OrderLines.OrderLineID. |
| OrderID | int |  |  | Ordine (dimensione degenere). |
| OrderDateKey | int |  | FK DT_Date | Data ordine. |
| ExpectedDeliveryDateKey | int |  | FK DT_Date | Consegna prevista. |
| PickingDateKey | int | sì | FK DT_Date | Prelievo completato (Sales.Orders.PickingCompletedWhen). |
| InvoiceDateKey | int | sì | FK DT_Date | Data della fattura dell'ordine. |
| DeliveryDateKey | int | sì | FK DT_Date | Consegna confermata (Sales.Invoices.ConfirmedDeliveryTime). |
| CustomerKey | int |  | FK DT_Customer | Versione del cliente valida alla data ordine. |
| ProductKey | int |  | FK DT_Product | Articolo. |
| SalespersonKey | int |  | FK DT_Salesperson | Venditore dell'ordine. |
| Quantity | int |  |  | Pezzi ordinati. |
| PickedQuantity | int |  |  | Pezzi prelevati dal magazzino. |
| UnitPrice | decimal(18,2) | sì |  | Prezzo unitario. |
| HasBackorder | bit |  |  | L'ordine non è stato evaso per intero: il residuo è passato a un nuovo ordine (BackorderOrderID). |
| LoadId | int | sì |  | Caricamento che ha scritto la riga. |
| IsBackorderResidual | bit |  |  | L'ordine è il residuo di un ordine precedente non evaso per intero. |

## dw.FT_Sales

Vendite. Grana: una riga di fattura.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| InvoiceLineID | int |  | PK | Sales.InvoiceLines.InvoiceLineID. |
| InvoiceID | int |  |  | Fattura (dimensione degenere). |
| OrderID | int | sì |  | Ordine di origine (Sales.Invoices.OrderID). |
| DateKey | int |  | FK DT_Date | Data fattura. |
| CustomerKey | int |  | FK DT_Customer | Versione del cliente valida alla data fattura. |
| ProductKey | int |  | FK DT_Product | Articolo. |
| SalespersonKey | int |  | FK DT_Salesperson | Venditore della fattura. |
| Quantity | int |  |  | Pezzi fatturati. |
| UnitPrice | decimal(18,2) | sì |  | Prezzo unitario. |
| TaxAmount | decimal(18,2) |  |  | Imposta. |
| TotalAmount | decimal(18,2) |  |  | Importo riga, imposta inclusa (ExtendedPrice). |
| Profit | decimal(18,2) |  |  | Margine riga (LineProfit). |
| LoadId | int | sì |  | Caricamento che ha scritto la riga. |

## dw.SecurityUserTerritory

Territori visibili a ciascun utente (sicurezza dinamica del modello Tabular).

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| UserName | nvarchar(128) |  | PK | Account Windows, DOMINIO\utente. |
| SalesTerritory | nvarchar(50) |  | PK | Territorio visibile. |

## etl.LoadLog

Registro dei caricamenti: stato, righe ed eventuale errore di ogni passo.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| LoadId | int |  | PK | Identificativo del passo di caricamento. |
| ProcedureName | sysname |  |  | Procedura eseguita. |
| StartedAt | datetime2(3) |  |  | Inizio. |
| FinishedAt | datetime2(3) | sì |  | Fine. |
| Status | varchar(10) |  |  | Running, Succeeded o Failed. |
| RowsExtracted | int | sì |  | Righe lette dalla sorgente. |
| RowsInserted | int | sì |  | Righe nuove. |
| RowsUpdated | int | sì |  | Righe aggiornate. |
| RowsDeleted | int | sì |  | Righe rimosse perché cancellate nella sorgente. |
| ErrorMessage | nvarchar(4000) | sì |  | Errore, se il passo è fallito. |

## etl.QualityCheckResult

Storico dei controlli di qualità.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| ResultId | int |  | PK | Identificativo. |
| CheckedAt | datetime2(3) |  |  | Quando. |
| CheckName | nvarchar(100) |  |  | Controllo. |
| Expected | decimal(38,2) |  |  | Valore atteso. |
| Actual | decimal(38,2) |  |  | Valore trovato. |
| Passed | bit | sì |  | Esito. |

## etl.Watermark

Fino a dove è arrivato il caricamento di ogni fatto.

| Colonna | Tipo | Null | Chiave | Descrizione |
|---|---|---|---|---|
| TableName | sysname |  | PK | Tabella dei fatti. |
| LastLoaded | datetime2(7) |  |  | Istante fino al quale LastEditedWhen è stato letto. |
| LoadId | int | sì |  | Caricamento che ha spostato il watermark. |

## rpt.Date

Calendario per i consumatori. Colonne calcolate:

| Colonna | Tipo | Descrizione |
|---|---|---|
| QuarterName | nvarchar(5) | Trimestre leggibile, da T1 a T4. |

## rpt.Orders

Ordini per i consumatori: dw.FT_Orders con gli indicatori di evasione e consegna. Colonne calcolate:

| Colonna | Tipo | Descrizione |
|---|---|---|
| IsBackorderResidual | int | 1 se l'ordine spedisce ciò che mancava a un ordine precedente. |
| IsInvoiced | int | 1 se la riga è stata fatturata. |
| IsDelivered | int | 1 se la consegna è confermata. |
| IsOnTime | int | 1 se consegnata entro la data prevista. Vale 0 anche se non consegnata: si legge insieme a IsDelivered. |
| DaysToDelivery | int | Giorni tra ordine e consegna confermata; vuoto se non consegnata. |
| DaysLate | int | Giorni tra consegna prevista e confermata (negativo se in anticipo); vuoto se non consegnata. |
| FulfilmentStatus | nvarchar(13) | Non evasa, Con backorder o Completa. |
| DeliveryStatus | nvarchar(14) | In orario, In ritardo o Non consegnata. |
| DelayBand | nvarchar(14) | Fascia di ritardo sulla data prevista. |
| DelayBandOrder | int | Ordinamento delle fasce di ritardo. |

## rpt.Sales

Vendite per i consumatori: dw.FT_Sales con gli importi derivati. Colonne calcolate:

| Colonna | Tipo | Descrizione |
|---|---|---|
| NetAmount | decimal(19,2) | Fatturato netto: TotalAmount - TaxAmount. |
| CostAmount | decimal(20,2) | Costo del venduto: NetAmount - Profit. |
