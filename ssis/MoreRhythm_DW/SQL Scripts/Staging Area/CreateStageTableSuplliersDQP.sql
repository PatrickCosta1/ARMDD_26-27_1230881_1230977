-- DQP (Data Quality Problems): registos de suplliers rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_suplliers')
	CREATE TABLE [dbo].[dqp_suplliers]
	(
		[number] numeric(10,0) NULL,
		[name] varchar(55) NULL,
		[phone] varchar(60) NULL,
		[contact] varchar(30) NULL,
		[address] varchar(55) NULL,
		[city] varchar(43) NULL,
		[zip_code] varchar(45) NULL,
		[taxpayer_number] varchar(20) NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NULL,
		[days_pay_invoices] numeric(3,0) NULL,
		[contact_position] varchar(15) NULL,
		[email] varchar(45) NULL,
		[nationality] varchar(20) NULL,
		[mobile] varchar(45) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_suplliers_data] DEFAULT (SYSDATETIME())
	)
