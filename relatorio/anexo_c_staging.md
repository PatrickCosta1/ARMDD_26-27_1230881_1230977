# Anexo C: Estruturas da Staging Area

A Staging Area tem 20 tabelas na base de dados `MoreRhythm_STG`: duas de apoio (C.1), as 12 tabelas `stg_<origem>`, uma por tabela de negócio da origem (C.2 e C.3), e as 6 tabelas de rejeição `dqp_<origem>` (C.4). As tabelas `stg_<origem>` partilham as nove colunas técnicas de C.2. A definição executável está em `mappings/03_ddl_staging_area.sql` e `mappings/05_ddl_staging_tabelas_tipadas.sql`, e os testes da estrutura em `mappings/06_testes_staging.sql`.

## C.1 Tabelas de apoio

`stg_load_control`: Controlo das execuções de carga. Uma linha por execução.

| Coluna | Tipo | Nulável | Descrição |
|---|---|---|---|
| `load_id` | `bigint` | N | Identificador da execução; chave primária (IDENTITY) |
| `source_system` | `sysname` | N | Sistema de origem |
| `extraction_started_at` | `datetime2(3)` | N | Início da extração |
| `extraction_finished_at` | `datetime2(3)` | S | Fim da extração |
| `status` | `varchar(20)` | N | `RUNNING`, `SUCCEEDED` ou `FAILED` |
| `rows_extracted` | `int` | N | Registos extraídos |
| `rows_validated` | `int` | N | Registos validados |
| `rows_rejected` | `int` | N | Registos rejeitados |
| `error_message` | `nvarchar(2000)` | S | Mensagem de erro, se falhou |

`stg_customer_duplicate_groups`: Clientes duplicados (R01). Uma linha por cliente de origem que pertence a um grupo; a decisão é persistente.

| Coluna | Tipo | Nulável | Descrição |
|---|---|---|---|
| `source_customer_number` | `numeric(10,0)` | N | Número do cliente de origem; chave primária |
| `duplicate_group_id` | `int` | N | Grupo (atribuído pelo processo) |
| `survivor_customer_number` | `numeric(10,0)` | N | Sobrevivente do grupo (FK para a própria tabela); no próprio sobrevivente é igual a `source_customer_number` |
| `name_similarity` | `decimal(3,2)` | S | Semelhança do nome com o sobrevivente (0 a 1) |
| `corroborating_attributes` | `tinyint` | S | Atributos corroborantes (0 a 6) |
| `review_status` | `varchar(20)` | N | `ACTIVE` (por omissão) ou `DISMISSED` |
| `decided_load_id` | `bigint` | N | Carga em que a decisão foi tomada (FK) |
| `decided_at` | `datetime2(3)` | N | Instante da decisão |
| `reviewed_at` | `datetime2(3)` | S | Instante da revisão que desfez a decisão |
| `review_note` | `nvarchar(1000)` | S | Valores válidos e diferentes entre os membros |

## C.2 Colunas técnicas comuns às 12 tabelas `stg_<origem>`

| Coluna | Tipo | Nulável | Descrição |
|---|---|---|---|
| `stg_row_id` | `bigint` | N | Identificador técnico da cópia (IDENTITY); chave primária |
| `load_id` | `bigint` | N | Execução de carga (FK para `stg_load_control`) |
| `source_table` | `sysname` | N | Tabela de origem; valor por omissão e restrição CHECK com o nome da tabela |
| `source_pk` | `nvarchar(250)` | N | Chave primária da origem, no formato `coluna=valor` (colunas por ordem alfabética, separadas por `|`) |
| `extraction_timestamp` | `datetime2(3)` | N | Instante (UTC) da extração |
| `validation_status` | `varchar(20)` | N | `VALID`, `CORRIGIDO`, `PENDING` (por omissão) ou `REJECTED` |
| `validation_rule` | `varchar(10)` | S | Regra (R01 a R11) que originou o estado, quando aplicável |
| `validation_message` | `nvarchar(1000)` | S | Descrição legível do problema |
| `raw_row_hash` | `varbinary(32)` | N | *Hash* SHA2_256 dos valores de origem (usado nas tabelas sem auditoria fiável) |

Cada tabela tem ainda a restrição `UNIQUE (load_id, source_pk)`: a mesma chave pode repetir-se em lotes diferentes, mas não no mesmo.

## C.3 Colunas de negócio e auxiliares

As colunas de negócio de cada `stg_<origem>` (143 no conjunto) repetem as da tabela de origem, com o mesmo nome, tipo, precisão e nulabilidade; estão no modelo relacional do enunciado e no *script* `05_ddl_staging_tabelas_tipadas.sql`, e o teste 2.01 de `06_testes_staging.sql` confirma a igualdade contra a origem. Só as colunas auxiliares, que não existem na origem, se descrevem aqui.

| Tabela | Coluna | Tipo | Descrição |
|---|---|---|---|
| `stg_invoices_lines` | `frete_alocado` | `numeric(19,6)` | Frete da fatura repartido pela linha, proporcional ao valor líquido |
| `stg_invoices` | `line_sum` | `numeric(19,6)` | Soma dos totais das linhas da fatura |
| `stg_invoices` | `header_line_difference` | `numeric(19,6)` | `products_total` menos `line_sum` (regra R07) |
| `stg_customers` | `normalised_name`, `normalised_taxpayer`, `normalised_email`, `normalised_address` | `varchar` | Cópias normalizadas, só para comparação na deteção de duplicados |
| `stg_products` | `classification_fallback` | `bit` | Indica que a classificação do produto veio da família |

## C.4 Tabelas de rejeição `dqp_<origem>`

As tabelas `dqp_customers`, `dqp_suplliers`, `dqp_products`, `dqp_invoices`, `dqp_invoices_lines` e `dqp_purchases_lines` guardam os registos rejeitados (padrão DQP, *Data Quality Problems*, das aulas práticas). Cada uma tem as cinco colunas seguintes e, a seguir, todas as colunas de negócio da tabela de origem correspondente, com o mesmo nome, tipo, precisão e nulabilidade.

| Coluna | Tipo | Nulável | Descrição |
|---|---|---|---|
| `dqp_row_id` | `bigint` | N | Identificador do registo rejeitado (IDENTITY); chave primária |
| `load_id` | `bigint` | N | Execução de carga (FK para `stg_load_control`) |
| `extraction_timestamp` | `datetime2(3)` | N | Instante (UTC) em que o registo foi guardado |
| `validation_rule` | `varchar(10)` | N | Regra violada (R03 a R11) |
| `DQP` | `nvarchar(1000)` | N | Descrição do problema de qualidade |
