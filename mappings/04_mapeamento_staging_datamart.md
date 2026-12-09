# Mapeamento Staging → Data Mart (ao nível do atributo)

> Responsáveis: Leonor (A) e Patrick (B) · Complementa [source-to-staging.md](source-to-staging.md) §9.3 e [transformacoes-limpeza.md](transformacoes-limpeza.md) · Modelo: [02_modelo_dimensional_dicionario_scd.md](../modelo-dimensional/02_modelo_dimensional_dicionario_scd.md) · DDL: [04_ddl_data_mart.sql](../modelo-dimensional/04_ddl_data_mart.sql)

O enunciado exige, para cada atributo, a origem, as operações de transformação e limpeza e a estratégia SCD. Os tipos de origem foram confirmados na `MoreRhythm` (`INFORMATION_SCHEMA.COLUMNS`).

## 1. Convenções

| Convenção | Regra |
|---|---|
| `limpa(x)` | `LTRIM(RTRIM(x))`; se o resultado for vazio → `NULL`. O valor bruto fica na própria coluna de `stg_<origem>` (cópia 1:1); os registos rejeitados ficam também nas tabelas `dqp_<origem>` |
| Auditoria | `Data_Criacao_Origem = create_date + create_time`; `Data_Atualizacao_Origem = last_update_date + last_update_time` (`datetime2(0)`). Se forem nulos na origem usa-se `1900-01-01` |
| Sem *hash* | As dimensões não têm colunas de *hash*. A mudança deteta-se por comparação direta, atributo a atributo e a tratar `NULL` como valor (`NOT EXISTS (SELECT novo INTERSECT SELECT atual)`), separando os atributos de tipo 1 dos de tipo 2 |
| Staging incremental | A Staging é esvaziada em cada execução e a extração é incremental: na 2.ª execução só vem o que mudou. Por isso os pacotes `Carregar_*` fazem SCD e inserção por chave de negócio, **nunca uma recarga total** |
| Vigência SCD2 | Convenção do laboratório: `Data_Fim` é `NULL` na versão corrente e `Versao_Atual` = 1. 1.ª versão: `Data_Inicio = 1900-01-01`. Nova versão: `Data_Inicio = max(data da alteração, Data_Inicio anterior + 1)`; a anterior fecha com `Data_Fim = Data_Inicio nova − 1` e `Versao_Atual = 0` |
| Rejeições | Registos que não cumprem uma regra (R03, R04) não carregam e ficam na tabela `dqp_<origem>` com a regra (`DQP_Regra`) e o motivo (`DQP`), uma vez por registo e regra |
| Acesso à Staging | O script de carga corre sobre o Data Mart e lê a Staging por sinónimos (`syn_stg_*`, `syn_dqp_*`), criados no início de cada pacote `Carregar_*` com o nome da base em `StagingAreaDBName` |

## 2. `Dim_Cliente` ← `stg_customers`, `stg_customer_duplicate_groups`, `Dim_Zona`, `stg_employees`

| Atributo destino (tipo) | Origem | Transformação / limpeza | SCD |
|---|---|---|---|
| BK_Cliente `numeric(10,0)` | `customers.number` | `COALESCE(survivor_customer_number, number)`, juntando `stg_customers` a `stg_customer_duplicate_groups` por `source_customer_number` com `review_status = 'ACTIVE'`. Só os sobreviventes originam linhas da dimensão | |
| Nome `nvarchar(55)` | `customers.name` | `limpa`; vazio → rejeitar (identificação) | 1 |
| NIF `varchar(20)` | `customers.taxpayer_number` | Remover espaços e separadores; vazio ou só zeros → `N/D` (R02). Não entra na deteção de duplicados se `N/D` | 1 |
| Contacto `nvarchar(30)` | `customers.contact` | `limpa` | 1 |
| Email `varchar(45)` | `customers.email` | `limpa`; `NULL` se vazio ou com formato inválido (R02) | 1 |
| Telefone `varchar(60)` | `customers.phone` | `limpa` | 1 |
| Telemovel `varchar(45)` | `customers.mobile` | `limpa` | 1 |
| Morada `nvarchar(55)` | `customers.address` | `limpa` | 1 |
| Codigo_Postal `varchar(45)` | `customers.zip_code` | `limpa` | 1 |
| Cidade `nvarchar(43)` | `customers.clity` (grafia da origem) | `limpa`; vazio → `Desconhecida` (cliente 21, em Espanha, com 2 faturas). A zona do cliente define a hierarquia geográfica e o país e é critério de várias análises, por isso a sua falta rejeita o cliente; a cidade só rotula, e a falta fica visível como «Desconhecida». Rejeitar o cliente 21 por causa da cidade perderia 2 faturas (3 821,48, 7,7 % do valor) | **2** |
| SK_Zona `int` (FK de `Dim_Zona`) | `customers.zone` → `Dim_Zona.BK_Zona` | `NULL` ou sem correspondência em `Dim_Zona` → **cliente rejeitado** (R03); a zona nunca se infere. O nome da zona e o país estão em `Dim_Zona`, partilhada com os fornecedores (decisão D1) | **2** |
| Tipo_Cliente `nvarchar(20)` | `customers.type` | `limpa` | **2** |
| Segmento `nvarchar(25)` | `customers.segment` | `limpa` | **2** |
| Vendedor_Atribuido `nvarchar(30)` | `employees.name` via `customers.seller` | `seller = 0` → `NULL` (4 clientes). A comparação SCD2 usa o **número** do vendedor, não o nome | **2** |
| Dias_Pagamento `smallint` | `customers.days_pay_invoices` | Cópia | 1 |
| *(excluído)* | `customers.BBAN` | Dado financeiro desnecessário (minimização de dados) | |

Clientes e fornecedores sem zona (R03): não carregam na dimensão e ficam em `dqp_customers` e `dqp_suplliers`. Como uma fatura que aponta para um cliente rejeitado também é rejeitada (R08), isto não perde vendas na amostra: os clientes 2 e 20 não têm faturas. O mesmo vale para os produtos sem designação, família ou categoria (R04: `Z001` e `CORSR`, sem linhas de fatura).

Clientes duplicados (R01): os pares 10/18, 8/22 e 5/26 são consolidados num único cliente (sobreviventes 18, 8 e 5). `Dim_Cliente` tem uma linha por cliente real, com a chave de negócio do sobrevivente, e os clientes absorvidos não geram linhas próprias. Cada atributo usa o valor do sobrevivente se for válido; se for ausente ou inválido usa o valor válido do membro absorvido (por exemplo o email `coro@sapo.pt` do cliente 26 no grupo 5/26). Quando os dois valores são válidos e diferentes (NIF, nome e morada nos grupos 5/26 e 8/22), prevalece o do sobrevivente e a divergência fica em `review_note`. O mapa é persistente: uma decisão `ACTIVE` não é recalculada quando os atributos mudam e só se desfaz por revisão (`DISMISSED`).

## 3. `Dim_Produto` ← `stg_products`, `stg_families`, `stg_categories`

| Atributo destino (tipo) | Origem | Transformação / limpeza | SCD |
|---|---|---|---|
| BK_Produto `char(18)` | `products.reference` | `RTRIM`; o tipo `char(18)` repõe o espaço à direita, por isso coincide com `invoices_lines.product` | |
| Designacao `nvarchar(60)` | `products.designation` (`char(60)`) | `limpa`; vazio → **produto rejeitado** (R04; 2 produtos, sem vendas) | 1 |
| BK_Familia `varchar(18)` | `products.family` | Cópia; `NULL` → produto rejeitado (R04) | |
| Familia `nvarchar(60)` | `families.name` | Sem família → **produto rejeitado** (R04). Se a família não veio na Staging (não mudou), usa-se a da versão corrente do produto no Data Mart | **2** |
| Classificacao_Familia `nvarchar(20)` | `families.classification` | `limpa`; vazio → `NULL` (a classificação em branco aparece em 21 dos 65 produtos carregados) | **2** |
| BK_Categoria `int` | `products.category` | Cópia; `NULL` → produto rejeitado (R04) | |
| Categoria `nvarchar(35)` | `categories.Category` | Sem categoria → **produto rejeitado** (R04). Mesmo recurso à versão corrente se a categoria não veio | **2** |
| Classificacao_Produto `nvarchar(20)` | `products.classification` | `limpa`; vazio → `NULL` (todos os produtos carregados têm valor) | **2** |
| Taxa_IVA `decimal(5,2)` | `products.vat_rate` (`numeric(2,0)`) | Cópia; `NULL` permitido (na amostra, os 2 produtos sem taxa são os rejeitados por R04) | **2** |

Uma família ou categoria que mude de nome (tipo 2) abre uma versão nova em todos os produtos dela, mesmo os que não vieram na Staging: o script usa a versão corrente do produto no Data Mart com os dados novos da família ou categoria. Os produtos sem datas vêm sempre da origem; a comparação atributo a atributo evita criar versões sem mudança. Limitação: um produto novo cuja família não mudou, e sem outro produto da mesma família já no Data Mart, ficaria rejeitado por falta do nome da família (na carga inicial vêm todas as famílias).
| *(excluídos)* | `stock`, `minimum_stock`, `current_sell_price`, `last_cost_price` | Semi-aditivos ou variáveis; o preço real está no facto | |

## 4. `Dim_Fornecedor` ← `stg_suplliers`, `Dim_Zona`

| Atributo destino (tipo) | Origem | Transformação / limpeza | SCD |
|---|---|---|---|
| BK_Fornecedor `numeric(10,0)` | `suplliers.number` | Cópia | |
| Nome `nvarchar(55)` | `suplliers.name` | `limpa` | 1 |
| NIF `varchar(20)` | `suplliers.taxpayer_number` | Sem espaços; vazio ou só zeros → `N/D` | 1 |
| Tipo_Fornecedor `nvarchar(20)` | `suplliers.type` | `limpa` | **2** |
| Nacionalidade `nvarchar(20)` | `suplliers.nationality` | `limpa`; vazio → `NULL` | 1 |
| Cidade `nvarchar(43)` | `suplliers.city` | `limpa`; vazio → `Desconhecida` | **2** |
| SK_Zona `int` (FK de `Dim_Zona`) | `suplliers.zone` → `Dim_Zona.BK_Zona` | `NULL` ou sem correspondência → **fornecedor rejeitado** (R03; fornecedores 3 e 13, sem produtos nem vendas), em `dqp_suplliers`. Mesma `Dim_Zona` do cliente (D1) | **2** |
| Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email, Telefone, Telemovel | `address`, `zip_code`, `contact`, `contact_position`, `email`, `phone`, `mobile` | `limpa`; vazio → `NULL` (também o email com formato inválido) | 1 |
| Dias_Pagamento `smallint` | `suplliers.days_pay_invoices` | Cópia | 1 |

Membro técnico **SK −1 "Sem fornecedor"** para os 12 produtos com `products.supplyer` nulo.

## 5. `Dim_Funcionario` ← `stg_employees`

| Atributo destino (tipo) | Origem | Transformação / limpeza | SCD |
|---|---|---|---|
| BK_Funcionario `numeric(6,0)` | `employees.number` | Cópia | |
| Codigo `varchar(20)` | `employees.code` | `limpa` | 1 |
| Nome `nvarchar(30)` | `employees.name` | `limpa` | 1 |
| Email `varchar(100)` | `employees.email` | `limpa`; vazio ou com formato inválido → `NULL` (R02: dois `@` nos funcionários 2 e 5); o original fica na Staging | 1 |
| Grupo `nvarchar(20)` | `employees.[group]` | `limpa` (nome reservado: escrever entre parênteses retos) | **2** |
| Departamento `nvarchar(20)` | `employees.departament` (grafia da origem) | `limpa` | **2** |
| BK_Chefe `numeric(6,0)` | `employees.chief` | `NULL` para a direção (2 funcionários) | **2** |
| Nome_Chefe `nvarchar(30)` | `employees.name` via `chief` | `NULL` se não há chefe. A comparação SCD2 usa o **número** do chefe; se o chefe mudar de nome, o nome é atualizado em todas as versões dos subordinados (auto-junção pela BK do chefe) | **2** (por `BK_Chefe`) |

## 6. `Dim_Data`, `Dim_Moeda`, `Fact_Taxa_Cambio`

Não vêm da Staging das tabelas de negócio.
- `Dim_Data`: `Carregar_Dim_Data` gera o calendário de 2020 a 2035 (5 844 dias, mais o membro `−1`) com `GerarDimData.sql`, só se a dimensão estiver vazia.
- `Dim_Moeda`: EUR e GBP (tipo 1), carregadas por `Carregar_Dim_Data`. `invoices.currency = 'EURO'` → `EUR`; qualquer outro valor sem correspondência é rejeitado.
- `Fact_Taxa_Cambio` (`SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`, `Taxa_Cambio`): `Carregar_Fact_Taxa_Cambio` insere, para cada dia e par de moedas da tabela de apoio `stg_taxa_cambio_lookup`, a linha que ainda não existe. EUR→EUR = 1; as taxas GBP/EUR são ilustrativas (ver [taxas_cambio.md](../docs/taxas_cambio.md)).

## 7. `Fact_Vendas` ← `stg_invoices` + `stg_invoices_lines`

| Atributo destino (tipo) | Origem | Transformação / limpeza |
|---|---|---|
| SK_Data_Fatura `int` | `invoices.invoice_date` | `yyyymmdd`; data fora de `Dim_Data` → rejeitar. É a 1.ª coluna da chave primária composta |
| SK_Data_Pagamento `int` | `invoices.payment_date` | `yyyymmdd`; `NULL` → `−1`. Na amostra a data está sempre preenchida |
| SK_Cliente `int` | `invoices.customer` | Cliente → sobrevivente (`COALESCE(survivor_customer_number, customer)` em `stg_customer_duplicate_groups`, estado `ACTIVE`) e *Lookup* da versão corrente (`Versao_Atual = 1`) em `Dim_Cliente` por `BK_Cliente` |
| SK_Produto `int` | `invoices_lines.product` | Idem, em `Dim_Produto` |
| SK_Fornecedor `int` | `products.supplyer` do produto da linha | Idem, em `Dim_Fornecedor`; `NULL` → `−1` |
| SK_Funcionario `int` | `invoices.employee` | Idem, em `Dim_Funcionario` |
| SK_Moeda `smallint` | `invoices.currency` | `EURO` → `EUR` → `Dim_Moeda` |
| Numero_Fatura `char(25)` | `invoices.invoice_stamp_id` | Cópia |
| BK_Linha_Fatura `char(25)` | `invoices_lines.invoice_line_stamp_id` | Cópia; chave natural da linha (índice único) e do *upsert* |
| Quantidade `decimal(14,4)` | `invoices_lines.quantity` | Cópia, sem alterar o sinal |
| Preco_Unitario `decimal(19,6)` | `invoices_lines.unit_price` | Cópia |
| Valor_Liquido `decimal(19,6)` | `invoices_lines.line_total` | Cópia; R06 (`≠ quantidade × preço`) rejeita a fatura |
| Valor_IVA `decimal(19,6)` | `invoices_lines.line_vat` | Cópia; `NULL` (permitido na origem, 0 casos) → rejeitar, por ser medida |
| Frete_Alocado `decimal(19,6)` | `invoices.shipping_cost` | `ROUND(shipping_cost × line_total / Σ line_total, 6)`; resíduo na última linha por `invoice_line_stamp_id`; se `Σ line_total = 0`, divisão igual pelas linhas. Controlo: `Σ = shipping_cost` por fatura |
| Valor_Total `decimal(19,6)` | cálculo | `Valor_Liquido + Valor_IVA + Frete_Alocado` |
| Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR | cálculo | `ROUND(valor × taxa, 6)`, com a taxa da moeda da fatura para EUR no dia da fatura em `Fact_Taxa_Cambio`; sem taxa → rejeitar. O facto não guarda a taxa |
| Valor_Total_EUR `decimal(19,6)` | cálculo | `Valor_Liquido_EUR + Valor_IVA_EUR + Frete_Alocado_EUR` |
| Data_Criacao_Origem | `invoices_lines.create_*` | `datetime2(0)` |
| Data_Atualizacao_Origem | `invoices_lines.last_update_*` e `invoices.last_update_*` | **O máximo dos dois**: uma alteração ao frete no cabeçalho muda a alocação de todas as linhas sem tocar nas linhas |

Limitação conhecida: `Dim_Fornecedor` não faz parte da hierarquia SCD de `Dim_Produto`. O fornecedor da linha é o que `products.supplyer` tem na altura da carga e não se historiciza se o produto mudar de fornecedor.

A tabela de factos não tem estratégia SCD: as suas linhas apontam para a versão corrente de cada dimensão e só se atualizam quando a linha de origem muda. `Dim_Data`, `Fact_Taxa_Cambio` e os membros `−1` são imutáveis (sem SCD) e `Dim_Moeda` e `Dim_Zona` só têm correções (tipo 1).

## 8. Algoritmo de carga das dimensões (por execução)

1. `Carregar_Dim_Zona` (Patrick) carrega primeiro a `Dim_Zona`, de que dependem as dimensões Cliente e Fornecedor.
2. Cada `Carregar_Dim_<X>` cria os sinónimos da Staging e corre o script `Carga<X>.sql` sobre o Data Mart. A Staging só traz o que mudou; na 1.ª execução vem tudo.
3. O script limpa os atributos (`limpa`, R02), aplica as regras de rejeição (R03 e R04, com registo em `dqp_<origem>`) e procura a versão corrente por BK (`Versao_Atual = 1`, com índice não agrupado na BK):
   - **não existe** → inserir versão com `Data_Inicio = 1900-01-01`;
   - **atributos de tipo 1 diferentes** → atualizar **todas** as versões desse BK (sem nova versão);
   - **atributos de tipo 2 diferentes** → fechar a versão corrente (`Data_Fim`, `Versao_Atual = 0`) e inserir a nova versão com os atributos de tipo 1 atuais;
   - **nada diferente** → nada a fazer (repetir a carga não altera nada).
4. Em `Dim_Cliente`, partir só dos sobreviventes do mapa `stg_customer_duplicate_groups` e consolidar os atributos do grupo.
5. As dimensões carregam **antes** dos factos. Os factos ligam à versão corrente de cada dimensão e não são re-apontados quando a dimensão muda de versão.

Testes: [scd_funcionario_fornecedor.sql](../ssis/tests/scd_funcionario_fornecedor.sql) (15 testes) e [scd_produto.sql](../ssis/tests/scd_produto.sql) (8 testes), com os resultados em [resultados_scd.md](../docs/resultados_scd.md).

## 9. Colunas que a Staging fornece (verificação cruzada)

A Staging tem 20 tabelas: 12 `stg_<origem>`, 6 tabelas de rejeição `dqp_<origem>` e 2 de apoio (`stg_load_control` e `stg_customer_duplicate_groups`). O quadro mostra onde está cada necessidade deste mapeamento.

| Necessidade do Data Mart | Onde |
|---|---|
| Todas as colunas de negócio das 9 tabelas acima, com o tipo da origem (incluindo `BBAN`, que **não** sobe para o Data Mart) | `stg_customers`, `stg_products`, `stg_families`, `stg_categories`, `stg_suplliers`, `stg_zones`, `stg_employees`, `stg_invoices`, `stg_invoices_lines` |
| Colunas técnicas (`load_id`, `validation_status`, `raw_row_hash`) | **Não existem** nas tabelas `stg_<origem>`: são cópia 1:1 da origem. A deteção de alterações faz-se no Data Mart, atributo a atributo (secção 1) |
| Frete alocado e totais de controlo da fatura | Calculados por `Carregar_Fact_Vendas` (Patrick); não são colunas da Staging |
| Mapa origem → sobrevivente dos clientes duplicados | `stg_customer_duplicate_groups` (`source_customer_number`, `survivor_customer_number`, `review_status`) |
| Registos rejeitados, com a regra e a descrição do problema | tabelas `dqp_<origem>` (padrão DQP das aulas). R06, R07 e R11 rejeitam a fatura inteira |
| Marca para a carga incremental | `stg_load_control`: `extraction_started_at` da última execução `SUCCEEDED` é o limite da extração seguinte. Produtos (os que não têm datas), categorias e zonas vêm sempre; os restantes só se mudaram. As dimensões comparam atributo a atributo, por isso receber um registo repetido não cria versões |

Só entram em `Fact_Vendas` faturas sem R06, R07 e R11 (7 das 37 faturas ficam de fora: 4 989,88 de 49 341,33, ou 10,1 % do valor).
