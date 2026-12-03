# 02. Modelo Dimensional, Dicionário de Dados e Estratégias SCD

> Responsável: Leonor (A) · Fases 1 e 2 · Metodologia de Kimball (4 passos)

## 1. Os 4 passos de Kimball

| Passo | Decisão |
|---|---|
| 1. Processo de negócio | **Vendas a clientes (faturação)** da More Rhythm, SA |
| 2. Granularidade | **Uma linha de fatura** (um produto numa fatura). É o nível mais elementar disponível (`invoices_lines`), como o enunciado exige |
| 3. Dimensões | Data (2 papéis), Cliente, Produto, Fornecedor, Funcionário, Moeda |
| 4. Factos | Quantidade, valor líquido, IVA, frete alocado e valor total (originais e em EUR) |

Esquema: estrela, com a tabela de factos de vendas (`Fact_Vendas`) e uma tabela de factos de conversão de moeda (`Fact_Taxa_Cambio`, que a aula de modelação chama *currency conversion fact table*). A decisão D1 do grupo (apontamento do docente sobre hierarquias por chave estrangeira) separa apenas a **zona** numa dimensão própria, `Dim_Zona`, partilhada por clientes e fornecedores e ligada a cada uma por chave estrangeira (um *snowflake* de um só nível, que também resolve «zona do cliente» contra «zona do fornecedor»). As restantes hierarquias (cidade, categoria, família) ficam desnormalizadas na dimensão, como a aula recomenda.

### Porquê esta granularidade

1. É o nível mais baixo onde existe produto, quantidade e valor. Dá flexibilidade total: qualquer agregação é feita por *roll up*; o contrário é impossível.
2. Duas análises (2 e 6) cruzam frete ou vendas com família/produto, o que só existe ao nível da linha.
3. A granularidade ao nível da fatura perderia o produto, e as análises 1, 2, 5 a 10 deixariam de ser possíveis.

### Frete (custo de expedição)

O `shipping_cost` está na fatura, não na linha (em 35 das 37 faturas da amostra equivale a 2,5% do total de produtos, e esse mesmo valor é o que entra em `total_for_vat` e `final_total`; nas 2 faturas restantes o `shipping_cost` do cabeçalho excede-o em 2,50 e 5,00, o que a regra R11 rejeita). Para o ter ao nível da granularidade escolhida:

- Alocação proporcional ao valor líquido da linha: `frete_linha = shipping_cost × line_total / Σ line_total da fatura`
- A última linha de cada fatura absorve o resto do arredondamento, para que `Σ frete_linha = shipping_cost`.
- Alternativas rejeitadas: (a) repetir o frete em todas as linhas, que duplicaria o valor ao somar; (b) uma tabela de factos ao nível da fatura, que impediria a análise 2 por família; (c) alocar por quantidade, que penaliza artigos baratos.
- Controlo: `SUM(frete_alocado)` por fatura tem de ser igual a `invoices.shipping_cost`. Este teste entra no ETL.
- Se a soma dos valores das linhas de uma fatura for zero, o frete divide-se em partes iguais. Os cálculos usam 6 casas decimais e só depois da conversão para euros se arredonda aos cêntimos.
- A alocação é feita na query de origem do facto, no pacote de carga (decisão partilhada com o Patrick).

### Moeda (Euro como moeda de uniformização)

- Os valores guardam-se em moeda original e em EUR (`*_EUR`). Uma só coluna em EUR bastaria para as análises, mas a original preserva a rastreabilidade. O facto de vendas não guarda a taxa aplicada.
- A taxa é a do dia da fatura e está em `Fact_Taxa_Cambio`: uma linha por dia e por par de moedas (origem e destino), em todas as combinações e nos dois sentidos; EUR para EUR é 1. Chaves: `SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`; medida: `Taxa_Cambio`.
- Na amostra só existe `EURO`. A estrutura já suporta a sucursal do Reino Unido (GBP) sem alterações; as cotações GBP serão ilustrativas e documentadas, porque a origem só tem euros.

## 2. Diagrama

Ver [diagrama_modelo_dimensional.svg](diagrama_modelo_dimensional.svg).

```mermaid
erDiagram
    Dim_Data ||--o{ Fact_Vendas : "SK_Data_Fatura"
    Dim_Data ||--o{ Fact_Vendas : "SK_Data_Pagamento"
    Dim_Cliente ||--o{ Fact_Vendas : "SK_Cliente"
    Dim_Produto ||--o{ Fact_Vendas : "SK_Produto"
    Dim_Fornecedor ||--o{ Fact_Vendas : "SK_Fornecedor"
    Dim_Zona ||--o{ Dim_Cliente : "SK_Zona"
    Dim_Zona ||--o{ Dim_Fornecedor : "SK_Zona"
    Dim_Funcionario ||--o{ Fact_Vendas : "SK_Funcionario"
    Dim_Moeda ||--o{ Fact_Vendas : "SK_Moeda"
    Dim_Moeda ||--o{ Fact_Taxa_Cambio : "SK_Moeda_Origem"
    Dim_Moeda ||--o{ Fact_Taxa_Cambio : "SK_Moeda_Destino"
    Dim_Data ||--o{ Fact_Taxa_Cambio : "SK_Data"
```

## 3. Dicionário de dados

Convenções: não há *hashes*. A deteção de alterações nas dimensões é feita pelo componente Slowly Changing Dimension do SSIS (atributos *changing* = tipo 1, *historical* = tipo 2) e, no facto, pelos Lookups «já existe?» e «igual?» da carga; `SK_` = chave substituta (surrogate key, `int IDENTITY`); `BK_` = chave de negócio vinda da origem. Cada dimensão tem um membro "Desconhecido" com SK = −1. PK = chave primária, FK = chave estrangeira, N = nulável. Os tipos são de SQL Server.

### 3.1 `Fact_Vendas`

Granularidade: uma linha de fatura. **Chave primária composta**, o conjunto das chaves das dimensões: `(SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura)`, com a data em primeiro lugar (otimização por data). Não há chave substituta própria; a fatura é dimensão degenerada. A unicidade desta chave na origem foi verificada: as 93 linhas da amostra dão 93 pares fatura + produto. Se a origem passar a ter um produto repetido na mesma fatura, acrescenta-se `Numero_Linha` à chave. Chave natural para a carga incremental: `BK_Linha_Fatura` (única).

| Coluna | Tipo | PK/FK | Nulável | Descrição | Origem |
|---|---|---|---|---|---|
| SK_Data_Fatura | int | PK, FK → Dim_Data | N | Data da fatura (papel principal; 1.ª coluna da chave) | `invoices.invoice_date` |
| SK_Cliente | int | PK, FK → Dim_Cliente | N | Versão do cliente (sobrevivente, se houver duplicado) à data da venda | `invoices.customer` e mapa de duplicados |
| SK_Produto | int | PK, FK → Dim_Produto | N | Versão do produto à data da venda | `invoices_lines.product` |
| SK_Fornecedor | int | PK, FK → Dim_Fornecedor | N | Fornecedor do produto vendido; **−1 ("Sem fornecedor")** quando `products.supplyer` é nulo (12 produtos na amostra) | `products.supplyer` |
| SK_Funcionario | int | PK, FK → Dim_Funcionario | N | Funcionário que emitiu a fatura | `invoices.employee` |
| SK_Moeda | smallint | PK, FK → Dim_Moeda | N | Moeda original da fatura | `invoices.currency` |
| Numero_Fatura | char(25) | PK, dim. degenerada | N | Identificador da fatura | `invoices.invoice_stamp_id` |
| SK_Data_Pagamento | int | FK → Dim_Data | N | Data de pagamento (papel secundário). Na origem `payment_date` é sempre preenchida (03/02 a 31/12/2025, nunca anterior à fatura) | `invoices.payment_date` |
| BK_Linha_Fatura | char(25) | UK | N | Identificador da linha (lineage e carga incremental) | `invoices_lines.invoice_line_stamp_id` |
| Quantidade | decimal(14,4) | | N | Unidades vendidas (negativa em devoluções) | `invoices_lines.quantity` |
| Preco_Unitario | decimal(19,6) | | N | Preço unitário, moeda original (não aditivo) | `invoices_lines.unit_price` |
| Valor_Liquido | decimal(19,6) | | N | Venda sem IVA e sem frete, moeda original | `invoices_lines.line_total` |
| Valor_IVA | decimal(19,6) | | N | IVA da linha, moeda original | `invoices_lines.line_vat` |
| Frete_Alocado | decimal(19,6) | | N | Frete repartido pela linha, moeda original | calculado (ver «Custo de expedição») |
| Valor_Total | decimal(19,6) | | N | `Valor_Liquido + Valor_IVA + Frete_Alocado`; a soma por fatura reconcilia com `invoices.final_total` | calculado |
| Valor_Liquido_EUR | decimal(19,6) | | N | `Valor_Liquido` × taxa do dia (`Fact_Taxa_Cambio`) | calculado |
| Valor_IVA_EUR | decimal(19,6) | | N | `Valor_IVA` × taxa do dia | calculado |
| Frete_Alocado_EUR | decimal(19,6) | | N | `Frete_Alocado` × taxa do dia | calculado |
| Valor_Total_EUR | decimal(19,6) | | N | `Valor_Liquido_EUR + Valor_IVA_EUR + Frete_Alocado_EUR` | calculado |
| Data_Criacao_Origem | datetime2(0) | | N | `create_date + create_time` da linha | `invoices_lines.create_*` |
| Data_Atualizacao_Origem | datetime2(0) | | N | `last_update_date + last_update_time` (incremental) | `invoices_lines.last_update_*` |

`SK_Data_Pagamento` usa SK −1 ("sem data") quando a fatura ainda não foi paga.

Restrições físicas (ver [04_ddl_data_mart.sql](04_ddl_data_mart.sql)): `CK_Fact_Fatura_Dia` (`SK_Data_Fatura <> −1`, a data da fatura é obrigatória). As chaves estrangeiras criam-se **depois** da carga e apagam-se antes (`CreateFKs.sql` / `DropFKs.sql`), como no laboratório. Há um índice de coluna única por chave estrangeira (a data da fatura já é coberta pela chave primária, que a tem em primeiro lugar) e um índice único em `BK_Linha_Fatura`. Uma linha sem taxa de câmbio no dia da fatura é rejeitada na carga (Lookup a `Fact_Taxa_Cambio`).

### 3.2 `Dim_Data` (papéis: Data da Fatura, Data de Pagamento)

Carregada uma só vez (por exemplo 2020 a 2035). Sem SCD (valores imutáveis).

| Coluna | Tipo | PK/FK | Nulável | Descrição / exemplo |
|---|---|---|---|---|
| SK_Data | int | PK | N | `yyyymmdd`, ex.: 20250207 |
| Data | date | UK | N | 2025-02-07 |
| Dia_Mes | tinyint | | N | 7 |
| Dia_Ano | smallint | | N | 38 |
| Dia_Semana | tinyint | | N | 1 = segunda … 7 = domingo (ISO) |
| Nome_Dia_Semana | varchar(15) | | N | Sexta-feira |
| Fim_Semana | bit | | N | 1 se sábado/domingo (análise 10) |
| Ultimo_Dia_Mes | bit | | N | 1 se último dia do mês (análise 5) |
| Semana_Ano | tinyint | | N | Semana ISO 1 a 53 (análise 6) |
| Ano_Semana_ISO | smallint | | N | Ano ISO da semana (difere de `Ano` no início/fim do ano) |
| Mes | tinyint | | N | 2 |
| Nome_Mes | varchar(15) | | N | Fevereiro |
| Ano_Mes | int | | N | 202502 (ordenação) |
| Trimestre | tinyint | | N | 1 a 4 |
| Quadrimestre | tinyint | | N | 1 a 3 (análise 7) |
| Semestre | tinyint | | N | 1 a 2 (análise 1) |
| Estacao_Ano | varchar(10) | | N | Primavera/Verão/Outono/Inverno (análise 8) |
| Ano | smallint | | N | 2025 |
| Feriado_Nacional | bit | | N | 1 se feriado em Portugal |
| Nome_Feriado | varchar(60) | | **S** | Preenchido só nos feriados |

Estações (hemisfério Norte, datas fixas em todos os anos): Primavera 20/03 a 20/06 · Verão 21/06 a 22/09 · Outono 23/09 a 20/12 · Inverno 21/12 a 19/03. Os equinócios e solstícios reais variam um dia entre anos (ver «Limitações»).

Membro especial: SK = −1 ("Sem data"), usado em `SK_Data_Pagamento` quando não há pagamento.

### 3.3 `Dim_Cliente`

Origem: `customers` + `zones` + `stg_customer_duplicate_groups`. Uma linha por cliente real: os duplicados (pares 10/18, 8/22 e 5/26) são consolidados no sobrevivente, e a chave de negócio é a do sobrevivente (ver a secção «Clientes duplicados»).

| Coluna | Tipo | PK/FK | Nulável | Descrição | SCD |
|---|---|---|---|---|---|
| SK_Cliente | int IDENTITY | PK | N | Chave substituta | |
| BK_Cliente | numeric(10,0) | | N | `COALESCE(survivor_customer_number, number)` | |
| Nome | nvarchar(55) | | N | Nome | 1 |
| NIF | varchar(20) | | N | `taxpayer_number` (um dos atributos usados na deteção de duplicados). Vazio ou só zeros → `N/D` (4 clientes na amostra: um em branco, `0`, `00` e `000000000`) | 1 |
| Contacto | nvarchar(30) | | **S** | Pessoa de contacto | 1 |
| Email | varchar(45) | | **S** | Email; vazio ou com formato inválido (por exemplo `coro.sapo.pt`) → `NULL` (R02); o valor original fica na Staging | 1 |
| Telefone | varchar(60) | | **S** | `phone` | 1 |
| Telemovel | varchar(45) | | **S** | `mobile` | 1 |
| Morada | nvarchar(55) | | **S** | Morada | 1 |
| Codigo_Postal | varchar(45) | | **S** | Código postal | 1 |
| Cidade | nvarchar(43) | | N | Cidade (`customers.clity`) | **2** |
| SK_Zona | int | FK → Dim_Zona | N | Zona do cliente (Norte, Centro, Sul, Ilhas, Espanha) e, através dela, o país. `customers.zone` é nulável na origem (2 clientes na amostra): sem zona → o cliente é rejeitado (R03) e não carrega; a zona nunca se infere | **2** |
| Tipo_Cliente | nvarchar(20) | | N | Cliente Final, Revendedor, Funcionário, Interno | **2** |
| Segmento | nvarchar(25) | | N | Alto, Médio, Baixo | **2** |
| Vendedor_Atribuido | nvarchar(30) | | **S** | Nome do funcionário em `customers.seller`; `seller = 0` (4 clientes) significa "sem vendedor" e fica NULL | **2** |
| Dias_Pagamento | smallint | | **S** | Prazo de pagamento | 1 |
| Data_Inicio | date | | N | Início de validade da versão | |
| Data_Fim | date | | **S** | Fim de validade; **NULL na versão corrente** (convenção do laboratório) | |
| Versao_Atual | bit | | N | 1 se for a versão corrente | |
| Data_Criacao_Origem / Data_Atualizacao_Origem | datetime2(0) | | N | Rastreabilidade | |

> Foi excluído o IBAN/`BBAN` (dado pessoal/financeiro desnecessário para análise, segundo a política de minimização de dados).

Hierarquias:
- Geográfica: País > Zona > Cidade > Cliente
- Por tipo: Tipo de cliente > Cliente (análise 7: *roll up* até ao tipo)
- Por segmento: Segmento > Cliente

### 3.4 `Dim_Produto`

Origem: `products` + `families` + `categories`.

| Coluna | Tipo | PK/FK | Nulável | Descrição | SCD |
|---|---|---|---|---|---|
| SK_Produto | int IDENTITY | PK | N | Chave substituta | |
| BK_Produto | char(18) | | N | `products.reference` | |
| Designacao | nvarchar(60) | | N | Nome do produto | 1 |
| BK_Familia | varchar(18) | | N | `families.reference` | |
| Familia | nvarchar(60) | | N | Nome da família (Amplificadores, Teclados, …) | **2** |
| Classificacao_Familia | nvarchar(20) | | **S** | `families.classification` (Instrumentos, Acessórios, …); vazio nalgumas famílias | **2** |
| BK_Categoria | int | | N | `categories.Code` | |
| Categoria | nvarchar(35) | | N | Ar, Cordas, Membranas, … | **2** |
| Classificacao_Produto | nvarchar(20) | | **S** | `products.classification` | **2** |
| Taxa_IVA | decimal(5,2) | | **S** | `vat_rate` em vigor | **2** |
| Data_Inicio / Data_Fim / Versao_Atual | date / date / bit | | N | Controlo SCD2 | |
| Data_Criacao_Origem / Data_Atualizacao_Origem | datetime2(0) | | N | Rastreabilidade | |

Excluídos: `stock`, `minimum_stock` (semi-aditivos, pertencem a um modelo de stocks); `current_sell_price` e `last_cost_price` (variam muito, o preço de venda real está no facto).

Hierarquias: (duas independentes, porque família e categoria são atributos paralelos do produto):
- Por família: Classificação > Família > Produto (análises 2, 6, 8, 10)
- Por categoria: Categoria > Produto (análises 1, 5, 9)

### 3.4b `Dim_Zona`

Origem: `zones`. Partilhada por `Dim_Cliente` e `Dim_Fornecedor` (decisão D1). Sem SCD de tipo 2: o nome só se corrige (tipo 1). A mudança de zona de um cliente ou fornecedor é que gera versão (`SK_Zona` é atributo de tipo 2 nas duas dimensões).

| Coluna | Tipo | PK/FK | Nulável | Descrição |
|---|---|---|---|---|
| SK_Zona | int IDENTITY | PK | N | Chave substituta (−1 = zona desconhecida) |
| BK_Zona | numeric(5,0) | UK | N | `zones.code` |
| Zona | nvarchar(50) | | N | Norte, Centro, Sul, Ilhas, Espanha (`zones.zone`) |
| Pais | nvarchar(30) | | N | Portugal / Espanha (derivado da zona) |

### 3.5 `Dim_Fornecedor`

Origem: `suplliers` + `zones`. O fornecedor associa-se à linha via produto (`products.supplyer`).

| Coluna | Tipo | PK/FK | Nulável | Descrição | SCD |
|---|---|---|---|---|---|
| SK_Fornecedor | int IDENTITY | PK | N | Chave substituta | |
| BK_Fornecedor | numeric(10,0) | | N | `suplliers.number` | |
| Nome | nvarchar(55) | | N | Nome | 1 |
| NIF | varchar(20) | | N | `taxpayer_number` | 1 |
| Tipo_Fornecedor | nvarchar(20) | | N | Material / Serviços | **2** |
| Nacionalidade | nvarchar(20) | | **S** | Vazia nalguns registos | 1 |
| Cidade | nvarchar(43) | | N | Cidade | **2** |
| SK_Zona | int | FK → Dim_Zona | N | Zona do fornecedor (análise 10), a mesma dimensão que a do cliente. Sem zona → o fornecedor é rejeitado (R03), como o cliente | **2** |
| Morada / Codigo_Postal | nvarchar(55) / varchar(45) | | **S** | Endereço | 1 |
| Contacto / Cargo_Contacto | nvarchar(30) / nvarchar(15) | | **S** | Pessoa de contacto e cargo | 1 |
| Email / Telefone / Telemovel | varchar | | **S** | Contactos | 1 |
| Dias_Pagamento | smallint | | **S** | Prazo de pagamento | 1 |
| Data_Inicio / Data_Fim / Versao_Atual | date / date / bit | | N | Controlo SCD2 | |

Hierarquia geográfica: Zona > Cidade > Fornecedor. A zona é nulável na origem (fornecedores 3 e 13, sem produtos nem vendas): como a análise 10 depende da zona do fornecedor, aplica-se a mesma regra dos clientes e o fornecedor não carrega (R03).

### 3.6 `Dim_Funcionario`

Origem: `employees`.

| Coluna | Tipo | PK/FK | Nulável | Descrição | SCD |
|---|---|---|---|---|---|
| SK_Funcionario | int IDENTITY | PK | N | Chave substituta | |
| BK_Funcionario | numeric(6,0) | | N | `employees.number` | |
| Codigo | varchar(20) | | N | `code` (login) | 1 |
| Nome | nvarchar(30) | | N | Nome | 1 |
| Email | varchar(100) | | **S** | Email; vazio ou com formato inválido (por exemplo dois `@`, nos funcionários 2 e 5) → `NULL` (R02), como nos clientes e fornecedores; o valor original fica na Staging | 1 |
| Grupo | nvarchar(20) | | N | Vendedor, Administrativo, Administrador | **2** |
| Departamento | nvarchar(20) | | N | Armazenagem, Administrativo, Direcção | **2** |
| BK_Chefe | numeric(6,0) | | **S** | Número do chefe (vazio para a direção) | **2** |
| Nome_Chefe | nvarchar(30) | | **S** | Nome do chefe; o SCD2 é acionado pelo `BK_Chefe`, e um novo nome do mesmo chefe atualiza todas as versões | **2** (por BK) |
| Data_Inicio / Data_Fim / Versao_Atual | date / date / bit | | N | Controlo SCD2 | |

Hierarquias: Departamento > Grupo > Funcionário, e Chefe > Funcionário (hierarquia irregular, pai-filho, achatada em 2 níveis).

### 3.7 `Dim_Moeda` e `Fact_Taxa_Cambio`

| Coluna | Tipo | PK/FK | Nulável | Descrição |
|---|---|---|---|---|
| **Dim_Moeda** | | | | |
| SK_Moeda | smallint | PK | N | Chave substituta |
| Codigo_ISO | char(3) | UK | N | EUR, GBP |
| Nome | nvarchar(30) | | N | Euro, Libra esterlina |
| Simbolo | nvarchar(3) | | N | €, £ |
| **Fact_Taxa_Cambio** | | | | |
| SK_Data | int | PK, FK → Dim_Data | N | Dia da cotação |
| SK_Moeda_Origem | smallint | PK, FK → Dim_Moeda | N | Moeda de origem |
| SK_Moeda_Destino | smallint | PK, FK → Dim_Moeda | N | Moeda de destino |
| Taxa_Cambio | decimal(18,8) | | N | 1 unidade da moeda de origem = X unidades da moeda de destino (`> 0`) |

`Fact_Taxa_Cambio` é a tabela de factos de conversão de moeda: uma linha por dia e por par de moedas, em todas as combinações e nos dois sentidos (EUR para EUR = 1; GBP para EUR e EUR para GBP). A chave primária é o conjunto das três chaves. `Dim_Moeda` tem SCD 1 (só correções). As taxas são imutáveis (uma linha por dia e par), logo sem SCD. Na origem `currency = 'EURO'` é mapeado para `EUR`.

## 4. Hierarquias (resumo)

| Dimensão | Hierarquia | Níveis |
|---|---|---|
| Data | Calendário | Ano > Semestre > Trimestre > Mês > Dia |
| Data | Quadrimestre | Ano > Quadrimestre > Mês |
| Data | Semana | Ano ISO > Semana > Dia |
| Data | Estação | Ano > Estação > Dia |
| Produto | Família | Classificação > Família > Produto |
| Produto | Categoria | Categoria > Produto |
| Cliente | Geografia | País > Zona (em `Dim_Zona`) > Cidade > Cliente |
| Cliente | Tipo | Tipo de cliente > Cliente |
| Cliente | Segmento | Segmento > Cliente |
| Fornecedor | Geografia | Zona (em `Dim_Zona`) > Cidade > Fornecedor |
| Funcionário | Organização | Departamento > Grupo > Funcionário |
| Funcionário | Chefia | Chefe > Funcionário |

## 5. Estratégias SCD: resumo e justificação

A origem regista data/hora de criação e de cada alteração (`create_*`, `last_update_*`), mas não guarda histórico dos valores anteriores. O histórico começa por isso no primeiro carregamento. A deteção de alterações é feita pelo componente Slowly Changing Dimension, que compara cada registo com a versão corrente (atributos *changing* = tipo 1, *historical* = tipo 2), sem *hashes* (a aula de ETL reserva o CRC/*hash* para extrações estáticas sem datas de auditoria, que não é o caso). Nas tabelas com datas de auditoria fiáveis (clientes, funcionários, famílias, faturas e linhas) só se extraem os registos cuja `last_update` seja mais recente que a última carga. Em produtos e fornecedores, onde 8 de 67 e 8 de 14 registos têm `last_update` anterior à criação, e em zonas e categorias, que não têm auditoria, lê-se tudo e o componente SCD trata das alterações.

| Tipo | Quando se usa | Efeito |
|---|---|---|
| **SCD 1** (sobrescreve) | Correções e atributos que não explicam resultados passados: nome, NIF, email, telefone, morada, contactos, prazos de pagamento, designação do produto | Atualiza a versão atual; sem histórico |
| **SCD 2** (nova versão) | Atributos que **classificam** o facto e cuja mudança alteraria relatórios passados: zona, cidade, tipo, segmento, vendedor (cliente); família, categoria, classificação, taxa de IVA (produto); zona, cidade, tipo (fornecedor); grupo, departamento, chefe (funcionário) | Fecha a versão atual (`Data_Fim`, `Versao_Atual = 0`) e cria outra |
| Sem SCD | `Dim_Data`, `Fact_Taxa_Cambio` | Imutáveis |

Convenção de vigência (a do laboratório, que o componente Slowly Changing Dimension exige): `Data_Inicio` é preenchida quando a versão é criada, `Data_Fim` é **NULL na versão corrente** e `Versao_Atual` é preenchida por uma coluna derivada no fluxo (1 = corrente). Ao abrir uma nova versão, o componente fecha a anterior com a sua `Data_Fim`. `CK_Dim_*_Vigencia` impõe: versão corrente ⇔ `Data_Fim` NULL; versão fechada ⇒ `Data_Fim ≥ Data_Inicio`. Substitui a convenção da primeira versão (`1900-01-01` e `9999-12-31`, com índices filtrados), que o assistente do componente não suporta. Cada dimensão tem um índice **não agrupado na chave de negócio**, indispensável para a pesquisa da versão corrente em cada carga (no laboratório, sem ele, 140 mil linhas demoraram cerca de uma hora). Os factos ligam sempre à versão corrente (Lookup com `Versao_Atual = 1`).

Justificações-chave:

- Cliente com SCD 2 em zona/tipo/segmento: se um cliente passar de "Centro" para "Norte", as vendas anteriores têm de continuar na zona onde foram feitas. Com SCD 1 isso falsificava as análises 1, 6, 9 e 10.
- Produto com SCD 2 em família/categoria: uma reclassificação não pode mover vendas históricas de categoria (análises 1, 5, 9).
- Funcionário com SCD 2 em grupo/departamento: permite avaliar o desempenho do funcionário no cargo que tinha na altura.
- Preços fora das dimensões: o preço real de venda está no facto; um `preco_atual` na dimensão geraria versões a cada alteração sem valor analítico.
- Facto: cada linha aponta para a versão corrente da dimensão no momento da carga (`Versao_Atual = 1`), como no tutorial da tabela de factos. Como as faturas são carregadas quando existem, é a versão vigente na data da fatura.
- Alterações retroativas: uma alteração retroativa a um atributo de tipo 2 não reaponta factos já carregados; fica como limitação conhecida.

## 6. Clientes duplicados

O enunciado exige eliminar as redundâncias, iguais ou aproximadas. O profiling do Patrick (`data-profiling/resultados.md`, §5) encontra três pares: 10/18 (iguais), 8/22 e 5/26 (nome, NIF e morada com variações). Afetam 9 das 37 faturas e 12 831,12 de 49 341,33 (26 % do valor); sem consolidação, as análises por cliente ficariam distorcidas. Por isso o modelo consolida:

- Deteção (regra R01): semelhança do nome (1 menos a distância de Levenshtein sobre o maior comprimento) de pelo menos 0,80 e pelo menos dois de seis atributos corroborantes (mesmo código postal; morada com semelhança ≥ 0,80; mesmo telefone ou telemóvel; mesmo email válido; mesmo BBAN; NIF válidos a distância de Levenshtein ≤ 2). O nome sozinho não decide.
- Sobrevivente: o membro com a atualização mais recente (empate: menor número). Resultado: 18, 8 e 5.
- Mapa: `stg_customer_duplicate_groups` guarda, por cliente de origem, o grupo, o sobrevivente e o critério. Os identificadores originais não se perdem. A decisão é persistente: só se desfaz por revisão explícita, porque recalculá-la a cada carga partiria o histórico quando um atributo mudasse.
- `Dim_Cliente`: uma linha por cliente real. Cada atributo usa o valor válido do sobrevivente, ou o do membro absorvido se o do sobrevivente for ausente ou inválido.
- Facto: `SK_Cliente` resolve a versão do sobrevivente (o cliente da fatura passa pelo mapa de duplicados antes do Lookup). O cliente de origem de cada fatura não se guarda no facto: está no staging e no mapa. Reapontar faturas já carregadas, se um novo duplicado for detetado mais tarde, fica como limitação conhecida (secção de melhoramentos).
- Fornecedores 8 e 14 têm o mesmo NIF mas localidade, zona e produtos diferentes: são estabelecimentos distintos e não se consolidam (a zona do fornecedor é usada na análise 10).

## 6.1 Tratamento de dados em falta e inválidos (alinhado com as regras R01 a R11 do Patrick)

Princípio comum: atributo descritivo opcional em falta (por exemplo o fornecedor de um produto ou os contactos) → membro "Desconhecido" ou `NULL` (a venda continua visível); atributo de que as análises dependem (zona do cliente; designação, família e categoria do produto), identificador, medida ou integridade comprometida → registo rejeitado para a Staging (fora do Data Mart). Uma fatura que aponta para um cliente ou produto rejeitado é também rejeitada (R08).

| Situação (amostra) | Regra | Tratamento no Data Mart |
|---|---|---|
| 12 produtos sem fornecedor (R04) | Fornecedor é descritivo | `SK_Fornecedor = −1` ("Sem fornecedor"); a venda é carregada |
| 2 clientes sem zona (R03) | A zona não se infere e as análises dependem dela | **Cliente rejeitado**; as suas faturas também (R08). Sem faturas na amostra (clientes 2 e 20) |
| 4 clientes com NIF não identificativo: em branco, `0`, `00`, `000000000` (R02) | NIF não identifica | `NIF = 'N/D'`; fora da deteção de duplicados |
| Email ou telemóvel em falta, ou email com formato inválido (R02: 1 cliente e 2 funcionários) | Atributos opcionais | Ficam `NULL`; o valor original fica na Staging |
| 2 produtos sem designação/família/categoria (R04) | As análises dependem da família e da categoria | **Produto rejeitado**; as suas linhas também (R08). Sem vendas na amostra (`Z001` e `CORSR`) |
| 4 linhas de fatura com `line_total ≠ quantidade × preço` (R06) | Sinal incerto | **Rejeitar a fatura** enquanto a regra de sinal não for confirmada (ver abaixo) |
| 2 faturas com cabeçalho ≠ soma das linhas (R07) | Valor correto desconhecido | **Rejeitar a fatura** |
| 2 faturas com `final_total ≠ produtos + frete + IVA` (R11): `shipping_cost` excede em 2,50 e 5,00 o frete incluído no total | Qual dos fretes é o efetivo é desconhecido | **Rejeitar a fatura** |
| 12 linhas de compra sem produto (R05) | | Fora do âmbito deste data mart (compras); ficam rejeitadas na Staging |

Porquê rejeitar a fatura inteira, e não só a linha? O frete é alocado sobre o conjunto das linhas da fatura. Se uma linha fosse retirada, o frete das outras ficava sobrestimado e a soma deixava de reconciliar com `shipping_cost`. Rejeitar a fatura mantém o controlo `Σ frete_alocado = shipping_cost` válido em tudo o que é carregado.

As 4 linhas (R06): em todas, `line_total = |quantidade × preço|`. Em 2 casos a quantidade é negativa (−2 × 473; −1 × 662) e noutros 2 o preço é negativo (1 × −140; 10 × −13). Se se confirmar que são devoluções, o modelo já suporta o sinal negativo em `Quantidade` e `Valor_*`, e a regra seria carregar `Valor_Liquido = −|line_total|`; até haver confirmação, ficam rejeitadas.

## 7. Cobertura das análises

Todas as 10 análises estão cobertas pelas dimensões e atributos descritos na [matriz de requisitos](01_matriz_requisitos_analiticos.md). Os atributos exigidos (semestre, quadrimestre, semana, estação, fim de semana, último dia do mês, zona, cidade, tipo de cliente, categoria, família, produto, fornecedor, zona do fornecedor, funcionário) existem todos.

## 8. Decisões fechadas para a Fase 1

1. As 4 linhas de fatura com quantidade ou preço negativo ficam rejeitadas até confirmação da semântica; não são convertidas para positivos.
2. As 2 faturas com cabeçalho diferente da soma das linhas (R07) e as 2 com frete incoerente (R11) são rejeitadas integralmente. No conjunto são 7 faturas de 37 (4 989,88; 10,1 % do valor).
3. Um atributo descritivo opcional em falta usa o membro `Desconhecido` ou `NULL`; um atributo de que as análises dependem (zona do cliente, designação, família e categoria do produto), uma chave, uma medida ou uma relação inválida leva à rejeição na Staging.
4. Os clientes duplicados (10/18, 8/22 e 5/26) são consolidados num sobrevivente, com mapa persistente (`stg_customer_duplicate_groups`); o enunciado exige eliminar duplicados iguais ou aproximados.
5. Vendas com IVA significa `Valor_Liquido + Valor_IVA`, sem frete. O frete só entra em `Total_Faturado` e nas análises de frete.
6. A classificação de produto usa `products.classification`; quando ausente, usa `families.classification` apenas como fallback documentado e marca a origem do valor.
7. A taxa de câmbio é a taxa por moeda e data da fatura; EUR usa 1. Na ausência de taxa, o registo é rejeitado.
