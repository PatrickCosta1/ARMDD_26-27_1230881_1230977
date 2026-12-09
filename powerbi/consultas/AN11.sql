-- Analise 11 (livre, dificuldade 1): Vendas com IVA por trimestre e por tipo de cliente em 2025.
-- Hierarquia de Data: Ano > Trimestre. Vendas com IVA = valor liquido + IVA (sem frete), em euros.
SELECT
	d.Ano,
	d.Trimestre,
	c.Tipo_Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
WHERE d.Ano = 2025
GROUP BY d.Ano, d.Trimestre, c.Tipo_Cliente
ORDER BY d.Trimestre, c.Tipo_Cliente;
