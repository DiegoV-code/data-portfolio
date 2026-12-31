/*  Database del data warehouse e schemi. Variabile sqlcmd: DwhDb. */
SET NOCOUNT ON;

IF DB_ID(N'$(DwhDb)') IS NULL
BEGIN
    CREATE DATABASE [$(DwhDb)] COLLATE Latin1_General_100_CI_AS;   -- stessa collation della sorgente
    ALTER DATABASE [$(DwhDb)] SET RECOVERY SIMPLE;                 -- ricaricabile dalla sorgente
    ALTER DATABASE [$(DwhDb)] SET READ_COMMITTED_SNAPSHOT ON;      -- i report leggono mentre si carica
END
GO
USE [$(DwhDb)];
GO
IF SCHEMA_ID(N'src') IS NULL EXEC (N'CREATE SCHEMA src');   -- sinonimi verso la sorgente
IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg');   -- appoggio del caricamento
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw');    -- modello a stella
IF SCHEMA_ID(N'etl') IS NULL EXEC (N'CREATE SCHEMA etl');   -- procedure, watermark, log, controlli
IF SCHEMA_ID(N'rpt') IS NULL EXEC (N'CREATE SCHEMA rpt');   -- viste per Tabular e Power BI
GO
