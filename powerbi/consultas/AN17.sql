-- Analise 17 (livre, media): Vendas com IVA por zona do fornecedor e fornecedor (hierarquia do fornecedor), com a
-- percentagem de cada fornecedor dentro da sua zona e o ranking dentro da zona. Produtos sem fornecedor ficam no membro "Sem fornecedor".
WITH Vendas AS
(
	SELECT
		zf.Zona AS Zona_Fornecedor,
		fo.Nome AS Fornecedor,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Fornecedor fo ON fo.SK_Fornecedor = f.SK_Fornecedor
	JOIN dbo.Dim_Zona zf ON zf.SK_Zona = fo.SK_Zona
	GROUP BY zf.Zona, fo.Nome
)
SELECT
	Zona_Fornecedor,
	Fornecedor,
	Vendas_com_IVA_EUR,
	CAST(100.0 * Vendas_com_IVA_EUR / NULLIF(SUM(Vendas_com_IVA_EUR) OVER (PARTITION BY Zona_Fornecedor), 0) AS decimal(7, 2)) AS Percentagem_da_Zona,
	RANK() OVER (PARTITION BY Zona_Fornecedor ORDER BY Vendas_com_IVA_EUR DESC) AS Posicao_na_Zona
FROM Vendas
ORDER BY Zona_Fornecedor, Posicao_na_Zona;
