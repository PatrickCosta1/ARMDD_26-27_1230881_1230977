-- Tabela de trabalho do Fuzzy Grouping (Detetar_Duplicados_Clientes): todos os clientes do lote com a chave do grupo
-- (_key_in/_key_out) e a similaridade. Esvaziada em cada execucao; o resultado fica em stg_customer_duplicate_groups.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_dup_inside_source')
	CREATE TABLE [dbo].[stg_dup_inside_source]
	(
		[_key_in] int NULL,
		[_key_out] int NULL,
		[_Similarity] real NULL,
		[number] numeric(10,0) NULL,
		[taxpayer_number] varchar(20) NULL,
		[Copy of name] nvarchar(55) NULL,
		[Copy of address] nvarchar(55) NULL,
		[Copy of clity] nvarchar(43) NULL,
		[taxpayer_number_clean] varchar(20) NULL,
		[Copy of name_clean] nvarchar(55) NULL,
		[Copy of address_clean] nvarchar(55) NULL,
		[Copy of clity_clean] nvarchar(43) NULL,
		[_Similarity_taxpayer_number] real NULL,
		[_Similarity_Copy of name] real NULL,
		[_Similarity_Copy of address] real NULL,
		[_Similarity_Copy of clity] real NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_dup_inside_source]
