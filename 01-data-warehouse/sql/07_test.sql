-- Prove di SCD 2 e caricamento incrementale.
-- ATTENZIONE: modifica WideWorldImporters. Eseguire su una copia locale e ripristinare il backup al termine.
-- Si esegue una sola volta, su un data warehouse appena caricato: sqlcmd -b -i 07_test.sql
USE WWI_DWH;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @today date = CAST(SYSDATETIME() AS date);
DECLARE @cust int, @cat1 int, @cat2 int, @catName nvarchar(50), @oldName nvarchar(50);
DECLARE @msg nvarchar(200);

-- Cliente di prova: il primo con vendite.
SELECT @cust = MIN(CustomerID) FROM WideWorldImporters.Sales.Invoices;
SELECT @cat1 = c.CustomerCategoryID, @oldName = cc.CustomerCategoryName
FROM WideWorldImporters.Sales.Customers c
JOIN WideWorldImporters.Sales.CustomerCategories cc ON cc.CustomerCategoryID = c.CustomerCategoryID
WHERE c.CustomerID = @cust;

EXEC etl.usp_Load_All;

-- 1. Cambio di categoria: nuova versione da oggi, la vecchia chiusa a ieri.
SELECT TOP (1) @cat2 = CustomerCategoryID, @catName = CustomerCategoryName
FROM WideWorldImporters.Sales.CustomerCategories WHERE CustomerCategoryID <> @cat1 ORDER BY CustomerCategoryID;
UPDATE WideWorldImporters.Sales.Customers SET CustomerCategoryID = @cat2 WHERE CustomerID = @cust;
EXEC etl.usp_Load_All;

IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
    THROW 50001, 'Test 1: attese 2 versioni', 1;
IF NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 0
               AND CategoryName = @oldName AND ValidTo = DATEADD(day, -1, @today))
    THROW 50001, 'Test 1: versione precedente non chiusa a ieri', 1;
IF NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 1
               AND CategoryName = @catName AND ValidFrom = @today)
    THROW 50001, 'Test 1: nuova versione errata', 1;
PRINT 'OK 1 - nuova versione del cliente';

-- 2. Secondo cambio nello stesso giorno: la versione di oggi viene aggiornata.
SELECT TOP (1) @cat2 = CustomerCategoryID, @catName = CustomerCategoryName
FROM WideWorldImporters.Sales.CustomerCategories
WHERE CustomerCategoryID NOT IN (@cat1, @cat2) ORDER BY CustomerCategoryID;
UPDATE WideWorldImporters.Sales.Customers SET CustomerCategoryID = @cat2 WHERE CustomerID = @cust;
EXEC etl.usp_Load_All;

IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
   OR NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerID = @cust AND IsCurrent = 1 AND CategoryName = @catName)
    THROW 50002, 'Test 2: la versione di oggi non e stata aggiornata', 1;
PRINT 'OK 2 - stessa giornata, nessuna terza versione';

-- 3. Cambio del solo nome: sovrascritto su tutte le versioni.
UPDATE WideWorldImporters.Sales.Customers SET CustomerName = CustomerName + N' (test)' WHERE CustomerID = @cust;
EXEC etl.usp_Load_All;

IF (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust) <> 2
   OR (SELECT COUNT(*) FROM dw.DT_Customer WHERE CustomerID = @cust AND CustomerName LIKE N'% (test)') <> 2
    THROW 50003, 'Test 3: il nome non e stato sovrascritto', 1;
PRINT 'OK 3 - nome sovrascritto';

-- 4. Fattura di oggi: si lega alla versione nuova, le vecchie restano sulla precedente.
DECLARE @srcInvoice int, @newInvoice int = NEXT VALUE FOR WideWorldImporters.Sequences.InvoiceID,
        @newLine int = NEXT VALUE FOR WideWorldImporters.Sequences.InvoiceLineID;
SELECT @srcInvoice = MIN(InvoiceID) FROM WideWorldImporters.Sales.Invoices WHERE CustomerID = @cust;

INSERT WideWorldImporters.Sales.Invoices (InvoiceID, CustomerID, BillToCustomerID, DeliveryMethodID, ContactPersonID,
    AccountsPersonID, SalespersonPersonID, PackedByPersonID, InvoiceDate, IsCreditNote, TotalDryItems,
    TotalChillerItems, LastEditedBy, LastEditedWhen)
SELECT @newInvoice, CustomerID, BillToCustomerID, DeliveryMethodID, ContactPersonID, AccountsPersonID,
    SalespersonPersonID, PackedByPersonID, @today, 0, TotalDryItems, TotalChillerItems, LastEditedBy, SYSDATETIME()
FROM WideWorldImporters.Sales.Invoices WHERE InvoiceID = @srcInvoice;

INSERT WideWorldImporters.Sales.InvoiceLines (InvoiceLineID, InvoiceID, StockItemID, Description, PackageTypeID,
    Quantity, UnitPrice, TaxRate, TaxAmount, LineProfit, ExtendedPrice, LastEditedBy, LastEditedWhen)
SELECT TOP (1) @newLine, @newInvoice, StockItemID, Description, PackageTypeID, Quantity, UnitPrice, TaxRate,
    TaxAmount, LineProfit, ExtendedPrice, LastEditedBy, SYSDATETIME()
FROM WideWorldImporters.Sales.InvoiceLines WHERE InvoiceID = @srcInvoice ORDER BY InvoiceLineID;
EXEC etl.usp_Load_All;

IF NOT EXISTS (SELECT 1 FROM dw.FT_Sales f JOIN dw.DT_Customer c ON c.CustomerKey = f.CustomerKey
               WHERE f.InvoiceLineID = @newLine AND c.IsCurrent = 1 AND c.CustomerID = @cust)
    THROW 50004, 'Test 4: la nuova fattura non usa la versione corrente', 1;
IF EXISTS (SELECT 1 FROM dw.FT_Sales f JOIN dw.DT_Customer c ON c.CustomerKey = f.CustomerKey
           WHERE c.CustomerID = @cust AND c.IsCurrent = 1 AND f.InvoiceLineID <> @newLine)
    THROW 50004, 'Test 4: vendite passate spostate sulla versione nuova', 1;
PRINT 'OK 4 - storico delle vendite conservato';

-- 5. Modifica di una riga di fattura e di una riga d'ordine: si ricaricano solo quelle.
DECLARE @line int, @orderLine int;
SELECT @line = MIN(InvoiceLineID) FROM WideWorldImporters.Sales.InvoiceLines;
SELECT @orderLine = MIN(OrderLineID) FROM WideWorldImporters.Sales.OrderLines;
UPDATE WideWorldImporters.Sales.InvoiceLines SET Quantity = Quantity + 1, LastEditedWhen = SYSDATETIME()
WHERE InvoiceLineID = @line;
UPDATE WideWorldImporters.Sales.OrderLines SET PickedQuantity = 0, Quantity = Quantity + 1, LastEditedWhen = SYSDATETIME()
WHERE OrderLineID = @orderLine;
EXEC etl.usp_Load_All;

IF (SELECT COUNT(*) FROM stg.Sales) <> 1 OR (SELECT COUNT(*) FROM stg.Orders) <> 1
    THROW 50005, 'Test 5: ricaricate righe in piu o in meno', 1;
IF EXISTS (SELECT 1 FROM dw.FT_Sales f JOIN WideWorldImporters.Sales.InvoiceLines l ON l.InvoiceLineID = f.InvoiceLineID
           WHERE f.InvoiceLineID = @line AND f.Quantity <> l.Quantity)
   OR EXISTS (SELECT 1 FROM dw.FT_Orders f JOIN WideWorldImporters.Sales.OrderLines l ON l.OrderLineID = f.OrderLineID
           WHERE f.OrderLineID = @orderLine AND (f.Quantity <> l.Quantity OR f.PickedQuantity <> l.PickedQuantity))
    THROW 50005, 'Test 5: valori non aggiornati', 1;
PRINT 'OK 5 - ricaricate solo le righe modificate';

-- 6. Modifica della sola testata: si ricaricano tutte le righe della fattura.
UPDATE WideWorldImporters.Sales.Invoices SET LastEditedWhen = SYSDATETIME() WHERE InvoiceID = @srcInvoice;
EXEC etl.usp_Load_All;

IF (SELECT COUNT(*) FROM stg.Sales) <>
   (SELECT COUNT(*) FROM WideWorldImporters.Sales.InvoiceLines WHERE InvoiceID = @srcInvoice)
    THROW 50006, 'Test 6: righe della fattura non ricaricate', 1;
PRINT 'OK 6 - testata modificata, righe ricaricate';

-- 7. Nessuna modifica: zero righe.
EXEC etl.usp_Load_All;
IF (SELECT COUNT(*) FROM stg.Sales) + (SELECT COUNT(*) FROM stg.Orders) <> 0
    THROW 50007, 'Test 7: ricaricate righe senza modifiche', 1;
PRINT 'OK 7 - nessuna riga ricaricata';

-- 8. Errore durante il caricamento (data fuori calendario): dati e watermark invariati.
DECLARE @wm datetime2(7), @rows int;
SELECT @wm = LastLoaded FROM etl.Watermark WHERE TableName = N'FT_Sales';
SELECT @rows = COUNT(*) FROM dw.FT_Sales;
UPDATE WideWorldImporters.Sales.Invoices SET InvoiceDate = '20310101', LastEditedWhen = SYSDATETIME()
WHERE InvoiceID = @newInvoice;

DECLARE @failed bit = 0;
BEGIN TRY
    EXEC etl.usp_Load_FT_Sales;
END TRY
BEGIN CATCH
    SET @failed = 1;
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH;

IF @failed = 0 THROW 50008, 'Test 8: il caricamento doveva fallire', 1;
IF (SELECT LastLoaded FROM etl.Watermark WHERE TableName = N'FT_Sales') <> @wm
   OR (SELECT COUNT(*) FROM dw.FT_Sales) <> @rows
    THROW 50008, 'Test 8: rollback incompleto', 1;

UPDATE WideWorldImporters.Sales.Invoices SET InvoiceDate = @today, LastEditedWhen = SYSDATETIME()
WHERE InvoiceID = @newInvoice;
EXEC etl.usp_Load_All;
PRINT 'OK 8 - errore annullato senza perdite';
PRINT 'Tutte le prove superate';
GO
