-- Analise 9 (enunciado): Valor liquido (sem IVA e sem frete) em 2025, categorias Ar, Cordas e Membranas,
-- por cliente e mes, com roll up de cliente SO ATE zona e de mes SO ATE trimestre.
-- Niveis devolvidos: (cliente, mes), (zona, mes), (cliente, trimestre) e (zona, trimestre).
SELECT
	z.Zona,
	c.Nome AS Cliente,
	d.Trimestre,
	d.Mes,
	SUM(f.Valor_Liquido_EUR) AS Valor_Liquido_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND p.Categoria IN (N'Ar', N'Cordas', N'Membranas')
GROUP BY GROUPING SETS (
	(z.Zona, c.Nome, d.Trimestre, d.Mes),
	(z.Zona, d.Trimestre, d.Mes),
	(z.Zona, c.Nome, d.Trimestre),
	(z.Zona, d.Trimestre))
ORDER BY z.Zona, d.Trimestre, GROUPING(d.Mes), d.Mes, GROUPING(c.Nome), c.Nome;
