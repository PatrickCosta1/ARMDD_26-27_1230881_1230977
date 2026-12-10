# Staging Area final

A *staging area* está na base `MoreRhythm_STG`, no mesmo servidor do *data mart*. Guarda a cópia dos dados extraídos, os registos rejeitados na limpeza e o mapa dos clientes duplicados. Em relação à 1.ª parte ficou mais simples: as tabelas `stg_<origem>` são cópias exatas da origem, sem colunas técnicas nem estado de validação, e são esvaziadas em cada execução, porque a extração é incremental e a carga faz SCD e inserção por chave de negócio.

## Tabelas

A base tem 22 tabelas, criadas por 22 *scripts* (um por tabela) em `SQL Scripts\Staging Area`, executados pelo pacote `Criar_SA`.

| Tabela | N.º | Função | Esvaziada em cada execução |
|---|---:|---|---|
| `stg_<origem>` | 12 | Cópia exata de cada tabela de origem: mesmos nomes de coluna, tipos e nulabilidade (`stg_zones`, `stg_categories`, `stg_families`, `stg_suplliers`, `stg_employees`, `stg_customers`, `stg_products`, `stg_invoices`, `stg_invoices_lines`, `stg_purchases`, `stg_purchases_lines`, `stg_stocks_movements`) | Sim |
| `dqp_<origem>` | 6 | Registos rejeitados (*Data Quality Problems*): os atributos da origem mais `DQP_Regra` (regra violada), `DQP` (descrição do problema) e `DQP_Data`. Existem para clientes, fornecedores, produtos, faturas, linhas de fatura e linhas de compra | Não |
| `stg_load_control` | 1 | Uma linha por execução da extração: `load_id`, início e fim, estado (`RUNNING`, `SUCCEEDED`, `FAILED`), linhas extraídas e rejeitadas e mensagem de erro. O início da última execução com sucesso é o limite da extração incremental seguinte | Não |
| `stg_customer_duplicate_groups` | 1 | Um cliente por linha: o número de origem, o grupo, o sobrevivente, a semelhança, o estado da decisão (`ACTIVE` ou `DISMISSED`) e o lote em que foi tomada | Não |
| `stg_taxa_cambio_lookup` | 1 | Tabela de apoio com as taxas por par de moedas, de onde sai a `Fact_Taxa_Cambio`. A origem só tem euros, por isso as taxas GBP/EUR são ilustrativas (1 GBP = 1,15 EUR) e estão documentadas em `docs/taxas_cambio.md` | Não |
| `stg_dup_inside_source` | 1 | Tabela de trabalho do *Fuzzy Grouping* (grupos e similaridades por coluna); o resultado final fica em `stg_customer_duplicate_groups` | Sim |

O nome `suplliers` (com o erro de grafia) e as colunas como `clity` mantêm-se como na origem, para a rastreabilidade se manter direta.

## Decisões de desenho

- **Cópia sem conversão.** Os valores guardam-se com o mesmo tipo e um `NULL` continua `NULL`; a normalização para comparar (por exemplo dos nomes dos clientes) faz-se no pacote dos duplicados e não na tabela.
- **Esvaziar a `stg_<origem>` e não as outras.** Os *scripts* seguem o padrão `IF NOT EXISTS ... CREATE ... ELSE TRUNCATE`: a 1.ª execução cria a tabela e as seguintes esvaziam-na. As tabelas `dqp_`, `stg_load_control`, o mapa de duplicados e a tabela de taxas não se esvaziam, porque guardam o histórico das rejeições, o limite da extração, uma decisão persistente e parâmetros.
- **Extração incremental.** Como a `stg_<origem>` só tem o que mudou, a limpeza e a carga trabalham só sobre esses registos (secção «ETL: extração, limpeza e duplicados»).
- **Rejeição por fatura.** Uma violação de R06, R07 ou R11 rejeita a fatura inteira (cabeçalho e linhas), porque o frete é alocado sobre o conjunto das linhas.
- **Decisão persistente nos duplicados.** O mapa de duplicados só recebe clientes que ainda não estão nele, e a decisão só se desfaz por revisão explícita (`review_status = 'DISMISSED'`), para que uma carga seguinte não mude o sobrevivente de um cliente já carregado.
- **Sem ficheiros de dados.** O enunciado pede as «estruturas de dados (tabelas; ficheiros)». Nos exercícios das aulas os dados chegavam em ficheiros; aqui a origem é uma base SQL Server e a extração faz-se diretamente para tabelas, pelo que os ficheiros do projeto são os *scripts* SQL de criação e o ficheiro de parâmetros do projeto (`Project.params`).

## Conteúdo depois da carga

Depois de a `Main` correr do zero (09/12/2026), o lote 1 extraiu 1 057 linhas (as 12 tabelas completas) e o lote 2, sem alterações na origem, extraiu 836: as tabelas pequenas e as sem datas de auditoria voltam a ser copiadas inteiras, e as de negócio (clientes, produtos, faturas e linhas) só trazem o que mudou. Os dois lotes terminaram em `SUCCEEDED`. As tabelas de rejeitados ficaram assim:

| Tabela | Registos | Regra |
|---|---:|---|
| `dqp_customers` | 2 | R03: clientes 2 e 20, sem zona |
| `dqp_suplliers` | 2 | R03: fornecedores 3 e 13, sem zona |
| `dqp_products` | 2 | R04: produtos `Z001` e `CORSR`, sem designação, família nem categoria |
| `dqp_invoices` | 7 | R06 em 4 faturas, R07 em 1 e R11 em 2 |
| `dqp_invoices_lines` | 11 | linhas das 7 faturas rejeitadas |
| `dqp_purchases_lines` | 12 | R05: linhas de compra sem produto, gravadas pela tarefa «Rejeitar linhas de compra sem produto» do pacote `Extrair_Origem` (não há facto de compras, por isso não chegam a ser candidatas ao *data mart*) |

O mapa `stg_customer_duplicate_groups` tem 6 linhas, que correspondem aos 3 grupos de duplicados (clientes 10 e 18, 8 e 22, 5 e 26).

## Testes

O ficheiro `mappings/06_testes_staging.sql` verifica as 22 tabelas, a igualdade de tipo, tamanho e nulabilidade de cada coluna de negócio face à origem, as chaves e restrições, e o comportamento com dados de teste (valores por omissão, estados inválidos e mapa de duplicados). Corre sobre as bases reais e passa em **23 de 23** testes.
