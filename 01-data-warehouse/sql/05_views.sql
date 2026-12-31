USE WWI_DWH;
GO
CREATE OR ALTER VIEW rpt.Date AS SELECT * FROM dw.DT_Date;
GO
CREATE OR ALTER VIEW rpt.Customer AS SELECT * FROM dw.DT_Customer;
GO
CREATE OR ALTER VIEW rpt.Product AS SELECT * FROM dw.DT_Product;
GO
CREATE OR ALTER VIEW rpt.Salesperson AS SELECT * FROM dw.DT_Salesperson;
GO
CREATE OR ALTER VIEW rpt.Sales AS
SELECT *, TotalAmount - TaxAmount AS NetAmount FROM dw.FT_Sales;
GO
CREATE OR ALTER VIEW rpt.Orders AS SELECT * FROM dw.FT_Orders;
GO
