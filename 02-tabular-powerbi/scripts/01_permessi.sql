/*  L'account di Analysis Services legge solo le viste rpt. Variabili sqlcmd: DwhDb, SsasAccount.
    Va rieseguito se il data warehouse viene ricreato (lo fa già 02_pubblica.ps1). */
USE master;
IF SUSER_ID(N'$(SsasAccount)') IS NULL
    CREATE LOGIN [$(SsasAccount)] FROM WINDOWS;
GO
USE [$(DwhDb)];
IF USER_ID(N'$(SsasAccount)') IS NULL
    CREATE USER [$(SsasAccount)] FOR LOGIN [$(SsasAccount)];
GRANT SELECT ON SCHEMA::rpt TO [$(SsasAccount)];
GO
