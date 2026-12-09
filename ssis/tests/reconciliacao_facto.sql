/*==============================================================================
  Reconciliacao: origem versus Fact_Vendas (L15)
  So le dados (nao altera nada); pode correr sobre as bases reais, depois de Carregar_Fact_Vendas.
  Ideia: tudo o que existe na origem ou foi para o facto ou foi rejeitado (dqp_*). Nada se perde, nada se duplica.
  Execucao (SQLCMD):
    sqlcmd -S . -E -C -b -i reconciliacao_facto.sql -v ORIGEM=MoreRhythm STG=MoreRhythm_STG DM=MoreRhythm_DM
  Tolerancia dos totais: 0,05 (arredondamentos da distribuicao do frete pelas linhas).
  Resultado: uma linha OK/FALHA por verificacao, com os valores comparados, e o total no fim.
==============================================================================*/
:on error exit
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('tempdb..##Rec') IS NOT NULL DROP TABLE ##Rec;
CREATE TABLE ##Rec (Id int IDENTITY(1,1), Verificacao nvarchar(120) NOT NULL, Origem decimal(19,6) NULL, Destino decimal(19,6) NULL, Ok bit NOT NULL);
IF OBJECT_ID('tempdb..##Rej') IS NOT NULL DROP TABLE ##Rej;
-- Faturas rejeitadas (R06, R07 e R11 rejeitam a fatura inteira)
SELECT DISTINCT invoice_stamp_id INTO ##Rej FROM
  (SELECT invoice_stamp_id FROM [$(STG)].dbo.dqp_invoices
   UNION SELECT invoice_stamp_id FROM [$(STG)].dbo.dqp_invoices_lines) r
WHERE invoice_stamp_id IS NOT NULL;

DECLARE @o decimal(19,6), @d decimal(19,6);

-- 1. Linhas: origem = facto + linhas das faturas rejeitadas
SELECT @o = COUNT(*) FROM [$(ORIGEM)].dbo.invoices_lines;
SELECT @d = (SELECT COUNT(*) FROM [$(DM)].dbo.Fact_Vendas)
          + (SELECT COUNT(*) FROM [$(ORIGEM)].dbo.invoices_lines WHERE invoice_stamp_id IN (SELECT invoice_stamp_id FROM ##Rej));
INSERT ##Rec VALUES (N'1. Linhas: origem = facto + rejeitadas', @o, @d, CASE WHEN @o = @d THEN 1 ELSE 0 END);

-- 2. Faturas: origem = facto + rejeitadas
SELECT @o = COUNT(*) FROM [$(ORIGEM)].dbo.invoices;
SELECT @d = (SELECT COUNT(DISTINCT Numero_Fatura) FROM [$(DM)].dbo.Fact_Vendas)
          + (SELECT COUNT(*) FROM [$(ORIGEM)].dbo.invoices WHERE invoice_stamp_id IN (SELECT invoice_stamp_id FROM ##Rej));
INSERT ##Rec VALUES (N'2. Faturas: origem = facto + rejeitadas', @o, @d, CASE WHEN @o = @d THEN 1 ELSE 0 END);

-- 3. Valor liquido (origem line_total das faturas aceites = Valor_Liquido)
SELECT @o = SUM(line_total) FROM [$(ORIGEM)].dbo.invoices_lines WHERE invoice_stamp_id NOT IN (SELECT invoice_stamp_id FROM ##Rej);
SELECT @d = SUM(Valor_Liquido) FROM [$(DM)].dbo.Fact_Vendas;
INSERT ##Rec VALUES (N'3. Valor liquido das faturas aceites', @o, @d, CASE WHEN ABS(@o - @d) <= 0.05 THEN 1 ELSE 0 END);

-- 4. IVA
SELECT @o = SUM(line_vat) FROM [$(ORIGEM)].dbo.invoices_lines WHERE invoice_stamp_id NOT IN (SELECT invoice_stamp_id FROM ##Rej);
SELECT @d = SUM(Valor_IVA) FROM [$(DM)].dbo.Fact_Vendas;
INSERT ##Rec VALUES (N'4. IVA das faturas aceites', @o, @d, CASE WHEN ABS(@o - @d) <= 0.05 THEN 1 ELSE 0 END);

-- 5. Frete (shipping_cost do cabecalho distribuido pelas linhas: a soma tem de bater)
SELECT @o = SUM(shipping_cost) FROM [$(ORIGEM)].dbo.invoices WHERE invoice_stamp_id NOT IN (SELECT invoice_stamp_id FROM ##Rej);
SELECT @d = SUM(Frete_Alocado) FROM [$(DM)].dbo.Fact_Vendas;
INSERT ##Rec VALUES (N'5. Frete das faturas aceites', @o, @d, CASE WHEN ABS(@o - @d) <= 0.05 THEN 1 ELSE 0 END);

-- 6. Total final (final_total do cabecalho = Valor_Total)
SELECT @o = SUM(final_total) FROM [$(ORIGEM)].dbo.invoices WHERE invoice_stamp_id NOT IN (SELECT invoice_stamp_id FROM ##Rej);
SELECT @d = SUM(Valor_Total) FROM [$(DM)].dbo.Fact_Vendas;
INSERT ##Rec VALUES (N'6. Total final das faturas aceites', @o, @d, CASE WHEN ABS(@o - @d) <= 0.05 THEN 1 ELSE 0 END);

-- 7. Conservacao: aceites + rejeitadas = total da origem (line_total)
SELECT @o = SUM(line_total) FROM [$(ORIGEM)].dbo.invoices_lines;
SELECT @d = (SELECT SUM(Valor_Liquido) FROM [$(DM)].dbo.Fact_Vendas)
          + (SELECT ISNULL(SUM(line_total),0) FROM [$(ORIGEM)].dbo.invoices_lines WHERE invoice_stamp_id IN (SELECT invoice_stamp_id FROM ##Rej));
INSERT ##Rec VALUES (N'7. Valor liquido: aceites + rejeitadas = origem', @o, @d, CASE WHEN ABS(@o - @d) <= 0.05 THEN 1 ELSE 0 END);

-- 8. Valor_Total = Valor_Liquido + Valor_IVA + Frete_Alocado em todas as linhas (destino = n.o de linhas que falham)
SELECT @d = COUNT(*) FROM [$(DM)].dbo.Fact_Vendas WHERE ABS(Valor_Total - (Valor_Liquido + Valor_IVA + Frete_Alocado)) > 0.01;
INSERT ##Rec VALUES (N'8. Linhas com Valor_Total incoerente (esperado 0)', 0, @d, CASE WHEN @d = 0 THEN 1 ELSE 0 END);

-- 9. Linhas em EUR: valores em EUR iguais aos originais
SELECT @d = COUNT(*) FROM [$(DM)].dbo.Fact_Vendas f JOIN [$(DM)].dbo.Dim_Moeda m ON m.SK_Moeda = f.SK_Moeda
WHERE m.Codigo_ISO = 'EUR' AND ABS(f.Valor_Total_EUR - f.Valor_Total) > 0.01;
INSERT ##Rec VALUES (N'9. Linhas EUR com Valor_Total_EUR diferente (esperado 0)', 0, @d, CASE WHEN @d = 0 THEN 1 ELSE 0 END);

-- 10. Sem duplicados por linha de fatura
SELECT @d = COUNT(*) FROM (SELECT BK_Linha_Fatura FROM [$(DM)].dbo.Fact_Vendas GROUP BY BK_Linha_Fatura HAVING COUNT(*) > 1) x;
INSERT ##Rec VALUES (N'10. Linhas de fatura duplicadas (esperado 0)', 0, @d, CASE WHEN @d = 0 THEN 1 ELSE 0 END);

-- 11. Todas as linhas do facto existem na origem
SELECT @d = COUNT(*) FROM [$(DM)].dbo.Fact_Vendas f
WHERE NOT EXISTS (SELECT 1 FROM [$(ORIGEM)].dbo.invoices_lines l WHERE l.invoice_line_stamp_id = f.BK_Linha_Fatura);
INSERT ##Rec VALUES (N'11. Linhas do facto que nao existem na origem (esperado 0)', 0, @d, CASE WHEN @d = 0 THEN 1 ELSE 0 END);

-- 12. Membros desconhecidos (informativo: cliente, produto e funcionario nao devem ser -1)
SELECT @d = COUNT(*) FROM [$(DM)].dbo.Fact_Vendas WHERE SK_Cliente = -1 OR SK_Produto = -1 OR SK_Funcionario = -1;
INSERT ##Rec VALUES (N'12. Linhas com cliente, produto ou funcionario desconhecido (esperado 0)', 0, @d, CASE WHEN @d = 0 THEN 1 ELSE 0 END);
GO
SELECT Id, CASE Ok WHEN 1 THEN 'OK   ' ELSE 'FALHA' END AS Resultado, Verificacao, Origem, Destino FROM ##Rec ORDER BY Id;
SELECT CAST(SUM(CAST(Ok AS int)) AS varchar) + ' de ' + CAST(COUNT(*) AS varchar) + ' verificacoes OK' AS Total FROM ##Rec;
IF EXISTS (SELECT 1 FROM ##Rec WHERE Ok = 0) RAISERROR('Reconciliacao com falhas.', 16, 1);
GO
DROP TABLE ##Rec; DROP TABLE ##Rej;
