-- Data Mart: carga incremental de Dim_Cliente (SCD tipo 1 e tipo 2, clientes duplicados consolidados).
-- Corre sobre a base do Data Mart e le a staging pelos sinonimos dbo.syn_stg_customers, dbo.syn_dqp_customers e
-- dbo.syn_stg_customer_duplicate_groups (criados por Carregar_Dim_Cliente). A staging so traz o que mudou. Idempotente.
-- Duplicados (R01): BK_Cliente = COALESCE(sobrevivente, numero). Cada atributo usa o valor valido do sobrevivente e, se
--   faltar, o do cliente absorvido (que tem de vir no mesmo lote). Um sobrevivente que nao veio no lote nao e atualizado
--   por causa de um absorvido (limitacao conhecida, ver a seccao Melhoramentos possiveis e limitacoes do relatorio).
-- SCD1: Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento
-- SCD2: Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido
-- R02: NIF nao identificativo -> 'N/D'; email invalido -> NULL; cliente sem nome nao carrega.
-- R03: cliente sem zona (NULL ou sem correspondencia em Dim_Zona) nao carrega: fica em dqp_customers.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1) Limpeza linha a linha (valor invalido -> NULL) e ligacao ao sobrevivente
SELECT c.number,
	COALESCE(g.survivor_customer_number, c.number) AS BK_Cliente,
	CASE WHEN COALESCE(g.survivor_customer_number, c.number) = c.number THEN 0 ELSE 1 END AS Absorvido,
	c.zone AS BK_Zona,
	z.SK_Zona,
	NULLIF(LTRIM(RTRIM(c.name)), '') AS Nome,
	CASE WHEN REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', '') IN ('')
		OR REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', ''), '0', '') = '' THEN NULL
		ELSE REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', '') END AS NIF,
	NULLIF(LTRIM(RTRIM(c.contact)), '') AS Contacto,
	CASE WHEN LTRIM(RTRIM(c.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(c.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(c.email))) - LEN(REPLACE(LTRIM(RTRIM(c.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(c.email)) END AS Email,
	NULLIF(LTRIM(RTRIM(c.phone)), '') AS Telefone,
	NULLIF(LTRIM(RTRIM(c.mobile)), '') AS Telemovel,
	NULLIF(LTRIM(RTRIM(c.address)), '') AS Morada,
	NULLIF(LTRIM(RTRIM(c.zip_code)), '') AS Codigo_Postal,
	CAST(c.days_pay_invoices AS smallint) AS Dias_Pagamento,
	NULLIF(LTRIM(RTRIM(c.clity)), '') AS Cidade,
	NULLIF(LTRIM(RTRIM(c.[type])), '') AS Tipo_Cliente,
	NULLIF(LTRIM(RTRIM(c.segment)), '') AS Segmento,
	NULLIF(c.seller, 0) AS BK_Vendedor,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, c.create_time), CAST(c.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, c.last_update_time), CAST(c.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	c.last_update_date AS Data_Alteracao
INTO #Limpo
FROM dbo.syn_stg_customers c
LEFT JOIN dbo.syn_stg_customer_duplicate_groups g ON g.source_customer_number = c.number AND g.review_status = 'ACTIVE'
LEFT JOIN dbo.Dim_Zona z ON z.BK_Zona = c.zone AND z.SK_Zona <> -1;

-- Sobreviventes presentes no lote, ou clientes sem duplicado (um absorvido sozinho nao atualiza o sobrevivente)
DELETE l FROM #Limpo l
WHERE l.Absorvido = 1 AND NOT EXISTS (SELECT 1 FROM #Limpo s WHERE s.number = l.BK_Cliente);

-- 2) Consolidacao: um registo por cliente real; cada atributo vem do sobrevivente e, se invalido, de um absorvido
SELECT b.BK_Cliente,
	(SELECT TOP 1 x.Nome FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Nome IS NOT NULL ORDER BY x.Absorvido, x.number) AS Nome,
	ISNULL((SELECT TOP 1 x.NIF FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.NIF IS NOT NULL ORDER BY x.Absorvido, x.number), 'N/D') AS NIF,
	(SELECT TOP 1 x.Contacto FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Contacto IS NOT NULL ORDER BY x.Absorvido, x.number) AS Contacto,
	(SELECT TOP 1 x.Email FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Email IS NOT NULL ORDER BY x.Absorvido, x.number) AS Email,
	(SELECT TOP 1 x.Telefone FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Telefone IS NOT NULL ORDER BY x.Absorvido, x.number) AS Telefone,
	(SELECT TOP 1 x.Telemovel FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Telemovel IS NOT NULL ORDER BY x.Absorvido, x.number) AS Telemovel,
	(SELECT TOP 1 x.Morada FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Morada IS NOT NULL ORDER BY x.Absorvido, x.number) AS Morada,
	(SELECT TOP 1 x.Codigo_Postal FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Codigo_Postal IS NOT NULL ORDER BY x.Absorvido, x.number) AS Codigo_Postal,
	b.Dias_Pagamento,
	ISNULL((SELECT TOP 1 x.Cidade FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Cidade IS NOT NULL ORDER BY x.Absorvido, x.number), N'Desconhecida') AS Cidade,
	(SELECT TOP 1 x.SK_Zona FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.SK_Zona IS NOT NULL ORDER BY x.Absorvido, x.number) AS SK_Zona,
	ISNULL(b.Tipo_Cliente, N'Desconhecido') AS Tipo_Cliente,
	ISNULL(b.Segmento, N'Desconhecido') AS Segmento,
	f.Nome AS Vendedor_Atribuido,
	b.Data_Criacao_Origem, b.Data_Atualizacao_Origem, b.Data_Alteracao
INTO #Todos
FROM #Limpo b
LEFT JOIN dbo.Dim_Funcionario f ON f.BK_Funcionario = b.BK_Vendedor AND f.Versao_Atual = 1
WHERE b.Absorvido = 0;

-- R03: sem zona valida o cliente nao carrega e fica em dqp_customers (uma vez por cliente e regra)
INSERT INTO dbo.syn_dqp_customers (number, name, taxpayer_number, phone, mobile, contact, email, address, clity, zip_code, zone,
	[type], seller, days_pay_invoices, BBAN, segment, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT c.number, c.name, c.taxpayer_number, c.phone, c.mobile, c.contact, c.email, c.address, c.clity, c.zip_code, c.zone,
	c.[type], c.seller, c.days_pay_invoices, c.BBAN, c.segment, c.create_date, c.create_time, c.last_update_date, c.last_update_time,
	'R03', N'Cliente sem zona valida: nao carregado no Data Mart'
FROM dbo.syn_stg_customers c
JOIN #Todos t ON t.BK_Cliente = c.number AND t.SK_Zona IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_customers q WHERE q.number = c.number AND q.DQP_Regra = 'R03');

-- R02: cliente sem nome nao tem identificacao e nao carrega
INSERT INTO dbo.syn_dqp_customers (number, name, taxpayer_number, phone, mobile, contact, email, address, clity, zip_code, zone,
	[type], seller, days_pay_invoices, BBAN, segment, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT c.number, c.name, c.taxpayer_number, c.phone, c.mobile, c.contact, c.email, c.address, c.clity, c.zip_code, c.zone,
	c.[type], c.seller, c.days_pay_invoices, c.BBAN, c.segment, c.create_date, c.create_time, c.last_update_date, c.last_update_time,
	'R02', N'Cliente sem nome: nao carregado no Data Mart'
FROM dbo.syn_stg_customers c
JOIN #Todos t ON t.BK_Cliente = c.number AND t.Nome IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_customers q WHERE q.number = c.number AND q.DQP_Regra = 'R02');

SELECT * INTO #Src FROM #Todos WHERE SK_Zona IS NOT NULL AND Nome IS NOT NULL;

-- 3) SCD1: atualiza todas as versoes do cliente quando um atributo de tipo 1 mudou
UPDATE d
SET Nome = s.Nome, NIF = s.NIF, Contacto = s.Contacto, Email = s.Email, Telefone = s.Telefone, Telemovel = s.Telemovel,
	Morada = s.Morada, Codigo_Postal = s.Codigo_Postal, Dias_Pagamento = s.Dias_Pagamento,
	Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Cliente d
JOIN #Src s ON s.BK_Cliente = d.BK_Cliente
WHERE d.BK_Cliente <> -1
	AND NOT EXISTS (SELECT s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento
		INTERSECT SELECT d.Nome, d.NIF, d.Contacto, d.Email, d.Telefone, d.Telemovel, d.Morada, d.Codigo_Postal, d.Dias_Pagamento);

-- 4) SCD2: clientes cuja versao corrente difere nos atributos historicos
SELECT d.SK_Cliente AS SK_Atual,
	s.BK_Cliente,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Cliente d ON d.BK_Cliente = s.BK_Cliente AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido
	INTERSECT SELECT d.Cidade, d.SK_Zona, d.Tipo_Cliente, d.Segmento, d.Vendedor_Atribuido);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Cliente d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Cliente;

INSERT INTO dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento,
	Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Cliente, s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento,
	s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Cliente = s.BK_Cliente;

-- 5) Clientes novos
INSERT INTO dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento,
	Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Cliente, s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento,
	s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Cliente d WHERE d.BK_Cliente = s.BK_Cliente);

DROP TABLE #Limpo, #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
