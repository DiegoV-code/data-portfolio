/*  Descrizioni (proprietà estese) di tabelle e colonne, con la colonna sorgente di origine.
    Da qui si genera docs/dizionario-dati.md (tools/export_dictionary.ps1).
    Le viste vanno ridocumentate dopo ogni CREATE OR ALTER: per questo lo script gira dopo 06_views.sql. */
USE [$(DwhDb)];
GO
SET NOCOUNT ON;
CREATE TABLE #d (T sysname, C sysname NULL, Txt nvarchar(1000));
INSERT #d VALUES
 (N'dw.DT_Date', NULL, N'Calendario, un giorno per riga. Copre anni interi sulle date presenti nella sorgente.'),
 (N'dw.DT_Date', N'DateKey', N'Chiave AAAAMMGG.'), (N'dw.DT_Date', N'Date', N'Data.'),
 (N'dw.DT_Date', N'Year', N'Anno.'), (N'dw.DT_Date', N'Quarter', N'Trimestre (1-4).'),
 (N'dw.DT_Date', N'Month', N'Numero del mese.'), (N'dw.DT_Date', N'MonthName', N'Nome del mese.'),
 (N'dw.DT_Date', N'MonthShortName', N'Nome breve del mese.'), (N'dw.DT_Date', N'YearMonth', N'Anno e mese, AAAA-MM.'),
 (N'dw.DT_Date', N'YearMonthName', N'Anno e mese leggibili, es. gen 2015.'), (N'dw.DT_Date', N'ISOWeek', N'Settimana ISO 8601.'),
 (N'dw.DT_Date', N'WeekDayNumber', N'Giorno della settimana, 1 = lunedì.'), (N'dw.DT_Date', N'WeekDayName', N'Nome del giorno.'),
 (N'dw.DT_Date', N'IsWeekend', N'Sabato o domenica.'),

 (N'dw.DT_Customer', NULL, N'Clienti storicizzati (SCD 2): una riga per versione. La riga -1 raccoglie i non trovati.'),
 (N'dw.DT_Customer', N'CustomerKey', N'Chiave surrogata della versione.'),
 (N'dw.DT_Customer', N'CustomerID', N'Sales.Customers.CustomerID (chiave di business).'),
 (N'dw.DT_Customer', N'CustomerName', N'Sales.Customers.CustomerName. Tipo 1: si sovrascrive.'),
 (N'dw.DT_Customer', N'CategoryName', N'Sales.CustomerCategories.CustomerCategoryName. Tipo 2.'),
 (N'dw.DT_Customer', N'BuyingGroupName', N'Sales.BuyingGroups.BuyingGroupName, "Nessuno" se assente. Tipo 2.'),
 (N'dw.DT_Customer', N'CityName', N'Application.Cities.CityName della città di consegna. Tipo 2.'),
 (N'dw.DT_Customer', N'StateProvinceName', N'Application.StateProvinces.StateProvinceName. Tipo 2.'),
 (N'dw.DT_Customer', N'SalesTerritory', N'Application.StateProvinces.SalesTerritory. Tipo 2.'),
 (N'dw.DT_Customer', N'CountryName', N'Application.Countries.CountryName. Tipo 2.'),
 (N'dw.DT_Customer', N'ValidFrom', N'Primo giorno di validità (1900-01-01 per la prima versione).'),
 (N'dw.DT_Customer', N'ValidTo', N'Ultimo giorno di validità (9999-12-31 per la versione corrente).'),
 (N'dw.DT_Customer', N'IsCurrent', N'Versione corrente.'),
 (N'dw.DT_Customer', N'InsertedLoadId', N'etl.LoadLog del caricamento che ha inserito la riga.'),
 (N'dw.DT_Customer', N'UpdatedLoadId', N'etl.LoadLog dell''ultimo aggiornamento.'),

 (N'dw.DT_Product', NULL, N'Articoli (SCD 1).'),
 (N'dw.DT_Product', N'ProductKey', N'Chiave surrogata.'), (N'dw.DT_Product', N'StockItemID', N'Warehouse.StockItems.StockItemID.'),
 (N'dw.DT_Product', N'ProductName', N'Warehouse.StockItems.StockItemName.'),
 (N'dw.DT_Product', N'CategoryName', N'Gruppo più specifico dell''articolo (Warehouse.StockGroups): quello con meno articoli.'),
 (N'dw.DT_Product', N'Color', N'Warehouse.Colors.ColorName.'), (N'dw.DT_Product', N'Brand', N'Warehouse.StockItems.Brand.'),
 (N'dw.DT_Product', N'Size', N'Warehouse.StockItems.Size.'), (N'dw.DT_Product', N'SupplierName', N'Purchasing.Suppliers.SupplierName.'),
 (N'dw.DT_Product', N'ListPrice', N'Warehouse.StockItems.UnitPrice.'),
 (N'dw.DT_Product', N'InsertedLoadId', N'Caricamento che ha inserito la riga.'), (N'dw.DT_Product', N'UpdatedLoadId', N'Ultimo aggiornamento.'),

 (N'dw.DT_Salesperson', NULL, N'Venditori (SCD 1).'),
 (N'dw.DT_Salesperson', N'SalespersonKey', N'Chiave surrogata.'), (N'dw.DT_Salesperson', N'PersonID', N'Application.People.PersonID con IsSalesperson = 1.'),
 (N'dw.DT_Salesperson', N'FullName', N'Application.People.FullName.'),
 (N'dw.DT_Salesperson', N'InsertedLoadId', N'Caricamento che ha inserito la riga.'), (N'dw.DT_Salesperson', N'UpdatedLoadId', N'Ultimo aggiornamento.'),

 (N'dw.FT_Sales', NULL, N'Vendite. Grana: una riga di fattura.'),
 (N'dw.FT_Sales', N'InvoiceLineID', N'Sales.InvoiceLines.InvoiceLineID.'), (N'dw.FT_Sales', N'InvoiceID', N'Fattura (dimensione degenere).'),
 (N'dw.FT_Sales', N'OrderID', N'Ordine di origine (Sales.Invoices.OrderID).'), (N'dw.FT_Sales', N'DateKey', N'Data fattura.'),
 (N'dw.FT_Sales', N'CustomerKey', N'Versione del cliente valida alla data fattura.'), (N'dw.FT_Sales', N'ProductKey', N'Articolo.'),
 (N'dw.FT_Sales', N'SalespersonKey', N'Venditore della fattura.'), (N'dw.FT_Sales', N'Quantity', N'Pezzi fatturati.'),
 (N'dw.FT_Sales', N'UnitPrice', N'Prezzo unitario.'), (N'dw.FT_Sales', N'TaxAmount', N'Imposta.'),
 (N'dw.FT_Sales', N'TotalAmount', N'Importo riga, imposta inclusa (ExtendedPrice).'), (N'dw.FT_Sales', N'Profit', N'Margine riga (LineProfit).'),
 (N'dw.FT_Sales', N'LoadId', N'Caricamento che ha scritto la riga.'),

 (N'dw.FT_Orders', NULL, N'Ordini. Grana: una riga d''ordine, con spedizione e consegna della fattura collegata.'),
 (N'dw.FT_Orders', N'OrderLineID', N'Sales.OrderLines.OrderLineID.'), (N'dw.FT_Orders', N'OrderID', N'Ordine (dimensione degenere).'),
 (N'dw.FT_Orders', N'OrderDateKey', N'Data ordine.'), (N'dw.FT_Orders', N'ExpectedDeliveryDateKey', N'Consegna prevista.'),
 (N'dw.FT_Orders', N'PickingDateKey', N'Prelievo completato (Sales.Orders.PickingCompletedWhen).'),
 (N'dw.FT_Orders', N'InvoiceDateKey', N'Data della fattura dell''ordine.'),
 (N'dw.FT_Orders', N'DeliveryDateKey', N'Consegna confermata (Sales.Invoices.ConfirmedDeliveryTime).'),
 (N'dw.FT_Orders', N'CustomerKey', N'Versione del cliente valida alla data ordine.'), (N'dw.FT_Orders', N'ProductKey', N'Articolo.'),
 (N'dw.FT_Orders', N'SalespersonKey', N'Venditore dell''ordine.'), (N'dw.FT_Orders', N'Quantity', N'Pezzi ordinati.'),
 (N'dw.FT_Orders', N'PickedQuantity', N'Pezzi prelevati dal magazzino.'), (N'dw.FT_Orders', N'UnitPrice', N'Prezzo unitario.'),
 (N'dw.FT_Orders', N'HasBackorder', N'L''ordine non è stato evaso per intero: il residuo è passato a un nuovo ordine (BackorderOrderID).'),
 (N'dw.FT_Orders', N'IsBackorderResidual', N'L''ordine è il residuo di un ordine precedente non evaso per intero.'),
 (N'dw.FT_Orders', N'LoadId', N'Caricamento che ha scritto la riga.'),

 (N'dw.SecurityUserTerritory', NULL, N'Territori visibili a ciascun utente (sicurezza dinamica del modello Tabular).'),
 (N'dw.SecurityUserTerritory', N'UserName', N'Account Windows, DOMINIO\utente.'),
 (N'dw.SecurityUserTerritory', N'SalesTerritory', N'Territorio visibile.'),

 (N'etl.LoadLog', NULL, N'Registro dei caricamenti: stato, righe ed eventuale errore di ogni passo.'),
 (N'etl.LoadLog', N'LoadId', N'Identificativo del passo di caricamento.'), (N'etl.LoadLog', N'ProcedureName', N'Procedura eseguita.'),
 (N'etl.LoadLog', N'StartedAt', N'Inizio.'), (N'etl.LoadLog', N'FinishedAt', N'Fine.'), (N'etl.LoadLog', N'Status', N'Running, Succeeded o Failed.'),
 (N'etl.LoadLog', N'RowsExtracted', N'Righe lette dalla sorgente.'), (N'etl.LoadLog', N'RowsInserted', N'Righe nuove.'),
 (N'etl.LoadLog', N'RowsUpdated', N'Righe aggiornate.'), (N'etl.LoadLog', N'RowsDeleted', N'Righe rimosse perché cancellate nella sorgente.'),
 (N'etl.LoadLog', N'ErrorMessage', N'Errore, se il passo è fallito.'),
 (N'etl.Watermark', NULL, N'Fino a dove è arrivato il caricamento di ogni fatto.'),
 (N'etl.Watermark', N'TableName', N'Tabella dei fatti.'), (N'etl.Watermark', N'LastLoaded', N'Istante fino al quale LastEditedWhen è stato letto.'),
 (N'etl.Watermark', N'LoadId', N'Caricamento che ha spostato il watermark.'),
 (N'etl.QualityCheckResult', NULL, N'Storico dei controlli di qualità.'),
 (N'etl.QualityCheckResult', N'ResultId', N'Identificativo.'), (N'etl.QualityCheckResult', N'CheckedAt', N'Quando.'),
 (N'etl.QualityCheckResult', N'CheckName', N'Controllo.'), (N'etl.QualityCheckResult', N'Expected', N'Valore atteso.'),
 (N'etl.QualityCheckResult', N'Actual', N'Valore trovato.'), (N'etl.QualityCheckResult', N'Passed', N'Esito.'),

 (N'rpt.Sales', NULL, N'Vendite per i consumatori: dw.FT_Sales con gli importi derivati.'),
 (N'rpt.Sales', N'NetAmount', N'Fatturato netto: TotalAmount - TaxAmount.'),
 (N'rpt.Sales', N'CostAmount', N'Costo del venduto: NetAmount - Profit.'),
 (N'rpt.Orders', NULL, N'Ordini per i consumatori: dw.FT_Orders con gli indicatori di evasione e consegna.'),
 (N'rpt.Orders', N'IsInvoiced', N'1 se la riga è stata fatturata.'),
 (N'rpt.Orders', N'IsDelivered', N'1 se la consegna è confermata.'),
 (N'rpt.Orders', N'IsOnTime', N'1 se consegnata entro la data prevista. Vale 0 anche se non consegnata: si legge insieme a IsDelivered.'),
 (N'rpt.Orders', N'DaysToDelivery', N'Giorni tra ordine e consegna confermata; vuoto se non consegnata.'),
 (N'rpt.Orders', N'DaysLate', N'Giorni tra consegna prevista e confermata (negativo se in anticipo); vuoto se non consegnata.'),
 (N'rpt.Orders', N'IsBackorderResidual', N'1 se l''ordine spedisce ciò che mancava a un ordine precedente.'),
 (N'rpt.Orders', N'FulfilmentStatus', N'Non evasa, Con backorder o Completa.'),
 (N'rpt.Orders', N'DeliveryStatus', N'In orario, In ritardo o Non consegnata.'),
 (N'rpt.Orders', N'DelayBand', N'Fascia di ritardo sulla data prevista.'),
 (N'rpt.Orders', N'DelayBandOrder', N'Ordinamento delle fasce di ritardo.'),
 (N'rpt.Date', NULL, N'Calendario per i consumatori.'),
 (N'rpt.Date', N'QuarterName', N'Trimestre leggibile, da T1 a T4.');

DECLARE @T sysname, @C sysname, @Txt nvarchar(1000), @schema sysname, @name sysname, @major int, @minor int,
        @proc nvarchar(60), @type nvarchar(10);
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT T, C, Txt FROM #d;
OPEN cur;
FETCH NEXT FROM cur INTO @T, @C, @Txt;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT @schema = PARSENAME(@T, 2), @name = PARSENAME(@T, 1), @major = OBJECT_ID(@T),
           @minor = ISNULL(COLUMNPROPERTY(OBJECT_ID(@T), @C, 'ColumnId'), 0),
           @type = IIF(OBJECTPROPERTY(OBJECT_ID(@T), 'IsView') = 1, N'VIEW', N'TABLE');
    SET @proc = IIF(EXISTS (SELECT 1 FROM sys.extended_properties
                            WHERE class = 1 AND major_id = @major AND minor_id = @minor AND name = N'MS_Description'),
                    N'sys.sp_updateextendedproperty', N'sys.sp_addextendedproperty');
    IF @C IS NULL
        EXEC @proc N'MS_Description', @Txt, N'SCHEMA', @schema, @type, @name;
    ELSE
        EXEC @proc N'MS_Description', @Txt, N'SCHEMA', @schema, @type, @name, N'COLUMN', @C;
    FETCH NEXT FROM cur INTO @T, @C, @Txt;
END
CLOSE cur; DEALLOCATE cur;
DROP TABLE #d;
GO
