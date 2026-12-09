-- Analise 3 (enunciado): Quantidade vendida no 1.o trimestre de 2025, por fornecedor e funcionario (nivel folha).
-- Fornecedor -1 = produto sem fornecedor.
SELECT
	s.Nome AS Fornecedor,
	e.Nome AS Funcionario,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Fornecedor s ON s.SK_Fornecedor = f.SK_Fornecedor
JOIN dbo.Dim_Funcionario e ON e.SK_Funcionario = f.SK_Funcionario
WHERE d.Ano = 2025 AND d.Trimestre = 1
GROUP BY s.Nome, e.Nome
ORDER BY s.Nome, e.Nome;
