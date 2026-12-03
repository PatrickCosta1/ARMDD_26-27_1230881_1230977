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
