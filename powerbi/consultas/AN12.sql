-- Analise 12 (livre, dificuldade 2): Ranking dos produtos por familia, pelas vendas com IVA (em euros).
-- Hierarquia de Produto: Familia > Produto. RANK com funcao de janela, reiniciado em cada familia.
SELECT
	p.Familia,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	RANK() OVER (PARTITION BY p.Familia ORDER BY SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) DESC) AS Posicao_na_Familia
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
GROUP BY p.Familia, p.Designacao
ORDER BY p.Familia, Posicao_na_Familia;
