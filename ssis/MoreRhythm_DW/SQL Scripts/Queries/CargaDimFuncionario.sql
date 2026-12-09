-- Data Mart: carga incremental de Dim_Funcionario (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a
-- staging pelo sinonimo dbo.syn_stg_employees (criado por Carregar_Dim_Funcionario).
-- A staging so traz o que mudou: nunca se recarrega tudo. Idempotente (2.a execucao sem alteracoes: 0 linhas mexidas).
-- SCD1: Codigo, Nome, Email (atualiza todas as versoes do funcionario)
-- SCD2: Grupo, Departamento, BK_Chefe (fecha a versao corrente e abre outra); Nome_Chefe acompanha o nome do chefe.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Origem limpa (R02: email vazio ou com formato invalido passa a NULL; o original fica na staging)
SELECT
	e.number AS BK_Funcionario,
	LTRIM(RTRIM(e.code)) AS Codigo,
	LTRIM(RTRIM(e.name)) AS Nome,
	CASE WHEN LTRIM(RTRIM(e.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(e.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(e.email))) - LEN(REPLACE(LTRIM(RTRIM(e.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(e.email)) END AS Email,
	LTRIM(RTRIM(e.[group])) AS Grupo,
	LTRIM(RTRIM(e.departament)) AS Departamento,
	e.chief AS BK_Chefe,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, e.create_time), CAST(e.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, e.last_update_time), CAST(e.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	e.last_update_date AS Data_Alteracao
INTO #Src
FROM dbo.syn_stg_employees e;

-- 1) SCD1: atualiza todas as versoes do funcionario quando um atributo de tipo 1 mudou
UPDATE d
SET Codigo = s.Codigo, Nome = s.Nome, Email = s.Email, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Funcionario d
JOIN #Src s ON s.BK_Funcionario = d.BK_Funcionario
WHERE d.BK_Funcionario <> -1
	AND NOT EXISTS (SELECT s.Codigo, s.Nome, s.Email INTERSECT SELECT d.Codigo, d.Nome, d.Email);

-- 2) SCD2: funcionarios cuja versao corrente difere nos atributos historicos
SELECT d.SK_Funcionario AS SK_Atual,
	s.BK_Funcionario,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Funcionario d ON d.BK_Funcionario = s.BK_Funcionario AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Grupo, s.Departamento, s.BK_Chefe INTERSECT SELECT d.Grupo, d.Departamento, d.BK_Chefe);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Funcionario d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Funcionario;

INSERT INTO dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, BK_Chefe, Nome_Chefe,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Funcionario, s.Codigo, s.Nome, s.Email, s.Grupo, s.Departamento, s.BK_Chefe, NULL,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Funcionario = s.BK_Funcionario;

-- 3) Funcionarios novos
INSERT INTO dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, BK_Chefe, Nome_Chefe,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Funcionario, s.Codigo, s.Nome, s.Email, s.Grupo, s.Departamento, s.BK_Chefe, NULL,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario d WHERE d.BK_Funcionario = s.BK_Funcionario);

-- 4) Nome do chefe (auto-juncao pela BK do chefe): acompanha o nome corrente do chefe em todas as versoes
UPDATE d
SET Nome_Chefe = c.Nome
FROM dbo.Dim_Funcionario d
LEFT JOIN dbo.Dim_Funcionario c ON c.BK_Funcionario = d.BK_Chefe AND c.Versao_Atual = 1
WHERE d.BK_Funcionario <> -1
	AND NOT EXISTS (SELECT d.Nome_Chefe INTERSECT SELECT c.Nome);

DROP TABLE #Src, #Mudancas;
COMMIT TRANSACTION;
