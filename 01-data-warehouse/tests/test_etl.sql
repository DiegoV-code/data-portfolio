/*  Prove di integrazione di ETL, SCD 2 e controlli. Si eseguono con run_tests.ps1 su database usa e getta.
    Modificano la sorgente: mai lanciarle sui database di lavoro. */
USE [$(DwhDb)];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() NOT LIKE N'%[_]Test' OR N'$(SourceDb)' NOT LIKE N'%[_]Test'
    THROW 50000, 'Le prove si eseguono solo su database _Test.', 1;

DECLARE @today date = CAST(SYSDATETIME() AS date);
DECLARE @todayKey int = YEAR(SYSDATETIME()) * 10000 + MONTH(SYSDATETIME()) * 100 + DAY(SYSDATETIME());
DECLARE @cust int, @cat1 int, @cat2 int, @catName nvarchar(50), @oldName nvarchar(50);
DECLARE @r TABLE (Controllo nvarchar(100), Atteso decimal(38,2), Ottenuto decimal(38,2), Esito char(2));

-- 0. Il caricamento iniziale supera i controlli di qualità.
INSERT @r EXEC etl.usp_Check_Quality;
PRINT 'OK  0 - caricamento iniziale e controlli di qualità';

SELECT @cust = MIN(CustomerID) FROM [$(SourceDb)].Sales.Invoices;
SELECT @cat1 = c.CustomerCategoryID, @oldName = cc.CustomerCategoryName
FROM [$(SourceDb)].Sales.Customers AS c
JOIN [$(SourceDb)].Sales.CustomerCategories AS cc ON cc.CustomerCategoryID = c.CustomerCategoryID
WHERE c.CustomerID = @cust;

-- 1. Cambio di categoria: nuova versione da oggi, la precedente chiusa a ieri.
SELECT TOP (1) @cat2 = CustomerCategoryID, @catName = CustomerCategoryName
FROM [$(SourceDb)].Sales.CustomerCategories WHERE CustomerCategoryID <> @cat1 ORDER BY CustomerCategoryID;
UPDATE [$(SourceDb)].Sales.Customers SET CustomerCategoryID = @cat2 WHERE CustomerID = @cust;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
    THROW 50001, 'Test 1: attese 2 versioni', 1;
IF NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 0
               AND CategoryName = @oldName AND ValidTo = DATEADD(day, -1, @today))
    THROW 50001, 'Test 1: versione precedente non chiusa a ieri', 1;
IF NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 1
               AND CategoryName = @catName AND ValidFrom = @today)
    THROW 50001, 'Test 1: nuova versione errata', 1;
PRINT 'OK  1 - SCD 2: nuova versione del cliente';

-- 2. Secondo cambio nello stesso giorno: la versione di oggi viene aggiornata.
SELECT TOP (1) @cat2 = CustomerCategoryID, @catName = CustomerCategoryName
FROM [$(SourceDb)].Sales.CustomerCategories
WHERE CustomerCategoryID NOT IN (@cat1, @cat2) ORDER BY CustomerCategoryID;
UPDATE [$(SourceDb)].Sales.Customers SET CustomerCategoryID = @cat2 WHERE CustomerID = @cust;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
   OR NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 1 AND CategoryName = @catName)
    THROW 50002, 'Test 2: la versione di oggi non è stata aggiornata', 1;
PRINT 'OK  2 - SCD 2: stesso giorno, nessuna terza versione';

-- 3. Cambio del solo nome (tipo 1): sovrascritto su tutte le versioni.
UPDATE [$(SourceDb)].Sales.Customers SET CustomerName = CustomerName + N' (test)' WHERE CustomerID = @cust;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
   OR (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust AND CustomerName LIKE N'% (test)') <> 2
    THROW 50003, 'Test 3: nome non sovrascritto', 1;
PRINT 'OK  3 - attributo di tipo 1 sovrascritto';

-- 4. Fattura di oggi: versione corrente, storico invariato, calendario esteso da solo.
DECLARE @srcInvoice int, @newInvoice int = NEXT VALUE FOR [$(SourceDb)].Sequences.InvoiceID,
        @newLine int = NEXT VALUE FOR [$(SourceDb)].Sequences.InvoiceLineID;
SELECT @srcInvoice = MIN(InvoiceID) FROM [$(SourceDb)].Sales.Invoices WHERE CustomerID = @cust;

INSERT [$(SourceDb)].Sales.Invoices (InvoiceID, CustomerID, BillToCustomerID, DeliveryMethodID, ContactPersonID,
    AccountsPersonID, SalespersonPersonID, PackedByPersonID, InvoiceDate, IsCreditNote, TotalDryItems,
    TotalChillerItems, LastEditedBy, LastEditedWhen)
SELECT @newInvoice, CustomerID, BillToCustomerID, DeliveryMethodID, ContactPersonID, AccountsPersonID,
    SalespersonPersonID, PackedByPersonID, @today, 0, TotalDryItems, TotalChillerItems, LastEditedBy, SYSDATETIME()
FROM [$(SourceDb)].Sales.Invoices WHERE InvoiceID = @srcInvoice;
INSERT [$(SourceDb)].Sales.InvoiceLines (InvoiceLineID, InvoiceID, StockItemID, Description, PackageTypeID,
    Quantity, UnitPrice, TaxRate, TaxAmount, LineProfit, ExtendedPrice, LastEditedBy, LastEditedWhen)
SELECT TOP (1) @newLine, @newInvoice, StockItemID, Description, PackageTypeID, Quantity, UnitPrice, TaxRate,
    TaxAmount, LineProfit, ExtendedPrice, LastEditedBy, SYSDATETIME()
FROM [$(SourceDb)].Sales.InvoiceLines WHERE InvoiceID = @srcInvoice ORDER BY InvoiceLineID;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF NOT EXISTS (SELECT 1 FROM dw.FT_Sales AS f JOIN dw.DT_Customer AS c ON c.CustomerKey = f.CustomerKey
               WHERE f.InvoiceLineID = @newLine AND c.IsCurrent = 1 AND c.CustomerID = @cust)
    THROW 50004, 'Test 4: la nuova fattura non usa la versione corrente', 1;
IF EXISTS (SELECT 1 FROM dw.FT_Sales AS f JOIN dw.DT_Customer AS c ON c.CustomerKey = f.CustomerKey
           WHERE c.CustomerID = @cust AND c.IsCurrent = 1 AND f.InvoiceLineID <> @newLine)
    THROW 50004, 'Test 4: vendite passate spostate sulla versione nuova', 1;
IF NOT EXISTS (SELECT 1 FROM dw.DT_Date WHERE [Date] = DATEFROMPARTS(YEAR(@today), 12, 31))
    THROW 50004, 'Test 4: calendario non esteso', 1;
PRINT 'OK  4 - storico conservato e calendario esteso';

-- 5. Categoria prodotto: ogni articolo sta nel suo gruppo più specifico.
IF EXISTS (
    SELECT 1
    FROM dw.DT_Product AS p
    CROSS APPLY (SELECT TOP (1) g.StockGroupName
                 FROM [$(SourceDb)].Warehouse.StockItemStockGroups AS sg
                 JOIN [$(SourceDb)].Warehouse.StockGroups AS g ON g.StockGroupID = sg.StockGroupID
                 WHERE sg.StockItemID = p.StockItemID
                 ORDER BY (SELECT COUNT(*) FROM [$(SourceDb)].Warehouse.StockItemStockGroups AS n WHERE n.StockGroupID = g.StockGroupID),
                          g.StockGroupID) AS atteso
    WHERE p.CategoryName <> atteso.StockGroupName COLLATE DATABASE_DEFAULT)
    THROW 50005, 'Test 5: categoria prodotto errata', 1;
PRINT 'OK  5 - categoria prodotto';

-- 6. Modifica di una riga di fattura e di una d'ordine: si ricaricano solo quelle.
DECLARE @line int, @orderLine int;
SELECT @line = MIN(InvoiceLineID) FROM [$(SourceDb)].Sales.InvoiceLines;
SELECT @orderLine = MIN(OrderLineID) FROM [$(SourceDb)].Sales.OrderLines;
UPDATE [$(SourceDb)].Sales.InvoiceLines SET Quantity += 1, LastEditedWhen = SYSDATETIME() WHERE InvoiceLineID = @line;
UPDATE [$(SourceDb)].Sales.OrderLines SET Quantity += 1, LastEditedWhen = SYSDATETIME() WHERE OrderLineID = @orderLine;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM stg.Sales) <> 1 OR (SELECT COUNT(*) FROM stg.Orders) <> 1
    THROW 50006, 'Test 6: ricaricate righe in più o in meno', 1;
IF EXISTS (SELECT 1 FROM dw.FT_Sales AS f JOIN [$(SourceDb)].Sales.InvoiceLines AS l ON l.InvoiceLineID = f.InvoiceLineID
           WHERE f.InvoiceLineID = @line AND f.Quantity <> l.Quantity)
   OR EXISTS (SELECT 1 FROM dw.FT_Orders AS f JOIN [$(SourceDb)].Sales.OrderLines AS l ON l.OrderLineID = f.OrderLineID
           WHERE f.OrderLineID = @orderLine AND f.Quantity <> l.Quantity)
    THROW 50006, 'Test 6: valori non aggiornati', 1;
IF (SELECT TOP (1) RowsUpdated FROM etl.LoadLog WHERE ProcedureName = N'etl.usp_Load_FT_Sales' ORDER BY LoadId DESC) <> 1
    THROW 50006, 'Test 6: registro del caricamento errato', 1;
PRINT 'OK  6 - ricaricate solo le righe modificate';

-- 7. Modifica della sola testata: si ricaricano tutte le righe della fattura.
UPDATE [$(SourceDb)].Sales.Invoices SET LastEditedWhen = SYSDATETIME() WHERE InvoiceID = @srcInvoice;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM stg.Sales) <> (SELECT COUNT(*) FROM [$(SourceDb)].Sales.InvoiceLines WHERE InvoiceID = @srcInvoice)
    THROW 50007, 'Test 7: righe della fattura non ricaricate', 1;
PRINT 'OK  7 - testata modificata, righe ricaricate';

-- 8. Nessuna modifica: zero righe.
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF (SELECT COUNT(*) FROM stg.Sales) + (SELECT COUNT(*) FROM stg.Orders) <> 0
    THROW 50008, 'Test 8: ricaricate righe senza modifiche', 1;
PRINT 'OK  8 - nessuna riga ricaricata';

-- 9. Transazione chiusa in ritardo (LastEditedWhen precedente al watermark): la finestra la recupera.
DECLARE @wm datetime2(7) = (SELECT LastLoaded FROM etl.Watermark WHERE TableName = N'FT_Sales');
UPDATE [$(SourceDb)].Sales.InvoiceLines SET Quantity += 1, LastEditedWhen = DATEADD(minute, -2, @wm)
WHERE InvoiceLineID = @line;
EXEC etl.usp_Load_All;   -- finestra predefinita di 5 minuti
IF EXISTS (SELECT 1 FROM dw.FT_Sales AS f JOIN [$(SourceDb)].Sales.InvoiceLines AS l ON l.InvoiceLineID = f.InvoiceLineID
           WHERE f.InvoiceLineID = @line AND f.Quantity <> l.Quantity)
    THROW 50009, 'Test 9: modifica tardiva persa', 1;
PRINT 'OK  9 - modifica tardiva recuperata';

-- 10. Riga cancellata nella sorgente: rimossa dal data warehouse.
DELETE [$(SourceDb)].Sales.InvoiceLines WHERE InvoiceLineID = @newLine;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF EXISTS (SELECT 1 FROM dw.FT_Sales WHERE InvoiceLineID = @newLine)
    THROW 50010, 'Test 10: riga cancellata ancora presente', 1;
IF (SELECT TOP (1) RowsDeleted FROM etl.LoadLog WHERE ProcedureName = N'etl.usp_Load_FT_Sales' ORDER BY LoadId DESC) <> 1
    THROW 50010, 'Test 10: cancellazione non registrata', 1;
PRINT 'OK 10 - cancellazione propagata';

-- 11. Un ordine viene fatturato e consegnato: compaiono date e puntualità.
DECLARE @order int, @orderInvoice int = NEXT VALUE FOR [$(SourceDb)].Sequences.InvoiceID, @orderCust int;
SELECT TOP (1) @order = o.OrderID, @orderCust = o.CustomerID FROM [$(SourceDb)].Sales.Orders AS o
WHERE NOT EXISTS (SELECT 1 FROM [$(SourceDb)].Sales.Invoices AS i WHERE i.OrderID = o.OrderID)
  AND EXISTS (SELECT 1 FROM [$(SourceDb)].Sales.Invoices AS i WHERE i.CustomerID = o.CustomerID)
ORDER BY o.OrderID;
IF EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @order AND (IsInvoiced = 1 OR IsDelivered = 1))
    THROW 50011, 'Test 11: ordine di prova già fatturato', 1;
INSERT [$(SourceDb)].Sales.Invoices (InvoiceID, CustomerID, BillToCustomerID, OrderID, DeliveryMethodID, ContactPersonID,
    AccountsPersonID, SalespersonPersonID, PackedByPersonID, InvoiceDate, IsCreditNote, TotalDryItems, TotalChillerItems,
    ReturnedDeliveryData, LastEditedBy, LastEditedWhen)
SELECT TOP (1) @orderInvoice, CustomerID, BillToCustomerID, @order, DeliveryMethodID, ContactPersonID, AccountsPersonID,
    SalespersonPersonID, PackedByPersonID, @today, 0, TotalDryItems, TotalChillerItems,
    CONCAT(N'{"DeliveredWhen":"', CONVERT(char(10), @today, 126), N'T10:00:00","ReceivedBy":"test"}'), LastEditedBy, SYSDATETIME()
FROM [$(SourceDb)].Sales.Invoices WHERE CustomerID = @orderCust ORDER BY InvoiceID;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @order
           AND (IsInvoiced = 0 OR IsDelivered = 0 OR IsOnTime = 1 OR DeliveryDateKey <> @todayKey OR ISNULL(DaysLate, 0) <= 0))
    THROW 50011, 'Test 11: fattura e consegna non riportate sull''ordine', 1;
DELETE [$(SourceDb)].Sales.Invoices WHERE InvoiceID = @orderInvoice;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @order AND (IsInvoiced = 1 OR IsDelivered = 1))
    THROW 50011, 'Test 11: fattura cancellata ancora riportata sull''ordine', 1;
PRINT 'OK 11 - consegna, puntualità e fattura annullata';

-- 12. Backorder: il legame è sull'ordine precedente; il residuo va marcato anche se non è cambiato.
DECLARE @parent int, @child int;
SELECT TOP (1) @parent = OrderID FROM [$(SourceDb)].Sales.Orders AS o
WHERE o.BackorderOrderID IS NULL
  AND NOT EXISTS (SELECT 1 FROM [$(SourceDb)].Sales.Orders AS p WHERE p.BackorderOrderID = o.OrderID)
ORDER BY OrderID;
SELECT TOP (1) @child = OrderID FROM [$(SourceDb)].Sales.Orders AS o
WHERE o.OrderID > @parent AND o.BackorderOrderID IS NULL
  AND NOT EXISTS (SELECT 1 FROM [$(SourceDb)].Sales.Orders AS p WHERE p.BackorderOrderID = o.OrderID)
ORDER BY OrderID;
UPDATE [$(SourceDb)].Sales.Orders SET BackorderOrderID = @child, LastEditedWhen = SYSDATETIME() WHERE OrderID = @parent;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @child AND IsBackorderResidual = 0)
   OR EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @parent AND (HasBackorder = 0 OR IsBackorderResidual = 1))
    THROW 50012, 'Test 12: residuo di backorder non marcato', 1;
UPDATE [$(SourceDb)].Sales.Orders SET BackorderOrderID = NULL, LastEditedWhen = SYSDATETIME() WHERE OrderID = @parent;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
IF EXISTS (SELECT 1 FROM rpt.Orders WHERE OrderID = @child AND IsBackorderResidual = 1)
    THROW 50012, 'Test 12: residuo di backorder non rimosso', 1;
PRINT 'OK 12 - residuo di backorder riallineato';

-- 13. Errore durante il caricamento: dati e watermark invariati, errore registrato, blocco rilasciato.
ALTER TABLE dw.FT_Sales WITH NOCHECK ADD CONSTRAINT CK_Test_Quantity CHECK (Quantity < 1000000);
UPDATE [$(SourceDb)].Sales.InvoiceLines SET Quantity = 2000000, LastEditedWhen = SYSDATETIME() WHERE InvoiceLineID = @line;
DECLARE @rows int = (SELECT COUNT(*) FROM dw.FT_Sales), @failed bit = 0;
SET @wm = (SELECT LastLoaded FROM etl.Watermark WHERE TableName = N'FT_Sales');
SET XACT_ABORT OFF;
BEGIN TRY
    EXEC etl.usp_Load_All @LookbackMinutes = 0;
END TRY
BEGIN CATCH
    SET @failed = 1;
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH;
SET XACT_ABORT ON;
IF @failed = 0 THROW 50013, 'Test 13: il caricamento doveva fallire', 1;
IF (SELECT LastLoaded FROM etl.Watermark WHERE TableName = N'FT_Sales') <> @wm
   OR (SELECT COUNT(*) FROM dw.FT_Sales) <> @rows
    THROW 50013, 'Test 13: rollback incompleto', 1;
IF NOT EXISTS (SELECT 1 FROM etl.LoadLog WHERE ProcedureName = N'etl.usp_Load_FT_Sales' AND Status = 'Failed'
               AND ErrorMessage LIKE N'%CK_Test_Quantity%')
    THROW 50013, 'Test 13: errore non registrato', 1;
IF APPLOCK_MODE('public', 'etl.usp_Load_All', 'Session') <> 'NoLock'
    THROW 50013, 'Test 13: blocco non rilasciato', 1;
ALTER TABLE dw.FT_Sales DROP CONSTRAINT CK_Test_Quantity;
UPDATE [$(SourceDb)].Sales.InvoiceLines SET Quantity = 10, LastEditedWhen = SYSDATETIME() WHERE InvoiceLineID = @line;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
PRINT 'OK 13 - errore annullato e registrato';

-- 14. I controlli di qualità intercettano un dato mancante.
PRINT '(test 14: viene tolta una riga di vendita, le righe KO qui sotto sono attese)';
DELETE dw.FT_Sales WHERE InvoiceLineID = @line;
SET @failed = 0;
SET XACT_ABORT OFF;
BEGIN TRY
    EXEC etl.usp_Check_Quality;
END TRY
BEGIN CATCH
    SET @failed = 1;
END CATCH;
SET XACT_ABORT ON;
IF @failed = 0 THROW 50014, 'Test 14: i controlli non hanno rilevato la riga mancante', 1;
UPDATE [$(SourceDb)].Sales.InvoiceLines SET LastEditedWhen = SYSDATETIME() WHERE InvoiceLineID = @line;
EXEC etl.usp_Load_All @LookbackMinutes = 0;
INSERT @r EXEC etl.usp_Check_Quality;
PRINT 'OK 14 - controlli di qualità efficaci';

PRINT 'Tutte le prove superate';
GO
