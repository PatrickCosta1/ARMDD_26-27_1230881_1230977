-- Analise 6 (enunciado): Vendas com IVA na semana 6 de 2025, clientes da zona Norte, por familia (drill down familia -> produto).
-- Vendas com IVA = valor liquido + IVA (sem frete), em euros. ROLLUP devolve o nivel Familia (subtotal) e o nivel Produto (detalhe).
SELECT
	p.Familia,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Semana_Ano = 6 AND z.Zona = N'Norte'
GROUP BY ROLLUP (p.Familia, p.Designacao)
HAVING GROUPING(p.Familia) = 0
ORDER BY p.Familia, GROUPING(p.Designacao) DESC, p.Designacao;
