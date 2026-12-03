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
