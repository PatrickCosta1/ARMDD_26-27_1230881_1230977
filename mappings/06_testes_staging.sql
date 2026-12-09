/*==============================================================================
  Staging Area - More Rhythm
  Testes da estrutura fisica da Staging simplificada (Parte 2): tabelas, tipos, chaves e valores por omissao
  Pre-requisito: scripts de ssis/MoreRhythm_DW/SQL Scripts/Staging Area (criados pelo pacote Criar_SA)
  Parametros (SQLCMD):  :setvar STG_DB MoreRhythm_STG     :setvar SRC_DB MoreRhythm
  A base de origem so e lida (INFORMATION_SCHEMA). Os dados de teste sao inseridos numa
  transacao que e revertida no fim. O resultado lista cada teste (OK / FALHOU) e o script
  termina com erro se algum falhar.
  Exemplo:
    sqlcmd -S <servidor> -E -C -b -v STG_DB=MoreRhythm_STG SRC_DB=MoreRhythm -i 06_testes_staging.sql
==============================================================================*/
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE $(STG_DB);
GO

-- variavel de tabela: nao e afetada pelo ROLLBACK dos dados de teste
DECLARE @T TABLE (Id int IDENTITY(1,1), Teste varchar(160) NOT NULL, Ok bit NOT NULL, Detalhe varchar(300) NULL);

/*------------------------ 1. Existencia das tabelas -------------------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '1.01 Existem as 12 tabelas stg_<origem>', CASE WHEN COUNT(*) = 12 THEN 1 ELSE 0 END, CONCAT('tabelas=', COUNT(*))
FROM sys.tables
WHERE name IN ('stg_categories', 'stg_customers', 'stg_employees', 'stg_families', 'stg_invoices', 'stg_invoices_lines',
               'stg_products', 'stg_purchases', 'stg_purchases_lines', 'stg_stocks_movements', 'stg_suplliers', 'stg_zones');

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.02 Existem as 2 tabelas persistentes (lotes e duplicados)', CASE WHEN COUNT(*) = 2 THEN 1 ELSE 0 END, CONCAT('tabelas=', COUNT(*))
FROM sys.tables
WHERE name IN ('stg_load_control', 'stg_customer_duplicate_groups');

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.03 Existem as 6 tabelas de rejeicao dqp_<origem>', CASE WHEN COUNT(*) = 6 THEN 1 ELSE 0 END, CONCAT('tabelas=', COUNT(*))
FROM sys.tables
WHERE name IN ('dqp_customers', 'dqp_suplliers', 'dqp_products', 'dqp_invoices', 'dqp_invoices_lines', 'dqp_purchases_lines');

INSERT @T (Teste, Ok, Detalhe)
SELECT '1.04 A base tem exatamente 22 tabelas (20 do desenho + a tabela de trabalho do Fuzzy Grouping + a tabela de apoio das taxas de cambio)',
       CASE WHEN COUNT(*) = 22 THEN 1 ELSE 0 END, CONCAT('tabelas=', COUNT(*))
FROM sys.tables;

/*------------- 2. Colunas iguais as da origem (tipo, nulabilidade) -------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '2.01 stg_<origem> e copia exata da origem: mesmo nome, tipo, tamanho e nulabilidade em todas as colunas',
       CASE WHEN SUM(CASE WHEN d.COLUMN_NAME IS NULL THEN 1 ELSE 0 END) = 0 THEN 1 ELSE 0 END,
       CONCAT('colunas da origem=', COUNT(*), '; sem correspondencia=', SUM(CASE WHEN d.COLUMN_NAME IS NULL THEN 1 ELSE 0 END))
FROM $(SRC_DB).INFORMATION_SCHEMA.COLUMNS s
LEFT JOIN INFORMATION_SCHEMA.COLUMNS d
       ON d.TABLE_SCHEMA = 'dbo' AND d.TABLE_NAME = 'stg_' + s.TABLE_NAME AND d.COLUMN_NAME = s.COLUMN_NAME
      AND d.DATA_TYPE = s.DATA_TYPE
      AND ISNULL(d.CHARACTER_MAXIMUM_LENGTH, -1) = ISNULL(s.CHARACTER_MAXIMUM_LENGTH, -1)
      AND ISNULL(CAST(d.NUMERIC_PRECISION AS int), -1) = ISNULL(CAST(s.NUMERIC_PRECISION AS int), -1)
      AND ISNULL(CAST(d.NUMERIC_SCALE AS int), -1) = ISNULL(CAST(s.NUMERIC_SCALE AS int), -1)
      AND d.IS_NULLABLE = s.IS_NULLABLE
WHERE s.TABLE_NAME <> 'sysdiagrams';

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.02 Cada stg_<origem> tem tantas colunas como a origem (nenhuma coluna tecnica a mais)',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, CONCAT('tabelas com colunas a mais=', COUNT(*))
FROM (
    SELECT d.TABLE_NAME
    FROM INFORMATION_SCHEMA.COLUMNS d
    WHERE d.TABLE_SCHEMA = 'dbo' AND d.TABLE_NAME LIKE 'stg[_]%'
      AND d.TABLE_NAME NOT IN ('stg_load_control', 'stg_customer_duplicate_groups', 'stg_dup_inside_source', 'stg_taxa_cambio_lookup')
    GROUP BY d.TABLE_NAME
    HAVING COUNT(*) <> (SELECT COUNT(*) FROM $(SRC_DB).INFORMATION_SCHEMA.COLUMNS s WHERE 'stg_' + s.TABLE_NAME = d.TABLE_NAME)
) x;

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.03 Nao existem colunas de estado, de hash nem de rastreio nas tabelas de dados (sem raw_row_hash, validation_status, load_id, ...)',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, CONCAT('colunas=', COUNT(*))
FROM sys.columns c JOIN sys.tables t ON t.object_id = c.object_id
WHERE t.name LIKE 'stg[_]%' AND t.name NOT IN ('stg_load_control', 'stg_customer_duplicate_groups')
  AND c.name IN ('stg_row_id', 'load_id', 'source_table', 'source_pk', 'extraction_timestamp', 'validation_status',
                 'validation_rule', 'validation_message', 'raw_row_hash');

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.04 A coluna reservada employees.[group] foi preservada',
       CASE WHEN COUNT(*) = 1 THEN 1 ELSE 0 END, NULL
FROM sys.columns WHERE object_id = OBJECT_ID('dbo.stg_employees') AND name = 'group';

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.05 As colunas da origem nas 6 tabelas dqp_ tem o mesmo tipo e tamanho e aceitam NULL',
       CASE WHEN SUM(CASE WHEN d.COLUMN_NAME IS NULL THEN 1 ELSE 0 END) = 0 THEN 1 ELSE 0 END,
       CONCAT('colunas da origem=', COUNT(*), '; sem correspondencia=', SUM(CASE WHEN d.COLUMN_NAME IS NULL THEN 1 ELSE 0 END))
FROM $(SRC_DB).INFORMATION_SCHEMA.COLUMNS s
LEFT JOIN INFORMATION_SCHEMA.COLUMNS d
       ON d.TABLE_SCHEMA = 'dbo' AND d.TABLE_NAME = 'dqp_' + s.TABLE_NAME AND d.COLUMN_NAME = s.COLUMN_NAME
      AND d.DATA_TYPE = s.DATA_TYPE
      AND ISNULL(d.CHARACTER_MAXIMUM_LENGTH, -1) = ISNULL(s.CHARACTER_MAXIMUM_LENGTH, -1)
      AND ISNULL(CAST(d.NUMERIC_PRECISION AS int), -1) = ISNULL(CAST(s.NUMERIC_PRECISION AS int), -1)
      AND ISNULL(CAST(d.NUMERIC_SCALE AS int), -1) = ISNULL(CAST(s.NUMERIC_SCALE AS int), -1)
      AND d.IS_NULLABLE = 'YES'
WHERE s.TABLE_NAME IN ('customers', 'suplliers', 'products', 'invoices', 'invoices_lines', 'purchases_lines');

INSERT @T (Teste, Ok, Detalhe)
SELECT '2.06 Cada tabela dqp_ tem as 3 colunas de rejeicao: DQP_Regra varchar(10), DQP nvarchar(200) NOT NULL, DQP_Data datetime2(0) NOT NULL',
       CASE WHEN COUNT(DISTINCT t.name) = 6 THEN 1 ELSE 0 END, CONCAT('tabelas conformes=', COUNT(DISTINCT t.name), ' de 6')
FROM sys.tables t
WHERE t.name LIKE 'dqp[_]%'
  AND EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
              WHERE c.object_id = t.object_id AND c.name = 'DQP_Regra' AND ty.name = 'varchar' AND c.max_length = 10)
  AND EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
              WHERE c.object_id = t.object_id AND c.name = 'DQP' AND ty.name = 'nvarchar' AND c.max_length = 400 AND c.is_nullable = 0)
  AND EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
              WHERE c.object_id = t.object_id AND c.name = 'DQP_Data' AND ty.name = 'datetime2' AND c.scale = 0 AND c.is_nullable = 0);

/*--------------------- 3. Chaves e restricoes (catalogo) ------------------------*/
INSERT @T (Teste, Ok, Detalhe)
SELECT '3.01 stg_load_control: PK em load_id (identity) e CHECK do estado',
       CASE WHEN (SELECT COUNT(*) FROM sys.key_constraints k JOIN sys.index_columns ic ON ic.object_id = k.parent_object_id AND ic.index_id = k.unique_index_id
                  JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                  WHERE k.type = 'PK' AND k.parent_object_id = OBJECT_ID('dbo.stg_load_control') AND c.name = 'load_id' AND c.is_identity = 1) = 1
             AND (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('dbo.stg_load_control')) = 1
            THEN 1 ELSE 0 END, NULL;

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.02 stg_customer_duplicate_groups: PK em source_customer_number e CHECK do estado',
       CASE WHEN (SELECT COUNT(*) FROM sys.key_constraints k JOIN sys.index_columns ic ON ic.object_id = k.parent_object_id AND ic.index_id = k.unique_index_id
                  JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                  WHERE k.type = 'PK' AND k.parent_object_id = OBJECT_ID('dbo.stg_customer_duplicate_groups') AND c.name = 'source_customer_number') = 1
             AND (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('dbo.stg_customer_duplicate_groups')) = 1
            THEN 1 ELSE 0 END, NULL;

INSERT @T (Teste, Ok, Detalhe)
SELECT '3.03 As tabelas stg_<origem> e dqp_<origem> nao tem chaves nem restricoes (carga em massa e rejeicoes sem bloqueios)',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, CONCAT('restricoes=', COUNT(*))
FROM (
    SELECT parent_object_id FROM sys.key_constraints
    UNION ALL SELECT parent_object_id FROM sys.foreign_keys
    UNION ALL SELECT parent_object_id FROM sys.check_constraints
) r
WHERE OBJECT_NAME(r.parent_object_id) NOT IN ('stg_load_control', 'stg_customer_duplicate_groups', 'stg_taxa_cambio_lookup');

/*------------------------ 4. Comportamento com dados ----------------------------*/
BEGIN TRANSACTION;

BEGIN TRY  -- os valores por omissao do controlo de lotes
    INSERT dbo.stg_load_control (extraction_started_at, status) VALUES (SYSDATETIME(), 'RUNNING');
    INSERT @T (Teste, Ok, Detalhe)
    SELECT '4.01 Lote novo: load_id automatico, contagens a 0 e fim por preencher',
           CASE WHEN load_id > 0 AND rows_extracted = 0 AND rows_rejected = 0 AND extraction_finished_at IS NULL THEN 1 ELSE 0 END, NULL
    FROM dbo.stg_load_control WHERE load_id = SCOPE_IDENTITY();
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.01 Lote novo: load_id automatico, contagens a 0 e fim por preencher', 0, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- estado invalido
    INSERT dbo.stg_load_control (extraction_started_at, status) VALUES (SYSDATETIME(), 'PENDENTE');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.02 CK: estado de lote fora de RUNNING/SUCCEEDED/FAILED e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.02 CK: estado de lote fora de RUNNING/SUCCEEDED/FAILED e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- a tabela de dados aceita o registo tal como esta na origem
    INSERT dbo.stg_zones (code, zone) VALUES (9999, 'Norte');
    INSERT @T (Teste, Ok, Detalhe)
    SELECT '4.03 stg_zones guarda o registo tal como na origem (sem colunas extra a preencher)',
           CASE WHEN COUNT(*) = 1 THEN 1 ELSE 0 END, NULL
    FROM dbo.stg_zones WHERE code = 9999 AND zone = 'Norte';
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.03 stg_zones guarda o registo tal como na origem (sem colunas extra a preencher)', 0, ERROR_MESSAGE()); END CATCH;

-- linha de compra sem produto: tem de poder ser guardada na staging para ser rejeitada com motivo (R05)
BEGIN TRY
    INSERT dbo.stg_purchases_lines (purchase_line_stamp, purchase_stamp, document_name, document_number, document_date, product,
        quantity, unit_price, line_total, create_date, last_update_date)
    VALUES ('PLTESTE1', 'PTESTE1', 'Fatura', '1', '2025-02-01', NULL, 10, 5, 50, '2025-02-01', '2025-02-01');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.04 R05: linha de compra com product NULL pode ser guardada na Staging', 1, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.04 R05: linha de compra com product NULL pode ser guardada na Staging', 0, ERROR_MESSAGE()); END CATCH;

-- cliente sem zona e com campos vazios: guardado sem conversao
BEGIN TRY
    INSERT dbo.stg_customers (number, name, taxpayer_number, phone, mobile, contact, email, address, clity, zip_code, zone, type,
        seller, days_pay_invoices, BBAN, segment, create_date, create_time, last_update_date, last_update_time)
    VALUES (9002, 'Cliente Teste 2', '000000000', '', '', '', '', '', '', '', NULL, 'Empresa',
        0, 30, '', 'Retalho', '2025-01-01', '00:00', '2025-01-01', '00:00');
    INSERT @T (Teste, Ok, Detalhe)
    SELECT '4.05 Cliente sem zona e com campos vazios e guardado sem conversao (zone NULL, email vazio)',
           CASE WHEN zone IS NULL AND email = '' THEN 1 ELSE 0 END, NULL
    FROM dbo.stg_customers WHERE number = 9002;
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.05 Cliente sem zona e com campos vazios e guardado sem conversao (zone NULL, email vazio)', 0, ERROR_MESSAGE()); END CATCH;

-- DQP: registo rejeitado guarda os atributos de origem, a regra e o motivo; a data e automatica
BEGIN TRY
    INSERT dbo.dqp_purchases_lines (DQP_Regra, DQP, purchase_line_stamp, purchase_stamp, document_name, document_number,
        document_date, product, quantity, unit_price, line_total, create_date, last_update_date)
    VALUES ('R05', N'linha de compra sem produto', 'PLTESTE1', 'PTESTE1', 'Fatura', '1', '2025-02-01', NULL, 10, 5, 50, '2025-02-01', '2025-02-01');
    INSERT @T (Teste, Ok, Detalhe)
    SELECT '4.06 DQP: rejeicao guardada com a regra, o motivo e a data preenchida por omissao',
           CASE WHEN DQP_Regra = 'R05' AND DQP LIKE N'%sem produto%' AND DQP_Data IS NOT NULL THEN 1 ELSE 0 END, NULL
    FROM dbo.dqp_purchases_lines WHERE purchase_line_stamp = 'PLTESTE1';
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.06 DQP: rejeicao guardada com a regra, o motivo e a data preenchida por omissao', 0, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- o motivo e obrigatorio
    INSERT dbo.dqp_purchases_lines (DQP_Regra, DQP, purchase_line_stamp) VALUES ('R05', NULL, 'PLTESTE2');
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.07 NOT NULL: o registo DQP sem descricao do problema e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.07 NOT NULL: o registo DQP sem descricao do problema e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

-- clientes duplicados: sobrevivente e absorvido
BEGIN TRY
    INSERT dbo.stg_customer_duplicate_groups (source_customer_number, duplicate_group_id, survivor_customer_number)
    VALUES (9101, 9101, 9101);
    INSERT dbo.stg_customer_duplicate_groups (source_customer_number, duplicate_group_id, survivor_customer_number, similarity, review_note)
    VALUES (9102, 9101, 9101, 0.8500, N'taxpayer_number: 300455644 / 300456544');
    INSERT @T (Teste, Ok, Detalhe)
    SELECT '4.08 Grupo de duplicados: sobrevivente e absorvido aceites, estado ACTIVE e data da decisao por omissao',
           CASE WHEN COUNT(*) = 2 AND MIN(review_status) = 'ACTIVE' AND MAX(review_status) = 'ACTIVE' AND MIN(decided_at) IS NOT NULL THEN 1 ELSE 0 END, NULL
    FROM dbo.stg_customer_duplicate_groups WHERE duplicate_group_id = 9101;
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.08 Grupo de duplicados: sobrevivente e absorvido aceites, estado ACTIVE e data da decisao por omissao', 0, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- o mesmo cliente em dois grupos
    INSERT dbo.stg_customer_duplicate_groups (source_customer_number, duplicate_group_id, survivor_customer_number, similarity)
    VALUES (9102, 9101, 9101, 0.8500);
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.09 PK: o mesmo cliente de origem so pode ter uma decisao', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.09 PK: o mesmo cliente de origem so pode ter uma decisao', 1, ERROR_MESSAGE()); END CATCH;

BEGIN TRY  -- estado de revisao invalido
    UPDATE dbo.stg_customer_duplicate_groups SET review_status = 'ANULADO' WHERE source_customer_number = 9102;
    INSERT @T (Teste, Ok, Detalhe) VALUES ('4.10 CK: estado de revisao fora de ACTIVE/DISMISSED e rejeitado', 0, NULL);
END TRY BEGIN CATCH INSERT @T (Teste, Ok, Detalhe) VALUES ('4.10 CK: estado de revisao fora de ACTIVE/DISMISSED e rejeitado', 1, ERROR_MESSAGE()); END CATCH;

ROLLBACK TRANSACTION;

/*------------------------------- Resultado ---------------------------------*/
-- se um teste rebentar com erro nao regista resultado; por isso o total tambem e verificado
DECLARE @esperados int = 23;
IF (SELECT COUNT(*) FROM @T) <> @esperados
    INSERT @T (Teste, Ok, Detalhe)
    VALUES ('9.99 Numero de testes executados = esperado', 0, CONCAT('executados=', (SELECT COUNT(*) FROM @T), '; esperados=', @esperados));

SELECT Id, CASE Ok WHEN 1 THEN 'OK' ELSE 'FALHOU' END AS Resultado, Teste, Detalhe FROM @T ORDER BY Id;

DECLARE @falhas int = (SELECT COUNT(*) FROM @T WHERE Ok = 0);
DECLARE @msg nvarchar(200) = CONCAT(@falhas, ' teste(s) falharam');
IF @falhas > 0 THROW 50001, @msg, 1;
GO
