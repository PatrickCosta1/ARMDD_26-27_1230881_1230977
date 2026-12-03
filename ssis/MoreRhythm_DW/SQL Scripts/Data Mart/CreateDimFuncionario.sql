-- Data Mart: dimensao Funcionario. SCD tipo 1 e tipo 2. Data_Fim = NULL na versao corrente. Sem hashes.
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Funcionario')
	CREATE TABLE [dbo].[Dim_Funcionario]
	(
		[SK_Funcionario] int IDENTITY(1,1) NOT NULL,
		[BK_Funcionario] numeric(6,0) NOT NULL,       -- employees.number
		[Codigo] varchar(20) NOT NULL,                -- SCD1
		[Nome] nvarchar(30) NOT NULL,                 -- SCD1
		[Email] varchar(100) NULL,                    -- SCD1 (NULL se vazio ou formato invalido, R02)
		[Grupo] nvarchar(20) NOT NULL,                -- SCD2
		[Departamento] nvarchar(20) NOT NULL,         -- SCD2
		[BK_Chefe] numeric(6,0) NULL,                 -- SCD2
		[Nome_Chefe] nvarchar(30) NULL,               -- SCD2 (por BK_Chefe)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Funcionario_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Funcionario] PRIMARY KEY CLUSTERED ([SK_Funcionario]),
		CONSTRAINT [CK_Dim_Funcionario_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Funcionario_BK' AND object_id = OBJECT_ID('dbo.Dim_Funcionario'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Funcionario_BK] ON [dbo].[Dim_Funcionario] ([BK_Funcionario]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
