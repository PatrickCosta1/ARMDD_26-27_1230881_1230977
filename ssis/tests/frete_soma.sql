/*==============================================================================
  Frete alocado (P15): por fatura, a soma de Fact_Vendas.Frete_Alocado tem de ser igual a invoices.shipping_cost.
  So le dados; corre sobre as bases reais depois de Carregar_Fact_Vendas.
  Execucao (SQLCMD):
    sqlcmd -S . -E -C -b -i frete_soma.sql -v ORIGEM=MoreRhythm DM=MoreRhythm_DM
  Resultado: uma linha por verificacao e o numero de faturas com diferenca (esperado 0).
==============================================================================*/
SET NOCOUNT ON;
SELECT i.invoice_stamp_id, i.shipping_cost AS Frete_Origem, f.Frete_Facto, f.Frete_Facto - i.shipping_cost AS Diferenca
INTO #Dif
FROM [$(ORIGEM)].dbo.invoices i
JOIN (SELECT Numero_Fatura, SUM(Frete_Alocado) AS Frete_Facto FROM [$(DM)].dbo.Fact_Vendas GROUP BY Numero_Fatura) f
	ON f.Numero_Fatura = i.invoice_stamp_id;

SELECT CASE WHEN COUNT(*) = 0 THEN 'OK   ' ELSE 'FALHA' END AS Resultado,
	'Faturas do facto em que a soma do frete alocado difere de shipping_cost (esperado 0)' AS Verificacao, COUNT(*) AS Faturas
FROM #Dif WHERE Diferenca <> 0;

SELECT CASE WHEN COUNT(*) > 0 THEN 'OK   ' ELSE 'FALHA' END AS Resultado,
	'Faturas verificadas' AS Verificacao, COUNT(*) AS Faturas FROM #Dif;

SELECT CASE WHEN COUNT(*) = 0 THEN 'OK   ' ELSE 'FALHA' END AS Resultado,
	'Linhas com frete alocado negativo (esperado 0)' AS Verificacao, COUNT(*) AS Linhas
FROM [$(DM)].dbo.Fact_Vendas WHERE Frete_Alocado < 0;

IF EXISTS (SELECT 1 FROM #Dif WHERE Diferenca <> 0) RAISERROR('Frete alocado nao soma o frete da fatura.', 16, 1);
DROP TABLE #Dif;
