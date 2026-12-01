-- DQP (Data Quality Problems): registos de purchases_lines rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_purchases_lines')
	CREATE TABLE [dbo].[dqp_purchases_lines]
	(
		[purchase_line_stamp] char(25) NULL,
		[purchase_stamp] char(25) NULL,
		[document_name] varchar(20) NULL,
		[document_number] varchar(20) NULL,
		[document_date] date NULL,
		[product] char(18) NULL,
		[quantity] numeric(14,4) NULL,
		[unit_price] numeric(19,6) NULL,
		[line_total] numeric(19,6) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_purchases_lines_data] DEFAULT (SYSDATETIME())
	)
