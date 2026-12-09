-- Analise 10 (enunciado): Vendas com IVA e Quantidade ao fim de semana do 2.o trimestre de 2025, familias Acessorios,
-- Amplificadores e Teclados, com duas hierarquias de drill down: zona do fornecedor -> fornecedor e zona do cliente -> cliente.
-- 10a: zona do fornecedor e fornecedor.
SELECT
	zf.Zona AS Zona_Fornecedor,
	fo.Nome AS Fornecedor,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Fornecedor fo ON fo.SK_Fornecedor = f.SK_Fornecedor
JOIN dbo.Dim_Zona zf ON zf.SK_Zona = fo.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Trimestre = 2 AND d.Fim_Semana = 1
	AND p.Familia IN (N'Acessórios', N'Amplificadores', N'Teclados')
GROUP BY ROLLUP (zf.Zona, fo.Nome)
HAVING GROUPING(zf.Zona) = 0
ORDER BY zf.Zona, GROUPING(fo.Nome) DESC, fo.Nome;

-- 10b: zona do cliente e cliente.
SELECT
	zc.Zona AS Zona_Cliente,
	c.Nome AS Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona zc ON zc.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Trimestre = 2 AND d.Fim_Semana = 1
	AND p.Familia IN (N'Acessórios', N'Amplificadores', N'Teclados')
GROUP BY ROLLUP (zc.Zona, c.Nome)
HAVING GROUPING(zc.Zona) = 0
ORDER BY zc.Zona, GROUPING(c.Nome) DESC, c.Nome;
