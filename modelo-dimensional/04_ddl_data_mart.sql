/*==============================================================================
  Data Mart de Vendas - More Rhythm, SA
  DDL completo (SQL Server), GERADO a partir dos scripts do projeto SSIS:
    ssis/MoreRhythm_DW/SQL Scripts/Data Mart (um script .sql por tabela, ordem alfabetica = ordem do pacote Criar_DM)
    ssis/MoreRhythm_DW/SQL Scripts/Queries/CreateFKs.sql
  Nao editar aqui: alterar o script da tabela e voltar a gerar (modelo-dimensional/gerar_ddl_dm.py).
  Servem os testes (06_testes_data_mart.sql) e o anexo do relatorio; no projeto, o DDL e executado por Criar_DM.
  Convencao SCD2 (laboratorio): Data_Fim = NULL na versao corrente; sem hashes.
  O nome da base de dados e configuravel no projeto SSIS (parametro DataMartDBName); aqui MoreRhythm_DM.
==============================================================================*/
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
IF DB_ID(N'MoreRhythm_DM') IS NULL
    CREATE DATABASE MoreRhythm_DM;
GO
USE MoreRhythm_DM;
GO

/*---- CreateDimCliente.sql ----*/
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
GO

/*---- CreateDimData.sql ----*/
-- Data Mart: dimensao Data (papeis: Data da Fatura e Data de Pagamento). Sem SCD, valores imutaveis.
-- So cria se nao existir; nunca apaga nem esvazia (a carga e feita por Carregar_Dim_Data).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Data')
	CREATE TABLE [dbo].[Dim_Data]
	(
		[SK_Data] int NOT NULL,                       -- yyyymmdd; -1 = sem data
		[Data] date NOT NULL,
		[Dia_Mes] tinyint NOT NULL,
		[Dia_Ano] smallint NOT NULL,
		[Dia_Semana] tinyint NOT NULL,                -- 1=segunda ... 7=domingo (ISO)
		[Nome_Dia_Semana] varchar(15) NOT NULL,
		[Fim_Semana] bit NOT NULL,
		[Ultimo_Dia_Mes] bit NOT NULL,
		[Semana_Ano] tinyint NOT NULL,                -- semana ISO
		[Ano_Semana_ISO] smallint NOT NULL,
		[Mes] tinyint NOT NULL,
		[Nome_Mes] varchar(15) NOT NULL,
		[Ano_Mes] int NOT NULL,                       -- yyyymm
		[Trimestre] tinyint NOT NULL,
		[Quadrimestre] tinyint NOT NULL,
		[Semestre] tinyint NOT NULL,
		[Estacao_Ano] varchar(10) NOT NULL,
		[Ano] smallint NOT NULL,
		[Feriado_Nacional] bit NOT NULL,
		[Nome_Feriado] varchar(60) NULL,
		CONSTRAINT [PK_Dim_Data] PRIMARY KEY CLUSTERED ([SK_Data]),
		CONSTRAINT [UQ_Dim_Data_Data] UNIQUE ([Data])
	)
GO

/*---- CreateDimFornecedor.sql ----*/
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
GO

/*---- CreateDimFuncionario.sql ----*/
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
GO

/*---- CreateDimMoeda.sql ----*/
-- Data Mart: dimensao Moeda (EUR e GBP). SCD 1 (so correcoes). Carregada por Carregar_Dim_Data.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Moeda')
	CREATE TABLE [dbo].[Dim_Moeda]
	(
		[SK_Moeda] smallint IDENTITY(1,1) NOT NULL,
		[Codigo_ISO] char(3) NOT NULL,                -- EUR, GBP
		[Nome] nvarchar(30) NOT NULL,
		[Simbolo] nvarchar(3) NOT NULL,
		CONSTRAINT [PK_Dim_Moeda] PRIMARY KEY CLUSTERED ([SK_Moeda]),
		CONSTRAINT [UQ_Dim_Moeda_ISO] UNIQUE ([Codigo_ISO])
	)
GO

/*---- CreateDimProduto.sql ----*/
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
GO

/*---- CreateDimZona.sql ----*/
-- Data Mart: dimensao Zona (Norte, Centro, Sul, Ilhas, Espanha), partilhada por clientes e fornecedores.
-- Decisao de modelacao: a zona e uma dimensao propria ligada por FK (CreateFKDimZona.sql). Sem SCD: o nome so se corrige (tipo 1).
-- Pais derivado da zona. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Zona')
	CREATE TABLE [dbo].[Dim_Zona]
	(
		[SK_Zona] int IDENTITY(1,1) NOT NULL,
		[BK_Zona] numeric(5,0) NOT NULL,              -- zones.code
		[Zona] nvarchar(50) NOT NULL,                 -- zones.zone
		[Pais] nvarchar(30) NOT NULL,                 -- Portugal / Espanha (derivado da zona)
		CONSTRAINT [PK_Dim_Zona] PRIMARY KEY CLUSTERED ([SK_Zona])
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Zona_BK' AND object_id = OBJECT_ID('dbo.Dim_Zona'))
	CREATE UNIQUE NONCLUSTERED INDEX [IX_Dim_Zona_BK] ON [dbo].[Dim_Zona] ([BK_Zona])
GO

/*---- CreateFactTaxaCambio.sql ----*/
-- Data Mart: tabela de factos de conversao de moeda (aula de modelacao: "currency conversion fact table").
-- Uma linha por dia e por par de moedas (todas as combinacoes, nos dois sentidos; EUR para EUR = 1).
-- PK = conjunto das chaves das dimensoes. Carregada uma vez por dia, depois de Dim_Data e Dim_Moeda
-- (alfabeticamente CreateDim* corre antes deste script, por isso as chaves estrangeiras ficam aqui).
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Fact_Taxa_Cambio')
	CREATE TABLE [dbo].[Fact_Taxa_Cambio]
	(
		[SK_Data] int NOT NULL,
		[SK_Moeda_Origem] smallint NOT NULL,
		[SK_Moeda_Destino] smallint NOT NULL,
		[Taxa_Cambio] decimal(18,8) NOT NULL,         -- 1 unidade da moeda de origem = X unidades da de destino
		CONSTRAINT [PK_Fact_Taxa_Cambio] PRIMARY KEY CLUSTERED ([SK_Data], [SK_Moeda_Origem], [SK_Moeda_Destino]),
		CONSTRAINT [FK_Taxa_Data] FOREIGN KEY ([SK_Data]) REFERENCES [dbo].[Dim_Data] ([SK_Data]),
		CONSTRAINT [FK_Taxa_Moeda_Origem] FOREIGN KEY ([SK_Moeda_Origem]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda]),
		CONSTRAINT [FK_Taxa_Moeda_Destino] FOREIGN KEY ([SK_Moeda_Destino]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda]),
		CONSTRAINT [CK_Taxa_Positiva] CHECK ([Taxa_Cambio] > 0)
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Taxa_Moeda_Origem' AND object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio'))
	CREATE NONCLUSTERED INDEX [IX_Taxa_Moeda_Origem] ON [dbo].[Fact_Taxa_Cambio] ([SK_Moeda_Origem])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Taxa_Moeda_Destino' AND object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio'))
	CREATE NONCLUSTERED INDEX [IX_Taxa_Moeda_Destino] ON [dbo].[Fact_Taxa_Cambio] ([SK_Moeda_Destino])
GO

/*---- CreateFactVendas.sql ----*/
-- Data Mart: tabela de factos de vendas. Granularidade: uma linha de fatura.
-- PK = conjunto das chaves das dimensoes (data da fatura em primeiro lugar, para a otimizacao por data);
-- a fatura e dimensao degenerada. Sem chave substituta, sem hashes, sem lote do ETL.
-- As chaves estrangeiras NAO se criam aqui: CreateFKs.sql corre depois da carga (DropFKs.sql antes).
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Fact_Vendas')
	CREATE TABLE [dbo].[Fact_Vendas]
	(
		[SK_Data_Fatura] int NOT NULL,
		[SK_Cliente] int NOT NULL,
		[SK_Produto] int NOT NULL,
		[SK_Fornecedor] int NOT NULL,                 -- -1 = produto sem fornecedor
		[SK_Funcionario] int NOT NULL,
		[SK_Moeda] smallint NOT NULL,
		[Numero_Fatura] char(25) NOT NULL,            -- dimensao degenerada
		[SK_Data_Pagamento] int NOT NULL,             -- -1 = sem data de pagamento
		[BK_Linha_Fatura] char(25) NOT NULL,          -- invoices_lines.invoice_line_stamp_id (carga incremental)
		[Quantidade] decimal(14,4) NOT NULL,          -- negativa em devolucoes
		[Preco_Unitario] decimal(19,6) NOT NULL,      -- nao aditivo
		[Valor_Liquido] decimal(19,6) NOT NULL,       -- sem IVA e sem frete, moeda original
		[Valor_IVA] decimal(19,6) NOT NULL,
		[Frete_Alocado] decimal(19,6) NOT NULL,
		[Valor_Total] decimal(19,6) NOT NULL,         -- Valor_Liquido + Valor_IVA + Frete_Alocado
		[Valor_Liquido_EUR] decimal(19,6) NOT NULL,
		[Valor_IVA_EUR] decimal(19,6) NOT NULL,
		[Frete_Alocado_EUR] decimal(19,6) NOT NULL,
		[Valor_Total_EUR] decimal(19,6) NOT NULL,
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Fact_Vendas] PRIMARY KEY CLUSTERED
			([SK_Data_Fatura], [SK_Cliente], [SK_Produto], [SK_Fornecedor], [SK_Funcionario], [SK_Moeda], [Numero_Fatura]),
		CONSTRAINT [CK_Fact_Fatura_Dia] CHECK ([SK_Data_Fatura] <> -1)
	)

-- Um indice de coluna unica em cada chave estrangeira (a data da fatura ja e coberta pela PK, que a tem em primeiro).
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Cliente' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Cliente] ON [dbo].[Fact_Vendas] ([SK_Cliente])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Produto' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Produto] ON [dbo].[Fact_Vendas] ([SK_Produto])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Fornecedor' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Fornecedor] ON [dbo].[Fact_Vendas] ([SK_Fornecedor])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Funcionario' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Funcionario] ON [dbo].[Fact_Vendas] ([SK_Funcionario])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Moeda' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Moeda] ON [dbo].[Fact_Vendas] ([SK_Moeda])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Data_Pagamento' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Data_Pagamento] ON [dbo].[Fact_Vendas] ([SK_Data_Pagamento])
-- Procura por linha na carga incremental (Lookup "ja existe?") e por fatura (reconciliacao).
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Linha_Fatura' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE UNIQUE NONCLUSTERED INDEX [IX_Fact_Linha_Fatura] ON [dbo].[Fact_Vendas] ([BK_Linha_Fatura])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Numero_Fatura' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Numero_Fatura] ON [dbo].[Fact_Vendas] ([Numero_Fatura])
GO

/*---- CreateFKDimZona.sql ----*/
-- Chaves estrangeiras de Dim_Cliente e Dim_Fornecedor para Dim_Zona.
-- Fica na pasta Data Mart: corre depois de todos os CreateDim* e CreateFact* (ordem alfabetica) e antes de
-- InsertUnknownMembers.sql. Nao e apagada na carga (so as FK do facto de vendas o sao). Idempotente.
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Cliente_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Cliente'))
	ALTER TABLE [dbo].[Dim_Cliente] ADD CONSTRAINT [FK_Cliente_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fornecedor_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	ALTER TABLE [dbo].[Dim_Fornecedor] ADD CONSTRAINT [FK_Fornecedor_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
GO

/*---- InsertUnknownMembers.sql ----*/
-- Data Mart: membros "Desconhecido" (SK = -1) de cada dimensao. Idempotente: so insere os que faltam.
-- Corre depois dos CreateDim* e CreateFact* (ordem alfabetica da pasta). Versao corrente: Data_Fim NULL.
IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Data] WHERE [SK_Data] = -1)
	INSERT INTO [dbo].[Dim_Data] ([SK_Data], [Data], [Dia_Mes], [Dia_Ano], [Dia_Semana], [Nome_Dia_Semana], [Fim_Semana], [Ultimo_Dia_Mes],
		[Semana_Ano], [Ano_Semana_ISO], [Mes], [Nome_Mes], [Ano_Mes], [Trimestre], [Quadrimestre], [Semestre],
		[Estacao_Ano], [Ano], [Feriado_Nacional], [Nome_Feriado])
	VALUES (-1, '1900-01-01', 1, 1, 1, 'Sem data', 0, 0, 1, 1900, 1, 'Sem data', 190001, 1, 1, 1, 'Sem data', 1900, 0, NULL)

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Zona] WHERE [SK_Zona] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Zona] ON
	INSERT INTO [dbo].[Dim_Zona] ([SK_Zona], [BK_Zona], [Zona], [Pais]) VALUES (-1, -1, N'Desconhecida', N'Desconhecido')
	SET IDENTITY_INSERT [dbo].[Dim_Zona] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Cliente] WHERE [SK_Cliente] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Cliente] ON
	INSERT INTO [dbo].[Dim_Cliente] ([SK_Cliente], [BK_Cliente], [Nome], [NIF], [Cidade], [SK_Zona], [Tipo_Cliente], [Segmento],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, N'Desconhecido', 'N/D', N'Desconhecida', -1, N'Desconhecido', N'Desconhecido',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Cliente] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Produto] WHERE [SK_Produto] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Produto] ON
	INSERT INTO [dbo].[Dim_Produto] ([SK_Produto], [BK_Produto], [Designacao], [BK_Familia], [Familia], [BK_Categoria], [Categoria],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, 'N/D', N'Desconhecido', 'N/D', N'Desconhecida', -1, N'Desconhecida',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Produto] OFF
END

-- SK -1 = produtos sem fornecedor na origem (products.supplyer nulo)
IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Fornecedor] WHERE [SK_Fornecedor] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Fornecedor] ON
	INSERT INTO [dbo].[Dim_Fornecedor] ([SK_Fornecedor], [BK_Fornecedor], [Nome], [NIF], [Tipo_Fornecedor], [Cidade], [SK_Zona],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, N'Sem fornecedor', 'N/D', N'Desconhecido', N'Desconhecida', -1,
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Fornecedor] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Funcionario] WHERE [SK_Funcionario] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Funcionario] ON
	INSERT INTO [dbo].[Dim_Funcionario] ([SK_Funcionario], [BK_Funcionario], [Codigo], [Nome], [Email], [Grupo], [Departamento],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, 'N/D', N'Desconhecido', NULL, N'Desconhecido', N'Desconhecido',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Funcionario] OFF
END
GO

/*---- Queries/CreateFKs.sql (corre depois da carga do facto; aqui, no fim do DDL) ----*/
-- Cria as chaves estrangeiras de Fact_Vendas DEPOIS da carga do facto (Execute SQL Task de Carregar_Fact_Vendas).
-- Idempotente: so cria as que faltam. Falha se o facto tiver uma SK sem correspondencia na dimensao (integridade).
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Fatura' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Data_Fatura] FOREIGN KEY ([SK_Data_Fatura]) REFERENCES [dbo].[Dim_Data] ([SK_Data])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Pagamento' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Data_Pagamento] FOREIGN KEY ([SK_Data_Pagamento]) REFERENCES [dbo].[Dim_Data] ([SK_Data])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Cliente' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Cliente] FOREIGN KEY ([SK_Cliente]) REFERENCES [dbo].[Dim_Cliente] ([SK_Cliente])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Produto' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Produto] FOREIGN KEY ([SK_Produto]) REFERENCES [dbo].[Dim_Produto] ([SK_Produto])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Fornecedor' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Fornecedor] FOREIGN KEY ([SK_Fornecedor]) REFERENCES [dbo].[Dim_Fornecedor] ([SK_Fornecedor])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Funcionario' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Funcionario] FOREIGN KEY ([SK_Funcionario]) REFERENCES [dbo].[Dim_Funcionario] ([SK_Funcionario])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Moeda' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Moeda] FOREIGN KEY ([SK_Moeda]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda])
GO

/*---- Dim_Moeda: EUR e GBP (no projeto, carregada por Carregar_Dim_Data) ----*/
IF NOT EXISTS (SELECT 1 FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'EUR') INSERT INTO dbo.Dim_Moeda (Codigo_ISO, Nome, Simbolo) VALUES ('EUR', N'Euro', N'€');
IF NOT EXISTS (SELECT 1 FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'GBP') INSERT INTO dbo.Dim_Moeda (Codigo_ISO, Nome, Simbolo) VALUES ('GBP', N'Libra esterlina', N'£');
GO
