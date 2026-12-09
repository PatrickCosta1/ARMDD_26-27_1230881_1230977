# Testes, reconciliação, eficiência e implantação

## Testes realizados

Todos os testes correm sobre bases de dados descartáveis (`tmp_*`) criadas pelo próprio projeto, e os que alteram dados recusam correr noutras bases. Cada teste imprime `OK` ou `FALHA`.

| Teste | Ficheiro | O que verifica | Resultado |
|---|---|---|---|
| Esquema do Data Mart | `modelo-dimensional/06_testes_data_mart.sql` | Tabelas, chaves primárias compostas, restrições de vigência, chaves estrangeiras, índices e membros desconhecidos | 50 de 50 OK |
| SCD de funcionário e fornecedor | `ssis/tests/scd_funcionario_fornecedor.sql` | Tipo 1 sem nova versão, tipo 2 com a versão anterior fechada e uma só corrente, nome do chefe, rejeições R03, repetir sem alterações, fornecedor que passa a ter zona | 15 de 15 OK |
| SCD de produto | `ssis/tests/scd_produto.sql` | Tipo 1 (designação), tipo 2 (taxa de IVA), família e categoria renomeadas (nova versão nos produtos que não vieram na Staging), rejeições R04, repetir sem alterações | 8 de 8 OK |
| Duplicados de clientes | `ssis/tests/duplicados_esperados.sql` | Os três pares (10/18, 8/22, 5/26) e nenhum falso positivo | 6 de 6 OK |

Os resultados completos dos testes de SCD estão em `docs/resultados_scd.md`. Cada dimensão de tipo 2 fica com exatamente uma versão corrente por chave e com a vigência coerente (`Data_Fim ≥ Data_Inicio` nas versões fechadas).

## Idempotência

Cada pacote foi executado duas vezes seguidas sobre a mesma base: `Criar_SA` e `Criar_DM` (2.ª execução sem perda de dados, verificado com uma linha inserida entre as duas execuções), `Carregar_Dim_Data` (5 844 dias nas duas), `Carregar_Fact_Taxa_Cambio` (23 376 linhas nas duas), e as três dimensões (sem versões novas nem duplicados em `dqp_*`).

## Reconciliação e carga incremental do facto

A reconciliação (totais origem contra Data Mart, soma do frete alocado por fatura igual ao frete da fatura, total por fatura igual a `final_total`) e os testes de carga incremental do facto (repetição, fatura nova, linha alterada, frete alterado no cabeçalho) dependem do facto carregado por `Carregar_Fact_Vendas`. **[A preencher com os resultados reais depois de o facto carregar.]**

## Eficiência

Medidas de desenho que servem a eficiência exigida pelo enunciado:

- cada dimensão de tipo 2 tem um índice não agrupado na chave de negócio, onde a carga procura a versão corrente;
- o facto tem chave primária composta com a data da fatura em primeiro lugar (consultas por data) e um índice por chave estrangeira, que se apagam antes da carga em volume e se recriam no fim (`DropFKs.sql` e `CreateFKs.sql`);
- as cargas das dimensões comparam conjuntos em vez de linha a linha, e a extração é incremental;
- o calendário gera-se uma só vez (só se `Dim_Data` estiver vazia).

**[Medições de tempo com volume sintético (500 mil linhas, com e sem chaves estrangeiras, com e sem índice na chave de negócio): por medir. Só se registam tempos medidos, não estimados.]**

## Implantação

O procedimento de implantação no catálogo `SSISDB` (pasta `ARMDD`), a execução com parâmetros e o Job do SQL Agent diário às 02:00 estão descritos em `docs/implantacao.md`, com o *script* `ssis/deploy/agent_job.sql` (sintaxe validada). **[A execução do Job e as capturas ficam por fazer: o catálogo `SSISDB` e o serviço SQL Server Agent não estão ativos na máquina de desenvolvimento.]**
