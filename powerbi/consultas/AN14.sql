-- Analise 14 (livre, dificuldade 3): Evolucao mensal das vendas com IVA (euros) e da quantidade, com a variacao face ao mes anterior.
-- Hierarquia de Data: Ano > Mes. LAG com funcao de janela ordenada por mes (a 1.a linha nao tem mes anterior).
WITH Mensal AS (
	SELECT d.Ano, d.Mes, d.Nome_Mes,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
		SUM(f.Quantidade) AS Quantidade
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
	GROUP BY d.Ano, d.Mes, d.Nome_Mes
)
SELECT Ano, Mes, Nome_Mes, Vendas_com_IVA_EUR, Quantidade,
	Vendas_com_IVA_EUR - LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes) AS Variacao_EUR,
	CAST(100.0 * (Vendas_com_IVA_EUR - LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes))
		/ NULLIF(LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes), 0) AS decimal(9,2)) AS Variacao_Percentagem
FROM Mensal
ORDER BY Ano, Mes;
