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
