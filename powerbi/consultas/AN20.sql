-- Analise 20 (livre, media): comparacao em euros e na moeda original, por ano, trimestre e moeda (hierarquia da data).
-- A taxa media implicita = total em euros / total na moeda original; com todas as faturas em euros e 1, e a consulta
-- mostra o efeito assim que houver outra moeda (GBP) na origem.
SELECT
	d.Ano,
	d.Trimestre,
	m.Codigo_ISO AS Moeda,
	SUM(f.Valor_Total) AS Valor_Total_Moeda_Original,
	SUM(f.Valor_Total_EUR) AS Valor_Total_EUR,
	CAST(SUM(f.Valor_Total_EUR) / NULLIF(SUM(f.Valor_Total), 0) AS decimal(18, 6)) AS Taxa_Media_Implicita
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Moeda m ON m.SK_Moeda = f.SK_Moeda
GROUP BY ROLLUP (d.Ano, d.Trimestre), m.Codigo_ISO
ORDER BY d.Ano, d.Trimestre, m.Codigo_ISO;
