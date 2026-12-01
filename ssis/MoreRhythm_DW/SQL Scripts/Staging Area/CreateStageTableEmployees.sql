-- Staging: copia dos registos extraidos de employees (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_employees')
	CREATE TABLE [dbo].[stg_employees]
	(
		[number] numeric(6,0) NOT NULL,
		[code] varchar(20) NOT NULL,
		[name] varchar(30) NOT NULL,
		[group] varchar(20) NOT NULL,
		[departament] varchar(20) NOT NULL,
		[email] varchar(100) NOT NULL,
		[chief] numeric(6,0) NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_employees]
