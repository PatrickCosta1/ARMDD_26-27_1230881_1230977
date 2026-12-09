-- Analise 7 (enunciado): Quantidade no 1.o quadrimestre de 2025, por cliente e produto, com roll up de cliente SO ATE tipo de cliente.
-- GROUPING SETS: nivel Cliente (detalhe) e nivel Tipo de cliente (subtotal). Nao ha nivel acima do tipo (sem total geral).
SELECT
	p.Designacao AS Produto,
	c.Tipo_Cliente,
	c.Nome AS Cliente,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Quadrimestre = 1
GROUP BY GROUPING SETS ((p.Designacao, c.Tipo_Cliente, c.Nome), (p.Designacao, c.Tipo_Cliente))
ORDER BY p.Designacao, c.Tipo_Cliente, GROUPING(c.Nome) DESC, c.Nome;
