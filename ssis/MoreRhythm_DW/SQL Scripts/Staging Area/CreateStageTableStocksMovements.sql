-- Staging: copia dos registos extraidos de stocks_movements (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_stocks_movements')
	CREATE TABLE [dbo].[stg_stocks_movements]
	(
		[stock_movement_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[movement_date] date NOT NULL,
		[product] char(18) NOT NULL,
		[quantity] decimal(12,3) NOT NULL,
		[unit_price] numeric(19,6) NOT NULL,
		[total_value] numeric(19,6) NOT NULL,
		[vat_value] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_stocks_movements]
