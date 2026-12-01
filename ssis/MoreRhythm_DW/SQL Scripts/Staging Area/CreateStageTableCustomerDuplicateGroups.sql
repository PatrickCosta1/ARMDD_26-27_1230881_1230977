-- Clientes duplicados (regra R01): um registo por cliente que pertence a um grupo.
-- O sobrevivente tem survivor_customer_number = source_customer_number. NAO e esvaziada:
-- a decisao e persistente e so se desfaz por revisao explicita (review_status = 'DISMISSED').
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_customer_duplicate_groups')
	CREATE TABLE [dbo].[stg_customer_duplicate_groups]
	(
		[source_customer_number] numeric(10,0) NOT NULL,
		[duplicate_group_id] int NOT NULL,
		[survivor_customer_number] numeric(10,0) NOT NULL,
		[similarity] decimal(5,4) NULL,
		[review_status] varchar(20) NOT NULL CONSTRAINT [DF_stg_dup_status] DEFAULT ('ACTIVE'),
		[decided_load_id] bigint NULL,
		[decided_at] datetime2(3) NOT NULL CONSTRAINT [DF_stg_dup_decided] DEFAULT (SYSDATETIME()),
		[review_note] nvarchar(1000) NULL,
		CONSTRAINT [PK_stg_customer_duplicate_groups] PRIMARY KEY CLUSTERED ([source_customer_number]),
		CONSTRAINT [CK_stg_dup_status] CHECK ([review_status] IN ('ACTIVE', 'DISMISSED'))
	)
