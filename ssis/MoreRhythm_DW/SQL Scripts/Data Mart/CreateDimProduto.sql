-- Data Mart: dimensao Produto (produto + familia + categoria, desnormalizada). SCD tipo 1 e tipo 2.
-- Data_Fim = NULL na versao corrente. Sem hashes. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Produto')
	CREATE TABLE [dbo].[Dim_Produto]
	(
		[SK_Produto] int IDENTITY(1,1) NOT NULL,
		[BK_Produto] char(18) NOT NULL,               -- products.reference
		[Designacao] nvarchar(60) NOT NULL,           -- SCD1
		[BK_Familia] varchar(18) NOT NULL,
		[Familia] nvarchar(60) NOT NULL,              -- SCD2
		[Classificacao_Familia] nvarchar(20) NULL,    -- SCD2
		[BK_Categoria] int NOT NULL,
		[Categoria] nvarchar(35) NOT NULL,            -- SCD2
		[Classificacao_Produto] nvarchar(20) NULL,    -- SCD2
		[Taxa_IVA] decimal(5,2) NULL,                 -- SCD2
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Produto_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Produto] PRIMARY KEY CLUSTERED ([SK_Produto]),
		CONSTRAINT [CK_Dim_Produto_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Produto_BK' AND object_id = OBJECT_ID('dbo.Dim_Produto'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Produto_BK] ON [dbo].[Dim_Produto] ([BK_Produto]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
