-- Controlo das execucoes de extracao. NAO e esvaziada: a data da ultima execucao bem sucedida
-- (extraction_started_at) e o limite da extracao incremental seguinte.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_load_control')
	CREATE TABLE [dbo].[stg_load_control]
	(
		[load_id] bigint IDENTITY(1,1) NOT NULL,
		[extraction_started_at] datetime2(3) NOT NULL,
		[extraction_finished_at] datetime2(3) NULL,
		[status] varchar(20) NOT NULL,
		[rows_extracted] int NOT NULL CONSTRAINT [DF_stg_load_extracted] DEFAULT (0),
		[rows_rejected] int NOT NULL CONSTRAINT [DF_stg_load_rejected] DEFAULT (0),
		[error_message] nvarchar(2000) NULL,
		CONSTRAINT [PK_stg_load_control] PRIMARY KEY CLUSTERED ([load_id]),
		CONSTRAINT [CK_stg_load_status] CHECK ([status] IN ('RUNNING', 'SUCCEEDED', 'FAILED'))
	)
