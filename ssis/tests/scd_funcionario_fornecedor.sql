/*==============================================================================
  Testes de SCD: Dim_Funcionario e Dim_Fornecedor (tipo 1 e tipo 2)
  Pre-requisito: bases DESCARTAVEIS (tmp_*) criadas por Criar_SA, Criar_DM e Extrair_Origem, com a Dim_Zona
                 carregada e Carregar_Dim_Funcionario / Carregar_Dim_Fornecedor ja executados uma vez.
  O que faz: altera linhas da staging (stg_employees, stg_suplliers), corre os scripts de carga e verifica o resultado.
             NAO correr sobre as bases reais (altera a staging); recusa-se a correr se a base nao comecar por tmp_.
  Execucao (SQLCMD), a partir da pasta dos scripts de carga (os :r abrem-se por nome relativo):
    cd "...\ssis\MoreRhythm_DW\SQL Scripts\Queries"
    sqlcmd -S . -E -C -b -i ..\..\..\tests\scd_funcionario_fornecedor.sql -v DM=tmp_dm_x STG=tmp_stg_x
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
-- sinonimos da staging (o pacote cria-os; aqui garantem-se as mesmas ligacoes)
IF OBJECT_ID('dbo.syn_stg_employees', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_stg_employees;
CREATE SYNONYM dbo.syn_stg_employees FOR [$(STG)].dbo.stg_employees;
IF OBJECT_ID('dbo.syn_stg_suplliers', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_stg_suplliers;
CREATE SYNONYM dbo.syn_stg_suplliers FOR [$(STG)].dbo.stg_suplliers;
IF OBJECT_ID('dbo.syn_dqp_suplliers', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_dqp_suplliers;
CREATE SYNONYM dbo.syn_dqp_suplliers FOR [$(STG)].dbo.dqp_suplliers;
GO

/*---------------------------- FUNCIONARIO ----------------------------*/
-- F1: valores de partida
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F1 6 funcionarios carregados, todos com 1 versao corrente', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Funcionario WHERE BK_Funcionario <> -1) >= 6
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE BK_Funcionario <> -1 GROUP BY BK_Funcionario HAVING SUM(CAST(Versao_Atual AS int)) <> 1)
	THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F2 email invalido (dois @) passa a NULL nos funcionarios 2 e 5 (R02)', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Funcionario WHERE BK_Funcionario IN (2, 5) AND Email IS NULL AND Versao_Atual = 1) = 2 THEN 1 ELSE 0 END;
-- mudanca de tipo 1 (nome) no funcionario 4 e de tipo 2 (departamento) no 3
UPDATE [$(STG)].dbo.stg_employees SET name = 'Nuno Gama Pinto (corrigido)', last_update_date = '2026-12-08' WHERE number = 4;
UPDATE [$(STG)].dbo.stg_employees SET departament = 'Vendas', last_update_date = '2026-12-08' WHERE number = 3;
GO
:r CargaDimFuncionario.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F3 tipo 1 (nome): sem nova versao, nome atualizado', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 4) = 1
	AND (SELECT Nome FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 4) = N'Nuno Gama Pinto (corrigido)' THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F4 tipo 2 (departamento): 2 versoes, anterior fechada, 1 corrente', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 3) = 2
	AND (SELECT SUM(CAST(Versao_Atual AS int)) FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 3) = 1
	AND EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 3 AND Versao_Atual = 0 AND Departamento = N'Administrativo' AND Data_Fim = '2026-12-07')
	AND EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 3 AND Versao_Atual = 1 AND Departamento = N'Vendas' AND Data_Inicio = '2026-12-08' AND Data_Fim IS NULL)
	THEN 1 ELSE 0 END;
-- sem alteracoes: repetir nao mexe em nada
DECLARE @Linhas int = (SELECT COUNT(*) FROM dbo.Dim_Funcionario);
SELECT @Linhas AS Linhas_Depois_Da_1a INTO #Marca;
GO
:r CargaDimFuncionario.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F5 repetir sem alteracoes: nenhuma linha nova', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Funcionario) = (SELECT Linhas_Depois_Da_1a FROM #Marca) THEN 1 ELSE 0 END;
DROP TABLE #Marca;
-- nome do chefe acompanha o nome do chefe (o funcionario 5 e chefe do 3 e do 4)
UPDATE [$(STG)].dbo.stg_employees SET name = 'Carminda Neves', last_update_date = '2026-12-08' WHERE number = 5;
GO
:r CargaDimFuncionario.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F6 nome do chefe atualizado em todas as versoes dos subordinados', CASE WHEN
	NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE BK_Chefe = 5 AND ISNULL(Nome_Chefe, '') <> N'Carminda Neves')
	AND EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE BK_Chefe = 5) THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'F7 todos os funcionarios com exatamente 1 versao corrente e vigencia coerente', CASE WHEN
	NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario GROUP BY BK_Funcionario HAVING SUM(CAST(Versao_Atual AS int)) <> 1)
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario WHERE Versao_Atual = 0 AND (Data_Fim IS NULL OR Data_Fim < Data_Inicio)) THEN 1 ELSE 0 END;
GO

/*---------------------------- FORNECEDOR ----------------------------*/
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S1 12 fornecedores carregados; 3 e 13 (sem zona) rejeitados em dqp_suplliers (R03)', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor <> -1) = 12
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor IN (3, 13))
	AND (SELECT COUNT(*) FROM dbo.syn_dqp_suplliers WHERE DQP_Regra = 'R03' AND number IN (3, 13)) = 2 THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S2 email vazio passa a NULL e cidade vazia a Desconhecida (R02)', CASE WHEN
	(SELECT Email FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 6) IS NULL
	AND (SELECT Cidade FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 10) = N'Desconhecida' THEN 1 ELSE 0 END;
-- tipo 1 (email e telefone) no fornecedor 1; tipo 2 (cidade) no 5; tipo 2 (zona) no 6
UPDATE [$(STG)].dbo.stg_suplliers SET email = 'novo@fonseca.pt', phone = '999888777', last_update_date = '2026-12-08' WHERE number = 1;
UPDATE [$(STG)].dbo.stg_suplliers SET city = 'Coimbra', last_update_date = '2026-12-08' WHERE number = 5;
UPDATE [$(STG)].dbo.stg_suplliers SET zone = 3, last_update_date = '2026-12-08' WHERE number = 6;
GO
:r CargaDimFornecedor.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S3 tipo 1 (email, telefone): sem nova versao, valores atualizados', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 1) = 1
	AND (SELECT Email FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 1) = 'novo@fonseca.pt'
	AND (SELECT Telefone FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 1) = '999888777' THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S4 tipo 2 (cidade): 2 versoes, anterior fechada, 1 corrente', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 5) = 2
	AND (SELECT SUM(CAST(Versao_Atual AS int)) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 5) = 1
	AND EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 5 AND Versao_Atual = 1 AND Cidade = N'Coimbra' AND Data_Inicio = '2026-12-08')
	AND EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 5 AND Versao_Atual = 0 AND Cidade = N'Almedina' AND Data_Fim = '2026-12-07') THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S5 tipo 2 (zona): nova versao aponta para a nova SK_Zona', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 6) = 2
	AND (SELECT z.BK_Zona FROM dbo.Dim_Fornecedor f JOIN dbo.Dim_Zona z ON z.SK_Zona = f.SK_Zona WHERE f.BK_Fornecedor = 6 AND f.Versao_Atual = 1) = 3
	AND (SELECT z.BK_Zona FROM dbo.Dim_Fornecedor f JOIN dbo.Dim_Zona z ON z.SK_Zona = f.SK_Zona WHERE f.BK_Fornecedor = 6 AND f.Versao_Atual = 0) = 1 THEN 1 ELSE 0 END;
SELECT COUNT(*) AS Linhas INTO #MarcaF FROM dbo.Dim_Fornecedor;
GO
:r CargaDimFornecedor.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S6 repetir sem alteracoes: nenhuma linha nova e dqp_suplliers sem duplicados', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor) = (SELECT Linhas FROM #MarcaF)
	AND (SELECT COUNT(*) FROM dbo.syn_dqp_suplliers WHERE DQP_Regra = 'R03') = 2 THEN 1 ELSE 0 END;
DROP TABLE #MarcaF;
-- o fornecedor 3 passa a ter zona: deixa de ser rejeitado e carrega
UPDATE [$(STG)].dbo.stg_suplliers SET zone = 1, last_update_date = '2026-12-08' WHERE number = 3;
GO
:r CargaDimFornecedor.sql
GO
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S7 fornecedor 3 com zona carrega na dimensao', CASE WHEN
	(SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 3 AND Versao_Atual = 1) = 1 THEN 1 ELSE 0 END;
INSERT INTO ##Testes (Teste, Ok)
SELECT N'S8 todos os fornecedores com exatamente 1 versao corrente e vigencia coerente', CASE WHEN
	NOT EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor GROUP BY BK_Fornecedor HAVING SUM(CAST(Versao_Atual AS int)) <> 1)
	AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor WHERE Versao_Atual = 0 AND (Data_Fim IS NULL OR Data_Fim < Data_Inicio)) THEN 1 ELSE 0 END;
GO

SELECT Id, CASE Ok WHEN 1 THEN 'OK' ELSE 'FALHA' END AS Resultado, Teste FROM ##Testes ORDER BY Id;
SELECT CAST(SUM(CAST(Ok AS int)) AS varchar) + ' de ' + CAST(COUNT(*) AS varchar) + ' testes OK' AS Total FROM ##Testes;
DROP TABLE ##Testes;
GO
