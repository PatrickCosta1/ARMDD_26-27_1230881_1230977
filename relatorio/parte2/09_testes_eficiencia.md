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
| `Fact_Vendas` | 82 |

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

### Medições com 500 mil linhas

Mediu-se com volume sintético: a origem (cópia descartável) ficou com 100 037 faturas e 500 093 linhas (as da amostra mais 100 000 faturas de 5 linhas, geradas com produtos, clientes e funcionários reais, sem erros de totais). As bases de staging e Data Mart foram novas e os pacotes correram um a um pela ordem da `Main`, com o mesmo projeto compilado. Tempos medidos (09/12/2026, SQL Server local, 1.ª carga):

| Pacote | Tempo |
|---|---:|
| `Criar_SA` e `Criar_DM` | 3,1 s e 4,4 s |
| `Carregar_Dim_Data` e `Carregar_Fact_Taxa_Cambio` | 1,4 s e 2,1 s |
| `Extrair_Origem` (601 057 linhas extraídas) | 9,2 s |
| `Carregar_Dim_Zona` e `Detetar_Duplicados_Clientes` | 0,9 s e 3,2 s |
| `Carregar_Dim_Funcionario`, `_Fornecedor` e `_Produto` | 1,2 s, 1,3 s e 1,8 s |
| `Carregar_Dim_Cliente` | 4,6 s |
| `Carregar_Fact_Vendas` (500 082 linhas no facto, incluindo apagar e recriar as 7 chaves estrangeiras) | 108,1 s |
| Total da carga completa | 141 s (cerca de 2 min 20 s) |

As 500 093 linhas da origem são 500 082 no facto e 11 rejeitadas (as mesmas da amostra), e a reconciliação dá 12 de 12 OK também neste volume. Depois da carga completa:

| Execução da `Main` | Alterações na origem | Tempo | Resultado |
|---|---|---:|---|
| 2.ª (repetição) | nenhuma | 13,6 s | facto igual: 500 082 linhas |
| 3.ª (incremental) | 1 000 faturas novas (5 000 linhas) | 25,5 s | +5 000 linhas exatas (505 082); 6 836 linhas extraídas |

A carga incremental é muito mais barata do que a completa (25 s contra 141 s), porque a extração só traz o que mudou e o facto só insere as linhas novas. Não se mediram variantes sem chaves estrangeiras nem sem o índice da chave de negócio: o pacote do facto apaga e recria sempre as chaves estrangeiras, e o efeito do índice foi observado só no laboratório (sem ele, 140 mil linhas demoraram cerca de uma hora, ver `07a`).

## Implantação

O procedimento de implantação no catálogo `SSISDB` (pasta `ARMDD`), a execução com parâmetros e o Job do SQL Agent diário às 02:00 estão descritos em `docs/implantacao.md`, com o *script* `ssis/deploy/agent_job.sql` (sintaxe validada).

O projeto foi implantado e executado no catálogo `SSISDB` a 10/12/2026. O *Rebuild All* terminou com 0 erros e 0 avisos (Figura – compilação), o assistente de implantação passou os quatro passos para a pasta `ARMDD` (Figura – implantação) e o pacote `Main`, executado a partir do catálogo com os seis parâmetros do projeto, terminou com êxito em 38,8 s (Figura – execução no catálogo). No fim, `Fact_Vendas` tinha 82 linhas, `Dim_Cliente` 22 (21 clientes e o membro desconhecido), `Dim_Data` 5 845 e `Fact_Taxa_Cambio` 23 376, e o lote de extração ficou em `SUCCEEDED`. Os avisos da execução são colunas de saída do *Fuzzy Lookup* que não são usadas depois.

![Compilação do projeto: Rebuild All com 0 erros e 0 avisos](../img/ssis_build.png)

![Assistente de implantação no catálogo SSISDB: os quatro passos passaram](../img/ssis_deploy.png)

![Execução da Main no catálogo SSISDB: estado Êxito, 38,8 s](../img/ssis_execucao_ssisdb.png)

O Job `MoreRhythm_DW diario` foi criado com `ssis/deploy/agent_job.sql` (um passo SSIS que executa a `Main` do catálogo e uma agenda diária às 02:00) e foi executado manualmente a 10/12/2026 com o serviço SQL Server Agent ligado: o passo «Executar Main» terminou com êxito em 13 s, como conta de serviço do Agent (Figura – histórico do Job). Esta foi uma segunda execução sobre dados já carregados, e o resultado não mudou: `Fact_Vendas` continuou com 82 linhas, `Dim_Cliente` com 22 e o lote de extração ficou `SUCCEEDED` (836 linhas, as mesmas da incremental anterior). A execução às 02:00 não foi esperada: validou-se o Job com um arranque manual.

![Histórico do Job do SQL Agent: execução com êxito](../img/ssis_job_agent.png)

## Como executar o projeto entregue

O projeto está em `ssis/MoreRhythm_DW` (abrir `MoreRhythm_DW.slnx` no Visual Studio). Para o executar:

1. Copiar a pasta `ssis/MoreRhythm_DW` para `C:\ARMDD\MoreRhythm_DW`, que é o valor de `PackagePath` já definido em `Project.params`. Se for usada outra pasta, alterar `PackagePath` nos parâmetros do projeto.
2. Nos mesmos parâmetros, indicar o servidor SQL Server em `OrigemServerName` e `ServerName` (o valor entregue é `localhost`). Os nomes das bases (`MoreRhythm`, `MoreRhythm_STG`, `MoreRhythm_DM`) só mudam se se quiserem outras bases.
3. A base de origem `MoreRhythm` tem de existir no servidor; a `MoreRhythm_STG` e a `MoreRhythm_DM` são criadas pelo pacote `Main`.
4. Executar `Main.dtsx`. Repetir a execução não duplica nem apaga dados.
