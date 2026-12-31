/*  Unico punto di accesso per Tabular, Power BI e gli altri consumatori. Colonne esplicite: il contratto non cambia da solo. */
USE [$(DwhDb)];
GO
CREATE OR ALTER VIEW rpt.[Date] AS
SELECT DateKey, [Date], [Year], [Quarter], [Month], MonthName, MonthShortName, YearMonth, YearMonthName,
       ISOWeek, WeekDayNumber, WeekDayName, IsWeekend
FROM dw.DT_Date;
GO
CREATE OR ALTER VIEW rpt.Customer AS
SELECT CustomerKey, CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName, StateProvinceName,
       SalesTerritory, CountryName, ValidFrom, ValidTo, IsCurrent
FROM dw.DT_Customer;
GO
CREATE OR ALTER VIEW rpt.Product AS
SELECT ProductKey, StockItemID, ProductName, CategoryName, Color, Brand, Size, SupplierName, ListPrice
FROM dw.DT_Product;
GO
CREATE OR ALTER VIEW rpt.Salesperson AS
SELECT SalespersonKey, PersonID, FullName
FROM dw.DT_Salesperson;
GO
CREATE OR ALTER VIEW rpt.Sales AS
SELECT InvoiceLineID, InvoiceID, OrderID, DateKey, CustomerKey, ProductKey, SalespersonKey,
       Quantity, UnitPrice, TaxAmount, TotalAmount, Profit,
       TotalAmount - TaxAmount          AS NetAmount,
       TotalAmount - TaxAmount - Profit AS CostAmount
FROM dw.FT_Sales;
GO
CREATE OR ALTER VIEW rpt.Orders AS
SELECT f.OrderLineID, f.OrderID, f.OrderDateKey, f.ExpectedDeliveryDateKey, f.PickingDateKey, f.InvoiceDateKey,
       f.DeliveryDateKey, f.CustomerKey, f.ProductKey, f.SalespersonKey, f.Quantity, f.PickedQuantity, f.UnitPrice,
       CAST(f.HasBackorder AS int)                  AS HasBackorder,
       IIF(f.InvoiceDateKey IS NULL, 0, 1)          AS IsInvoiced,
       IIF(f.DeliveryDateKey IS NULL, 0, 1)         AS IsDelivered,
       IIF(f.DeliveryDateKey <= f.ExpectedDeliveryDateKey, 1, 0) AS IsOnTime,   -- 0 anche se non consegnata
       DATEDIFF(day, od.[Date], dd.[Date])          AS DaysToDelivery,
       DATEDIFF(day, ed.[Date], dd.[Date])          AS DaysLate          -- negativo se in anticipo
FROM dw.FT_Orders AS f
JOIN dw.DT_Date AS od ON od.DateKey = f.OrderDateKey
JOIN dw.DT_Date AS ed ON ed.DateKey = f.ExpectedDeliveryDateKey
LEFT JOIN dw.DT_Date AS dd ON dd.DateKey = f.DeliveryDateKey;
GO
CREATE OR ALTER VIEW rpt.SecurityUserTerritory AS
SELECT UserName, SalesTerritory
FROM dw.SecurityUserTerritory;
GO
