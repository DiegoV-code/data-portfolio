USE WWI_DWH;
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_Dimensions
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    DECLARE @today date = CAST(SYSDATETIME() AS date);
    BEGIN TRAN;

    TRUNCATE TABLE stg.Customer;
    INSERT stg.Customer
    SELECT c.CustomerID, c.CustomerName, cc.CustomerCategoryName, ISNULL(bg.BuyingGroupName, N'Nessuno'),
           ci.CityName, sp.StateProvinceName, sp.SalesTerritory, co.CountryName
    FROM WideWorldImporters.Sales.Customers c
    JOIN WideWorldImporters.Sales.CustomerCategories cc ON cc.CustomerCategoryID = c.CustomerCategoryID
    LEFT JOIN WideWorldImporters.Sales.BuyingGroups bg ON bg.BuyingGroupID = c.BuyingGroupID
    JOIN WideWorldImporters.Application.Cities ci ON ci.CityID = c.DeliveryCityID
    JOIN WideWorldImporters.Application.StateProvinces sp ON sp.StateProvinceID = ci.StateProvinceID
    JOIN WideWorldImporters.Application.Countries co ON co.CountryID = sp.CountryID;

    TRUNCATE TABLE stg.Product;
    INSERT stg.Product
    SELECT s.StockItemID, s.StockItemName, ISNULL(c.ColorName, N'N/D'), ISNULL(s.Brand, N'N/D'),
           ISNULL(s.Size, N'N/D'), su.SupplierName, s.UnitPrice
    FROM WideWorldImporters.Warehouse.StockItems s
    LEFT JOIN WideWorldImporters.Warehouse.Colors c ON c.ColorID = s.ColorID
    JOIN WideWorldImporters.Purchasing.Suppliers su ON su.SupplierID = s.SupplierID;

    TRUNCATE TABLE stg.Salesperson;
    INSERT stg.Salesperson
    SELECT PersonID, FullName FROM WideWorldImporters.Application.People WHERE IsSalesperson = 1;

    -- Clienti, SCD 2: il nome si sovrascrive, gli altri attributi aprono una nuova versione.
    UPDATE d SET CustomerName = s.CustomerName
    FROM dw.DT_Customer d JOIN stg.Customer s ON s.CustomerID = d.CustomerID
    WHERE d.CustomerName <> s.CustomerName;

    -- Una modifica nello stesso giorno della versione corrente la sovrascrive.
    UPDATE d SET CategoryName = s.CategoryName, BuyingGroupName = s.BuyingGroupName, CityName = s.CityName,
                 StateProvinceName = s.StateProvinceName, SalesTerritory = s.SalesTerritory,
                 CountryName = s.CountryName
    FROM dw.DT_Customer d JOIN stg.Customer s ON s.CustomerID = d.CustomerID
    WHERE d.IsCurrent = 1 AND d.ValidFrom = @today;

    UPDATE d SET IsCurrent = 0, ValidTo = DATEADD(day, -1, @today)
    FROM dw.DT_Customer d JOIN stg.Customer s ON s.CustomerID = d.CustomerID
    WHERE d.IsCurrent = 1
      AND EXISTS (SELECT s.CategoryName, s.BuyingGroupName, s.CityName, s.StateProvinceName,
                         s.SalesTerritory, s.CountryName
                  EXCEPT
                  SELECT d.CategoryName, d.BuyingGroupName, d.CityName, d.StateProvinceName,
                         d.SalesTerritory, d.CountryName);

    INSERT dw.DT_Customer (CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName,
                           StateProvinceName, SalesTerritory, CountryName, ValidFrom, ValidTo, IsCurrent)
    SELECT s.CustomerID, s.CustomerName, s.CategoryName, s.BuyingGroupName, s.CityName,
           s.StateProvinceName, s.SalesTerritory, s.CountryName,
           IIF(EXISTS (SELECT 1 FROM dw.DT_Customer o WHERE o.CustomerID = s.CustomerID), @today, '19000101'),
           '99991231', 1
    FROM stg.Customer s
    WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Customer d WHERE d.CustomerID = s.CustomerID AND d.IsCurrent = 1);

    UPDATE d SET ProductName = s.ProductName, Color = s.Color, Brand = s.Brand, Size = s.Size,
                 SupplierName = s.SupplierName, ListPrice = s.ListPrice
    FROM dw.DT_Product d JOIN stg.Product s ON s.StockItemID = d.StockItemID;

    INSERT dw.DT_Product (StockItemID, ProductName, Color, Brand, Size, SupplierName, ListPrice)
    SELECT s.StockItemID, s.ProductName, s.Color, s.Brand, s.Size, s.SupplierName, s.ListPrice
    FROM stg.Product s
    WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Product d WHERE d.StockItemID = s.StockItemID);

    UPDATE d SET FullName = s.FullName
    FROM dw.DT_Salesperson d JOIN stg.Salesperson s ON s.PersonID = d.PersonID;

    INSERT dw.DT_Salesperson (PersonID, FullName)
    SELECT s.PersonID, s.FullName FROM stg.Salesperson s
    WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Salesperson d WHERE d.PersonID = s.PersonID);

    COMMIT;
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_FT_Sales
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    DECLARE @from datetime2(7), @to datetime2(7) = SYSDATETIME();
    BEGIN TRAN;
    SELECT @from = LastLoaded FROM etl.Watermark WITH (UPDLOCK) WHERE TableName = N'FT_Sales';

    TRUNCATE TABLE stg.Sales;
    INSERT stg.Sales
    SELECT l.InvoiceLineID, i.InvoiceID, i.InvoiceDate, i.CustomerID, i.SalespersonPersonID, l.StockItemID,
           l.Quantity, l.UnitPrice, l.TaxAmount, l.ExtendedPrice, l.LineProfit
    FROM WideWorldImporters.Sales.InvoiceLines l
    JOIN WideWorldImporters.Sales.Invoices i ON i.InvoiceID = l.InvoiceID
    WHERE (l.LastEditedWhen > @from AND l.LastEditedWhen <= @to)
       OR (i.LastEditedWhen > @from AND i.LastEditedWhen <= @to);

    DELETE f FROM dw.FT_Sales f JOIN stg.Sales s ON s.InvoiceLineID = f.InvoiceLineID;

    INSERT dw.FT_Sales
    SELECT s.InvoiceLineID, s.InvoiceID, CONVERT(int, CONVERT(char(8), s.InvoiceDate, 112)),
           ISNULL(c.CustomerKey, -1), ISNULL(p.ProductKey, -1), ISNULL(v.SalespersonKey, -1),
           s.Quantity, s.UnitPrice, s.TaxAmount, s.TotalAmount, s.Profit
    FROM stg.Sales s
    LEFT JOIN dw.DT_Customer c ON c.CustomerID = s.CustomerID AND s.InvoiceDate BETWEEN c.ValidFrom AND c.ValidTo
    LEFT JOIN dw.DT_Product p ON p.StockItemID = s.StockItemID
    LEFT JOIN dw.DT_Salesperson v ON v.PersonID = s.SalespersonID;

    UPDATE etl.Watermark SET LastLoaded = @to WHERE TableName = N'FT_Sales';
    COMMIT;
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_FT_Orders
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;
    DECLARE @from datetime2(7), @to datetime2(7) = SYSDATETIME();
    BEGIN TRAN;
    SELECT @from = LastLoaded FROM etl.Watermark WITH (UPDLOCK) WHERE TableName = N'FT_Orders';

    TRUNCATE TABLE stg.Orders;
    INSERT stg.Orders
    SELECT l.OrderLineID, o.OrderID, o.OrderDate, o.ExpectedDeliveryDate, o.CustomerID, o.SalespersonPersonID,
           l.StockItemID, l.Quantity, l.PickedQuantity, l.UnitPrice
    FROM WideWorldImporters.Sales.OrderLines l
    JOIN WideWorldImporters.Sales.Orders o ON o.OrderID = l.OrderID
    WHERE (l.LastEditedWhen > @from AND l.LastEditedWhen <= @to)
       OR (o.LastEditedWhen > @from AND o.LastEditedWhen <= @to);

    DELETE f FROM dw.FT_Orders f JOIN stg.Orders s ON s.OrderLineID = f.OrderLineID;

    INSERT dw.FT_Orders
    SELECT s.OrderLineID, s.OrderID, CONVERT(int, CONVERT(char(8), s.OrderDate, 112)),
           CONVERT(int, CONVERT(char(8), s.ExpectedDeliveryDate, 112)),
           ISNULL(c.CustomerKey, -1), ISNULL(p.ProductKey, -1), ISNULL(v.SalespersonKey, -1),
           s.Quantity, s.PickedQuantity, s.UnitPrice
    FROM stg.Orders s
    LEFT JOIN dw.DT_Customer c ON c.CustomerID = s.CustomerID AND s.OrderDate BETWEEN c.ValidFrom AND c.ValidTo
    LEFT JOIN dw.DT_Product p ON p.StockItemID = s.StockItemID
    LEFT JOIN dw.DT_Salesperson v ON v.PersonID = s.SalespersonID;

    UPDATE etl.Watermark SET LastLoaded = @to WHERE TableName = N'FT_Orders';
    COMMIT;
END
GO
CREATE OR ALTER PROCEDURE etl.usp_Load_All
AS
BEGIN
    SET NOCOUNT ON;
    EXEC etl.usp_Load_Dimensions;
    EXEC etl.usp_Load_FT_Sales;
    EXEC etl.usp_Load_FT_Orders;
END
GO
