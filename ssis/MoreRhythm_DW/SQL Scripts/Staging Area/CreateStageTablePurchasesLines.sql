-- Staging: copia dos registos extraidos de purchases_lines (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_purchases_lines')
	CREATE TABLE [dbo].[stg_purchases_lines]
	(
		[purchase_line_stamp] char(25) NOT NULL,
		[purchase_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[document_date] date NOT NULL,
		[product] char(18) NULL,
		[quantity] numeric(14,4) NOT NULL,
		[unit_price] numeric(19,6) NOT NULL,
		[line_total] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_purchases_lines]
