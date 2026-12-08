/*==============================================================================
  Job do SQL Agent: executa a Main do projeto MoreRhythm_DW (catalogo SSISDB, pasta ARMDD) todos os dias as 02:00.
  Pre-requisitos: catalogo SSISDB criado, projeto implantado em \SSISDB\ARMDD\MoreRhythm_DW (ver docs/implantacao.md)
                  e o servico SQL Server Agent em execucao.
  Idempotente: se o job existir, e apagado e criado de novo.
  Parametros (SQLCMD):
    sqlcmd -S . -E -C -b -i agent_job.sql -v SERVIDOR="localhost" ORIGEM_BD="MoreRhythm" STAGING_BD="MoreRhythm_STG" DM_BD="MoreRhythm_DM" SCRIPTS="C:\ARMDD\MoreRhythm_DW"
  Os 6 parametros do projeto (OrigemServerName, OrigemDBName, ServerName, StagingAreaDBName, DataMartDBName, PackagePath)
  vao no comando do passo; SCRIPTS e a pasta do projeto no servidor com a pasta SQL Scripts (valor de PackagePath).
==============================================================================*/
:on error exit
USE msdb;
GO
IF EXISTS (SELECT 1 FROM dbo.sysjobs WHERE name = N'MoreRhythm_DW diario')
	EXEC dbo.sp_delete_job @job_name = N'MoreRhythm_DW diario', @delete_unused_schedule = 1;
GO
EXEC dbo.sp_add_job
	@job_name = N'MoreRhythm_DW diario',
	@description = N'Carga diaria do Data Mart de vendas (Main: Criar_SA, Criar_DM, extracao, dimensoes e facto).',
	@enabled = 1;

EXEC dbo.sp_add_jobstep
	@job_name = N'MoreRhythm_DW diario',
	@step_name = N'Executar Main',
	@subsystem = N'SSIS',
	@command = N'/ISSERVER "\"\SSISDB\ARMDD\MoreRhythm_DW\Main.dtsx\"" /SERVER "$(SERVIDOR)" /Par "\"$Project::OrigemServerName\"";"$(SERVIDOR)" /Par "\"$Project::OrigemDBName\"";"$(ORIGEM_BD)" /Par "\"$Project::ServerName\"";"$(SERVIDOR)" /Par "\"$Project::StagingAreaDBName\"";"$(STAGING_BD)" /Par "\"$Project::DataMartDBName\"";"$(DM_BD)" /Par "\"$Project::PackagePath\"";"$(SCRIPTS)" /CALLERINFO SQLAGENT /REPORTING E',
	@on_success_action = 1,
	@on_fail_action = 2;

EXEC dbo.sp_add_jobschedule
	@job_name = N'MoreRhythm_DW diario',
	@name = N'Diario as 02:00',
	@freq_type = 4,               -- diario
	@freq_interval = 1,           -- todos os dias
	@active_start_time = 20000;   -- 02:00:00

EXEC dbo.sp_add_jobserver @job_name = N'MoreRhythm_DW diario', @server_name = N'(local)';
GO
