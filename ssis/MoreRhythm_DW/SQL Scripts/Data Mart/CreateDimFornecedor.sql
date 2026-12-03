-- Data Mart: dimensao Fornecedor. SCD tipo 1 e tipo 2. Data_Fim = NULL na versao corrente. Sem hashes.
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Fornecedor')
	CREATE TABLE [dbo].[Dim_Fornecedor]
	(
		[SK_Fornecedor] int IDENTITY(1,1) NOT NULL,
		[BK_Fornecedor] numeric(10,0) NOT NULL,       -- suplliers.number
		[Nome] nvarchar(55) NOT NULL,                 -- SCD1
		[NIF] varchar(20) NOT NULL,                   -- SCD1
		[Nacionalidade] nvarchar(20) NULL,            -- SCD1
		[Morada] nvarchar(55) NULL,                   -- SCD1
		[Codigo_Postal] varchar(45) NULL,             -- SCD1
		[Contacto] nvarchar(30) NULL,                 -- SCD1
		[Cargo_Contacto] nvarchar(15) NULL,           -- SCD1
		[Email] varchar(45) NULL,                     -- SCD1
		[Telefone] varchar(60) NULL,                  -- SCD1
		[Telemovel] varchar(45) NULL,                 -- SCD1
		[Dias_Pagamento] smallint NULL,               -- SCD1
		[Tipo_Fornecedor] nvarchar(20) NOT NULL,      -- SCD2
		[Cidade] nvarchar(43) NOT NULL,               -- SCD2
		[SK_Zona] int NOT NULL,                       -- SCD2 (FK para Dim_Zona; fornecedor sem zona: rejeitado, R03)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Fornecedor_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Fornecedor] PRIMARY KEY CLUSTERED ([SK_Fornecedor]),
		CONSTRAINT [CK_Dim_Fornecedor_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Fornecedor_BK' AND object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Fornecedor_BK] ON [dbo].[Dim_Fornecedor] ([BK_Fornecedor]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Fornecedor_Zona' AND object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Fornecedor_Zona] ON [dbo].[Dim_Fornecedor] ([SK_Zona])
