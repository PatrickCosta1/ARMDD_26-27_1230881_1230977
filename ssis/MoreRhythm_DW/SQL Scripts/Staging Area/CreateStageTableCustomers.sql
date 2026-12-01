-- Staging: copia dos registos extraidos de customers (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_customers')
	CREATE TABLE [dbo].[stg_customers]
	(
		[number] numeric(10,0) NOT NULL,
		[name] varchar(55) NOT NULL,
		[taxpayer_number] varchar(20) NOT NULL,
		[phone] varchar(60) NOT NULL,
		[mobile] varchar(45) NOT NULL,
		[contact] varchar(30) NOT NULL,
		[email] varchar(45) NOT NULL,
		[address] varchar(55) NOT NULL,
		[clity] varchar(43) NOT NULL,
		[zip_code] varchar(45) NOT NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NOT NULL,
		[seller] numeric(4,0) NOT NULL,
		[days_pay_invoices] numeric(3,0) NOT NULL,
		[BBAN] varchar(28) NOT NULL,
		[segment] varchar(25) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_customers]
