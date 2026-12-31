/*  Sinonimi verso la sorgente: è l'unico punto che ne conosce il nome.
    Variabili sqlcmd: DwhDb, SourceDb. */
USE [$(DwhDb)];
GO
SET NOCOUNT ON;
DECLARE @s TABLE (Name sysname PRIMARY KEY, Target nvarchar(200) NOT NULL);
INSERT @s VALUES
    (N'Customers', N'Sales.Customers'),              (N'CustomerCategories', N'Sales.CustomerCategories'),
    (N'BuyingGroups', N'Sales.BuyingGroups'),        (N'Invoices', N'Sales.Invoices'),
    (N'InvoiceLines', N'Sales.InvoiceLines'),        (N'Orders', N'Sales.Orders'),
    (N'OrderLines', N'Sales.OrderLines'),            (N'Cities', N'Application.Cities'),
    (N'StateProvinces', N'Application.StateProvinces'), (N'Countries', N'Application.Countries'),
    (N'People', N'Application.People'),              (N'StockItems', N'Warehouse.StockItems'),
    (N'Colors', N'Warehouse.Colors'),                (N'StockGroups', N'Warehouse.StockGroups'),
    (N'StockItemStockGroups', N'Warehouse.StockItemStockGroups'), (N'Suppliers', N'Purchasing.Suppliers');

DECLARE @sql nvarchar(max) = (
    SELECT STRING_AGG(CAST(CONCAT(N'DROP SYNONYM IF EXISTS src.', QUOTENAME(Name), N'; CREATE SYNONYM src.',
                                  QUOTENAME(Name), N' FOR [$(SourceDb)].', Target, N';') AS nvarchar(max)), NCHAR(10))
    FROM @s);
EXEC sys.sp_executesql @sql;
GO
