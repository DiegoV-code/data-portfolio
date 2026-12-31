/*  Tabelle. Rieseguibile: le tabelle con dati vengono create solo se mancano,
    quelle di staging (senza stato) vengono sempre ricreate. */
USE [$(DwhDb)];
GO
SET NOCOUNT ON;

DROP TABLE IF EXISTS stg.Customer, stg.Product, stg.Salesperson, stg.Sales, stg.Orders;

CREATE TABLE stg.Customer (
    CustomerID int NOT NULL PRIMARY KEY, CustomerName nvarchar(100) NOT NULL,
    CategoryName nvarchar(50) NOT NULL, BuyingGroupName nvarchar(50) NOT NULL,
    CityName nvarchar(50) NOT NULL, StateProvinceName nvarchar(50) NOT NULL,
    SalesTerritory nvarchar(50) NOT NULL, CountryName nvarchar(60) NOT NULL);

CREATE TABLE stg.Product (
    StockItemID int NOT NULL PRIMARY KEY, ProductName nvarchar(100) NOT NULL,
    CategoryName nvarchar(50) NOT NULL, Color nvarchar(20) NOT NULL, Brand nvarchar(50) NOT NULL,
    Size nvarchar(20) NOT NULL, SupplierName nvarchar(100) NOT NULL, ListPrice decimal(18,2) NOT NULL);

CREATE TABLE stg.Salesperson (PersonID int NOT NULL PRIMARY KEY, FullName nvarchar(50) NOT NULL);

CREATE TABLE stg.Sales (
    InvoiceLineID int NOT NULL PRIMARY KEY, InvoiceID int NOT NULL, OrderID int NULL, InvoiceDate date NOT NULL,
    CustomerID int NOT NULL, SalespersonID int NOT NULL, StockItemID int NOT NULL,
    Quantity int NOT NULL, UnitPrice decimal(18,2) NULL, TaxAmount decimal(18,2) NOT NULL,
    TotalAmount decimal(18,2) NOT NULL, Profit decimal(18,2) NOT NULL);

CREATE TABLE stg.Orders (
    OrderLineID int NOT NULL PRIMARY KEY, OrderID int NOT NULL, OrderDate date NOT NULL,
    ExpectedDeliveryDate date NOT NULL, PickingDate date NULL, InvoiceDate date NULL, DeliveryDate date NULL,
    CustomerID int NOT NULL, SalespersonID int NOT NULL, StockItemID int NOT NULL,
    Quantity int NOT NULL, PickedQuantity int NOT NULL, UnitPrice decimal(18,2) NULL, HasBackorder bit NOT NULL,
    IsBackorderResidual bit NOT NULL);
GO
IF OBJECT_ID(N'etl.LoadLog') IS NULL
    CREATE TABLE etl.LoadLog (
        LoadId        int IDENTITY(1,1) NOT NULL CONSTRAINT PK_LoadLog PRIMARY KEY,
        ProcedureName sysname       NOT NULL,
        StartedAt     datetime2(3)  NOT NULL CONSTRAINT DF_LoadLog_StartedAt DEFAULT SYSDATETIME(),
        FinishedAt    datetime2(3)  NULL,
        Status        varchar(10)   NOT NULL CONSTRAINT DF_LoadLog_Status DEFAULT 'Running'
                      CONSTRAINT CK_LoadLog_Status CHECK (Status IN ('Running', 'Succeeded', 'Failed')),
        RowsExtracted int NULL, RowsInserted int NULL, RowsUpdated int NULL, RowsDeleted int NULL,
        ErrorMessage  nvarchar(4000) NULL);

IF OBJECT_ID(N'etl.Watermark') IS NULL
    CREATE TABLE etl.Watermark (
        TableName  sysname      NOT NULL CONSTRAINT PK_Watermark PRIMARY KEY,
        LastLoaded datetime2(7) NOT NULL,
        LoadId     int          NULL);

IF OBJECT_ID(N'etl.QualityCheckResult') IS NULL
    CREATE TABLE etl.QualityCheckResult (
        ResultId  int IDENTITY(1,1) NOT NULL CONSTRAINT PK_QualityCheckResult PRIMARY KEY,
        CheckedAt datetime2(3)  NOT NULL,
        CheckName nvarchar(100) NOT NULL,
        Expected  decimal(38,2) NOT NULL,
        Actual    decimal(38,2) NOT NULL,
        Passed    AS CAST(IIF(Expected = Actual, 1, 0) AS bit) PERSISTED);
GO
IF OBJECT_ID(N'dw.DT_Date') IS NULL
    CREATE TABLE dw.DT_Date (
        DateKey        int          NOT NULL CONSTRAINT PK_DT_Date PRIMARY KEY,
        [Date]         date         NOT NULL CONSTRAINT UQ_DT_Date_Date UNIQUE,
        [Year]         smallint     NOT NULL,
        [Quarter]      tinyint      NOT NULL,
        [Month]        tinyint      NOT NULL,
        MonthName      nvarchar(10) NOT NULL,
        MonthShortName nchar(3)     NOT NULL,
        YearMonth      char(7)      NOT NULL,
        YearMonthName  nvarchar(8)  NOT NULL,
        ISOWeek        tinyint      NOT NULL,
        WeekDayNumber  tinyint      NOT NULL,
        WeekDayName    nvarchar(10) NOT NULL,
        IsWeekend      bit          NOT NULL);

IF OBJECT_ID(N'dw.DT_Customer') IS NULL
BEGIN
    CREATE TABLE dw.DT_Customer (
        CustomerKey       int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DT_Customer PRIMARY KEY,
        CustomerID        int           NOT NULL,
        CustomerName      nvarchar(100) NOT NULL,
        CategoryName      nvarchar(50)  NOT NULL,
        BuyingGroupName   nvarchar(50)  NOT NULL,
        CityName          nvarchar(50)  NOT NULL,
        StateProvinceName nvarchar(50)  NOT NULL,
        SalesTerritory    nvarchar(50)  NOT NULL,
        CountryName       nvarchar(60)  NOT NULL,
        ValidFrom         date          NOT NULL,
        ValidTo           date          NOT NULL,
        IsCurrent         bit           NOT NULL,
        InsertedLoadId    int           NULL,
        UpdatedLoadId     int           NULL,
        CONSTRAINT CK_DT_Customer_Validity CHECK (ValidFrom <= ValidTo));
    CREATE UNIQUE INDEX UX_DT_Customer_Current ON dw.DT_Customer (CustomerID) WHERE IsCurrent = 1;
    CREATE UNIQUE INDEX UX_DT_Customer_Version ON dw.DT_Customer (CustomerID, ValidFrom) INCLUDE (ValidTo);
END

IF OBJECT_ID(N'dw.DT_Product') IS NULL
    CREATE TABLE dw.DT_Product (
        ProductKey     int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DT_Product PRIMARY KEY,
        StockItemID    int           NOT NULL CONSTRAINT UQ_DT_Product_StockItemID UNIQUE,
        ProductName    nvarchar(100) NOT NULL,
        CategoryName   nvarchar(50)  NOT NULL,
        Color          nvarchar(20)  NOT NULL,
        Brand          nvarchar(50)  NOT NULL,
        Size           nvarchar(20)  NOT NULL,
        SupplierName   nvarchar(100) NOT NULL,
        ListPrice      decimal(18,2) NOT NULL,
        InsertedLoadId int           NULL,
        UpdatedLoadId  int           NULL);

IF OBJECT_ID(N'dw.DT_Salesperson') IS NULL
    CREATE TABLE dw.DT_Salesperson (
        SalespersonKey int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DT_Salesperson PRIMARY KEY,
        PersonID       int          NOT NULL CONSTRAINT UQ_DT_Salesperson_PersonID UNIQUE,
        FullName       nvarchar(50) NOT NULL,
        InsertedLoadId int          NULL,
        UpdatedLoadId  int          NULL);

IF OBJECT_ID(N'dw.FT_Sales') IS NULL
BEGIN
    CREATE TABLE dw.FT_Sales (
        InvoiceLineID  int NOT NULL CONSTRAINT PK_FT_Sales PRIMARY KEY NONCLUSTERED,
        InvoiceID      int NOT NULL,
        OrderID        int NULL,
        DateKey        int NOT NULL CONSTRAINT FK_FT_Sales_Date REFERENCES dw.DT_Date,
        CustomerKey    int NOT NULL CONSTRAINT FK_FT_Sales_Customer REFERENCES dw.DT_Customer,
        ProductKey     int NOT NULL CONSTRAINT FK_FT_Sales_Product REFERENCES dw.DT_Product,
        SalespersonKey int NOT NULL CONSTRAINT FK_FT_Sales_Salesperson REFERENCES dw.DT_Salesperson,
        Quantity       int           NOT NULL,
        UnitPrice      decimal(18,2) NULL,
        TaxAmount      decimal(18,2) NOT NULL,
        TotalAmount    decimal(18,2) NOT NULL,
        Profit         decimal(18,2) NOT NULL,
        LoadId         int           NULL);
    CREATE CLUSTERED COLUMNSTORE INDEX CCI_FT_Sales ON dw.FT_Sales;
END

IF OBJECT_ID(N'dw.FT_Orders') IS NULL
BEGIN
    CREATE TABLE dw.FT_Orders (
        OrderLineID             int NOT NULL CONSTRAINT PK_FT_Orders PRIMARY KEY NONCLUSTERED,
        OrderID                 int NOT NULL,
        OrderDateKey            int NOT NULL CONSTRAINT FK_FT_Orders_OrderDate REFERENCES dw.DT_Date,
        ExpectedDeliveryDateKey int NOT NULL CONSTRAINT FK_FT_Orders_ExpectedDate REFERENCES dw.DT_Date,
        PickingDateKey          int NULL CONSTRAINT FK_FT_Orders_PickingDate REFERENCES dw.DT_Date,
        InvoiceDateKey          int NULL CONSTRAINT FK_FT_Orders_InvoiceDate REFERENCES dw.DT_Date,
        DeliveryDateKey         int NULL CONSTRAINT FK_FT_Orders_DeliveryDate REFERENCES dw.DT_Date,
        CustomerKey             int NOT NULL CONSTRAINT FK_FT_Orders_Customer REFERENCES dw.DT_Customer,
        ProductKey              int NOT NULL CONSTRAINT FK_FT_Orders_Product REFERENCES dw.DT_Product,
        SalespersonKey          int NOT NULL CONSTRAINT FK_FT_Orders_Salesperson REFERENCES dw.DT_Salesperson,
        Quantity                int           NOT NULL,
        PickedQuantity          int           NOT NULL,
        UnitPrice               decimal(18,2) NULL,
        HasBackorder            bit           NOT NULL,
        IsBackorderResidual     bit           NOT NULL CONSTRAINT DF_FT_Orders_IsBackorderResidual DEFAULT 0,
        LoadId                  int           NULL);
    CREATE CLUSTERED COLUMNSTORE INDEX CCI_FT_Orders ON dw.FT_Orders;
END

-- Aggiornamento di un data warehouse creato prima di questa colonna.
IF COL_LENGTH(N'dw.FT_Orders', N'IsBackorderResidual') IS NULL
    ALTER TABLE dw.FT_Orders ADD IsBackorderResidual bit NOT NULL
        CONSTRAINT DF_FT_Orders_IsBackorderResidual DEFAULT 0;

-- Chi può vedere quale territorio: usata dalla sicurezza dinamica del modello Tabular.
IF OBJECT_ID(N'dw.SecurityUserTerritory') IS NULL
    CREATE TABLE dw.SecurityUserTerritory (
        UserName       nvarchar(128) NOT NULL,
        SalesTerritory nvarchar(50)  NOT NULL,
        CONSTRAINT PK_SecurityUserTerritory PRIMARY KEY (UserName, SalesTerritory));
GO
