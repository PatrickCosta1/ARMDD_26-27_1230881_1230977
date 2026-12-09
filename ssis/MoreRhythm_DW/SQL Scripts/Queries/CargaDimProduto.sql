-- Data Mart: carga incremental de Dim_Produto (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a staging
-- pelos sinonimos dbo.syn_stg_products, syn_stg_families, syn_stg_categories e syn_dqp_products (criados por Carregar_Dim_Produto).
-- A staging so traz o que mudou (os produtos sem datas vem sempre): nunca se recarrega tudo. Idempotente.
-- SCD1: Designacao
-- SCD2: BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria, Classificacao_Produto, Taxa_IVA
-- R04: produto sem designacao, familia ou categoria nao carrega: fica em dqp_products.
-- Se uma familia ou categoria mudou mas o produto nao veio na staging, usa-se a versao corrente do produto no Data Mart
-- com os dados novos da familia ou categoria (para o SCD2 da familia e da categoria chegar a todos os produtos).
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(data de alteracao, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Hoje date = CAST(GETDATE() AS date);

-- Familias e categorias: as que vieram na staging; as restantes vem da versao corrente de Dim_Produto
SELECT RTRIM(reference) AS BK_Familia, LTRIM(RTRIM(name)) AS Familia, NULLIF(LTRIM(RTRIM(classification)), '') AS Classificacao_Familia,
	last_update_date AS Data_Alteracao
INTO #Fam
FROM dbo.syn_stg_families;

SELECT Code AS BK_Categoria, LTRIM(RTRIM(Category)) AS Categoria
INTO #Cat
FROM dbo.syn_stg_categories;

-- Produtos vindos da staging
SELECT
	RTRIM(p.reference) AS BK_Produto,
	NULLIF(LTRIM(RTRIM(p.designation)), '') AS Designacao,
	NULLIF(LTRIM(RTRIM(p.family)), '') AS BK_Familia,
	p.category AS BK_Categoria,
	NULLIF(LTRIM(RTRIM(p.classification)), '') AS Classificacao_Produto,
	CAST(p.vat_rate AS decimal(5, 2)) AS Taxa_IVA,
	ISNULL(DATEADD(SECOND, DATEDIFF(SECOND, 0, p.create_time), CAST(p.create_date AS datetime2(0))), '1900-01-01') AS Data_Criacao_Origem,
	ISNULL(DATEADD(SECOND, DATEDIFF(SECOND, 0, p.last_update_time), CAST(p.last_update_date AS datetime2(0))), '1900-01-01') AS Data_Atualizacao_Origem,
	ISNULL(p.last_update_date, @Hoje) AS Data_Alteracao
INTO #Prod
FROM dbo.syn_stg_products p;

-- Produtos que nao vieram, mas cuja familia ou categoria mudou
INSERT INTO #Prod (BK_Produto, Designacao, BK_Familia, BK_Categoria, Classificacao_Produto, Taxa_IVA,
	Data_Criacao_Origem, Data_Atualizacao_Origem, Data_Alteracao)
SELECT d.BK_Produto, d.Designacao, d.BK_Familia, d.BK_Categoria, d.Classificacao_Produto, d.Taxa_IVA,
	d.Data_Criacao_Origem, d.Data_Atualizacao_Origem, ISNULL(f.Data_Alteracao, @Hoje)
FROM dbo.Dim_Produto d
LEFT JOIN #Fam f ON f.BK_Familia = d.BK_Familia
WHERE d.Versao_Atual = 1 AND d.SK_Produto <> -1
	AND (f.BK_Familia IS NOT NULL OR d.BK_Categoria IN (SELECT BK_Categoria FROM #Cat))
	AND NOT EXISTS (SELECT 1 FROM #Prod x WHERE x.BK_Produto = d.BK_Produto);

-- Resolve a familia e a categoria (staging primeiro, depois a versao corrente do Data Mart)
SELECT p.*,
	COALESCE(f.Familia, df.Familia) AS Familia,
	CASE WHEN f.BK_Familia IS NOT NULL THEN f.Classificacao_Familia ELSE df.Classificacao_Familia END AS Classificacao_Familia,
	COALESCE(c.Categoria, dc.Categoria) AS Categoria
INTO #Todos
FROM #Prod p
LEFT JOIN #Fam f ON f.BK_Familia = p.BK_Familia
OUTER APPLY (SELECT TOP (1) x.Familia, x.Classificacao_Familia FROM dbo.Dim_Produto x
	WHERE x.BK_Familia = p.BK_Familia AND x.Versao_Atual = 1 ORDER BY x.SK_Produto DESC) df
LEFT JOIN #Cat c ON c.BK_Categoria = p.BK_Categoria
OUTER APPLY (SELECT TOP (1) x.Categoria FROM dbo.Dim_Produto x
	WHERE x.BK_Categoria = p.BK_Categoria AND x.Versao_Atual = 1 ORDER BY x.SK_Produto DESC) dc;

-- R04: sem designacao, familia ou categoria o produto nao carrega e fica em dqp_products (uma vez por produto e regra)
INSERT INTO dbo.syn_dqp_products (reference, designation, family, stock, current_sell_price, supplyer, minimum_stock, category,
	classification, last_cost_price, vat_rate, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT p.reference, p.designation, p.family, p.stock, p.current_sell_price, p.supplyer, p.minimum_stock, p.category,
	p.classification, p.last_cost_price, p.vat_rate, p.create_date, p.create_time, p.last_update_date, p.last_update_time,
	'R04', N'Produto sem designacao, familia ou categoria: nao carregado no Data Mart'
FROM dbo.syn_stg_products p
JOIN #Todos t ON t.BK_Produto = RTRIM(p.reference)
	AND (t.Designacao IS NULL OR t.BK_Familia IS NULL OR t.Familia IS NULL OR t.BK_Categoria IS NULL OR t.Categoria IS NULL)
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_products q WHERE q.reference = p.reference AND q.DQP_Regra = 'R04');

SELECT * INTO #Src FROM #Todos
WHERE Designacao IS NOT NULL AND BK_Familia IS NOT NULL AND Familia IS NOT NULL AND BK_Categoria IS NOT NULL AND Categoria IS NOT NULL;

-- 1) SCD1: atualiza todas as versoes do produto quando a designacao mudou
UPDATE d
SET Designacao = s.Designacao, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Produto d
JOIN #Src s ON s.BK_Produto = d.BK_Produto
WHERE d.SK_Produto <> -1 AND d.Designacao <> s.Designacao;

-- 2) SCD2: produtos cuja versao corrente difere nos atributos historicos
SELECT d.SK_Produto AS SK_Atual,
	s.BK_Produto,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Produto d ON d.BK_Produto = s.BK_Produto AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria, s.Classificacao_Produto, s.Taxa_IVA
	INTERSECT SELECT d.BK_Familia, d.Familia, d.Classificacao_Familia, d.BK_Categoria, d.Categoria, d.Classificacao_Produto, d.Taxa_IVA);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Produto d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Produto;

INSERT INTO dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria,
	Classificacao_Produto, Taxa_IVA, Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Produto, s.Designacao, s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria,
	s.Classificacao_Produto, s.Taxa_IVA, m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Produto = s.BK_Produto;

-- 3) Produtos novos
INSERT INTO dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria,
	Classificacao_Produto, Taxa_IVA, Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Produto, s.Designacao, s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria,
	s.Classificacao_Produto, s.Taxa_IVA, '1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto d WHERE d.BK_Produto = s.BK_Produto);

DROP TABLE #Fam, #Cat, #Prod, #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
