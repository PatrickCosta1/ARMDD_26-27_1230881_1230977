-- Staging: copia dos registos extraidos de zones (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_zones')
	CREATE TABLE [dbo].[stg_zones]
	(
		[code] numeric(5,0) NOT NULL,
		[zone] varchar(50) NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_zones]
