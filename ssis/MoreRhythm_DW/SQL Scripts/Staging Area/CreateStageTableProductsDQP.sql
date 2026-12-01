-- DQP (Data Quality Problems): registos de products rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_products')
	CREATE TABLE [dbo].[dqp_products]
	(
		[reference] char(18) NULL,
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
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_products_data] DEFAULT (SYSDATETIME())
	)
