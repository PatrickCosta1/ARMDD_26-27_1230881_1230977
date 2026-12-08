-- Analise 18 (livre, dificil): devolucoes (quantidades negativas) por categoria, familia e produto (hierarquia do produto),
-- com o peso das devolucoes nas vendas da mesma categoria. Usa ROLLUP e agregacao condicional.
WITH Base AS
(
	SELECT
		p.Categoria,
		p.Familia,
		p.Designacao AS Produto,
		SUM(CASE WHEN f.Quantidade < 0 THEN -f.Quantidade ELSE 0 END) AS Quantidade_Devolvida,
		SUM(CASE WHEN f.Quantidade < 0 THEN -f.Valor_Liquido_EUR ELSE 0 END) AS Valor_Devolvido_EUR,
		SUM(CASE WHEN f.Quantidade > 0 THEN f.Valor_Liquido_EUR ELSE 0 END) AS Valor_Vendido_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
	GROUP BY ROLLUP (p.Categoria, p.Familia, p.Designacao)
)
SELECT
	Categoria, Familia, Produto,
	Quantidade_Devolvida,
	Valor_Devolvido_EUR,
	Valor_Vendido_EUR,
	CAST(100.0 * Valor_Devolvido_EUR / NULLIF(Valor_Vendido_EUR, 0) AS decimal(7, 2)) AS Devolucoes_sobre_Vendas_Pct
FROM Base
WHERE Categoria IS NOT NULL AND Quantidade_Devolvida > 0
ORDER BY Categoria, Familia, Produto;
