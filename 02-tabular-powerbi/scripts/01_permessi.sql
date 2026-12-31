-- L'account di Analysis Services legge solo le viste rpt.
USE master;
IF SUSER_ID(N'NT Service\MSSQLServerOLAPService') IS NULL
    CREATE LOGIN [NT Service\MSSQLServerOLAPService] FROM WINDOWS;
GO
USE WWI_DWH;
IF USER_ID(N'NT Service\MSSQLServerOLAPService') IS NULL
    CREATE USER [NT Service\MSSQLServerOLAPService] FOR LOGIN [NT Service\MSSQLServerOLAPService];
GRANT SELECT ON SCHEMA::rpt TO [NT Service\MSSQLServerOLAPService];
GO
