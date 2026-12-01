-- DQP (Data Quality Problems): registos de invoices rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_invoices')
	CREATE TABLE [dbo].[dqp_invoices]
	(
		[invoice_stamp_id] char(25) NULL,
		[invoice_date] date NULL,
		[customer] numeric(10,0) NULL,
		[employee] numeric(6,0) NULL,
		[payment_date] date NULL,
		[currency] varchar(11) NULL,
		[products_total] numeric(19,6) NULL,
		[shipping_cost] numeric(19,6) NULL,
		[total_for_vat] numeric(19,6) NULL,
		[vat_value] numeric(19,6) NULL,
		[final_total] numeric(19,6) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_invoices_data] DEFAULT (SYSDATETIME())
	)
