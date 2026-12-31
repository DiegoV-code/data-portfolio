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
       (SELECT COUNT(*) FROM dw.FT_Sales WHERE CustomerKey = -1 OR ProductKey = -1)
UNION ALL
SELECT 'ordini senza cliente o prodotto',
       (SELECT COUNT(*) FROM dw.FT_Orders WHERE CustomerKey = -1 OR ProductKey = -1)
UNION ALL
SELECT 'clienti con piu versioni correnti',
       (SELECT COUNT(*) FROM (SELECT CustomerID FROM dw.DT_Customer WHERE IsCurrent = 1
                              GROUP BY CustomerID HAVING COUNT(*) > 1) x)
UNION ALL
SELECT 'versioni cliente sovrapposte',
       (SELECT COUNT(*) FROM dw.DT_Customer a JOIN dw.DT_Customer b
          ON a.CustomerID = b.CustomerID AND a.CustomerKey < b.CustomerKey
         AND a.ValidFrom <= b.ValidTo AND b.ValidFrom <= a.ValidTo);
GO
