-- Adattare il percorso del backup. I file del database vanno nella cartella dati predefinita dell'istanza.
DECLARE @d nvarchar(300) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS nvarchar(300));
DECLARE @mdf nvarchar(400) = @d + N'WideWorldImporters.mdf', @ndf nvarchar(400) = @d + N'WideWorldImporters_UserData.ndf',
        @ldf nvarchar(400) = @d + N'WideWorldImporters.ldf', @mem nvarchar(400) = @d + N'WideWorldImporters_InMemory_Data_1';
RESTORE DATABASE WideWorldImporters
FROM DISK = N'C:\Users\Utente\portfolio\data\WideWorldImporters-Full.bak'
WITH MOVE N'WWI_Primary' TO @mdf, MOVE N'WWI_UserData' TO @ndf,
     MOVE N'WWI_Log' TO @ldf, MOVE N'WWI_InMemory_Data_1' TO @mem;
