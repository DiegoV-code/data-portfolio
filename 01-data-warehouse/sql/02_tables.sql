USE WWI_DWH;
GO
CREATE TABLE stg.Customer (
    CustomerID int NOT NULL PRIMARY KEY, CustomerName nvarchar(100) NOT NULL,
    CategoryName nvarchar(50) NOT NULL, BuyingGroupName nvarchar(50) NOT NULL,
    CityName nvarchar(50) NOT NULL, StateProvinceName nvarchar(50) NOT NULL,
    SalesTerritory nvarchar(50) NOT NULL, CountryName nvarchar(60) NOT NULL);

CREATE TABLE stg.Product (
    StockItemID int NOT NULL PRIMARY KEY, ProductName nvarchar(100) NOT NULL,
    Color nvarchar(20) NOT NULL, Brand nvarchar(50) NOT NULL, Size nvarchar(20) NOT NULL,
    SupplierName nvarchar(100) NOT NULL, ListPrice decimal(18,2) NOT NULL);

CREATE TABLE stg.Salesperson (PersonID int NOT NULL PRIMARY KEY, FullName nvarchar(50) NOT NULL);

CREATE TABLE stg.Sales (
    InvoiceLineID int NOT NULL PRIMARY KEY, InvoiceID int NOT NULL, InvoiceDate date NOT NULL,
    CustomerID int NOT NULL, SalespersonID int NOT NULL, StockItemID int NOT NULL,
    Quantity int NOT NULL, UnitPrice decimal(18,2) NULL, TaxAmount decimal(18,2) NOT NULL,
    TotalAmount decimal(18,2) NOT NULL, Profit decimal(18,2) NOT NULL);

CREATE TABLE stg.Orders (
    OrderLineID int NOT NULL PRIMARY KEY, OrderID int NOT NULL, OrderDate date NOT NULL,
    ExpectedDeliveryDate date NOT NULL, CustomerID int NOT NULL, SalespersonID int NOT NULL,
    StockItemID int NOT NULL, Quantity int NOT NULL, PickedQuantity int NOT NULL,
    UnitPrice decimal(18,2) NULL);
GO
CREATE TABLE dw.DT_Date (
    DateKey int NOT NULL PRIMARY KEY, [Date] date NOT NULL UNIQUE, [Year] smallint NOT NULL,
    [Quarter] tinyint NOT NULL, [Month] tinyint NOT NULL, MonthName nvarchar(10) NOT NULL,
    YearMonth char(7) NOT NULL, WeekDayNumber tinyint NOT NULL, IsWeekend bit NOT NULL);

CREATE TABLE dw.DT_Customer (
    CustomerKey int IDENTITY(1,1) PRIMARY KEY, CustomerID int NOT NULL,
    CustomerName nvarchar(100) NOT NULL, CategoryName nvarchar(50) NOT NULL,
    BuyingGroupName nvarchar(50) NOT NULL, CityName nvarchar(50) NOT NULL,
    StateProvinceName nvarchar(50) NOT NULL, SalesTerritory nvarchar(50) NOT NULL,
    CountryName nvarchar(60) NOT NULL,
    ValidFrom date NOT NULL, ValidTo date NOT NULL, IsCurrent bit NOT NULL);
CREATE UNIQUE INDEX UX_DT_Customer_Current ON dw.DT_Customer (CustomerID) WHERE IsCurrent = 1;

CREATE TABLE dw.DT_Product (
    ProductKey int IDENTITY(1,1) PRIMARY KEY, StockItemID int NOT NULL UNIQUE,
    ProductName nvarchar(100) NOT NULL, Color nvarchar(20) NOT NULL, Brand nvarchar(50) NOT NULL,
    Size nvarchar(20) NOT NULL, SupplierName nvarchar(100) NOT NULL, ListPrice decimal(18,2) NOT NULL);

CREATE TABLE dw.DT_Salesperson (
    SalespersonKey int IDENTITY(1,1) PRIMARY KEY, PersonID int NOT NULL UNIQUE,
    FullName nvarchar(50) NOT NULL);

CREATE TABLE dw.FT_Sales (
    InvoiceLineID int NOT NULL PRIMARY KEY, InvoiceID int NOT NULL,
    DateKey int NOT NULL REFERENCES dw.DT_Date,
    CustomerKey int NOT NULL REFERENCES dw.DT_Customer,
    ProductKey int NOT NULL REFERENCES dw.DT_Product,
    SalespersonKey int NOT NULL REFERENCES dw.DT_Salesperson,
    Quantity int NOT NULL, UnitPrice decimal(18,2) NULL, TaxAmount decimal(18,2) NOT NULL,
    TotalAmount decimal(18,2) NOT NULL, Profit decimal(18,2) NOT NULL);
CREATE INDEX IX_FT_Sales_Date ON dw.FT_Sales (DateKey) INCLUDE (TotalAmount, TaxAmount, Profit, Quantity);

CREATE TABLE dw.FT_Orders (
    OrderLineID int NOT NULL PRIMARY KEY, OrderID int NOT NULL,
    OrderDateKey int NOT NULL REFERENCES dw.DT_Date,
    ExpectedDeliveryDateKey int NOT NULL REFERENCES dw.DT_Date,
    CustomerKey int NOT NULL REFERENCES dw.DT_Customer,
    ProductKey int NOT NULL REFERENCES dw.DT_Product,
    SalespersonKey int NOT NULL REFERENCES dw.DT_Salesperson,
    Quantity int NOT NULL, PickedQuantity int NOT NULL, UnitPrice decimal(18,2) NULL);

CREATE TABLE etl.Watermark (TableName sysname NOT NULL PRIMARY KEY, LastLoaded datetime2(7) NOT NULL);
INSERT etl.Watermark VALUES (N'FT_Sales', '19000101'), (N'FT_Orders', '19000101');
GO
