-- Data Mart: carga incremental de Dim_Fornecedor (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a
-- staging pelos sinonimos dbo.syn_stg_suplliers e dbo.syn_dqp_suplliers (criados por Carregar_Dim_Fornecedor).
-- A staging so traz o que mudou: nunca se recarrega tudo. Idempotente.
-- SCD1: Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email, Telefone, Telemovel, Dias_Pagamento
-- SCD2: Tipo_Fornecedor, Cidade, SK_Zona
-- R03: fornecedor sem zona (NULL ou sem correspondencia em Dim_Zona) nao carrega: fica em dqp_suplliers.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Origem limpa: textos aparados, vazio passa a NULL nos atributos opcionais, NIF nao identificativo = N/D, email invalido = NULL (R02)
SELECT
	s.number AS BK_Fornecedor,
	s.zone AS BK_Zona,
	z.SK_Zona,
	LTRIM(RTRIM(s.name)) AS Nome,
	CASE WHEN REPLACE(LTRIM(RTRIM(s.taxpayer_number)), ' ', '') IN ('', '0', '00', '000000000')
		OR REPLACE(LTRIM(RTRIM(s.taxpayer_number)), '0', '') = '' THEN 'N/D'
		ELSE REPLACE(LTRIM(RTRIM(s.taxpayer_number)), ' ', '') END AS NIF,
	NULLIF(LTRIM(RTRIM(s.nationality)), '') AS Nacionalidade,
	NULLIF(LTRIM(RTRIM(s.address)), '') AS Morada,
	NULLIF(LTRIM(RTRIM(s.zip_code)), '') AS Codigo_Postal,
	NULLIF(LTRIM(RTRIM(s.contact)), '') AS Contacto,
	NULLIF(LTRIM(RTRIM(s.contact_position)), '') AS Cargo_Contacto,
	CASE WHEN LTRIM(RTRIM(s.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(s.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(s.email))) - LEN(REPLACE(LTRIM(RTRIM(s.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(s.email)) END AS Email,
	NULLIF(LTRIM(RTRIM(s.phone)), '') AS Telefone,
	NULLIF(LTRIM(RTRIM(s.mobile)), '') AS Telemovel,
	CAST(s.days_pay_invoices AS smallint) AS Dias_Pagamento,
	ISNULL(NULLIF(LTRIM(RTRIM(s.[type])), ''), N'Desconhecido') AS Tipo_Fornecedor,
	ISNULL(NULLIF(LTRIM(RTRIM(s.city)), ''), N'Desconhecida') AS Cidade,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, s.create_time), CAST(s.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, s.last_update_time), CAST(s.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	s.last_update_date AS Data_Alteracao
INTO #Todos
FROM dbo.syn_stg_suplliers s
LEFT JOIN dbo.Dim_Zona z ON z.BK_Zona = s.zone AND z.SK_Zona <> -1;

-- R03: sem zona valida o fornecedor nao carrega e fica em dqp_suplliers (uma vez por fornecedor e regra)
INSERT INTO dbo.syn_dqp_suplliers (number, name, phone, contact, address, city, zip_code, taxpayer_number, zone, [type],
	days_pay_invoices, contact_position, email, nationality, mobile, create_date, create_time, last_update_date, last_update_time,
	DQP_Regra, DQP)
SELECT s.number, s.name, s.phone, s.contact, s.address, s.city, s.zip_code, s.taxpayer_number, s.zone, s.[type],
	s.days_pay_invoices, s.contact_position, s.email, s.nationality, s.mobile, s.create_date, s.create_time, s.last_update_date, s.last_update_time,
	'R03', N'Fornecedor sem zona valida: nao carregado no Data Mart'
FROM dbo.syn_stg_suplliers s
JOIN #Todos t ON t.BK_Fornecedor = s.number AND t.SK_Zona IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_suplliers q WHERE q.number = s.number AND q.DQP_Regra = 'R03');

SELECT * INTO #Src FROM #Todos WHERE SK_Zona IS NOT NULL;

-- 1) SCD1: atualiza todas as versoes do fornecedor quando um atributo de tipo 1 mudou
UPDATE d
SET Nome = s.Nome, NIF = s.NIF, Nacionalidade = s.Nacionalidade, Morada = s.Morada, Codigo_Postal = s.Codigo_Postal,
	Contacto = s.Contacto, Cargo_Contacto = s.Cargo_Contacto, Email = s.Email, Telefone = s.Telefone,
	Telemovel = s.Telemovel, Dias_Pagamento = s.Dias_Pagamento, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Fornecedor d
JOIN #Src s ON s.BK_Fornecedor = d.BK_Fornecedor
WHERE d.BK_Fornecedor <> -1
	AND NOT EXISTS (SELECT s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
			s.Telefone, s.Telemovel, s.Dias_Pagamento
		INTERSECT SELECT d.Nome, d.NIF, d.Nacionalidade, d.Morada, d.Codigo_Postal, d.Contacto, d.Cargo_Contacto, d.Email,
			d.Telefone, d.Telemovel, d.Dias_Pagamento);

-- 2) SCD2: fornecedores cuja versao corrente difere nos atributos historicos
SELECT d.SK_Fornecedor AS SK_Atual,
	s.BK_Fornecedor,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Fornecedor d ON d.BK_Fornecedor = s.BK_Fornecedor AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Tipo_Fornecedor, s.Cidade, s.SK_Zona INTERSECT SELECT d.Tipo_Fornecedor, d.Cidade, d.SK_Zona);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Fornecedor d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Fornecedor;

INSERT INTO dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email,
	Telefone, Telemovel, Dias_Pagamento, Tipo_Fornecedor, Cidade, SK_Zona,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Fornecedor, s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
	s.Telefone, s.Telemovel, s.Dias_Pagamento, s.Tipo_Fornecedor, s.Cidade, s.SK_Zona,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Fornecedor = s.BK_Fornecedor;

-- 3) Fornecedores novos
INSERT INTO dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email,
	Telefone, Telemovel, Dias_Pagamento, Tipo_Fornecedor, Cidade, SK_Zona,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Fornecedor, s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
	s.Telefone, s.Telemovel, s.Dias_Pagamento, s.Tipo_Fornecedor, s.Cidade, s.SK_Zona,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor d WHERE d.BK_Fornecedor = s.BK_Fornecedor);

DROP TABLE #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
