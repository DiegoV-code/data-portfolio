/*  Controlli di qualità: confronto con la sorgente e coerenza del modello.
    Da eseguire subito dopo il caricamento. Lo storico resta in etl.QualityCheckResult. */
USE [$(DwhDb)];
GO
CREATE OR ALTER PROCEDURE etl.usp_Check_Quality
    @ThrowOnFail bit = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now datetime2(3) = SYSDATETIME();
    DECLARE @r TABLE (Ord int IDENTITY(1,1), CheckName nvarchar(100), Expected decimal(38,2), Actual decimal(38,2));

    INSERT @r (CheckName, Expected, Actual)
    SELECT N'Righe di vendita', (SELECT COUNT(*) FROM src.InvoiceLines), (SELECT COUNT(*) FROM dw.FT_Sales)
    UNION ALL SELECT N'Fatturato lordo', (SELECT ISNULL(SUM(ExtendedPrice), 0) FROM src.InvoiceLines), (SELECT ISNULL(SUM(TotalAmount), 0) FROM dw.FT_Sales)
    UNION ALL SELECT N'Imposta', (SELECT ISNULL(SUM(TaxAmount), 0) FROM src.InvoiceLines), (SELECT ISNULL(SUM(TaxAmount), 0) FROM dw.FT_Sales)
    UNION ALL SELECT N'Margine', (SELECT ISNULL(SUM(LineProfit), 0) FROM src.InvoiceLines), (SELECT ISNULL(SUM(Profit), 0) FROM dw.FT_Sales)
    UNION ALL SELECT N'Quantità venduta', (SELECT ISNULL(SUM(CAST(Quantity AS bigint)), 0) FROM src.InvoiceLines), (SELECT ISNULL(SUM(CAST(Quantity AS bigint)), 0) FROM dw.FT_Sales)
    UNION ALL SELECT N'Righe d''ordine', (SELECT COUNT(*) FROM src.OrderLines), (SELECT COUNT(*) FROM dw.FT_Orders)
    UNION ALL SELECT N'Quantità ordinata', (SELECT ISNULL(SUM(CAST(Quantity AS bigint)), 0) FROM src.OrderLines), (SELECT ISNULL(SUM(CAST(Quantity AS bigint)), 0) FROM dw.FT_Orders)
    UNION ALL SELECT N'Quantità prelevata', (SELECT ISNULL(SUM(CAST(PickedQuantity AS bigint)), 0) FROM src.OrderLines), (SELECT ISNULL(SUM(CAST(PickedQuantity AS bigint)), 0) FROM dw.FT_Orders)
    UNION ALL SELECT N'Righe prelevate oltre l''ordinato', 0, (SELECT COUNT(*) FROM dw.FT_Orders WHERE PickedQuantity > Quantity)
    UNION ALL SELECT N'Ordini residui di backorder',
        (SELECT COUNT(DISTINCT p.BackorderOrderID) FROM src.Orders AS p
          WHERE EXISTS (SELECT 1 FROM src.OrderLines AS l WHERE l.OrderID = p.BackorderOrderID)),
        (SELECT COUNT(DISTINCT OrderID) FROM dw.FT_Orders WHERE IsBackorderResidual = 1)
    UNION ALL SELECT N'Vendite con dimensione non trovata', 0, (SELECT COUNT(*) FROM dw.FT_Sales WHERE CustomerKey = -1 OR ProductKey = -1 OR SalespersonKey = -1)
    UNION ALL SELECT N'Ordini con dimensione non trovata', 0, (SELECT COUNT(*) FROM dw.FT_Orders WHERE CustomerKey = -1 OR ProductKey = -1 OR SalespersonKey = -1)
    UNION ALL SELECT N'Clienti senza versione corrente', 0,
        (SELECT COUNT(*) FROM src.Customers AS s WHERE NOT EXISTS (SELECT 1 FROM dw.DT_Customer AS d WHERE d.CustomerID = s.CustomerID AND d.IsCurrent = 1))
    UNION ALL SELECT N'Versioni cliente sovrapposte', 0,
        (SELECT COUNT(*) FROM dw.DT_Customer AS a JOIN dw.DT_Customer AS b
           ON a.CustomerID = b.CustomerID AND a.CustomerKey < b.CustomerKey AND a.ValidFrom <= b.ValidTo AND b.ValidFrom <= a.ValidTo)
    UNION ALL SELECT N'Vendite su una versione cliente non valida alla data', 0,
        (SELECT COUNT(*) FROM dw.FT_Sales AS f
           JOIN dw.DT_Date AS d ON d.DateKey = f.DateKey
           JOIN dw.DT_Customer AS c ON c.CustomerKey = f.CustomerKey
         WHERE d.[Date] NOT BETWEEN c.ValidFrom AND c.ValidTo)
    UNION ALL SELECT N'Giorni mancanti nel calendario', 0,
        (SELECT ISNULL(DATEDIFF(day, MIN([Date]), MAX([Date])) + 1 - COUNT(*), 0) FROM dw.DT_Date);

    INSERT etl.QualityCheckResult (CheckedAt, CheckName, Expected, Actual)
    SELECT @now, CheckName, Expected, Actual FROM @r ORDER BY Ord;

    SELECT CheckName AS Controllo, Expected AS Atteso, Actual AS Ottenuto, IIF(Expected = Actual, 'OK', 'KO') AS Esito
    FROM @r ORDER BY Ord;

    IF @ThrowOnFail = 1 AND EXISTS (SELECT 1 FROM @r WHERE Expected <> Actual)
        THROW 51001, N'Controlli di qualità non superati: vedi etl.QualityCheckResult.', 1;
END
GO
