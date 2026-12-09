-- Analise 5 (enunciado): Vendas com IVA no ultimo dia de cada mes de 2025, por categoria, com drill down ate ao produto.
-- ROLLUP devolve o nivel Categoria (subtotal, Produto NULL) e o nivel Produto (detalhe).
SELECT
	p.Categoria,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Ultimo_Dia_Mes = 1
GROUP BY ROLLUP (p.Categoria, p.Designacao)
HAVING GROUPING(p.Categoria) = 0
ORDER BY p.Categoria, GROUPING(p.Designacao) DESC, p.Designacao;
