/*  Unico punto di accesso per Tabular, Power BI e gli altri consumatori. Colonne esplicite: il contratto non cambia da solo. */
USE [$(DwhDb)];
GO
CREATE OR ALTER VIEW rpt.[Date] AS
SELECT DateKey, [Date], [Year], [Quarter], CONCAT(N'T', [Quarter]) AS QuarterName, [Month], MonthName, MonthShortName,
       YearMonth, YearMonthName, ISOWeek, WeekDayNumber, WeekDayName, IsWeekend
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
       CAST(f.IsBackorderResidual AS int)           AS IsBackorderResidual,
       IIF(f.InvoiceDateKey IS NULL, 0, 1)          AS IsInvoiced,
       IIF(f.DeliveryDateKey IS NULL, 0, 1)         AS IsDelivered,
       IIF(f.DeliveryDateKey <= f.ExpectedDeliveryDateKey, 1, 0) AS IsOnTime,   -- 0 anche se non consegnata
       DATEDIFF(day, od.[Date], dd.[Date])          AS DaysToDelivery,
       x.DaysLate,                                                              -- negativo se in anticipo
       CASE WHEN f.PickedQuantity = 0 THEN N'Non evasa'
            WHEN f.HasBackorder = 1 THEN N'Con backorder'
            ELSE N'Completa' END                    AS FulfilmentStatus,
       CASE WHEN x.DaysLate IS NULL THEN N'Non consegnata'
            WHEN x.DaysLate <= 0 THEN N'In orario'
            ELSE N'In ritardo' END                  AS DeliveryStatus,
       CASE WHEN x.DaysLate IS NULL THEN N'Non consegnata'
            WHEN x.DaysLate <= 0 THEN N'In orario'
            WHEN x.DaysLate <= 3 THEN N'1-3 giorni'
            WHEN x.DaysLate <= 7 THEN N'4-7 giorni'
            ELSE N'Oltre 7 giorni' END              AS DelayBand,
       CASE WHEN x.DaysLate IS NULL THEN 4
            WHEN x.DaysLate <= 0 THEN 0
            WHEN x.DaysLate <= 3 THEN 1
            WHEN x.DaysLate <= 7 THEN 2
            ELSE 3 END                              AS DelayBandOrder
FROM dw.FT_Orders AS f
JOIN dw.DT_Date AS od ON od.DateKey = f.OrderDateKey
JOIN dw.DT_Date AS ed ON ed.DateKey = f.ExpectedDeliveryDateKey
LEFT JOIN dw.DT_Date AS dd ON dd.DateKey = f.DeliveryDateKey
CROSS APPLY (SELECT DATEDIFF(day, ed.[Date], dd.[Date]) AS DaysLate) AS x;
GO
CREATE OR ALTER VIEW rpt.SecurityUserTerritory AS
SELECT UserName, SalesTerritory
FROM dw.SecurityUserTerritory;
GO
