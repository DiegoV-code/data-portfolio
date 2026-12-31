/*  Caricamento. etl.usp_Load_All esegue i tre passi; ogni passo è una transazione registrata in etl.LoadLog. */
USE [$(DwhDb)];
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_DT_Date
    @From date,
    @To   date
AS
BEGIN
    SET NOCOUNT ON;

    WITH n AS (
        SELECT TOP (DATEDIFF(day, @From, @To) + 1) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
        FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b),
    d AS (
        SELECT DATEADD(day, CAST(i AS int), @From) AS d,
               DATEDIFF(day, '19000101', DATEADD(day, CAST(i AS int), @From)) % 7 + 1 AS wd   -- 1 = lunedì
        FROM n)
    INSERT dw.DT_Date (DateKey, [Date], [Year], [Quarter], [Month], MonthName, MonthShortName, YearMonth,
                       YearMonthName, ISOWeek, WeekDayNumber, WeekDayName, IsWeekend)
    SELECT YEAR(d) * 10000 + MONTH(d) * 100 + DAY(d), d, YEAR(d), DATEPART(quarter, d), MONTH(d),
           CHOOSE(MONTH(d), N'gennaio', N'febbraio', N'marzo', N'aprile', N'maggio', N'giugno',
                            N'luglio', N'agosto', N'settembre', N'ottobre', N'novembre', N'dicembre'),
           CHOOSE(MONTH(d), N'gen', N'feb', N'mar', N'apr', N'mag', N'giu', N'lug', N'ago', N'set', N'ott', N'nov', N'dic'),
           CONVERT(char(7), d, 126),
           CONCAT(CHOOSE(MONTH(d), N'gen', N'feb', N'mar', N'apr', N'mag', N'giu', N'lug', N'ago', N'set', N'ott', N'nov', N'dic'),
                  N' ', YEAR(d)),
           DATEPART(iso_week, d),
           wd,
           CHOOSE(wd, N'lunedì', N'martedì', N'mercoledì', N'giovedì', N'venerdì', N'sabato', N'domenica'),
           IIF(wd >= 6, 1, 0)
    FROM d
    WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Date AS x WHERE x.[Date] = d.d);
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_Dimensions
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    DECLARE @LoadId int, @today date = CAST(SYSDATETIME() AS date),
            @extracted int = 0, @inserted int = 0, @updated int = 0;

    INSERT etl.LoadLog (ProcedureName) VALUES (N'etl.usp_Load_Dimensions');
    SET @LoadId = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRAN;

        -- Calendario: anni interi che coprono tutte le date presenti nella sorgente.
        DECLARE @min date, @max date;
        SELECT @min = MIN(d), @max = MAX(d)
        FROM (VALUES ((SELECT MIN(OrderDate) FROM src.Orders)),
                     ((SELECT MAX(OrderDate) FROM src.Orders)),
                     ((SELECT MAX(ExpectedDeliveryDate) FROM src.Orders)),
                     ((SELECT CAST(MAX(PickingCompletedWhen) AS date) FROM src.Orders WHERE PickingCompletedWhen IS NOT NULL)),
                     ((SELECT MIN(InvoiceDate) FROM src.Invoices)),
                     ((SELECT MAX(InvoiceDate) FROM src.Invoices)),
                     ((SELECT CAST(MAX(ConfirmedDeliveryTime) AS date) FROM src.Invoices WHERE ConfirmedDeliveryTime IS NOT NULL))) AS x(d);
        SET @min = DATEFROMPARTS(YEAR(@min), 1, 1);
        SET @max = DATEFROMPARTS(YEAR(@max), 12, 31);
        EXEC etl.usp_Load_DT_Date @min, @max;

        -- Staging
        TRUNCATE TABLE stg.Customer;
        INSERT stg.Customer (CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName,
                             StateProvinceName, SalesTerritory, CountryName)
        SELECT c.CustomerID, c.CustomerName, cc.CustomerCategoryName, ISNULL(bg.BuyingGroupName, N'Nessuno'),
               ci.CityName, sp.StateProvinceName, sp.SalesTerritory, co.CountryName
        FROM src.Customers AS c
        JOIN src.CustomerCategories AS cc ON cc.CustomerCategoryID = c.CustomerCategoryID
        LEFT JOIN src.BuyingGroups AS bg ON bg.BuyingGroupID = c.BuyingGroupID
        JOIN src.Cities AS ci ON ci.CityID = c.DeliveryCityID
        JOIN src.StateProvinces AS sp ON sp.StateProvinceID = ci.StateProvinceID
        JOIN src.Countries AS co ON co.CountryID = sp.CountryID;
        SET @extracted += @@ROWCOUNT;

        TRUNCATE TABLE stg.Product;
        WITH gruppi AS (
            SELECT StockGroupID, COUNT(*) AS Articoli FROM src.StockItemStockGroups GROUP BY StockGroupID),
        categoria AS (
            -- Un articolo può stare in più gruppi: la categoria è il gruppo più specifico (con meno articoli).
            SELECT sg.StockItemID, g.StockGroupName,
                   ROW_NUMBER() OVER (PARTITION BY sg.StockItemID ORDER BY n.Articoli, g.StockGroupID) AS rn
            FROM src.StockItemStockGroups AS sg
            JOIN src.StockGroups AS g ON g.StockGroupID = sg.StockGroupID
            JOIN gruppi AS n ON n.StockGroupID = sg.StockGroupID)
        INSERT stg.Product (StockItemID, ProductName, CategoryName, Color, Brand, Size, SupplierName, ListPrice)
        SELECT s.StockItemID, s.StockItemName, ISNULL(k.StockGroupName, N'Nessuna'), ISNULL(c.ColorName, N'N/D'),
               ISNULL(s.Brand, N'N/D'), ISNULL(s.Size, N'N/D'), su.SupplierName, s.UnitPrice
        FROM src.StockItems AS s
        LEFT JOIN categoria AS k ON k.StockItemID = s.StockItemID AND k.rn = 1
        LEFT JOIN src.Colors AS c ON c.ColorID = s.ColorID
        JOIN src.Suppliers AS su ON su.SupplierID = s.SupplierID;
        SET @extracted += @@ROWCOUNT;

        TRUNCATE TABLE stg.Salesperson;
        INSERT stg.Salesperson (PersonID, FullName)
        SELECT PersonID, FullName FROM src.People WHERE IsSalesperson = 1;
        SET @extracted += @@ROWCOUNT;

        -- Clienti, SCD 2. Il nome è un attributo di tipo 1: si sovrascrive su tutte le versioni.
        UPDATE d SET CustomerName = s.CustomerName, UpdatedLoadId = @LoadId
        FROM dw.DT_Customer AS d JOIN stg.Customer AS s ON s.CustomerID = d.CustomerID
        WHERE d.CustomerName <> s.CustomerName;
        SET @updated += @@ROWCOUNT;

        -- Una seconda modifica nello stesso giorno sovrascrive la versione di oggi.
        UPDATE d SET CategoryName = s.CategoryName, BuyingGroupName = s.BuyingGroupName, CityName = s.CityName,
                     StateProvinceName = s.StateProvinceName, SalesTerritory = s.SalesTerritory,
                     CountryName = s.CountryName, UpdatedLoadId = @LoadId
        FROM dw.DT_Customer AS d JOIN stg.Customer AS s ON s.CustomerID = d.CustomerID
        WHERE d.IsCurrent = 1 AND d.ValidFrom = @today
          AND EXISTS (SELECT s.CategoryName, s.BuyingGroupName, s.CityName, s.StateProvinceName, s.SalesTerritory, s.CountryName
                      EXCEPT
                      SELECT d.CategoryName, d.BuyingGroupName, d.CityName, d.StateProvinceName, d.SalesTerritory, d.CountryName);
        SET @updated += @@ROWCOUNT;

        UPDATE d SET IsCurrent = 0, ValidTo = DATEADD(day, -1, @today), UpdatedLoadId = @LoadId
        FROM dw.DT_Customer AS d JOIN stg.Customer AS s ON s.CustomerID = d.CustomerID
        WHERE d.IsCurrent = 1
          AND EXISTS (SELECT s.CategoryName, s.BuyingGroupName, s.CityName, s.StateProvinceName, s.SalesTerritory, s.CountryName
                      EXCEPT
                      SELECT d.CategoryName, d.BuyingGroupName, d.CityName, d.StateProvinceName, d.SalesTerritory, d.CountryName);
        SET @updated += @@ROWCOUNT;

        INSERT dw.DT_Customer (CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName, StateProvinceName,
                               SalesTerritory, CountryName, ValidFrom, ValidTo, IsCurrent, InsertedLoadId)
        SELECT s.CustomerID, s.CustomerName, s.CategoryName, s.BuyingGroupName, s.CityName, s.StateProvinceName,
               s.SalesTerritory, s.CountryName,
               IIF(EXISTS (SELECT 1 FROM dw.DT_Customer AS o WHERE o.CustomerID = s.CustomerID), @today, '19000101'),
               '99991231', 1, @LoadId
        FROM stg.Customer AS s
        WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Customer AS d WHERE d.CustomerID = s.CustomerID AND d.IsCurrent = 1);
        SET @inserted += @@ROWCOUNT;

        -- Fatti con data di oggi ancora legati alla versione appena chiusa: passano a quella corrente.
        DECLARE @todayKey int = YEAR(@today) * 10000 + MONTH(@today) * 100 + DAY(@today);
        UPDATE f SET CustomerKey = n.CustomerKey
        FROM dw.FT_Sales AS f
        JOIN dw.DT_Customer AS o ON o.CustomerKey = f.CustomerKey
        JOIN dw.DT_Customer AS n ON n.CustomerID = o.CustomerID AND n.IsCurrent = 1
        WHERE f.DateKey >= @todayKey AND o.ValidTo < @today;
        UPDATE f SET CustomerKey = n.CustomerKey
        FROM dw.FT_Orders AS f
        JOIN dw.DT_Customer AS o ON o.CustomerKey = f.CustomerKey
        JOIN dw.DT_Customer AS n ON n.CustomerID = o.CustomerID AND n.IsCurrent = 1
        WHERE f.OrderDateKey >= @todayKey AND o.ValidTo < @today;

        -- Prodotti e venditori, SCD 1: si aggiornano solo le righe davvero cambiate.
        UPDATE d SET ProductName = s.ProductName, CategoryName = s.CategoryName, Color = s.Color, Brand = s.Brand,
                     Size = s.Size, SupplierName = s.SupplierName, ListPrice = s.ListPrice, UpdatedLoadId = @LoadId
        FROM dw.DT_Product AS d JOIN stg.Product AS s ON s.StockItemID = d.StockItemID
        WHERE EXISTS (SELECT s.ProductName, s.CategoryName, s.Color, s.Brand, s.Size, s.SupplierName, s.ListPrice
                      EXCEPT
                      SELECT d.ProductName, d.CategoryName, d.Color, d.Brand, d.Size, d.SupplierName, d.ListPrice);
        SET @updated += @@ROWCOUNT;

        INSERT dw.DT_Product (StockItemID, ProductName, CategoryName, Color, Brand, Size, SupplierName, ListPrice, InsertedLoadId)
        SELECT s.StockItemID, s.ProductName, s.CategoryName, s.Color, s.Brand, s.Size, s.SupplierName, s.ListPrice, @LoadId
        FROM stg.Product AS s
        WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Product AS d WHERE d.StockItemID = s.StockItemID);
        SET @inserted += @@ROWCOUNT;

        UPDATE d SET FullName = s.FullName, UpdatedLoadId = @LoadId
        FROM dw.DT_Salesperson AS d JOIN stg.Salesperson AS s ON s.PersonID = d.PersonID
        WHERE d.FullName <> s.FullName;
        SET @updated += @@ROWCOUNT;

        INSERT dw.DT_Salesperson (PersonID, FullName, InsertedLoadId)
        SELECT s.PersonID, s.FullName, @LoadId FROM stg.Salesperson AS s
        WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Salesperson AS d WHERE d.PersonID = s.PersonID);
        SET @inserted += @@ROWCOUNT;

        COMMIT;
        UPDATE etl.LoadLog SET Status = 'Succeeded', FinishedAt = SYSDATETIME(), RowsExtracted = @extracted,
                               RowsInserted = @inserted, RowsUpdated = @updated, RowsDeleted = 0
        WHERE LoadId = @LoadId;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        UPDATE etl.LoadLog SET Status = 'Failed', FinishedAt = SYSDATETIME(), ErrorMessage = LEFT(ERROR_MESSAGE(), 4000)
        WHERE LoadId = @LoadId;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_FT_Sales
    @To              datetime2(7) = NULL,
    @LookbackMinutes int = 5
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    SET @To = ISNULL(@To, SYSDATETIME());
    DECLARE @LoadId int, @since datetime2(7), @extracted int, @updated int, @inserted int, @deleted int;

    INSERT etl.LoadLog (ProcedureName) VALUES (N'etl.usp_Load_FT_Sales');
    SET @LoadId = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRAN;
        -- La finestra di sovrapposizione recupera le transazioni chiuse dopo il caricamento precedente.
        SELECT @since = DATEADD(minute, -@LookbackMinutes, LastLoaded)
        FROM etl.Watermark WITH (UPDLOCK) WHERE TableName = N'FT_Sales';

        TRUNCATE TABLE stg.Sales;
        INSERT stg.Sales (InvoiceLineID, InvoiceID, OrderID, InvoiceDate, CustomerID, SalespersonID, StockItemID,
                          Quantity, UnitPrice, TaxAmount, TotalAmount, Profit)
        SELECT l.InvoiceLineID, i.InvoiceID, i.OrderID, i.InvoiceDate, i.CustomerID, i.SalespersonPersonID, l.StockItemID,
               l.Quantity, l.UnitPrice, l.TaxAmount, l.ExtendedPrice, l.LineProfit
        FROM src.InvoiceLines AS l
        JOIN src.Invoices AS i ON i.InvoiceID = l.InvoiceID
        WHERE (l.LastEditedWhen > @since AND l.LastEditedWhen <= @To)
           OR (i.LastEditedWhen > @since AND i.LastEditedWhen <= @To);
        SET @extracted = @@ROWCOUNT;

        -- Righe cancellate nella sorgente.
        DELETE f FROM dw.FT_Sales AS f
        WHERE NOT EXISTS (SELECT 1 FROM src.InvoiceLines AS l WHERE l.InvoiceLineID = f.InvoiceLineID);
        SET @deleted = @@ROWCOUNT;

        DELETE f FROM dw.FT_Sales AS f
        WHERE EXISTS (SELECT 1 FROM stg.Sales AS s WHERE s.InvoiceLineID = f.InvoiceLineID);
        SET @updated = @@ROWCOUNT;

        INSERT dw.FT_Sales (InvoiceLineID, InvoiceID, OrderID, DateKey, CustomerKey, ProductKey, SalespersonKey,
                            Quantity, UnitPrice, TaxAmount, TotalAmount, Profit, LoadId)
        SELECT s.InvoiceLineID, s.InvoiceID, s.OrderID,
               YEAR(s.InvoiceDate) * 10000 + MONTH(s.InvoiceDate) * 100 + DAY(s.InvoiceDate),
               ISNULL(c.CustomerKey, -1), ISNULL(p.ProductKey, -1), ISNULL(v.SalespersonKey, -1),
               s.Quantity, s.UnitPrice, s.TaxAmount, s.TotalAmount, s.Profit, @LoadId
        FROM stg.Sales AS s
        LEFT JOIN dw.DT_Customer AS c ON c.CustomerID = s.CustomerID AND s.InvoiceDate BETWEEN c.ValidFrom AND c.ValidTo
        LEFT JOIN dw.DT_Product AS p ON p.StockItemID = s.StockItemID
        LEFT JOIN dw.DT_Salesperson AS v ON v.PersonID = s.SalespersonID;
        SET @inserted = @@ROWCOUNT - @updated;

        UPDATE etl.Watermark SET LastLoaded = @To, LoadId = @LoadId WHERE TableName = N'FT_Sales';
        COMMIT;

        UPDATE etl.LoadLog SET Status = 'Succeeded', FinishedAt = SYSDATETIME(), RowsExtracted = @extracted,
                               RowsInserted = @inserted, RowsUpdated = @updated, RowsDeleted = @deleted
        WHERE LoadId = @LoadId;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        UPDATE etl.LoadLog SET Status = 'Failed', FinishedAt = SYSDATETIME(), ErrorMessage = LEFT(ERROR_MESSAGE(), 4000)
        WHERE LoadId = @LoadId;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_FT_Orders
    @To              datetime2(7) = NULL,
    @LookbackMinutes int = 5
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    SET @To = ISNULL(@To, SYSDATETIME());
    DECLARE @LoadId int, @since datetime2(7), @extracted int, @updated int, @inserted int, @deleted int;

    INSERT etl.LoadLog (ProcedureName) VALUES (N'etl.usp_Load_FT_Orders');
    SET @LoadId = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRAN;
        SELECT @since = DATEADD(minute, -@LookbackMinutes, LastLoaded)
        FROM etl.Watermark WITH (UPDLOCK) WHERE TableName = N'FT_Orders';

        -- La riga d'ordine si ricarica anche se cambiano la testata o la fattura (spedizione, consegna).
        TRUNCATE TABLE stg.Orders;
        INSERT stg.Orders (OrderLineID, OrderID, OrderDate, ExpectedDeliveryDate, PickingDate, InvoiceDate, DeliveryDate,
                           CustomerID, SalespersonID, StockItemID, Quantity, PickedQuantity, UnitPrice, HasBackorder,
                           IsBackorderResidual)
        SELECT l.OrderLineID, o.OrderID, o.OrderDate, o.ExpectedDeliveryDate, CAST(o.PickingCompletedWhen AS date),
               i.InvoiceDate, CAST(i.ConfirmedDeliveryTime AS date), o.CustomerID, o.SalespersonPersonID,
               l.StockItemID, l.Quantity, l.PickedQuantity, l.UnitPrice, IIF(o.BackorderOrderID IS NULL, 0, 1),
               IIF(r.OrderID IS NULL, 0, 1)
        FROM src.OrderLines AS l
        JOIN src.Orders AS o ON o.OrderID = l.OrderID
        LEFT JOIN (SELECT DISTINCT BackorderOrderID AS OrderID FROM src.Orders
                   WHERE BackorderOrderID IS NOT NULL) AS r ON r.OrderID = o.OrderID
        OUTER APPLY (SELECT TOP (1) x.InvoiceDate, x.ConfirmedDeliveryTime, x.LastEditedWhen
                     FROM src.Invoices AS x WHERE x.OrderID = o.OrderID ORDER BY x.InvoiceID DESC) AS i
        WHERE (l.LastEditedWhen > @since AND l.LastEditedWhen <= @To)
           OR (o.LastEditedWhen > @since AND o.LastEditedWhen <= @To)
           OR (i.LastEditedWhen > @since AND i.LastEditedWhen <= @To);
        SET @extracted = @@ROWCOUNT;

        DELETE f FROM dw.FT_Orders AS f
        WHERE NOT EXISTS (SELECT 1 FROM src.OrderLines AS l WHERE l.OrderLineID = f.OrderLineID);
        SET @deleted = @@ROWCOUNT;

        -- Fattura cancellata: l'ordine torna non fatturato e non consegnato.
        UPDATE f SET InvoiceDateKey = NULL, DeliveryDateKey = NULL, LoadId = @LoadId
        FROM dw.FT_Orders AS f
        WHERE f.InvoiceDateKey IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM src.Invoices AS i WHERE i.OrderID = f.OrderID);

        DELETE f FROM dw.FT_Orders AS f
        WHERE EXISTS (SELECT 1 FROM stg.Orders AS s WHERE s.OrderLineID = f.OrderLineID);
        SET @updated = @@ROWCOUNT;

        INSERT dw.FT_Orders (OrderLineID, OrderID, OrderDateKey, ExpectedDeliveryDateKey, PickingDateKey, InvoiceDateKey,
                             DeliveryDateKey, CustomerKey, ProductKey, SalespersonKey, Quantity, PickedQuantity,
                             UnitPrice, HasBackorder, IsBackorderResidual, LoadId)
        SELECT s.OrderLineID, s.OrderID,
               YEAR(s.OrderDate) * 10000 + MONTH(s.OrderDate) * 100 + DAY(s.OrderDate),
               YEAR(s.ExpectedDeliveryDate) * 10000 + MONTH(s.ExpectedDeliveryDate) * 100 + DAY(s.ExpectedDeliveryDate),
               YEAR(s.PickingDate) * 10000 + MONTH(s.PickingDate) * 100 + DAY(s.PickingDate),
               YEAR(s.InvoiceDate) * 10000 + MONTH(s.InvoiceDate) * 100 + DAY(s.InvoiceDate),
               YEAR(s.DeliveryDate) * 10000 + MONTH(s.DeliveryDate) * 100 + DAY(s.DeliveryDate),
               ISNULL(c.CustomerKey, -1), ISNULL(p.ProductKey, -1), ISNULL(v.SalespersonKey, -1),
               s.Quantity, s.PickedQuantity, s.UnitPrice, s.HasBackorder, s.IsBackorderResidual, @LoadId
        FROM stg.Orders AS s
        LEFT JOIN dw.DT_Customer AS c ON c.CustomerID = s.CustomerID AND s.OrderDate BETWEEN c.ValidFrom AND c.ValidTo
        LEFT JOIN dw.DT_Product AS p ON p.StockItemID = s.StockItemID
        LEFT JOIN dw.DT_Salesperson AS v ON v.PersonID = s.SalespersonID;
        SET @inserted = @@ROWCOUNT - @updated;

        -- Il legame con il residuo è scritto sull'ordine precedente: il residuo va riallineato anche
        -- quando le sue righe non sono cambiate. Dopo un caricamento completo non tocca nessuna riga.
        UPDATE f SET IsBackorderResidual = IIF(r.OrderID IS NULL, 0, 1), LoadId = @LoadId
        FROM dw.FT_Orders AS f
        LEFT JOIN (SELECT DISTINCT BackorderOrderID AS OrderID FROM src.Orders
                   WHERE BackorderOrderID IS NOT NULL) AS r ON r.OrderID = f.OrderID
        WHERE f.IsBackorderResidual <> IIF(r.OrderID IS NULL, 0, 1);

        UPDATE etl.Watermark SET LastLoaded = @To, LoadId = @LoadId WHERE TableName = N'FT_Orders';
        COMMIT;

        UPDATE etl.LoadLog SET Status = 'Succeeded', FinishedAt = SYSDATETIME(), RowsExtracted = @extracted,
                               RowsInserted = @inserted, RowsUpdated = @updated, RowsDeleted = @deleted
        WHERE LoadId = @LoadId;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        UPDATE etl.LoadLog SET Status = 'Failed', FinishedAt = SYSDATETIME(), ErrorMessage = LEFT(ERROR_MESSAGE(), 4000)
        WHERE LoadId = @LoadId;
        THROW;
    END CATCH
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_All
    @LookbackMinutes int = 5
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @lock int;
    EXEC @lock = sys.sp_getapplock @Resource = N'etl.usp_Load_All', @LockMode = 'Exclusive',
                                   @LockOwner = 'Session', @LockTimeout = 0;
    IF @lock < 0 THROW 51000, N'Un altro caricamento è già in corso.', 1;

    BEGIN TRY
        -- Fissato prima delle dimensioni: ogni fatto letto ha già il suo cliente e il suo prodotto.
        DECLARE @To datetime2(7) = SYSDATETIME();
        EXEC etl.usp_Load_Dimensions;
        EXEC etl.usp_Load_FT_Sales @To, @LookbackMinutes;
        EXEC etl.usp_Load_FT_Orders @To, @LookbackMinutes;
        EXEC sys.sp_releaseapplock @Resource = N'etl.usp_Load_All', @LockOwner = 'Session';
    END TRY
    BEGIN CATCH
        EXEC sys.sp_releaseapplock @Resource = N'etl.usp_Load_All', @LockOwner = 'Session';
        THROW;
    END CATCH
END
GO
