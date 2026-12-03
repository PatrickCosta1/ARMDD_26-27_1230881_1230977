-- Data Mart: dimensao Cliente (SCD tipo 1 e tipo 2, tratado pelo componente Slowly Changing Dimension).
-- Convencao do laboratorio: Data_Fim = NULL na versao corrente; Versao_Atual preenchida no fluxo de dados.
-- Sem hashes. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Cliente')
	CREATE TABLE [dbo].[Dim_Cliente]
	(
		[SK_Cliente] int IDENTITY(1,1) NOT NULL,
		[BK_Cliente] numeric(10,0) NOT NULL,          -- customers.number (do sobrevivente, se duplicado)
		[Nome] nvarchar(55) NOT NULL,                 -- SCD1
		[NIF] varchar(20) NOT NULL,                   -- SCD1 ('N/D' se vazio ou zeros)
		[Contacto] nvarchar(30) NULL,                 -- SCD1
		[Email] varchar(45) NULL,                     -- SCD1
		[Telefone] varchar(60) NULL,                  -- SCD1
		[Telemovel] varchar(45) NULL,                 -- SCD1
		[Morada] nvarchar(55) NULL,                   -- SCD1
		[Codigo_Postal] varchar(45) NULL,             -- SCD1
		[Dias_Pagamento] smallint NULL,               -- SCD1
		[Cidade] nvarchar(43) NOT NULL,               -- SCD2
		[SK_Zona] int NOT NULL,                       -- SCD2 (FK para Dim_Zona, partilhada com Dim_Fornecedor)
		[Tipo_Cliente] nvarchar(20) NOT NULL,         -- SCD2
		[Segmento] nvarchar(25) NOT NULL,             -- SCD2
		[Vendedor_Atribuido] nvarchar(30) NULL,       -- SCD2 (seller = 0 -> NULL)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Cliente_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Cliente] PRIMARY KEY CLUSTERED ([SK_Cliente]),
		CONSTRAINT [CK_Dim_Cliente_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Cliente_Zona' AND object_id = OBJECT_ID('dbo.Dim_Cliente'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Cliente_Zona] ON [dbo].[Dim_Cliente] ([SK_Zona])

-- Indice nao agrupado na chave de negocio: a procura da versao corrente (SCD) e o Lookup do facto usam-no.
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Cliente_BK' AND object_id = OBJECT_ID('dbo.Dim_Cliente'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Cliente_BK] ON [dbo].[Dim_Cliente] ([BK_Cliente]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
