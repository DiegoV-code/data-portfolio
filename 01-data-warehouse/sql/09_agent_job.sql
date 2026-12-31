/*  Job di SQL Server Agent: caricamento e controlli ogni notte alle 02:00. Variabile sqlcmd: DwhDb.
    Se un controllo fallisce il job risulta fallito, e l'Agent può avvisare. */
USE msdb;
GO
DECLARE @job sysname = N'$(DwhDb) - caricamento notturno';
IF EXISTS (SELECT 1 FROM dbo.sysjobs WHERE name = @job)
    EXEC dbo.sp_delete_job @job_name = @job;

EXEC dbo.sp_add_job @job_name = @job, @description = N'Caricamento del data warehouse e controlli di qualità.';
EXEC dbo.sp_add_jobstep @job_name = @job, @step_name = N'Caricamento', @subsystem = N'TSQL', @database_name = N'$(DwhDb)',
     @command = N'EXEC etl.usp_Load_All;', @retry_attempts = 2, @retry_interval = 5,
     @on_success_action = 3;   -- passo successivo
EXEC dbo.sp_add_jobstep @job_name = @job, @step_name = N'Controlli di qualità', @subsystem = N'TSQL', @database_name = N'$(DwhDb)',
     @command = N'EXEC etl.usp_Check_Quality;';
EXEC dbo.sp_add_jobschedule @job_name = @job, @name = N'Ogni notte alle 02:00', @freq_type = 4, @freq_interval = 1,
     @active_start_time = 20000;
EXEC dbo.sp_add_jobserver @job_name = @job;
GO
