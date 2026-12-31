USE WWI_DWH;
GO
-- Quadratura righe e importi: ogni differenza deve essere 0.
SELECT 'vendite, righe' AS Controllo,
       (SELECT COUNT(*) FROM WideWorldImporters.Sales.InvoiceLines) - (SELECT COUNT(*) FROM dw.FT_Sales) AS Differenza
UNION ALL
SELECT 'vendite, importo',
       (SELECT SUM(ExtendedPrice) FROM WideWorldImporters.Sales.InvoiceLines) - (SELECT SUM(TotalAmount) FROM dw.FT_Sales)
UNION ALL
SELECT 'ordini, righe',
       (SELECT COUNT(*) FROM WideWorldImporters.Sales.OrderLines) - (SELECT COUNT(*) FROM dw.FT_Orders)
UNION ALL
SELECT 'vendite senza cliente o prodotto',
       (SELECT COUNT(*) FROM dw.FT_Sales WHERE CustomerKey = -1 OR ProductKey = -1);
GO
