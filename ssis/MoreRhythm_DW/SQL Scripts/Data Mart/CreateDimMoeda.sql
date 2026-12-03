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
