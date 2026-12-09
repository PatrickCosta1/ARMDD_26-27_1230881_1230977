# Testes, reconciliação, eficiência e implantação

## Execução ponta a ponta

Execução de 09/12/2026 no SQL Server local, com o projeto compilado (0 erros, 0 avisos) e o `DTExec`: a `Main` correu do zero duas vezes (bases novas, depois sem alterações) e terminou em `DTSER_SUCCESS` nas duas, em 16 s e 7 s. A 2.ª execução não inseriu nem atualizou nenhuma linha do facto. Os números completos estão em `docs/evidencias_execucao.md`.

| Tabela | Linhas depois das duas execuções |
|---|---:|
| `Dim_Data` | 5 845 (5 844 dias + membro «Sem data») |
| `Dim_Moeda` | 2 |
| `Fact_Taxa_Cambio` | 23 376 |
| `Dim_Zona` | 6 (5 zonas + desconhecido) |
| `Dim_Cliente` | 22 (21 clientes + desconhecido) |
| `Dim_Produto` | 66 (65 produtos + desconhecido) |
| `Dim_Fornecedor` | 13 |
| `Dim_Funcionario` | 7 |
| `Fact_Vendas` | **82** |

Rejeições na Staging (`dqp_*`): 2 clientes (R03), 2 fornecedores, 2 produtos, 7 faturas (R06 ×4, R07 ×1, R11 ×2) e 11 linhas de fatura. As 93 linhas da origem são 82 no facto mais 11 rejeitadas.

## Testes realizados

Os testes que alteram dados correm só sobre bases descartáveis (`tmp_*`) e recusam correr noutras bases; os de leitura correm sobre as bases reais. Cada teste imprime `OK` ou `FALHA`.

| Teste | Ficheiro | O que verifica | Resultado |
|---|---|---|---|
| Esquema do Data Mart | `modelo-dimensional/06_testes_data_mart.sql` | Tabelas, chaves primárias compostas, restrições de vigência, chaves estrangeiras, índices e membros desconhecidos (alterações revertidas; passa antes e depois da carga) | 50 de 50 OK |
| Staging | `mappings/06_testes_staging.sql` | Tabelas, tipos, chaves e valores por omissão da Staging | 23 de 23 OK |
| SCD de funcionário e fornecedor | `ssis/tests/scd_funcionario_fornecedor.sql` | Tipo 1 sem nova versão, tipo 2 com a versão anterior fechada e uma só corrente, nome do chefe, rejeições R03, repetir sem alterações, fornecedor que passa a ter zona | 15 de 15 OK |
| SCD de produto | `ssis/tests/scd_produto.sql` | Tipo 1 (designação), tipo 2 (taxa de IVA), família e categoria renomeadas, rejeições R04, repetir sem alterações | 8 de 8 OK |
| Duplicados de clientes | `ssis/tests/duplicados_esperados.sql` | Os três pares (10/18, 8/22, 5/26) e nenhum falso positivo | 6 de 6 OK |
| Reconciliação do facto | `ssis/tests/reconciliacao_facto.sql` | Origem = facto + rejeitadas (linhas, faturas e valores), frete, IVA e total final, sem duplicados | 12 de 12 OK |
| Frete alocado | `ssis/tests/frete_soma.sql` | A soma do frete alocado às linhas é igual ao `shipping_cost` da fatura | 30 faturas, diferença 0 |
| Incremental do facto | `ssis/tests/incremental_facto.sql` | Fatura nova e fatura com data de pagamento alterada (5 de 5); repetição sem alterações (2 de 2); sem duplicados | 7 de 7 OK |

Os resultados completos dos testes de SCD estão em `docs/resultados_scd.md`. Cada dimensão de tipo 2 fica com exatamente uma versão corrente por chave e com a vigência coerente (`Data_Fim ≥ Data_Inicio` nas versões fechadas). O `scd_produto.sql` não se repete sobre a mesma base `tmp_` (deixa estado sujo): recriam-se as bases antes de o voltar a correr.

## Idempotência

Cada pacote foi executado duas vezes seguidas sobre a mesma base: `Criar_SA` e `Criar_DM` (2.ª execução sem perda de dados, verificado com uma linha inserida entre as duas execuções), `Carregar_Dim_Data` (5 844 dias nas duas), `Carregar_Fact_Taxa_Cambio` (23 376 linhas nas duas), e as três dimensões (sem versões novas nem duplicados em `dqp_*`).

## Reconciliação e carga incremental do facto

A reconciliação confirma que nada se perde nem se duplica entre a origem e o facto: as 93 linhas e as 37 faturas da origem dividem-se entre o facto (82 linhas) e as rejeições (11 linhas, 7 faturas), e o valor líquido, o IVA, o frete e o total final das faturas aceites batem com a origem. No teste incremental, uma fatura nova entra com as suas linhas, uma fatura com a data de pagamento alterada é atualizada sem criar linhas, e repetir a carga sem alterações não muda nada. Nos dados reais não há faturas com o mesmo produto em duas linhas, caso que a chave primária do facto não admite (limitação LP10 do plano).

## Eficiência

Medidas de desenho que servem a eficiência exigida pelo enunciado:

- cada dimensão de tipo 2 tem um índice não agrupado na chave de negócio, onde a carga procura a versão corrente;
- o facto tem chave primária composta com a data da fatura em primeiro lugar (consultas por data) e um índice por chave estrangeira, que se apagam antes da carga em volume e se recriam no fim (`DropFKs.sql` e `CreateFKs.sql`);
- as cargas das dimensões comparam conjuntos em vez de linha a linha, e a extração é incremental;
- o calendário gera-se uma só vez (só se `Dim_Data` estiver vazia).

**[Medições de tempo com volume sintético (500 mil linhas, com e sem chaves estrangeiras, com e sem índice na chave de negócio): por medir. Só se registam tempos medidos, não estimados.]**

## Implantação

O procedimento de implantação no catálogo `SSISDB` (pasta `ARMDD`), a execução com parâmetros e o Job do SQL Agent diário às 02:00 estão descritos em `docs/implantacao.md`, com o *script* `ssis/deploy/agent_job.sql` (sintaxe validada). **[A execução do Job e as capturas ficam por fazer: o catálogo `SSISDB` e o serviço SQL Server Agent não estão ativos na máquina de desenvolvimento.]**
