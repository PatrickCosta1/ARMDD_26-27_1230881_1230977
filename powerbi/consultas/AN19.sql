-- Analise 19 (livre, dificuldade 3): vendas por funcionario na hierarquia Grupo > Departamento > Funcionario,
-- com o peso de cada nivel no total do seu grupo. O ROLLUP da os subtotais por departamento e por grupo e o total geral;
-- o peso usa uma funcao de janela sobre a linha de subtotal do grupo.
WITH Base AS
(
	SELECT fu.Grupo, fu.Departamento, fu.Nome AS Funcionario,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
		SUM(f.Quantidade) AS Quantidade,
		COUNT(DISTINCT f.Numero_Fatura) AS Faturas
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Funcionario fu ON fu.SK_Funcionario = f.SK_Funcionario
	GROUP BY ROLLUP (fu.Grupo, fu.Departamento, fu.Nome)
)
SELECT Grupo, Departamento, Funcionario, Vendas_com_IVA_EUR, Quantidade, Faturas,
	CAST(100.0 * Vendas_com_IVA_EUR
		/ NULLIF(MAX(CASE WHEN Grupo IS NOT NULL AND Departamento IS NULL THEN Vendas_com_IVA_EUR END) OVER (PARTITION BY Grupo), 0)
		AS decimal(7, 2)) AS Peso_no_Grupo_Pct
FROM Base
ORDER BY CASE WHEN Grupo IS NULL THEN 1 ELSE 0 END, Grupo,
	CASE WHEN Departamento IS NULL THEN 1 ELSE 0 END, Departamento,
	CASE WHEN Funcionario IS NULL THEN 1 ELSE 0 END, Funcionario;
