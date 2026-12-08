-- Analise 8 (enunciado): Valor do IVA na primavera de 2025, por cidade do cliente e familia de produto.
SELECT
	c.Cidade,
	p.Familia,
	SUM(f.Valor_IVA_EUR) AS Valor_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Estacao_Ano = 'Primavera'
GROUP BY c.Cidade, p.Familia
ORDER BY c.Cidade, p.Familia;
