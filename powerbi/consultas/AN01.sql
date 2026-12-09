-- Analise 1 (enunciado): Vendas com IVA no 1.o semestre de 2025, por zona do cliente e categoria de produto.
-- Vendas com IVA = valor liquido + IVA (sem frete), em euros. Data: Ano > Semestre.
SELECT
	z.Zona,
	p.Categoria,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Semestre = 1
GROUP BY z.Zona, p.Categoria
ORDER BY z.Zona, p.Categoria;
