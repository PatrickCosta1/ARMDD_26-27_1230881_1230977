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
