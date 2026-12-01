-- Staging: copia dos registos extraidos de products (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_products')
	CREATE TABLE [dbo].[stg_products]
	(
		[reference] char(18) NOT NULL,
		[designation] char(60) NULL,
		[family] varchar(18) NULL,
		[stock] numeric(13,3) NULL,
		[current_sell_price] numeric(19,6) NULL,
		[supplyer] numeric(10,0) NULL,
		[minimum_stock] numeric(13,3) NULL,
		[category] int NULL,
		[classification] varchar(20) NULL,
		[last_cost_price] numeric(19,6) NULL,
		[vat_rate] numeric(2,0) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_products]
