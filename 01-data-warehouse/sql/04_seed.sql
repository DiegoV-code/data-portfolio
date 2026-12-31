/*  Righe fisse: membro "non trovato" (-1) delle dimensioni, watermark, esempi di sicurezza. Rieseguibile. */
USE [$(DwhDb)];
GO
SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM dw.DT_Customer WHERE CustomerKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DT_Customer ON;
    INSERT dw.DT_Customer (CustomerKey, CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName,
                           StateProvinceName, SalesTerritory, CountryName, ValidFrom, ValidTo, IsCurrent)
    VALUES (-1, -1, N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', '19000101', '99991231', 1);
    SET IDENTITY_INSERT dw.DT_Customer OFF;
END

IF NOT EXISTS (SELECT 1 FROM dw.DT_Product WHERE ProductKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DT_Product ON;
    INSERT dw.DT_Product (ProductKey, StockItemID, ProductName, CategoryName, Color, Brand, Size, SupplierName, ListPrice)
    VALUES (-1, -1, N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', 0);
    SET IDENTITY_INSERT dw.DT_Product OFF;
END

IF NOT EXISTS (SELECT 1 FROM dw.DT_Salesperson WHERE SalespersonKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DT_Salesperson ON;
    INSERT dw.DT_Salesperson (SalespersonKey, PersonID, FullName) VALUES (-1, -1, N'N/D');
    SET IDENTITY_INSERT dw.DT_Salesperson OFF;
END

INSERT etl.Watermark (TableName, LastLoaded)
SELECT v.TableName, '19000101'
FROM (VALUES (N'FT_Sales'), (N'FT_Orders')) AS v(TableName)
WHERE NOT EXISTS (SELECT 1 FROM etl.Watermark w WHERE w.TableName = v.TableName);

-- Utenti di esempio (dominio fittizio): in produzione si sostituiscono con quelli reali.
IF NOT EXISTS (SELECT 1 FROM dw.SecurityUserTerritory)
    INSERT dw.SecurityUserTerritory (UserName, SalesTerritory)
    VALUES (N'CONTOSO\responsabile.southwest', N'Southwest'),
           (N'CONTOSO\responsabile.southeast', N'Southeast');
GO
