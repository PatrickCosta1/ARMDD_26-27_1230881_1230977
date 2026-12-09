-- Analise 13 (livre, dificuldade 2): Frete alocado como percentagem das vendas (valor liquido) por zona do cliente.
-- Roll up da geografia do cliente: Pais > Zona (ROLLUP; a linha com Pais e Zona NULL e o total geral).
SELECT
	z.Pais,
	z.Zona,
	SUM(f.Frete_Alocado_EUR) AS Frete_EUR,
	SUM(f.Valor_Liquido_EUR) AS Vendas_sem_IVA_EUR,
	CAST(100.0 * SUM(f.Frete_Alocado_EUR) / NULLIF(SUM(f.Valor_Liquido_EUR), 0) AS decimal(9,4)) AS Frete_Percentagem
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
GROUP BY ROLLUP (z.Pais, z.Zona)
ORDER BY GROUPING(z.Pais), z.Pais, GROUPING(z.Zona), z.Zona;
