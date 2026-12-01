-- Staging: copia dos registos extraidos de purchases (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_purchases')
	CREATE TABLE [dbo].[stg_purchases]
	(
		[purchase_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[document_date] date NOT NULL,
		[supplier] numeric(10,0) NOT NULL,
		[employee] numeric(6,0) NOT NULL,
		[payment_date] date NOT NULL,
		[zone] numeric(5,0) NOT NULL,
		[products_total] numeric(19,6) NOT NULL,
		[vat_value] numeric(19,6) NOT NULL,
		[final_total] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_purchases]
