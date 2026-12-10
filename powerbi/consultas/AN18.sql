-- Analise 18 (livre, dificuldade 4): faturas com a data de pagamento registada depois do prazo acordado com o cliente,
-- por tipo de cliente e cliente (hierarquia do cliente). Usa os dois papeis da dimensao Data (data da fatura e data de
-- pagamento) e agregacao condicional; o ROLLUP da os subtotais por tipo de cliente e o total.
WITH Fatura AS
(
	SELECT f.Numero_Fatura, c.Tipo_Cliente, c.Nome AS Cliente, c.Dias_Pagamento AS Prazo_Acordado,
		MIN(df.Data) AS Data_Fatura, MIN(dp.Data) AS Data_Pagamento,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
	JOIN dbo.Dim_Data df ON df.SK_Data = f.SK_Data_Fatura
	JOIN dbo.Dim_Data dp ON dp.SK_Data = f.SK_Data_Pagamento
	WHERE f.SK_Data_Pagamento <> -1
	GROUP BY f.Numero_Fatura, c.Tipo_Cliente, c.Nome, c.Dias_Pagamento
),
Dias AS
(
	SELECT *, DATEDIFF(DAY, Data_Fatura, Data_Pagamento) AS Dias_Ate_Pagamento FROM Fatura
)
SELECT Tipo_Cliente, Cliente,
	COUNT(*) AS Faturas,
	AVG(Prazo_Acordado * 1.0) AS Prazo_Acordado_Medio,
	AVG(Dias_Ate_Pagamento * 1.0) AS Dias_Medios_Ate_Pagamento,
	SUM(CASE WHEN Dias_Ate_Pagamento > Prazo_Acordado THEN 1 ELSE 0 END) AS Faturas_Depois_do_Prazo,
	SUM(CASE WHEN Dias_Ate_Pagamento > Prazo_Acordado THEN Vendas_com_IVA_EUR ELSE 0 END) AS Valor_Depois_do_Prazo_EUR,
	SUM(Vendas_com_IVA_EUR) AS Vendas_com_IVA_EUR
FROM Dias
GROUP BY ROLLUP (Tipo_Cliente, Cliente)
ORDER BY GROUPING(Tipo_Cliente), Tipo_Cliente, GROUPING(Cliente), Cliente;
