-- Analise 19 (livre, dificil): efeito do SCD tipo 2 no cliente. Para os clientes com mais de uma versao (mudaram de cidade,
-- zona, tipo, segmento ou vendedor), mostra as vendas de cada versao: cada venda fica com a descricao do cliente que
-- era valida na altura (a SK do facto aponta para a versao). Mostra o que um modelo sem historico (SCD1) esconderia.
SELECT
	c.BK_Cliente,
	c.Nome AS Cliente,
	c.Data_Inicio,
	c.Data_Fim,
	c.Versao_Atual,
	z.Zona,
	c.Cidade,
	c.Tipo_Cliente,
	c.Segmento,
	COUNT(DISTINCT f.Numero_Fatura) AS Faturas,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Dim_Cliente c
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
LEFT JOIN dbo.Fact_Vendas f ON f.SK_Cliente = c.SK_Cliente
WHERE c.BK_Cliente IN (SELECT BK_Cliente FROM dbo.Dim_Cliente WHERE BK_Cliente <> -1 GROUP BY BK_Cliente HAVING COUNT(*) > 1)
GROUP BY c.BK_Cliente, c.Nome, c.Data_Inicio, c.Data_Fim, c.Versao_Atual, z.Zona, c.Cidade, c.Tipo_Cliente, c.Segmento
ORDER BY c.BK_Cliente, c.Data_Inicio;
