-- P12: o mapa de duplicados tem de conter exatamente os 3 pares conhecidos (10/18, 8/22, 5/26)
-- e nenhum falso positivo nos restantes clientes.
-- Correr DEPOIS de Detetar_Duplicados_Clientes sobre o lote completo (1.a execucao, staging com os 26 clientes):
--   sqlcmd -S <servidor> -E -C -b -v STG_DB=MoreRhythm_STG -i ssis\tests\duplicados_esperados.sql
USE [$(STG_DB)];
SET NOCOUNT ON;

DECLARE @pares TABLE (a numeric(10,0), b numeric(10,0));
INSERT @pares VALUES (10, 18), (8, 22), (5, 26);

DECLARE @T TABLE (Teste varchar(120), Ok bit, Detalhe varchar(300));

-- cada par esta no mesmo grupo, com sobrevivente igual a um dos dois
INSERT @T
SELECT CONCAT('Par ', p.a, '/', p.b, ' no mesmo grupo e com sobrevivente do par'),
       CASE WHEN ga.duplicate_group_id = gb.duplicate_group_id
             AND ga.survivor_customer_number = gb.survivor_customer_number
             AND ga.survivor_customer_number IN (p.a, p.b) THEN 1 ELSE 0 END,
       CONCAT('a=', ga.duplicate_group_id, ' b=', gb.duplicate_group_id)
FROM @pares p
LEFT JOIN dbo.stg_customer_duplicate_groups ga ON ga.source_customer_number = p.a AND ga.review_status = 'ACTIVE'
LEFT JOIN dbo.stg_customer_duplicate_groups gb ON gb.source_customer_number = p.b AND gb.review_status = 'ACTIVE';

-- so existem esses 6 clientes no mapa (nenhum falso positivo)
INSERT @T
SELECT 'Sem falsos positivos: so os 6 clientes dos pares estao no mapa',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END,
       STRING_AGG(CAST(source_customer_number AS varchar(10)), ',')
FROM dbo.stg_customer_duplicate_groups
WHERE review_status = 'ACTIVE'
  AND source_customer_number NOT IN (SELECT a FROM @pares UNION SELECT b FROM @pares);

-- 3 grupos
INSERT @T
SELECT 'Exatamente 3 grupos de duplicados', CASE WHEN COUNT(DISTINCT duplicate_group_id) = 3 THEN 1 ELSE 0 END,
       CONCAT(COUNT(DISTINCT duplicate_group_id), ' grupos')
FROM dbo.stg_customer_duplicate_groups WHERE review_status = 'ACTIVE';

-- o sobrevivente aponta para si proprio
INSERT @T
SELECT 'Cada sobrevivente esta no mapa e aponta para si proprio',
       CASE WHEN COUNT(*) = 0 THEN 1 ELSE 0 END, STRING_AGG(CAST(g.survivor_customer_number AS varchar(10)), ',')
FROM dbo.stg_customer_duplicate_groups g
WHERE g.review_status = 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM dbo.stg_customer_duplicate_groups s
                  WHERE s.source_customer_number = g.survivor_customer_number
                    AND s.survivor_customer_number = g.survivor_customer_number);

SELECT CASE Ok WHEN 1 THEN 'OK' ELSE 'FALHOU' END AS Resultado, Teste, Detalhe FROM @T;
IF EXISTS (SELECT 1 FROM @T WHERE Ok = 0)
    THROW 50001, 'Duplicados: teste(s) falharam', 1;
