-- Adattare i percorsi alla propria macchina.
RESTORE DATABASE WideWorldImporters
FROM DISK = N'C:\Users\Utente\portfolio\data\WideWorldImporters-Full.bak'
WITH MOVE N'WWI_Primary'         TO N'C:\SQLData\WideWorldImporters.mdf',
     MOVE N'WWI_UserData'        TO N'C:\SQLData\WideWorldImporters_UserData.ndf',
     MOVE N'WWI_Log'             TO N'C:\SQLData\WideWorldImporters.ldf',
     MOVE N'WWI_InMemory_Data_1' TO N'C:\SQLData\WideWorldImporters_InMemory_Data_1';
