-- Analise 15 (livre, dificuldade 4): Peso de cada categoria nas vendas com IVA (euros) e peso acumulado (Pareto),
-- com drill down Categoria > Familia. A percentagem usa o total geral (SUM OVER ()) e o acumulado ordena por vendas.
WITH Cat AS (
	SELECT p.Categoria, SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
	GROUP BY p.Categoria
)
SELECT Categoria, Vendas_com_IVA_EUR,
	CAST(100.0 * Vendas_com_IVA_EUR / SUM(Vendas_com_IVA_EUR) OVER () AS decimal(9,2)) AS Peso_Percentagem,
	CAST(100.0 * SUM(Vendas_com_IVA_EUR) OVER (ORDER BY Vendas_com_IVA_EUR DESC, Categoria ROWS UNBOUNDED PRECEDING)
		/ SUM(Vendas_com_IVA_EUR) OVER () AS decimal(9,2)) AS Peso_Acumulado_Percentagem
FROM Cat
ORDER BY Vendas_com_IVA_EUR DESC, Categoria;
