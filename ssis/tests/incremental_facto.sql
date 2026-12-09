/*==============================================================================
  Teste incremental do facto (L16): fatura nova + fatura alterada na origem
  Pre-requisito: bases DESCARTAVEIS (tmp_*) com a Main ja corrida uma vez (carga completa).
  Recusa-se a correr se alguma base nao comecar por tmp_.
  Corre em 4 fases; entre fases corre-se a Main (Extrair_Origem + Carregar_*):
    FASE=1  guarda o estado atual do facto
    FASE=2  altera a origem: insere 1 fatura nova (2 linhas) e muda a data de pagamento de 1 fatura existente
            --> correr a Main
    FASE=3  verifica: +2 linhas, fatura alterada atualizada sem duplicar, resto igual
            --> correr a Main outra vez, sem mexer na origem
    FASE=4  verifica a idempotencia: nada mudou em relacao a fase 3
  Execucao (SQLCMD), por exemplo a fase 1:
    sqlcmd -S . -E -C -b -i incremental_facto.sql -v ORIGEM=tmp_origem_x DM=tmp_dm_x FASE=1
  Pressuposto: a extracao usa last_update_date/time; por isso a fase 2 poe a data e hora de agora.
==============================================================================*/
:on error exit
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF '$(ORIGEM)' NOT LIKE 'tmp[_]%' OR '$(DM)' NOT LIKE 'tmp[_]%'
BEGIN
	RAISERROR('Recusado: as bases tem de comecar por tmp_ (as bases reais nao se alteram).', 16, 1);
END
GO
USE $(DM);
GO
IF OBJECT_ID('dbo.Teste_Incremental', 'U') IS NULL
	CREATE TABLE dbo.Teste_Incremental (Fase int NOT NULL, Chave varchar(40) NOT NULL, Valor decimal(19,6) NULL, Texto varchar(60) NULL);

-------------------------------------------------------------------------------------------------- FASE 1
IF $(FASE) = 1
BEGIN
	DELETE dbo.Teste_Incremental;
	INSERT dbo.Teste_Incremental (Fase, Chave, Valor) VALUES (1, 'linhas', (SELECT COUNT(*) FROM dbo.Fact_Vendas));
	INSERT dbo.Teste_Incremental (Fase, Chave, Valor) VALUES (1, 'total', (SELECT SUM(Valor_Total) FROM dbo.Fact_Vendas));
	PRINT 'Fase 1: estado guardado. Segue-se a fase 2.';
END
GO
-------------------------------------------------------------------------------------------------- FASE 2
IF $(FASE) = 2
BEGIN
	DECLARE @prod char(18), @prod2 char(18), @cli numeric(10,0), @fun numeric(10,0), @dia date = CAST(SYSDATETIME() AS date), @hora time(0) = CAST(SYSDATETIME() AS time(0));
	SELECT TOP 1 @prod = product FROM [$(ORIGEM)].dbo.invoices_lines ORDER BY invoice_line_stamp_id;
	-- dois produtos diferentes: a chave do facto nao admite o mesmo produto duas vezes na mesma fatura
	SELECT TOP 1 @prod2 = reference FROM [$(ORIGEM)].dbo.products WHERE reference <> @prod ORDER BY reference;
	SELECT TOP 1 @cli = customer, @fun = employee FROM [$(ORIGEM)].dbo.invoices ORDER BY invoice_stamp_id;

	-- fatura nova: 250 sem IVA, frete 2,5% (6,25), IVA 23% (57,50), total 313,75 (coerente com as regras R06, R07 e R11)
	IF NOT EXISTS (SELECT 1 FROM [$(ORIGEM)].dbo.invoices WHERE invoice_stamp_id = 'TESTE_INC_001')
	BEGIN
		INSERT [$(ORIGEM)].dbo.invoices (invoice_stamp_id, invoice_date, customer, employee, payment_date, currency, products_total, shipping_cost, total_for_vat, vat_value, final_total, create_date, create_time, last_update_date, last_update_time)
		VALUES ('TESTE_INC_001', @dia, @cli, @fun, @dia, 'EURO', 250, 6.25, 256.25, 57.50, 313.75, @dia, @hora, @dia, @hora);
		INSERT [$(ORIGEM)].dbo.invoices_lines (invoice_line_stamp_id, invoice_stamp_id, product, quantity, unit_price, line_total, line_vat, create_date, create_time, last_update_date, last_update_time)
		VALUES ('TESTE_INC_L001', 'TESTE_INC_001', @prod, 2, 100, 200, 46.00, @dia, @hora, @dia, @hora),
		       ('TESTE_INC_L002', 'TESTE_INC_001', @prod2, 1, 50, 50, 11.50, @dia, @hora, @dia, @hora);
	END

	-- fatura existente (aceite, com data de pagamento): muda a data de pagamento
	DECLARE @alt char(25);
	SELECT TOP 1 @alt = f.Numero_Fatura FROM dbo.Fact_Vendas f WHERE f.SK_Data_Pagamento <> -1 ORDER BY f.Numero_Fatura;
	DELETE dbo.Teste_Incremental WHERE Fase = 2;
	INSERT dbo.Teste_Incremental (Fase, Chave, Texto) VALUES (2, 'fatura_alterada', @alt);
	INSERT dbo.Teste_Incremental (Fase, Chave, Valor) VALUES (2, 'sk_pag_antes', (SELECT MAX(SK_Data_Pagamento) FROM dbo.Fact_Vendas WHERE Numero_Fatura = @alt));
	UPDATE [$(ORIGEM)].dbo.invoices
	SET payment_date = DATEADD(DAY, 1, payment_date), last_update_date = @dia, last_update_time = @hora
	WHERE invoice_stamp_id = @alt;
	UPDATE [$(ORIGEM)].dbo.invoices_lines SET last_update_date = @dia, last_update_time = @hora WHERE invoice_stamp_id = @alt;
	PRINT 'Fase 2: origem alterada (fatura TESTE_INC_001 nova e fatura ' + RTRIM(@alt) + ' com nova data de pagamento). Corre a Main e depois a fase 3.';
END
GO
-------------------------------------------------------------------------------------------------- FASE 3
IF $(FASE) = 3
BEGIN
	IF OBJECT_ID('tempdb..##T') IS NOT NULL DROP TABLE ##T;
	CREATE TABLE ##T (Id int IDENTITY(1,1), Teste nvarchar(160), Ok bit);
	DECLARE @l0 decimal(19,6) = (SELECT Valor FROM dbo.Teste_Incremental WHERE Fase = 1 AND Chave = 'linhas');
	DECLARE @alt char(25) = (SELECT Texto FROM dbo.Teste_Incremental WHERE Fase = 2 AND Chave = 'fatura_alterada');
	DECLARE @pag0 decimal(19,6) = (SELECT Valor FROM dbo.Teste_Incremental WHERE Fase = 2 AND Chave = 'sk_pag_antes');
	INSERT ##T VALUES (N'I1. O facto ganhou exatamente 2 linhas (a fatura nova)', CASE WHEN (SELECT COUNT(*) FROM dbo.Fact_Vendas) = @l0 + 2 THEN 1 ELSE 0 END);
	INSERT ##T VALUES (N'I2. A fatura nova tem 2 linhas e total 313,75', CASE WHEN (SELECT COUNT(*) FROM dbo.Fact_Vendas WHERE Numero_Fatura = 'TESTE_INC_001') = 2
	                      AND (SELECT SUM(Valor_Total) FROM dbo.Fact_Vendas WHERE Numero_Fatura = 'TESTE_INC_001') BETWEEN 313.74 AND 313.76 THEN 1 ELSE 0 END);
	INSERT ##T VALUES (N'I3. A fatura alterada tem agora outra data de pagamento (SK mudou)', CASE WHEN (SELECT MAX(SK_Data_Pagamento) FROM dbo.Fact_Vendas WHERE Numero_Fatura = @alt) <> @pag0 THEN 1 ELSE 0 END);
	INSERT ##T VALUES (N'I4. Sem linhas duplicadas', CASE WHEN NOT EXISTS (SELECT BK_Linha_Fatura FROM dbo.Fact_Vendas GROUP BY BK_Linha_Fatura HAVING COUNT(*) > 1) THEN 1 ELSE 0 END);
	-- as restantes linhas nao mudam: o total antigo + 313,75 tem de bater (a alteracao de pagamento nao muda valores)
	INSERT ##T VALUES (N'I5. Total do facto = total anterior + 313,75', CASE WHEN ABS((SELECT SUM(Valor_Total) FROM dbo.Fact_Vendas)
	                      - ((SELECT Valor FROM dbo.Teste_Incremental WHERE Fase = 1 AND Chave = 'total') + 313.75)) <= 0.05 THEN 1 ELSE 0 END);
	DELETE dbo.Teste_Incremental WHERE Fase = 3;
	INSERT dbo.Teste_Incremental (Fase, Chave, Valor) VALUES (3, 'linhas', (SELECT COUNT(*) FROM dbo.Fact_Vendas));
	INSERT dbo.Teste_Incremental (Fase, Chave, Valor) VALUES (3, 'total', (SELECT SUM(Valor_Total) FROM dbo.Fact_Vendas));
	SELECT Id, CASE Ok WHEN 1 THEN 'OK   ' ELSE 'FALHA' END AS Resultado, Teste FROM ##T ORDER BY Id;
	SELECT CAST(SUM(CAST(Ok AS int)) AS varchar) + ' de ' + CAST(COUNT(*) AS varchar) + ' testes OK' AS Total FROM ##T;
	IF EXISTS (SELECT 1 FROM ##T WHERE Ok = 0) RAISERROR('Teste incremental com falhas.', 16, 1);
	DROP TABLE ##T;
END
GO
-------------------------------------------------------------------------------------------------- FASE 4
IF $(FASE) = 4
BEGIN
	IF OBJECT_ID('tempdb..##T') IS NOT NULL DROP TABLE ##T;
	CREATE TABLE ##T (Id int IDENTITY(1,1), Teste nvarchar(160), Ok bit);
	INSERT ##T VALUES (N'I6. Segunda execucao sem alteracoes: mesmo numero de linhas', CASE WHEN (SELECT COUNT(*) FROM dbo.Fact_Vendas) = (SELECT Valor FROM dbo.Teste_Incremental WHERE Fase = 3 AND Chave = 'linhas') THEN 1 ELSE 0 END);
	INSERT ##T VALUES (N'I7. Segunda execucao sem alteracoes: mesmo total', CASE WHEN ABS((SELECT SUM(Valor_Total) FROM dbo.Fact_Vendas) - (SELECT Valor FROM dbo.Teste_Incremental WHERE Fase = 3 AND Chave = 'total')) <= 0.001 THEN 1 ELSE 0 END);
	SELECT Id, CASE Ok WHEN 1 THEN 'OK   ' ELSE 'FALHA' END AS Resultado, Teste FROM ##T ORDER BY Id;
	SELECT CAST(SUM(CAST(Ok AS int)) AS varchar) + ' de ' + CAST(COUNT(*) AS varchar) + ' testes OK' AS Total FROM ##T;
	IF EXISTS (SELECT 1 FROM ##T WHERE Ok = 0) RAISERROR('Teste incremental com falhas.', 16, 1);
	DROP TABLE ##T;
	DROP TABLE dbo.Teste_Incremental;
END
GO
