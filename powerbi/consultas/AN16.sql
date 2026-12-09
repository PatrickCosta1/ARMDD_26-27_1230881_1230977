-- Analise 16 (livre, facil): Vendas com IVA por zona, cidade e cliente (hierarquia geografica do cliente, drill down).
-- ROLLUP devolve zona, zona+cidade e zona+cidade+cliente; a ordem coloca cada subtotal antes do seu detalhe.
SELECT
	z.Zona,
	c.Cidade,
	c.Nome AS Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
GROUP BY ROLLUP (z.Zona, c.Cidade, c.Nome)
HAVING GROUPING(z.Zona) = 0
ORDER BY z.Zona, GROUPING(c.Cidade) DESC, c.Cidade, GROUPING(c.Nome) DESC, c.Nome;
