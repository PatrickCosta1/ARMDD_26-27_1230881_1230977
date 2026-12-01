-- Staging: copia dos registos extraidos de categories (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_categories')
	CREATE TABLE [dbo].[stg_categories]
	(
		[Code] int NOT NULL,
		[Category] varchar(35) NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_categories]
