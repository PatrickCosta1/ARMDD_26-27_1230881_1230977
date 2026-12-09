/*==============================================================================
  Data Mart de Vendas - More Rhythm, SA
  Testes do esquema fisico: chaves, restricoes, tipos, calendario e SCD2
  Pre-requisitos: 04_ddl_data_mart.sql (inclui as chaves estrangeiras) e 05_carga_dim_data_moeda.sql (2020-2035)
  Parametro (SQLCMD): :setvar DM_DB MoreRhythm_DM
  Os dados de teste sao inseridos numa transacao que e revertida no fim;
  o resultado final lista cada teste (OK / FALHOU) e termina com erro se algum falhar.
==============================================================================*/
SET NOCOUNT ON;
-- indices filtrados exigem QUOTED_IDENTIFIER ON (sqlcmd/SSIS tem-no OFF por omissao)
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;

GO
USE $(DM_DB);
GO

-- variavel de tabela: nao e afetada pelo ROLLBACK dos dados de teste
DECLARE @T TABLE (Id int IDENTITY(1,1), Teste varchar(120) NOT NULL, Ok bit NOT NULL, Detalhe varchar(200) NULL);

BEGIN TRANSACTION;

/*----------------------------- 1. Dim_Data ---------------------------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '1.01 Dim_Data tem 5845 linhas (2020-2035 + membro -1)', CASE WHEN COUNT(*) = 5845 THEN 1 ELSE 0 END, CONCAT('linhas=', COUNT(*)) FROM dbo.Dim_Data;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.02 Pascoa 2025 = 2025-04-20; Sexta-feira Santa = 18-04; Corpo de Deus = 19-06',
       CASE WHEN SUM(CASE WHEN (Data = '2025-04-20' AND Nome_Feriado = 'Pascoa')
                            OR (Data = '2025-04-18' AND Nome_Feriado = 'Sexta-feira Santa')
                            OR (Data = '2025-06-19' AND Nome_Feriado = 'Corpo de Deus') THEN 1 ELSE 0 END) = 3 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE Ano = 2025;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.03 Pascoa 2024 = 2024-03-31 e 2026 = 2026-04-05',
       CASE WHEN SUM(CASE WHEN (Data = '2024-03-31' OR Data = '2026-04-05') AND Nome_Feriado = 'Pascoa' THEN 1 ELSE 0 END) = 2 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE Ano IN (2024, 2026);

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.04 13 feriados nacionais em 2025', CASE WHEN COUNT(*) = 13 THEN 1 ELSE 0 END, CONCAT('feriados=', COUNT(*))
FROM dbo.Dim_Data WHERE Ano = 2025 AND Feriado_Nacional = 1;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.05 2025-02-07 e sexta-feira (ISO 5), semana 6, 1.o trimestre, 1.o quadrimestre, 1.o semestre',
       CASE WHEN Dia_Semana = 5 AND Nome_Dia_Semana = 'Sexta-feira' AND Semana_Ano = 6 AND Trimestre = 1
             AND Quadrimestre = 1 AND Semestre = 1 AND Fim_Semana = 0 AND Estacao_Ano = 'Inverno' THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE SK_Data = 20250207;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.06 Semana 6 de 2025 vai de 2025-02-03 a 2025-02-09',
       CASE WHEN MIN(Data) = '2025-02-03' AND MAX(Data) = '2025-02-09' AND COUNT(*) = 7 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE Ano_Semana_ISO = 2025 AND Semana_Ano = 6;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.07 Ano ISO: 2024-12-30 pertence a 2025/S1 e 2021-01-01 a 2020/S53',
       CASE WHEN SUM(CASE WHEN (Data = '2024-12-30' AND Ano_Semana_ISO = 2025 AND Semana_Ano = 1)
                            OR (Data = '2021-01-01' AND Ano_Semana_ISO = 2020 AND Semana_Ano = 53) THEN 1 ELSE 0 END) = 2 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE Data IN ('2024-12-30', '2021-01-01');

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.08 Ultimo dia do mes: 12 dias em 2025 (28-02-2025 incluido)',
       CASE WHEN COUNT(*) = 12 AND SUM(CASE WHEN Data = '2025-02-28' THEN 1 ELSE 0 END) = 1 THEN 1 ELSE 0 END, CONCAT('dias=', COUNT(*))
FROM dbo.Dim_Data WHERE Ano = 2025 AND Ultimo_Dia_Mes = 1;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.09 Fins de semana do 2.o trimestre de 2025 = 26 dias',
       CASE WHEN COUNT(*) = 26 THEN 1 ELSE 0 END, CONCAT('dias=', COUNT(*))
FROM dbo.Dim_Data WHERE Ano = 2025 AND Trimestre = 2 AND Fim_Semana = 1;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.10 Estacoes 2025: Primavera 20-03 a 20-06 (93 dias)',
       CASE WHEN COUNT(*) = 93 AND MIN(Data) = '2025-03-20' AND MAX(Data) = '2025-06-20' THEN 1 ELSE 0 END, CONCAT('dias=', COUNT(*))
FROM dbo.Dim_Data WHERE Ano = 2025 AND Estacao_Ano = 'Primavera';

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.11 Sem lacunas: dias consecutivos entre 2020-01-01 e 2035-12-31',
       CASE WHEN COUNT(*) = DATEDIFF(DAY, '2020-01-01', '2035-12-31') + 1 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Data WHERE SK_Data <> -1;

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.12 Membro -1 existe em Dim_Data, Dim_Zona e nas outras dimensoes',
       CASE WHEN (SELECT COUNT(*) FROM dbo.Dim_Data WHERE SK_Data = -1)
               + (SELECT COUNT(*) FROM dbo.Dim_Zona WHERE SK_Zona = -1)
               + (SELECT COUNT(*) FROM dbo.Dim_Cliente WHERE SK_Cliente = -1)
               + (SELECT COUNT(*) FROM dbo.Dim_Produto WHERE SK_Produto = -1)
               + (SELECT COUNT(*) FROM dbo.Dim_Fornecedor WHERE SK_Fornecedor = -1)
               + (SELECT COUNT(*) FROM dbo.Dim_Funcionario WHERE SK_Funcionario = -1) = 6 THEN 1 ELSE 0 END, NULL;

/*----------------------------- 2. Moeda / taxas ----------------------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '2.01 Dim_Moeda: EUR e GBP', CASE WHEN COUNT(*) = 2 THEN 1 ELSE 0 END, NULL FROM dbo.Dim_Moeda WHERE Codigo_ISO IN ('EUR', 'GBP');

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.02 Fact_Taxa_Cambio: EUR para EUR = 1 em todos os dias do calendario',
       CASE WHEN COUNT(*) = 5844 AND MIN(t.Taxa_Cambio) = 1 AND MAX(t.Taxa_Cambio) = 1 THEN 1 ELSE 0 END, CONCAT('taxas=', COUNT(*))
FROM dbo.Fact_Taxa_Cambio t
JOIN dbo.Dim_Moeda mo ON mo.SK_Moeda = t.SK_Moeda_Origem AND mo.Codigo_ISO = 'EUR'
JOIN dbo.Dim_Moeda md ON md.SK_Moeda = t.SK_Moeda_Destino AND md.Codigo_ISO = 'EUR';

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.03 Taxas com GBP: nenhuma (antes da carga) ou sempre nos dois sentidos (depois da carga)', CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END,
       CONCAT('taxas GBP sem o sentido inverso=', COUNT(*))
FROM dbo.Fact_Taxa_Cambio t
JOIN dbo.Dim_Moeda m ON m.SK_Moeda IN (t.SK_Moeda_Origem, t.SK_Moeda_Destino) AND m.Codigo_ISO = 'GBP'
WHERE NOT EXISTS (SELECT 1 FROM dbo.Fact_Taxa_Cambio i
                  WHERE i.SK_Data = t.SK_Data AND i.SK_Moeda_Origem = t.SK_Moeda_Destino AND i.SK_Moeda_Destino = t.SK_Moeda_Origem);

/*----------------------- 3. Dados de teste (revertidos) --------------------*/
DECLARE @eur smallint = (SELECT SK_Moeda FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'EUR');
DECLARE @gbp smallint = (SELECT SK_Moeda FROM dbo.Dim_Moeda WHERE Codigo_ISO = 'GBP');

-- Zonas de teste (Dim_Zona e partilhada por clientes e fornecedores)
INSERT dbo.Dim_Zona (BK_Zona, Zona, Pais) VALUES (9101, N'Centro', N'Portugal'), (9102, N'Norte', N'Portugal'), (9103, N'Sul', N'Portugal');
DECLARE @zc int = (SELECT SK_Zona FROM dbo.Dim_Zona WHERE BK_Zona = 9101);
DECLARE @zn int = (SELECT SK_Zona FROM dbo.Dim_Zona WHERE BK_Zona = 9102);
DECLARE @zs int = (SELECT SK_Zona FROM dbo.Dim_Zona WHERE BK_Zona = 9103);

-- Cliente 9001: versao 1 (Centro) ate 2025-03-31, versao 2 (Norte) a partir de 2025-04-01 (SCD2; Data_Fim NULL na corrente)
INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                        Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES (9001, N'Cliente Teste', '999999990', N'Coimbra', @zc, N'Revendedor', N'Alto',
        '2025-01-01', '2025-03-31', 0, '2025-01-01', '2025-01-01');
INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                        Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES (9001, N'Cliente Teste', '999999990', N'Porto', @zn, N'Revendedor', N'Alto',
        '2025-04-01', NULL, 1, '2025-01-01', '2025-04-01');

INSERT dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, BK_Categoria, Categoria, Taxa_IVA, Data_Inicio, Data_Fim, Versao_Atual,
                        Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES ('PRODTESTE', N'Produto Teste', 'FAMTESTE', N'Teclados', 1, N'Cordas', 23.00, '2025-01-01', NULL, 1, '2025-01-01', '2025-01-01');

INSERT dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Tipo_Fornecedor, Cidade, SK_Zona, Data_Inicio, Data_Fim, Versao_Atual,
                           Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES (9002, N'Fornecedor Teste', '999999991', N'Material', N'Lisboa', @zs, '2025-01-01', NULL, 1, '2025-01-01', '2025-01-01');

INSERT dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES (90, 'teste', N'Func Teste', 'teste@teste.pt', N'Vendedor', N'Armazenagem', '2025-01-01', NULL, 1, '2025-01-01', '2025-01-01');

DECLARE @sk_prod int = (SELECT SK_Produto FROM dbo.Dim_Produto WHERE BK_Produto = 'PRODTESTE');
DECLARE @sk_forn int = (SELECT SK_Fornecedor FROM dbo.Dim_Fornecedor WHERE BK_Fornecedor = 9002);
DECLARE @sk_func int = (SELECT SK_Funcionario FROM dbo.Dim_Funcionario WHERE BK_Funcionario = 90);

/* SCD2: a pesquisa da SK pela data da fatura devolve a versao vigente nessa data (Data_Fim NULL = ainda vigente) */
INSERT @T (Teste, Ok, Detalhe)
SELECT '3.01 SCD2: fatura de 2025-03-15 resolve a versao 1 (Centro)',
       CASE WHEN COUNT(*) = 1 AND MAX(z.Zona) = N'Centro' THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Cliente c JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
WHERE c.BK_Cliente = 9001 AND '2025-03-15' >= c.Data_Inicio AND ('2025-03-15' <= c.Data_Fim OR c.Data_Fim IS NULL);

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.02 SCD2: fatura de 2025-04-01 resolve a versao 2 (Norte), sem sobreposicao',
       CASE WHEN COUNT(*) = 1 AND MAX(z.Zona) = N'Norte' THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Cliente c JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
WHERE c.BK_Cliente = 9001 AND '2025-04-01' >= c.Data_Inicio AND ('2025-04-01' <= c.Data_Fim OR c.Data_Fim IS NULL);

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.03 SCD2: so uma versao corrente por BK, e a corrente tem Data_Fim NULL',
       CASE WHEN COUNT(*) = 1 AND MAX(CASE WHEN Data_Fim IS NULL THEN 1 ELSE 0 END) = 1 THEN 1 ELSE 0 END, NULL
FROM dbo.Dim_Cliente WHERE BK_Cliente = 9001 AND Versao_Atual = 1;

DECLARE @sk_cli1 int = (SELECT SK_Cliente FROM dbo.Dim_Cliente WHERE BK_Cliente = 9001 AND Versao_Atual = 0);
DECLARE @sk_cli2 int = (SELECT SK_Cliente FROM dbo.Dim_Cliente WHERE BK_Cliente = 9001 AND Versao_Atual = 1);

/* Facto: inserir duas linhas (cada uma aponta para a sua versao do cliente) */
INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
                        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario,
                        Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
                        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR,
                        Data_Criacao_Origem, Data_Atualizacao_Origem)
VALUES (20250315, @sk_cli1, @sk_prod, @sk_forn, @sk_func, @eur, 'FATTESTE1', -1, 'LINHATESTE1', 2, 50,
        100, 23, 3, 126, 100, 23, 3, 126, '2025-03-15', '2025-03-15'),
       (20250415, @sk_cli2, @sk_prod, @sk_forn, @sk_func, @eur, 'FATTESTE2', 20250501, 'LINHATESTE2', 1, 80,
        80, 18.4, 2.5, 100.9, 80, 18.4, 2.5, 100.9, '2025-04-15', '2025-04-15');

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.04 Facto: 2 linhas inseridas, vendas por zona historica corretas (Centro=100, Norte=80)',
       CASE WHEN SUM(CASE WHEN z.Zona = N'Centro' AND f.Valor_Liquido = 100 THEN 1 ELSE 0 END) = 1
             AND SUM(CASE WHEN z.Zona = N'Norte' AND f.Valor_Liquido = 80 THEN 1 ELSE 0 END) = 1 THEN 1 ELSE 0 END, NULL
FROM dbo.Fact_Vendas f JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona WHERE f.BK_Linha_Fatura IN ('LINHATESTE1', 'LINHATESTE2');

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.05 Facto: SK_Data_Pagamento = -1 resolve para "Sem data"',
       CASE WHEN d.Nome_Dia_Semana = 'Sem data' THEN 1 ELSE 0 END, NULL
FROM dbo.Fact_Vendas f JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Pagamento WHERE f.BK_Linha_Fatura = 'LINHATESTE1';

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.06 Facto: Valor_Total = Valor_Liquido + Valor_IVA + Frete_Alocado (e em EUR) nas linhas de teste',
       CASE WHEN COUNT(*) = 2 AND SUM(CASE WHEN Valor_Total = Valor_Liquido + Valor_IVA + Frete_Alocado
                                            AND Valor_Total_EUR = Valor_Liquido_EUR + Valor_IVA_EUR + Frete_Alocado_EUR THEN 1 ELSE 0 END) = 2
            THEN 1 ELSE 0 END, NULL
FROM dbo.Fact_Vendas WHERE BK_Linha_Fatura IN ('LINHATESTE1', 'LINHATESTE2');

/* Fact_Taxa_Cambio: um par GBP para EUR e o inverso num dia */
INSERT dbo.Fact_Taxa_Cambio (SK_Data, SK_Moeda_Origem, SK_Moeda_Destino, Taxa_Cambio)
VALUES (20250315, @gbp, @eur, 1.17), (20250315, @eur, @gbp, 0.85470085);

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.07 Fact_Taxa_Cambio aceita GBP para EUR e EUR para GBP no mesmo dia',
       CASE WHEN COUNT(*) = 2 THEN 1 ELSE 0 END, NULL
FROM dbo.Fact_Taxa_Cambio WHERE SK_Data = 20250315 AND SK_Moeda_Origem <> SK_Moeda_Destino;

/*------------------- 4. Violacoes que tem de ser rejeitadas ----------------*/
-- cada bloco deve gerar erro; se nao gerar, o teste falha

BEGIN TRY  -- PK composta repetida (mesmas chaves e mesma fatura)
    INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (20250315, @sk_cli1, @sk_prod, @sk_forn, @sk_func, @eur, 'FATTESTE1', -1, 'LINHAOUTRA', 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, '2025-03-15', '2025-03-15');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.01 PK composta: mesma combinacao de chaves e fatura e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.01 PK composta: mesma combinacao de chaves e fatura e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- BK de linha duplicada (outra fatura, mesma linha de origem)
    INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (20250316, @sk_cli1, @sk_prod, @sk_forn, @sk_func, @eur, 'FATTESTE9', -1, 'LINHATESTE1', 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, '2025-03-16', '2025-03-16');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.02 UQ: BK_Linha_Fatura duplicada e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.02 UQ: BK_Linha_Fatura duplicada e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- FK: cliente inexistente
    INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (20250315, 99999999, @sk_prod, @sk_forn, @sk_func, @eur, 'FATX', -1, 'LINHAX', 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, '2025-03-15', '2025-03-15');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.03 FK: cliente inexistente e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.03 FK: cliente inexistente e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- FK: data de fatura inexistente
    INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (19990101, @sk_cli1, @sk_prod, @sk_forn, @sk_func, @eur, 'FATX', -1, 'LINHAX2', 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, '2025-03-15', '2025-03-15');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.04 FK: data de fatura fora do calendario e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.04 FK: data de fatura fora do calendario e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- facto sem data de fatura
    INSERT dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
        SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
        Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (-1, @sk_cli1, @sk_prod, @sk_forn, @sk_func, @eur, 'FATX', -1, 'LINHAX3', 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, '2025-03-15', '2025-03-15');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.05 CK: SK_Data_Fatura = -1 e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.05 CK: SK_Data_Fatura = -1 e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- taxa nao positiva
    INSERT dbo.Fact_Taxa_Cambio (SK_Data, SK_Moeda_Origem, SK_Moeda_Destino, Taxa_Cambio) VALUES (20250316, @gbp, @eur, 0);
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.06 CK: taxa de cambio <= 0 e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.06 CK: taxa de cambio <= 0 e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- taxa repetida (mesmo dia e mesmo par)
    INSERT dbo.Fact_Taxa_Cambio (SK_Data, SK_Moeda_Origem, SK_Moeda_Destino, Taxa_Cambio) VALUES (20250315, @gbp, @eur, 1.18);
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.07 PK: taxa repetida para o mesmo dia e par de moedas e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.07 PK: taxa repetida para o mesmo dia e par de moedas e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- FK: moeda de destino inexistente
    INSERT dbo.Fact_Taxa_Cambio (SK_Data, SK_Moeda_Origem, SK_Moeda_Destino, Taxa_Cambio) VALUES (20250316, @gbp, 999, 1);
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.08 FK: moeda de destino inexistente e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.08 FK: moeda de destino inexistente e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- vigencia incoerente: versao corrente com Data_Fim preenchida
    INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9003, N'Cliente Teste 3', '999999992', N'Faro', @zs, N'Revendedor', N'Alto', '2025-06-01', '2025-12-31', 1, '2025-06-01', '2025-06-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.09 CK: versao corrente com Data_Fim preenchida e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.09 CK: versao corrente com Data_Fim preenchida e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- vigencia incoerente: versao fechada sem Data_Fim
    INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9005, N'Cliente Teste 5', '999999994', N'Faro', @zs, N'Revendedor', N'Alto', '2025-06-01', NULL, 0, '2025-06-01', '2025-06-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.10 CK: versao nao corrente sem Data_Fim e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.10 CK: versao nao corrente sem Data_Fim e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- Data_Fim anterior a Data_Inicio
    INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9004, N'Cliente Teste 4', '999999993', N'Faro', @zs, N'Revendedor', N'Alto', '2025-06-01', '2025-05-01', 0, '2025-06-01', '2025-06-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.11 CK: Data_Fim < Data_Inicio e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.11 CK: Data_Fim < Data_Inicio e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- a mesma regra de vigencia existe nas outras tres dimensoes SCD
    INSERT dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, BK_Categoria, Categoria, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES ('PRODTESTE2', N'Outro', 'FAMTESTE', N'Teclados', 1, N'Cordas', '2025-01-01', NULL, 0, '2025-01-01', '2025-01-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.12 CK: vigencia incoerente em Dim_Produto e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.12 CK: vigencia incoerente em Dim_Produto e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY
    INSERT dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Tipo_Fornecedor, Cidade, SK_Zona, Data_Inicio, Data_Fim, Versao_Atual,
                               Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9006, N'Forn Teste 2', '999999995', N'Material', N'Lisboa', @zs, '2025-01-01', NULL, 0, '2025-01-01', '2025-01-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.13 CK: vigencia incoerente em Dim_Fornecedor e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.13 CK: vigencia incoerente em Dim_Fornecedor e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY
    INSERT dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Grupo, Departamento, Data_Inicio, Data_Fim, Versao_Atual,
                                Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (92, 'teste3', N'Func Teste 3', N'Vendedor', N'Armazenagem', '2025-01-01', NULL, 0, '2025-01-01', '2025-01-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.14 CK: vigencia incoerente em Dim_Funcionario e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.14 CK: vigencia incoerente em Dim_Funcionario e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- Dim_Data: data duplicada com outra SK
    INSERT dbo.Dim_Data (SK_Data, Data, Dia_Mes, Dia_Ano, Dia_Semana, Nome_Dia_Semana, Fim_Semana, Ultimo_Dia_Mes, Semana_Ano, Ano_Semana_ISO,
                         Mes, Nome_Mes, Ano_Mes, Trimestre, Quadrimestre, Semestre, Estacao_Ano, Ano, Feriado_Nacional)
    VALUES (1, '2025-03-15', 15, 74, 6, 'Sabado', 1, 0, 11, 2025, 3, 'Marco', 202503, 1, 1, 1, 'Primavera', 2025, 0);
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.15 UQ: Dim_Data com Data repetida e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.15 UQ: Dim_Data com Data repetida e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- FK: cliente com zona inexistente
    INSERT dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Cidade, SK_Zona, Tipo_Cliente, Segmento, Data_Inicio, Data_Fim, Versao_Atual,
                            Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9007, N'Cliente Teste 7', '999999996', N'Faro', 99999, N'Revendedor', N'Alto', '2025-06-01', NULL, 1, '2025-06-01', '2025-06-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.16 FK: cliente com zona inexistente e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.16 FK: cliente com zona inexistente e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- FK: fornecedor com zona inexistente
    INSERT dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Tipo_Fornecedor, Cidade, SK_Zona, Data_Inicio, Data_Fim, Versao_Atual,
                               Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (9008, N'Forn Teste 3', '999999997', N'Material', N'Lisboa', 99999, '2025-01-01', NULL, 1, '2025-01-01', '2025-01-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.17 FK: fornecedor com zona inexistente e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.17 FK: fornecedor com zona inexistente e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- BK de zona repetida
    INSERT dbo.Dim_Zona (BK_Zona, Zona, Pais) VALUES (9101, N'Centro 2', N'Portugal');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.18 UQ: BK_Zona repetida e rejeitada', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.18 UQ: BK_Zona repetida e rejeitada', 1, ERROR_MESSAGE()); END CATCH;

/*------------------------- 5. Estrutura e precisao -------------------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '5.01 Tipos da Fact_Vendas: Quantidade decimal(14,4), valores decimal(19,6)',
       CASE WHEN SUM(CASE WHEN (COLUMN_NAME = 'Quantidade' AND DATA_TYPE = 'decimal' AND NUMERIC_PRECISION = 14 AND NUMERIC_SCALE = 4)
                           OR (COLUMN_NAME IN ('Valor_Liquido', 'Valor_IVA', 'Frete_Alocado', 'Valor_Total', 'Valor_Liquido_EUR', 'Valor_IVA_EUR',
                                               'Frete_Alocado_EUR', 'Valor_Total_EUR', 'Preco_Unitario')
                               AND DATA_TYPE = 'decimal' AND NUMERIC_PRECISION = 19 AND NUMERIC_SCALE = 6) THEN 1 ELSE 0 END) = 10 THEN 1 ELSE 0 END, NULL
FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'Fact_Vendas';

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.02 Fact_Vendas tem 7 chaves estrangeiras (6 dimensoes, Dim_Data em 2 papeis)', CASE WHEN COUNT(*) = 7 THEN 1 ELSE 0 END, CONCAT('fk=', COUNT(*))
FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID('dbo.Fact_Vendas');

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.03 Nenhuma coluna da Fact_Vendas aceita NULL', CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, NULL
FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'Fact_Vendas' AND IS_NULLABLE = 'YES';

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.04 PK da Fact_Vendas = 7 colunas, com SK_Data_Fatura em primeiro lugar e Numero_Fatura (dimensao degenerada)',
       CASE WHEN COUNT(*) = 7
             AND MAX(CASE WHEN ic.key_ordinal = 1 AND c.name = 'SK_Data_Fatura' THEN 1 ELSE 0 END) = 1
             AND MAX(CASE WHEN c.name = 'Numero_Fatura' THEN 1 ELSE 0 END) = 1
             AND MAX(CASE WHEN c.name = 'SK_Venda' THEN 1 ELSE 0 END) = 0 THEN 1 ELSE 0 END, CONCAT('colunas=', COUNT(*))
FROM sys.indexes i
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE i.is_primary_key = 1 AND i.object_id = OBJECT_ID('dbo.Fact_Vendas');

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.05 Sem hashes, SK_Venda, ID_Lote_ETL, BK_Cliente_Origem nem Taxa_Cambio no facto de vendas; sem hashes nas dimensoes',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, NULL
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_NAME = 'Fact_Vendas' AND COLUMN_NAME IN ('SK_Venda', 'ID_Lote_ETL', 'BK_Cliente_Origem', 'Taxa_Cambio') OR COLUMN_NAME LIKE 'Hash%')
  AND TABLE_SCHEMA = 'dbo' AND TABLE_NAME IN ('Fact_Vendas', 'Dim_Cliente', 'Dim_Produto', 'Dim_Fornecedor', 'Dim_Funcionario');

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.06 Indice nao agrupado na BK de cada uma das 4 dimensoes SCD',
       CASE WHEN COUNT(*) = 4 THEN 1 ELSE 0 END, CONCAT('indices=', COUNT(*))
FROM sys.indexes WHERE type_desc = 'NONCLUSTERED' AND name IN ('IX_Dim_Cliente_BK', 'IX_Dim_Produto_BK', 'IX_Dim_Fornecedor_BK', 'IX_Dim_Funcionario_BK');

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.07 Cada chave estrangeira do facto tem um indice que a tem como primeira coluna',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, CONCAT('sem indice=', COUNT(*))
FROM sys.foreign_key_columns fkc
WHERE fkc.parent_object_id = OBJECT_ID('dbo.Fact_Vendas')
  AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic
                  WHERE ic.object_id = fkc.parent_object_id AND ic.column_id = fkc.parent_column_id AND ic.key_ordinal = 1);

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.08 Fact_Taxa_Cambio: PK = (SK_Data, SK_Moeda_Origem, SK_Moeda_Destino) e 3 chaves estrangeiras',
       CASE WHEN (SELECT COUNT(*) FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                  WHERE i.is_primary_key = 1 AND i.object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio')) = 3
             AND (SELECT COUNT(*) FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio')) = 3 THEN 1 ELSE 0 END, NULL;

BEGIN TRY  -- email invalido de funcionario (por exemplo dois @) e carregado como NULL (R02)
    INSERT dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, Data_Inicio, Data_Fim, Versao_Atual,
                                Data_Criacao_Origem, Data_Atualizacao_Origem)
    VALUES (91, 'teste2', N'Func Sem Email', NULL, N'Vendedor', N'Armazenagem', '2025-01-01', NULL, 1, '2025-01-01', '2025-01-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('5.09 Dim_Funcionario aceita Email NULL (email invalido tratado como ausente)', 1, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('5.09 Dim_Funcionario aceita Email NULL (email invalido tratado como ausente)', 0, ERROR_MESSAGE()); END CATCH;

INSERT @T (Teste, Ok, Detalhe)
SELECT '5.10 Dim_Cliente e Dim_Fornecedor ligam a Dim_Zona por FK (SK_Zona) e ja nao tem Zona nem Pais',
       CASE WHEN (SELECT COUNT(*) FROM sys.foreign_keys WHERE name IN ('FK_Cliente_Zona', 'FK_Fornecedor_Zona')) = 2
             AND (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME IN ('Dim_Cliente', 'Dim_Fornecedor') AND COLUMN_NAME IN ('Zona', 'Pais')) = 0
            THEN 1 ELSE 0 END, NULL;

ROLLBACK TRANSACTION;

/*------------------------------- Resultado ---------------------------------*/
SELECT Id, CASE Ok WHEN 1 THEN 'OK' ELSE 'FALHOU' END AS Resultado, Teste, Detalhe FROM @T ORDER BY Id;

DECLARE @falhas int = (SELECT COUNT(*) FROM @T WHERE Ok = 0);
DECLARE @msg nvarchar(200) = CONCAT(@falhas, ' teste(s) falharam');
IF @falhas > 0 THROW 50001, @msg, 1;
GO
