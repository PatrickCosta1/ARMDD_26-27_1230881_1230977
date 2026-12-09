-- Analise 4 (enunciado): Valor liquido e valor do IVA em 2025, por cliente e funcionario (nivel folha), em euros.
SELECT
	c.Nome AS Cliente,
	e.Nome AS Funcionario,
	SUM(f.Valor_Liquido_EUR) AS Valor_Liquido_EUR,
	SUM(f.Valor_IVA_EUR) AS Valor_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Funcionario e ON e.SK_Funcionario = f.SK_Funcionario
WHERE d.Ano = 2025
GROUP BY c.Nome, e.Nome
ORDER BY c.Nome, e.Nome;
