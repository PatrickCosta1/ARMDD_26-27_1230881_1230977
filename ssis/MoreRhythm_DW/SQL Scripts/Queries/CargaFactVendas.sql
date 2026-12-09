-- Data Mart: carga incremental de Fact_Vendas (uma linha por linha de fatura). Corre sobre a base do Data Mart e le a
-- staging pelos sinonimos dbo.syn_stg_invoices, syn_stg_invoices_lines, syn_dqp_invoices, syn_dqp_invoices_lines,
-- syn_stg_products e syn_stg_customer_duplicate_groups (criados por Carregar_Fact_Vendas). Idempotente.
-- A extracao traz a fatura inteira (cabecalho e linhas) sempre que uma das partes muda; a fatura e a unidade de carga.
-- Rejeicoes (a fatura inteira fica em dqp_invoices e dqp_invoices_lines, uma vez por fatura e regra):
--   R06 linha com quantidade x preco diferente de line_total, ou sem IVA (tolerancia 0,01)
--   R07 total de produtos do cabecalho diferente da soma das linhas (0,01)
--   R11 final_total diferente de products_total + shipping_cost + vat_value (0,01)
--   R08 referencia sem dimensao: cliente, funcionario, produto, fornecedor, moeda, taxa de cambio ou data
-- Frete_Alocado = ROUND(shipping_cost x line_total / soma das linhas, 6); o resto do arredondamento vai para a ultima linha
--   (por invoice_line_stamp_id), por isso a soma por fatura e igual a shipping_cost. Soma zero: divisao igual pelas linhas.
-- Valores em euros = ROUND(valor x taxa do dia da fatura em Fact_Taxa_Cambio, 6). Cliente: sobrevivente do mapa de duplicados.
-- Fornecedor: o de stg_products se o produto veio no lote; senao o ja gravado para a linha ou para o produto; senao -1.
--   Limitacao: o fornecedor nao se historiza (ver mappings/04_mapeamento_staging_datamart.md).
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1) Cabecalhos com as somas das linhas e as chaves das dimensoes (versao corrente)
SELECT i.invoice_stamp_id, i.invoice_date, i.customer, i.employee, i.payment_date, i.currency, i.products_total,
	i.shipping_cost, i.vat_value, i.final_total,
	ISNULL(s.soma, 0) AS soma, ISNULL(s.n, 0) AS n, ISNULL(s.r06, 0) AS r06,
	dc.SK_Cliente, dfu.SK_Funcionario, dm.SK_Moeda, t.Taxa_Cambio,
	YEAR(i.invoice_date) * 10000 + MONTH(i.invoice_date) * 100 + DAY(i.invoice_date) AS SK_Data_Fatura,
	CASE WHEN i.payment_date <= '1900-01-01' THEN -1
		ELSE YEAR(i.payment_date) * 10000 + MONTH(i.payment_date) * 100 + DAY(i.payment_date) END AS SK_Data_Pagamento
INTO #Fat
FROM dbo.syn_stg_invoices i
LEFT JOIN (SELECT invoice_stamp_id, SUM(line_total) AS soma, COUNT(*) AS n,
		SUM(CASE WHEN line_vat IS NULL OR ABS(line_total - quantity * unit_price) > 0.01 THEN 1 ELSE 0 END) AS r06
	FROM dbo.syn_stg_invoices_lines GROUP BY invoice_stamp_id) s ON s.invoice_stamp_id = i.invoice_stamp_id
LEFT JOIN dbo.syn_stg_customer_duplicate_groups g ON g.source_customer_number = i.customer AND g.review_status = 'ACTIVE'
LEFT JOIN dbo.Dim_Cliente dc ON dc.BK_Cliente = COALESCE(g.survivor_customer_number, i.customer) AND dc.Versao_Atual = 1
LEFT JOIN dbo.Dim_Funcionario dfu ON dfu.BK_Funcionario = i.employee AND dfu.Versao_Atual = 1
LEFT JOIN dbo.Dim_Moeda dm ON dm.Codigo_ISO = CASE WHEN UPPER(LTRIM(RTRIM(i.currency))) = 'EURO' THEN 'EUR' ELSE UPPER(LTRIM(RTRIM(i.currency))) END
LEFT JOIN dbo.Dim_Moeda eur ON eur.Codigo_ISO = 'EUR'
LEFT JOIN dbo.Fact_Taxa_Cambio t ON t.SK_Data = YEAR(i.invoice_date) * 10000 + MONTH(i.invoice_date) * 100 + DAY(i.invoice_date)
	AND t.SK_Moeda_Origem = dm.SK_Moeda AND t.SK_Moeda_Destino = eur.SK_Moeda;

-- 2) Linhas com produto e fornecedor
SELECT l.invoice_line_stamp_id, l.invoice_stamp_id, l.product, l.quantity, l.unit_price, l.line_total, l.line_vat,
	l.create_date, l.create_time, l.last_update_date, l.last_update_time,
	dp.SK_Produto,
	CASE WHEN p.reference IS NOT NULL AND p.supplyer IS NOT NULL AND df.SK_Fornecedor IS NULL THEN 1 ELSE 0 END AS Fornecedor_Em_Falta,
	CASE WHEN p.reference IS NOT NULL THEN ISNULL(df.SK_Fornecedor, -1)
		ELSE COALESCE(
			(SELECT x.SK_Fornecedor FROM dbo.Fact_Vendas x WHERE x.BK_Linha_Fatura = l.invoice_line_stamp_id),
			(SELECT TOP 1 x.SK_Fornecedor FROM dbo.Fact_Vendas x JOIN dbo.Dim_Produto d2 ON d2.SK_Produto = x.SK_Produto
				WHERE d2.BK_Produto = l.product ORDER BY x.SK_Data_Fatura DESC),
			-1) END AS SK_Fornecedor
INTO #Lin
FROM dbo.syn_stg_invoices_lines l
LEFT JOIN dbo.Dim_Produto dp ON dp.BK_Produto = l.product AND dp.Versao_Atual = 1
LEFT JOIN dbo.syn_stg_products p ON p.reference = l.product
LEFT JOIN dbo.Dim_Fornecedor df ON df.BK_Fornecedor = p.supplyer AND df.Versao_Atual = 1;

-- 3) Regra que rejeita cada fatura (a primeira que se aplica)
SELECT f.invoice_stamp_id,
	CASE WHEN f.r06 > 0 THEN 'R06'
		WHEN ABS(f.products_total - f.soma) > 0.01 THEN 'R07'
		WHEN ABS(f.final_total - (f.products_total + f.shipping_cost + f.vat_value)) > 0.01 THEN 'R11'
		WHEN f.SK_Cliente IS NULL OR f.SK_Funcionario IS NULL OR f.SK_Moeda IS NULL OR f.Taxa_Cambio IS NULL
			OR NOT EXISTS (SELECT 1 FROM dbo.Dim_Data d WHERE d.SK_Data = f.SK_Data_Fatura)
			OR (f.SK_Data_Pagamento <> -1 AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Data d WHERE d.SK_Data = f.SK_Data_Pagamento))
			OR EXISTS (SELECT 1 FROM #Lin l WHERE l.invoice_stamp_id = f.invoice_stamp_id AND (l.SK_Produto IS NULL OR l.Fornecedor_Em_Falta = 1))
			THEN 'R08' END AS Regra
INTO #Rej
FROM #Fat f;
DELETE FROM #Rej WHERE Regra IS NULL;

-- Linhas sem cabecalho tambem nao carregam (R08)
INSERT INTO #Rej (invoice_stamp_id, Regra)
SELECT DISTINCT l.invoice_stamp_id, 'R08' FROM #Lin l WHERE NOT EXISTS (SELECT 1 FROM #Fat f WHERE f.invoice_stamp_id = l.invoice_stamp_id);

INSERT INTO dbo.syn_dqp_invoices (invoice_stamp_id, invoice_date, customer, employee, payment_date, currency, products_total,
	shipping_cost, total_for_vat, vat_value, final_total, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT i.invoice_stamp_id, i.invoice_date, i.customer, i.employee, i.payment_date, i.currency, i.products_total,
	i.shipping_cost, i.total_for_vat, i.vat_value, i.final_total, i.create_date, i.create_time, i.last_update_date, i.last_update_time,
	r.Regra, CASE r.Regra
		WHEN 'R06' THEN N'Linha com quantidade x preco diferente do total da linha (ou sem IVA): fatura nao carregada'
		WHEN 'R07' THEN N'Total de produtos do cabecalho diferente da soma das linhas: fatura nao carregada'
		WHEN 'R11' THEN N'Total final diferente de produtos + frete + IVA: fatura nao carregada'
		ELSE N'Referencia sem dimensao (cliente, funcionario, produto, fornecedor, moeda, taxa ou data): fatura nao carregada' END
FROM dbo.syn_stg_invoices i
JOIN #Rej r ON r.invoice_stamp_id = i.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_invoices q WHERE q.invoice_stamp_id = i.invoice_stamp_id AND q.DQP_Regra = r.Regra);

INSERT INTO dbo.syn_dqp_invoices_lines (invoice_line_stamp_id, invoice_stamp_id, product, quantity, unit_price, line_total, line_vat,
	create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT l.invoice_line_stamp_id, l.invoice_stamp_id, l.product, l.quantity, l.unit_price, l.line_total, l.line_vat,
	l.create_date, l.create_time, l.last_update_date, l.last_update_time,
	r.Regra, N'Fatura rejeitada por ' + r.Regra + N': linha nao carregada'
FROM dbo.syn_stg_invoices_lines l
JOIN #Rej r ON r.invoice_stamp_id = l.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_invoices_lines q WHERE q.invoice_line_stamp_id = l.invoice_line_stamp_id AND q.DQP_Regra = r.Regra);

-- 4) Linhas das faturas aceites, com o frete alocado e os valores em euros
SELECT l.invoice_line_stamp_id AS BK_Linha_Fatura, f.invoice_stamp_id AS Numero_Fatura,
	f.SK_Data_Fatura, f.SK_Data_Pagamento, f.SK_Cliente, l.SK_Produto, l.SK_Fornecedor, f.SK_Funcionario, f.SK_Moeda,
	l.quantity AS Quantidade, l.unit_price AS Preco_Unitario, l.line_total AS Valor_Liquido, l.line_vat AS Valor_IVA,
	CASE WHEN ROW_NUMBER() OVER (PARTITION BY f.invoice_stamp_id ORDER BY l.invoice_line_stamp_id DESC) = 1
		THEN f.shipping_cost - (SUM(ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6))
			OVER (PARTITION BY f.invoice_stamp_id) - ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6))
		ELSE ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6) END AS Frete_Alocado,
	f.Taxa_Cambio,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, l.create_time), CAST(l.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	CASE WHEN DATEADD(SECOND, DATEDIFF(SECOND, 0, l.last_update_time), CAST(l.last_update_date AS datetime2(0)))
			> DATEADD(SECOND, DATEDIFF(SECOND, 0, i.last_update_time), CAST(i.last_update_date AS datetime2(0)))
		THEN DATEADD(SECOND, DATEDIFF(SECOND, 0, l.last_update_time), CAST(l.last_update_date AS datetime2(0)))
		ELSE DATEADD(SECOND, DATEDIFF(SECOND, 0, i.last_update_time), CAST(i.last_update_date AS datetime2(0))) END AS Data_Atualizacao_Origem
INTO #Acc
FROM #Fat f
JOIN dbo.syn_stg_invoices i ON i.invoice_stamp_id = f.invoice_stamp_id
JOIN #Lin l ON l.invoice_stamp_id = f.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM #Rej r WHERE r.invoice_stamp_id = f.invoice_stamp_id);

SELECT a.*,
	ROUND(a.Valor_Liquido * a.Taxa_Cambio, 6) AS Valor_Liquido_EUR,
	ROUND(a.Valor_IVA * a.Taxa_Cambio, 6) AS Valor_IVA_EUR,
	ROUND(a.Frete_Alocado * a.Taxa_Cambio, 6) AS Frete_Alocado_EUR
INTO #F FROM #Acc a;

-- 5) Upsert por BK_Linha_Fatura: atualiza so se algo mudou; insere as novas
UPDATE x
SET SK_Data_Fatura = n.SK_Data_Fatura, SK_Data_Pagamento = n.SK_Data_Pagamento, SK_Cliente = n.SK_Cliente, SK_Produto = n.SK_Produto,
	SK_Fornecedor = n.SK_Fornecedor, SK_Funcionario = n.SK_Funcionario, SK_Moeda = n.SK_Moeda, Numero_Fatura = n.Numero_Fatura,
	Quantidade = n.Quantidade, Preco_Unitario = n.Preco_Unitario, Valor_Liquido = n.Valor_Liquido, Valor_IVA = n.Valor_IVA,
	Frete_Alocado = n.Frete_Alocado, Valor_Total = n.Valor_Liquido + n.Valor_IVA + n.Frete_Alocado,
	Valor_Liquido_EUR = n.Valor_Liquido_EUR, Valor_IVA_EUR = n.Valor_IVA_EUR, Frete_Alocado_EUR = n.Frete_Alocado_EUR,
	Valor_Total_EUR = n.Valor_Liquido_EUR + n.Valor_IVA_EUR + n.Frete_Alocado_EUR,
	Data_Atualizacao_Origem = n.Data_Atualizacao_Origem
FROM dbo.Fact_Vendas x
JOIN #F n ON n.BK_Linha_Fatura = x.BK_Linha_Fatura
WHERE NOT EXISTS (
	SELECT n.SK_Data_Fatura, n.SK_Data_Pagamento, n.SK_Cliente, n.SK_Produto, n.SK_Fornecedor, n.SK_Funcionario, n.SK_Moeda,
		n.Numero_Fatura, n.Quantidade, n.Preco_Unitario, n.Valor_Liquido, n.Valor_IVA, n.Frete_Alocado,
		n.Valor_Liquido_EUR, n.Valor_IVA_EUR, n.Frete_Alocado_EUR
	INTERSECT
	SELECT x.SK_Data_Fatura, x.SK_Data_Pagamento, x.SK_Cliente, x.SK_Produto, x.SK_Fornecedor, x.SK_Funcionario, x.SK_Moeda,
		x.Numero_Fatura, x.Quantidade, x.Preco_Unitario, x.Valor_Liquido, x.Valor_IVA, x.Frete_Alocado,
		x.Valor_Liquido_EUR, x.Valor_IVA_EUR, x.Frete_Alocado_EUR);
DECLARE @atualizadas int = @@ROWCOUNT;

INSERT INTO dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
	SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
	Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT n.SK_Data_Fatura, n.SK_Cliente, n.SK_Produto, n.SK_Fornecedor, n.SK_Funcionario, n.SK_Moeda, n.Numero_Fatura,
	n.SK_Data_Pagamento, n.BK_Linha_Fatura, n.Quantidade, n.Preco_Unitario, n.Valor_Liquido, n.Valor_IVA, n.Frete_Alocado,
	n.Valor_Liquido + n.Valor_IVA + n.Frete_Alocado,
	n.Valor_Liquido_EUR, n.Valor_IVA_EUR, n.Frete_Alocado_EUR, n.Valor_Liquido_EUR + n.Valor_IVA_EUR + n.Frete_Alocado_EUR,
	n.Data_Criacao_Origem, n.Data_Atualizacao_Origem
FROM #F n
WHERE NOT EXISTS (SELECT 1 FROM dbo.Fact_Vendas x WHERE x.BK_Linha_Fatura = n.BK_Linha_Fatura);
DECLARE @inseridas int = @@ROWCOUNT;

DECLARE @rejeitadas int = (SELECT COUNT(*) FROM #Rej);
PRINT CONCAT('Fact_Vendas: ', @inseridas, ' inseridas, ', @atualizadas, ' atualizadas, ', @rejeitadas, ' faturas rejeitadas');

DROP TABLE #Fat, #Lin, #Rej, #Acc, #F;
COMMIT TRANSACTION;
