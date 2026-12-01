-- Staging: copia dos registos extraidos de families (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_families')
	CREATE TABLE [dbo].[stg_families]
	(
		[reference] varchar(18) NOT NULL,
		[name] varchar(60) NOT NULL,
		[classification] varchar(20) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_families]
