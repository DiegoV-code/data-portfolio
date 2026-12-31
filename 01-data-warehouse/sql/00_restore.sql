/*  Ripristina la sorgente WideWorldImporters dal backup ufficiale Microsoft, se non esiste già.
    Backup: https://github.com/Microsoft/sql-server-samples/releases/download/wide-world-importers-v1.0/WideWorldImporters-Full.bak
    Variabili sqlcmd: SourceDb (nome del database), BackupFile (percorso del .bak leggibile da SQL Server). */
SET NOCOUNT ON;

IF DB_ID(N'$(SourceDb)') IS NOT NULL
    PRINT N'$(SourceDb) esiste già: ripristino saltato.';
ELSE
BEGIN
    DECLARE @data nvarchar(260) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS nvarchar(260)),
            @log  nvarchar(260) = CAST(SERVERPROPERTY('InstanceDefaultLogPath') AS nvarchar(260));
    DECLARE @mdf nvarchar(400) = @data + N'$(SourceDb).mdf',
            @ndf nvarchar(400) = @data + N'$(SourceDb)_UserData.ndf',
            @ldf nvarchar(400) = @log  + N'$(SourceDb)_log.ldf',
            @mem nvarchar(400) = @data + N'$(SourceDb)_InMemory';

    RESTORE DATABASE [$(SourceDb)] FROM DISK = N'$(BackupFile)'
    WITH MOVE N'WWI_Primary'         TO @mdf,
         MOVE N'WWI_UserData'        TO @ndf,
         MOVE N'WWI_Log'             TO @ldf,
         MOVE N'WWI_InMemory_Data_1' TO @mem;
END
GO
