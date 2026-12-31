USE WWI_DWH;
GO
;WITH d AS (
    SELECT CAST('20130101' AS date) AS d
    UNION ALL
    SELECT DATEADD(day, 1, d) FROM d WHERE d < '20301231'
)
INSERT dw.DT_Date (DateKey, [Date], [Year], [Quarter], [Month], MonthName, YearMonth, WeekDayNumber, IsWeekend)
SELECT CONVERT(int, CONVERT(char(8), d, 112)), d, YEAR(d), DATEPART(quarter, d), MONTH(d),
       CHOOSE(MONTH(d), N'gennaio', N'febbraio', N'marzo', N'aprile', N'maggio', N'giugno',
              N'luglio', N'agosto', N'settembre', N'ottobre', N'novembre', N'dicembre'),
       CONVERT(char(7), d, 126),
       DATEDIFF(day, '19000101', d) % 7 + 1,
       IIF(DATEDIFF(day, '19000101', d) % 7 >= 5, 1, 0)
FROM d
OPTION (MAXRECURSION 0);
GO
SET IDENTITY_INSERT dw.DT_Customer ON;
INSERT dw.DT_Customer (CustomerKey, CustomerID, CustomerName, CategoryName, BuyingGroupName, CityName,
                       StateProvinceName, SalesTerritory, CountryName, ValidFrom, ValidTo, IsCurrent)
VALUES (-1, -1, N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', '19000101', '99991231', 1);
SET IDENTITY_INSERT dw.DT_Customer OFF;

SET IDENTITY_INSERT dw.DT_Product ON;
INSERT dw.DT_Product (ProductKey, StockItemID, ProductName, Color, Brand, Size, SupplierName, ListPrice)
VALUES (-1, -1, N'N/D', N'N/D', N'N/D', N'N/D', N'N/D', 0);
SET IDENTITY_INSERT dw.DT_Product OFF;

SET IDENTITY_INSERT dw.DT_Salesperson ON;
INSERT dw.DT_Salesperson (SalespersonKey, PersonID, FullName) VALUES (-1, -1, N'N/D');
SET IDENTITY_INSERT dw.DT_Salesperson OFF;
GO
