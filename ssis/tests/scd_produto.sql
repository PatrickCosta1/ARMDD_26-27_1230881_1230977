/*==============================================================================
  Testes de SCD: Dim_Produto (tipo 1 e tipo 2, familia e categoria)
  Pre-requisito: bases DESCARTAVEIS (tmp_*) criadas por Criar_SA, Criar_DM e Extrair_Origem, com
                 Carregar_Dim_Produto ja executado uma vez.
  O que faz: altera linhas da staging (stg_products, stg_families, stg_categories), corre o script de carga e verifica.
             NAO correr sobre as bases reais; recusa-se a correr se a base nao comecar por tmp_.
  Execucao (SQLCMD), a partir da pasta dos scripts de carga (o :r abre-se por nome relativo):
    cd "...\ssis\MoreRhythm_DW\SQL Scripts\Queries"
    sqlcmd -S . -E -C -b -i ..\..\..\tests\scd_produto.sql -v DM=tmp_dm_x STG=tmp_stg_x
  Resultado: uma linha OK/FALHA por teste e o total no fim.
==============================================================================*/
:on error exit
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF '$(DM)' NOT LIKE 'tmp[_]%' OR '$(STG)' NOT LIKE 'tmp[_]%'
BEGIN
	RAISERROR('Recusado: as bases tem de comecar por tmp_ (as bases reais nao se alteram).', 16, 1);
END
GO
USE $(DM);
GO
IF OBJECT_ID('tempdb..##Testes') IS NOT NULL DROP TABLE ##Testes;
CREATE TABLE ##Testes (Id int IDENTITY(1,1), Teste nvarchar(200) NOT NULL, Ok bit NOT NULL);
IF OBJECT_ID('dbo.syn_stg_products', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_stg_products;
CREATE SYNONYM dbo.syn_stg_products FOR [$(STG)].dbo.stg_products;
IF OBJECT_ID('dbo.syn_stg_families', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_stg_families;
CREATE SYNONYM dbo.syn_stg_families FOR [$(STG)].dbo.stg_families;
IF OBJECT_ID('dbo.syn_stg_categories', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_stg_categories;
CREATE SYNONYM dbo.syn_stg_categories FOR [$(STG)].dbo.stg_categories;
IF OBJECT_ID('dbo.syn_dqp_products', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_dqp_products;
CREATE SYNONYM dbo.syn_dqp_products FOR [$(STG)].dbo.dqp_products;
GO

-- P1: valores de partida
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P1 65 produtos carregados (67 menos Z001 e CORSR), todos com 1 versao corrente', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Produto WHERE SK_Produto <> -1) = 65
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto WHERE SK_Produto <> -1 GROUP BY BK_Produto HAVING SUM(CAST(Versao_Atual AS int)) <> 1)
	THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P2 Z001 e CORSR rejeitados em dqp_products (R04) e ausentes da dimensao', CASE WHEN
	(SELECT COUNT(*) FROM dbo.syn_dqp_products WHERE DQP_Regra = 'R04' AND RTRIM(reference) IN ('Z001', 'CORSR')) = 2
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) IN ('Z001', 'CORSR')) THEN 1 ELSE 0 END;
-- tipo 1: designacao do PN6354; tipo 2: taxa de IVA do PN7845
UPDATE [$(STG)].dbo.stg_products SET designation = 'Fusivel master (corrigido)', last_update_date = '2026-12-08' WHERE RTRIM(reference) = 'PN6354';
UPDATE [$(STG)].dbo.stg_products SET vat_rate = 6, last_update_date = '2026-12-08' WHERE RTRIM(reference) = 'PN7845';
GO
:r CargaDimProduto.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P3 tipo 1 (designacao): sem nova versao, designacao atualizada', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) = 'PN6354') = 1
	AND (SELECT Designacao FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) = 'PN6354') = N'Fusivel master (corrigido)' THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P4 tipo 2 (taxa de IVA): 2 versoes, anterior fechada com 23, corrente com 6', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) = 'PN7845') = 2
	AND EXISTS (SELECT 1 FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) = 'PN7845' AND Versao_Atual = 0 AND Taxa_IVA = 23 AND Data_Fim = '2026-12-07')
	AND EXISTS (SELECT 1 FROM dbo.Dim_Produto WHERE RTRIM(BK_Produto) = 'PN7845' AND Versao_Atual = 1 AND Taxa_IVA = 6 AND Data_Inicio = '2026-12-08' AND Data_Fim IS NULL)
	THEN 1 ELSE 0 END;
SELECT COUNT(*) AS Linhas INTO #Marca FROM dbo.Dim_Produto;
GO
:r CargaDimProduto.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P5 repetir sem alteracoes (produtos sem datas incluidos): nenhuma linha nova e dqp_products sem duplicados', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Produto) = (SELECT Linhas FROM #Marca)
	AND (SELECT COUNT(*) FROM dbo.syn_dqp_products WHERE DQP_Regra = 'R04') = 2 THEN 1 ELSE 0 END;
DROP TABLE #Marca;
-- familia renomeada (tipo 2): os produtos da familia nao vieram na staging, mas ganham nova versao
SELECT COUNT(*) AS Produtos INTO #FamPartnum FROM dbo.Dim_Produto WHERE BK_Familia = 'Partnum' AND Versao_Atual = 1;
DELETE FROM [$(STG)].dbo.stg_products;
UPDATE [$(STG)].dbo.stg_families SET name = 'Pecas e acessorios', last_update_date = '2026-12-08' WHERE RTRIM(reference) = 'Partnum';
GO
:r CargaDimProduto.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P6 familia renomeada: todos os produtos da familia ganham nova versao com o nome novo', CASE WHEN
	(SELECT Produtos FROM #FamPartnum) > 0
	AND (SELECT COUNT(*) FROM dbo.Dim_Produto WHERE BK_Familia = 'Partnum' AND Versao_Atual = 1 AND Familia = N'Pecas e acessorios') = (SELECT Produtos FROM #FamPartnum)
	AND (SELECT COUNT(DISTINCT BK_Produto) FROM dbo.Dim_Produto WHERE BK_Familia = 'Partnum' AND Versao_Atual = 0 AND Familia = N'Part Numbers') = (SELECT Produtos FROM #FamPartnum)
	THEN 1 ELSE 0 END;
DROP TABLE #FamPartnum;
-- categoria renomeada (tipo 2)
SELECT COUNT(*) AS Produtos INTO #CatPilhas FROM dbo.Dim_Produto WHERE BK_Categoria = 11 AND Versao_Atual = 1;
UPDATE [$(STG)].dbo.stg_categories SET Category = 'Pilhas e baterias' WHERE Code = 11;
GO
:r CargaDimProduto.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P7 categoria renomeada: os produtos da categoria ganham nova versao', CASE WHEN
	(SELECT Produtos FROM #CatPilhas) > 0
	AND (SELECT COUNT(*) FROM dbo.Dim_Produto WHERE BK_Categoria = 11 AND Versao_Atual = 1 AND Categoria = N'Pilhas e baterias') = (SELECT Produtos FROM #CatPilhas)
	THEN 1 ELSE 0 END;
DROP TABLE #CatPilhas;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'P8 todos os produtos com exatamente 1 versao corrente e vigencia coerente', CASE WHEN
	NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto GROUP BY BK_Produto HAVING SUM(CAST(Versao_Atual AS int)) <> 1)
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto WHERE Versao_Atual = 0 AND (Data_Fim IS NULL OR Data_Fim < Data_Inicio)) THEN 1 ELSE 0 END;
GO

SELECT Id, CASE Ok WHEN 1 THEN 'OK' ELSE 'FALHA' END AS Resultado, Teste FROM ##Testes ORDER BY Id;
SELECT CAST(SUM(CAST(Ok AS int)) AS varchar) + ' de ' + CAST(COUNT(*) AS varchar) + ' testes OK' AS Total FROM ##Testes;
DROP TABLE ##Testes;
GO
