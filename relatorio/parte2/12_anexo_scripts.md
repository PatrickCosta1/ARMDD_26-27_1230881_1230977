# Anexo: scripts SQL do projeto

Todos os *scripts* SQL do projeto Integration Services (`ssis/MoreRhythm_DW/SQL Scripts`), por pasta e pela ordem em que os pacotes os executam. Os testes e as consultas das análises estão em `ssis/tests` e `powerbi/consultas`.

## Staging Area

Criação das tabelas da Staging (cópia da origem, tabelas de rejeição `dqp_*` e tabelas de apoio). Executados por `Criar_SA`.

### CreateStageTableCategories.sql

```sql
-- Staging: copia dos registos extraidos de categories (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_categories')
	CREATE TABLE [dbo].[stg_categories]
	(
		[Code] int NOT NULL,
		[Category] varchar(35) NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_categories]
```

### CreateStageTableCustomerDuplicateGroups.sql

```sql
-- Clientes duplicados (regra R01): um registo por cliente que pertence a um grupo.
-- O sobrevivente tem survivor_customer_number = source_customer_number. NAO e esvaziada:
-- a decisao e persistente e so se desfaz por revisao explicita (review_status = 'DISMISSED').
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_customer_duplicate_groups')
	CREATE TABLE [dbo].[stg_customer_duplicate_groups]
	(
		[source_customer_number] numeric(10,0) NOT NULL,
		[duplicate_group_id] int NOT NULL,
		[survivor_customer_number] numeric(10,0) NOT NULL,
		[similarity] decimal(5,4) NULL,
		[review_status] varchar(20) NOT NULL CONSTRAINT [DF_stg_dup_status] DEFAULT ('ACTIVE'),
		[decided_load_id] bigint NULL,
		[decided_at] datetime2(3) NOT NULL CONSTRAINT [DF_stg_dup_decided] DEFAULT (SYSDATETIME()),
		[review_note] nvarchar(1000) NULL,
		CONSTRAINT [PK_stg_customer_duplicate_groups] PRIMARY KEY CLUSTERED ([source_customer_number]),
		CONSTRAINT [CK_stg_dup_status] CHECK ([review_status] IN ('ACTIVE', 'DISMISSED'))
	)
```

### CreateStageTableCustomers.sql

```sql
-- Staging: copia dos registos extraidos de customers (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_customers')
	CREATE TABLE [dbo].[stg_customers]
	(
		[number] numeric(10,0) NOT NULL,
		[name] varchar(55) NOT NULL,
		[taxpayer_number] varchar(20) NOT NULL,
		[phone] varchar(60) NOT NULL,
		[mobile] varchar(45) NOT NULL,
		[contact] varchar(30) NOT NULL,
		[email] varchar(45) NOT NULL,
		[address] varchar(55) NOT NULL,
		[clity] varchar(43) NOT NULL,
		[zip_code] varchar(45) NOT NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NOT NULL,
		[seller] numeric(4,0) NOT NULL,
		[days_pay_invoices] numeric(3,0) NOT NULL,
		[BBAN] varchar(28) NOT NULL,
		[segment] varchar(25) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_customers]
```

### CreateStageTableCustomersDQP.sql

```sql
-- DQP (Data Quality Problems): registos de customers rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_customers')
	CREATE TABLE [dbo].[dqp_customers]
	(
		[number] numeric(10,0) NULL,
		[name] varchar(55) NULL,
		[taxpayer_number] varchar(20) NULL,
		[phone] varchar(60) NULL,
		[mobile] varchar(45) NULL,
		[contact] varchar(30) NULL,
		[email] varchar(45) NULL,
		[address] varchar(55) NULL,
		[clity] varchar(43) NULL,
		[zip_code] varchar(45) NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NULL,
		[seller] numeric(4,0) NULL,
		[days_pay_invoices] numeric(3,0) NULL,
		[BBAN] varchar(28) NULL,
		[segment] varchar(25) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_customers_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTableDupInsideSource.sql

```sql
-- Tabela de trabalho do Fuzzy Grouping (Detetar_Duplicados_Clientes): todos os clientes do lote com a chave do grupo
-- (_key_in/_key_out) e a similaridade. Esvaziada em cada execucao; o resultado fica em stg_customer_duplicate_groups.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_dup_inside_source')
	CREATE TABLE [dbo].[stg_dup_inside_source]
	(
		[_key_in] int NULL,
		[_key_out] int NULL,
		[_Similarity] real NULL,
		[number] numeric(10,0) NULL,
		[taxpayer_number] varchar(20) NULL,
		[Copy of name] nvarchar(55) NULL,
		[Copy of address] nvarchar(55) NULL,
		[Copy of clity] nvarchar(43) NULL,
		[taxpayer_number_clean] varchar(20) NULL,
		[Copy of name_clean] nvarchar(55) NULL,
		[Copy of address_clean] nvarchar(55) NULL,
		[Copy of clity_clean] nvarchar(43) NULL,
		[_Similarity_taxpayer_number] real NULL,
		[_Similarity_Copy of name] real NULL,
		[_Similarity_Copy of address] real NULL,
		[_Similarity_Copy of clity] real NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_dup_inside_source]
```

### CreateStageTableEmployees.sql

```sql
-- Staging: copia dos registos extraidos de employees (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_employees')
	CREATE TABLE [dbo].[stg_employees]
	(
		[number] numeric(6,0) NOT NULL,
		[code] varchar(20) NOT NULL,
		[name] varchar(30) NOT NULL,
		[group] varchar(20) NOT NULL,
		[departament] varchar(20) NOT NULL,
		[email] varchar(100) NOT NULL,
		[chief] numeric(6,0) NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_employees]
```

### CreateStageTableFamilies.sql

```sql
-- Staging: copia dos registos extraidos de families (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_families')
	CREATE TABLE [dbo].[stg_families]
	(
		[reference] varchar(18) NOT NULL,
		[name] varchar(60) NOT NULL,
		[classification] varchar(20) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_families]
```

### CreateStageTableInvoices.sql

```sql
-- Staging: copia dos registos extraidos de invoices (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_invoices')
	CREATE TABLE [dbo].[stg_invoices]
	(
		[invoice_stamp_id] char(25) NOT NULL,
		[invoice_date] date NOT NULL,
		[customer] numeric(10,0) NOT NULL,
		[employee] numeric(6,0) NOT NULL,
		[payment_date] date NOT NULL,
		[currency] varchar(11) NOT NULL,
		[products_total] numeric(19,6) NOT NULL,
		[shipping_cost] numeric(19,6) NOT NULL,
		[total_for_vat] numeric(19,6) NOT NULL,
		[vat_value] numeric(19,6) NOT NULL,
		[final_total] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_invoices]
```

### CreateStageTableInvoicesDQP.sql

```sql
-- DQP (Data Quality Problems): registos de invoices rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_invoices')
	CREATE TABLE [dbo].[dqp_invoices]
	(
		[invoice_stamp_id] char(25) NULL,
		[invoice_date] date NULL,
		[customer] numeric(10,0) NULL,
		[employee] numeric(6,0) NULL,
		[payment_date] date NULL,
		[currency] varchar(11) NULL,
		[products_total] numeric(19,6) NULL,
		[shipping_cost] numeric(19,6) NULL,
		[total_for_vat] numeric(19,6) NULL,
		[vat_value] numeric(19,6) NULL,
		[final_total] numeric(19,6) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_invoices_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTableInvoicesLines.sql

```sql
-- Staging: copia dos registos extraidos de invoices_lines (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_invoices_lines')
	CREATE TABLE [dbo].[stg_invoices_lines]
	(
		[invoice_line_stamp_id] char(25) NOT NULL,
		[invoice_stamp_id] char(25) NOT NULL,
		[product] char(18) NOT NULL,
		[quantity] numeric(14,4) NOT NULL,
		[unit_price] numeric(19,6) NOT NULL,
		[line_total] numeric(19,6) NOT NULL,
		[line_vat] numeric(19,6) NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_invoices_lines]
```

### CreateStageTableInvoicesLinesDQP.sql

```sql
-- DQP (Data Quality Problems): registos de invoices_lines rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_invoices_lines')
	CREATE TABLE [dbo].[dqp_invoices_lines]
	(
		[invoice_line_stamp_id] char(25) NULL,
		[invoice_stamp_id] char(25) NULL,
		[product] char(18) NULL,
		[quantity] numeric(14,4) NULL,
		[unit_price] numeric(19,6) NULL,
		[line_total] numeric(19,6) NULL,
		[line_vat] numeric(19,6) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_invoices_lines_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTableLoadControl.sql

```sql
-- Controlo das execucoes de extracao. NAO e esvaziada: a data da ultima execucao bem sucedida
-- (extraction_started_at) e o limite da extracao incremental seguinte.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_load_control')
	CREATE TABLE [dbo].[stg_load_control]
	(
		[load_id] bigint IDENTITY(1,1) NOT NULL,
		[extraction_started_at] datetime2(3) NOT NULL,
		[extraction_finished_at] datetime2(3) NULL,
		[status] varchar(20) NOT NULL,
		[rows_extracted] int NOT NULL CONSTRAINT [DF_stg_load_extracted] DEFAULT (0),
		[rows_rejected] int NOT NULL CONSTRAINT [DF_stg_load_rejected] DEFAULT (0),
		[error_message] nvarchar(2000) NULL,
		CONSTRAINT [PK_stg_load_control] PRIMARY KEY CLUSTERED ([load_id]),
		CONSTRAINT [CK_stg_load_status] CHECK ([status] IN ('RUNNING', 'SUCCEEDED', 'FAILED'))
	)
```

### CreateStageTableProducts.sql

```sql
-- Staging: copia dos registos extraidos de products (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_products')
	CREATE TABLE [dbo].[stg_products]
	(
		[reference] char(18) NOT NULL,
		[designation] char(60) NULL,
		[family] varchar(18) NULL,
		[stock] numeric(13,3) NULL,
		[current_sell_price] numeric(19,6) NULL,
		[supplyer] numeric(10,0) NULL,
		[minimum_stock] numeric(13,3) NULL,
		[category] int NULL,
		[classification] varchar(20) NULL,
		[last_cost_price] numeric(19,6) NULL,
		[vat_rate] numeric(2,0) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_products]
```

### CreateStageTableProductsDQP.sql

```sql
-- DQP (Data Quality Problems): registos de products rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_products')
	CREATE TABLE [dbo].[dqp_products]
	(
		[reference] char(18) NULL,
		[designation] char(60) NULL,
		[family] varchar(18) NULL,
		[stock] numeric(13,3) NULL,
		[current_sell_price] numeric(19,6) NULL,
		[supplyer] numeric(10,0) NULL,
		[minimum_stock] numeric(13,3) NULL,
		[category] int NULL,
		[classification] varchar(20) NULL,
		[last_cost_price] numeric(19,6) NULL,
		[vat_rate] numeric(2,0) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_products_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTablePurchases.sql

```sql
-- Staging: copia dos registos extraidos de purchases (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_purchases')
	CREATE TABLE [dbo].[stg_purchases]
	(
		[purchase_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[document_date] date NOT NULL,
		[supplier] numeric(10,0) NOT NULL,
		[employee] numeric(6,0) NOT NULL,
		[payment_date] date NOT NULL,
		[zone] numeric(5,0) NOT NULL,
		[products_total] numeric(19,6) NOT NULL,
		[vat_value] numeric(19,6) NOT NULL,
		[final_total] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_purchases]
```

### CreateStageTablePurchasesLines.sql

```sql
-- Staging: copia dos registos extraidos de purchases_lines (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_purchases_lines')
	CREATE TABLE [dbo].[stg_purchases_lines]
	(
		[purchase_line_stamp] char(25) NOT NULL,
		[purchase_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[document_date] date NOT NULL,
		[product] char(18) NULL,
		[quantity] numeric(14,4) NOT NULL,
		[unit_price] numeric(19,6) NOT NULL,
		[line_total] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_purchases_lines]
```

### CreateStageTablePurchasesLinesDQP.sql

```sql
-- DQP (Data Quality Problems): registos de purchases_lines rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_purchases_lines')
	CREATE TABLE [dbo].[dqp_purchases_lines]
	(
		[purchase_line_stamp] char(25) NULL,
		[purchase_stamp] char(25) NULL,
		[document_name] varchar(20) NULL,
		[document_number] varchar(20) NULL,
		[document_date] date NULL,
		[product] char(18) NULL,
		[quantity] numeric(14,4) NULL,
		[unit_price] numeric(19,6) NULL,
		[line_total] numeric(19,6) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_purchases_lines_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTableStocksMovements.sql

```sql
-- Staging: copia dos registos extraidos de stocks_movements (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_stocks_movements')
	CREATE TABLE [dbo].[stg_stocks_movements]
	(
		[stock_movement_stamp] char(25) NOT NULL,
		[document_name] varchar(20) NOT NULL,
		[document_number] varchar(20) NOT NULL,
		[movement_date] date NOT NULL,
		[product] char(18) NOT NULL,
		[quantity] decimal(12,3) NOT NULL,
		[unit_price] numeric(19,6) NOT NULL,
		[total_value] numeric(19,6) NOT NULL,
		[vat_value] numeric(19,6) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_stocks_movements]
```

### CreateStageTableSuplliers.sql

```sql
-- Staging: copia dos registos extraidos de suplliers (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_suplliers')
	CREATE TABLE [dbo].[stg_suplliers]
	(
		[number] numeric(10,0) NOT NULL,
		[name] varchar(55) NOT NULL,
		[phone] varchar(60) NOT NULL,
		[contact] varchar(30) NOT NULL,
		[address] varchar(55) NOT NULL,
		[city] varchar(43) NOT NULL,
		[zip_code] varchar(45) NOT NULL,
		[taxpayer_number] varchar(20) NOT NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NOT NULL,
		[days_pay_invoices] numeric(3,0) NOT NULL,
		[contact_position] varchar(15) NOT NULL,
		[email] varchar(45) NOT NULL,
		[nationality] varchar(20) NOT NULL,
		[mobile] varchar(45) NOT NULL,
		[create_date] date NOT NULL,
		[create_time] time NOT NULL,
		[last_update_date] date NOT NULL,
		[last_update_time] time NOT NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_suplliers]
```

### CreateStageTableSuplliersDQP.sql

```sql
-- DQP (Data Quality Problems): registos de suplliers rejeitados na limpeza, com a regra e o motivo.
-- Mesmos atributos da origem (todos NULL) mais DQP_Regra, DQP e DQP_Data.
-- NAO e esvaziada: guarda o historico das rejeicoes entre execucoes.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'dqp_suplliers')
	CREATE TABLE [dbo].[dqp_suplliers]
	(
		[number] numeric(10,0) NULL,
		[name] varchar(55) NULL,
		[phone] varchar(60) NULL,
		[contact] varchar(30) NULL,
		[address] varchar(55) NULL,
		[city] varchar(43) NULL,
		[zip_code] varchar(45) NULL,
		[taxpayer_number] varchar(20) NULL,
		[zone] numeric(5,0) NULL,
		[type] varchar(20) NULL,
		[days_pay_invoices] numeric(3,0) NULL,
		[contact_position] varchar(15) NULL,
		[email] varchar(45) NULL,
		[nationality] varchar(20) NULL,
		[mobile] varchar(45) NULL,
		[create_date] date NULL,
		[create_time] time NULL,
		[last_update_date] date NULL,
		[last_update_time] time NULL,
		[DQP_Regra] varchar(10) NULL,
		[DQP] nvarchar(200) NOT NULL,
		[DQP_Data] datetime2(0) NOT NULL CONSTRAINT [DF_dqp_suplliers_data] DEFAULT (SYSDATETIME())
	)
```

### CreateStageTableTaxaCambio_Lookup.sql

```sql
-- Staging: tabela de apoio das taxas de cambio (padrao "StoreName_Lookup" dos exercicios).
-- A origem so tem valores em euros, por isso as taxas GBP/EUR sao ILUSTRATIVAS (1 GBP = 1,15 EUR, constantes em
-- todos os dias) e estao documentadas em docs/taxas_cambio.md. Para usar taxas reais basta alterar estas linhas.
-- NAO e esvaziada (e uma tabela de parametros) e os dados so sao inseridos se ainda nao existirem.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_taxa_cambio_lookup')
	CREATE TABLE [dbo].[stg_taxa_cambio_lookup]
	(
		[moeda_origem] char(3) NOT NULL,
		[moeda_destino] char(3) NOT NULL,
		[taxa_cambio] decimal(18,8) NOT NULL,         -- 1 unidade da moeda de origem = X unidades da de destino
		CONSTRAINT [PK_stg_taxa_cambio_lookup] PRIMARY KEY CLUSTERED ([moeda_origem], [moeda_destino]),
		CONSTRAINT [CK_stg_taxa_cambio_positiva] CHECK ([taxa_cambio] > 0)
	)

INSERT INTO [dbo].[stg_taxa_cambio_lookup] ([moeda_origem], [moeda_destino], [taxa_cambio])
SELECT v.[moeda_origem], v.[moeda_destino], v.[taxa_cambio]
FROM (VALUES ('EUR', 'EUR', 1.0), ('GBP', 'GBP', 1.0), ('GBP', 'EUR', 1.15), ('EUR', 'GBP', 0.86956522))
	AS v ([moeda_origem], [moeda_destino], [taxa_cambio])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[stg_taxa_cambio_lookup] t
	WHERE t.[moeda_origem] = v.[moeda_origem] AND t.[moeda_destino] = v.[moeda_destino])
```

### CreateStageTableZones.sql

```sql
-- Staging: copia dos registos extraidos de zones (mesmos nomes, tipos e nulabilidade da origem).
-- Esvaziada em cada execucao (a extracao incremental volta a enche-la).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'stg_zones')
	CREATE TABLE [dbo].[stg_zones]
	(
		[code] numeric(5,0) NOT NULL,
		[zone] varchar(50) NULL
	)
ELSE
	TRUNCATE TABLE [dbo].[stg_zones]
```

## Data Mart

Criação das dimensões, dos factos e dos membros desconhecidos. Executados por `Criar_DM`, sem nunca apagar dados.

### CreateDimCliente.sql

```sql
-- Data Mart: dimensao Cliente (SCD tipo 1 e tipo 2, tratado pelo componente Slowly Changing Dimension).
-- Convencao do laboratorio: Data_Fim = NULL na versao corrente; Versao_Atual preenchida no fluxo de dados.
-- Sem hashes. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Cliente')
	CREATE TABLE [dbo].[Dim_Cliente]
	(
		[SK_Cliente] int IDENTITY(1,1) NOT NULL,
		[BK_Cliente] numeric(10,0) NOT NULL,          -- customers.number (do sobrevivente, se duplicado)
		[Nome] nvarchar(55) NOT NULL,                 -- SCD1
		[NIF] varchar(20) NOT NULL,                   -- SCD1 ('N/D' se vazio ou zeros)
		[Contacto] nvarchar(30) NULL,                 -- SCD1
		[Email] varchar(45) NULL,                     -- SCD1
		[Telefone] varchar(60) NULL,                  -- SCD1
		[Telemovel] varchar(45) NULL,                 -- SCD1
		[Morada] nvarchar(55) NULL,                   -- SCD1
		[Codigo_Postal] varchar(45) NULL,             -- SCD1
		[Dias_Pagamento] smallint NULL,               -- SCD1
		[Cidade] nvarchar(43) NOT NULL,               -- SCD2
		[SK_Zona] int NOT NULL,                       -- SCD2 (FK para Dim_Zona, partilhada com Dim_Fornecedor)
		[Tipo_Cliente] nvarchar(20) NOT NULL,         -- SCD2
		[Segmento] nvarchar(25) NOT NULL,             -- SCD2
		[Vendedor_Atribuido] nvarchar(30) NULL,       -- SCD2 (seller = 0 -> NULL)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Cliente_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Cliente] PRIMARY KEY CLUSTERED ([SK_Cliente]),
		CONSTRAINT [CK_Dim_Cliente_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Cliente_Zona' AND object_id = OBJECT_ID('dbo.Dim_Cliente'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Cliente_Zona] ON [dbo].[Dim_Cliente] ([SK_Zona])

-- Indice nao agrupado na chave de negocio: a procura da versao corrente (SCD) e o Lookup do facto usam-no.
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Cliente_BK' AND object_id = OBJECT_ID('dbo.Dim_Cliente'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Cliente_BK] ON [dbo].[Dim_Cliente] ([BK_Cliente]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
```

### CreateDimData.sql

```sql
-- Data Mart: dimensao Data (papeis: Data da Fatura e Data de Pagamento). Sem SCD, valores imutaveis.
-- So cria se nao existir; nunca apaga nem esvazia (a carga e feita por Carregar_Dim_Data).
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Data')
	CREATE TABLE [dbo].[Dim_Data]
	(
		[SK_Data] int NOT NULL,                       -- yyyymmdd; -1 = sem data
		[Data] date NOT NULL,
		[Dia_Mes] tinyint NOT NULL,
		[Dia_Ano] smallint NOT NULL,
		[Dia_Semana] tinyint NOT NULL,                -- 1=segunda ... 7=domingo (ISO)
		[Nome_Dia_Semana] varchar(15) NOT NULL,
		[Fim_Semana] bit NOT NULL,
		[Ultimo_Dia_Mes] bit NOT NULL,
		[Semana_Ano] tinyint NOT NULL,                -- semana ISO
		[Ano_Semana_ISO] smallint NOT NULL,
		[Mes] tinyint NOT NULL,
		[Nome_Mes] varchar(15) NOT NULL,
		[Ano_Mes] int NOT NULL,                       -- yyyymm
		[Trimestre] tinyint NOT NULL,
		[Quadrimestre] tinyint NOT NULL,
		[Semestre] tinyint NOT NULL,
		[Estacao_Ano] varchar(10) NOT NULL,
		[Ano] smallint NOT NULL,
		[Feriado_Nacional] bit NOT NULL,
		[Nome_Feriado] varchar(60) NULL,
		CONSTRAINT [PK_Dim_Data] PRIMARY KEY CLUSTERED ([SK_Data]),
		CONSTRAINT [UQ_Dim_Data_Data] UNIQUE ([Data])
	)
```

### CreateDimFornecedor.sql

```sql
-- Data Mart: dimensao Fornecedor. SCD tipo 1 e tipo 2. Data_Fim = NULL na versao corrente. Sem hashes.
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Fornecedor')
	CREATE TABLE [dbo].[Dim_Fornecedor]
	(
		[SK_Fornecedor] int IDENTITY(1,1) NOT NULL,
		[BK_Fornecedor] numeric(10,0) NOT NULL,       -- suplliers.number
		[Nome] nvarchar(55) NOT NULL,                 -- SCD1
		[NIF] varchar(20) NOT NULL,                   -- SCD1
		[Nacionalidade] nvarchar(20) NULL,            -- SCD1
		[Morada] nvarchar(55) NULL,                   -- SCD1
		[Codigo_Postal] varchar(45) NULL,             -- SCD1
		[Contacto] nvarchar(30) NULL,                 -- SCD1
		[Cargo_Contacto] nvarchar(15) NULL,           -- SCD1
		[Email] varchar(45) NULL,                     -- SCD1
		[Telefone] varchar(60) NULL,                  -- SCD1
		[Telemovel] varchar(45) NULL,                 -- SCD1
		[Dias_Pagamento] smallint NULL,               -- SCD1
		[Tipo_Fornecedor] nvarchar(20) NOT NULL,      -- SCD2
		[Cidade] nvarchar(43) NOT NULL,               -- SCD2
		[SK_Zona] int NOT NULL,                       -- SCD2 (FK para Dim_Zona; fornecedor sem zona: rejeitado, R03)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Fornecedor_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Fornecedor] PRIMARY KEY CLUSTERED ([SK_Fornecedor]),
		CONSTRAINT [CK_Dim_Fornecedor_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Fornecedor_BK' AND object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Fornecedor_BK] ON [dbo].[Dim_Fornecedor] ([BK_Fornecedor]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Fornecedor_Zona' AND object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Fornecedor_Zona] ON [dbo].[Dim_Fornecedor] ([SK_Zona])
```

### CreateDimFuncionario.sql

```sql
-- Data Mart: dimensao Funcionario. SCD tipo 1 e tipo 2. Data_Fim = NULL na versao corrente. Sem hashes.
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Funcionario')
	CREATE TABLE [dbo].[Dim_Funcionario]
	(
		[SK_Funcionario] int IDENTITY(1,1) NOT NULL,
		[BK_Funcionario] numeric(6,0) NOT NULL,       -- employees.number
		[Codigo] varchar(20) NOT NULL,                -- SCD1
		[Nome] nvarchar(30) NOT NULL,                 -- SCD1
		[Email] varchar(100) NULL,                    -- SCD1 (NULL se vazio ou formato invalido, R02)
		[Grupo] nvarchar(20) NOT NULL,                -- SCD2
		[Departamento] nvarchar(20) NOT NULL,         -- SCD2
		[BK_Chefe] numeric(6,0) NULL,                 -- SCD2
		[Nome_Chefe] nvarchar(30) NULL,               -- SCD2 (por BK_Chefe)
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Funcionario_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Funcionario] PRIMARY KEY CLUSTERED ([SK_Funcionario]),
		CONSTRAINT [CK_Dim_Funcionario_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Funcionario_BK' AND object_id = OBJECT_ID('dbo.Dim_Funcionario'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Funcionario_BK] ON [dbo].[Dim_Funcionario] ([BK_Funcionario]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
```

### CreateDimMoeda.sql

```sql
-- Data Mart: dimensao Moeda (EUR e GBP). SCD 1 (so correcoes). Carregada por Carregar_Dim_Data.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Moeda')
	CREATE TABLE [dbo].[Dim_Moeda]
	(
		[SK_Moeda] smallint IDENTITY(1,1) NOT NULL,
		[Codigo_ISO] char(3) NOT NULL,                -- EUR, GBP
		[Nome] nvarchar(30) NOT NULL,
		[Simbolo] nvarchar(3) NOT NULL,
		CONSTRAINT [PK_Dim_Moeda] PRIMARY KEY CLUSTERED ([SK_Moeda]),
		CONSTRAINT [UQ_Dim_Moeda_ISO] UNIQUE ([Codigo_ISO])
	)
```

### CreateDimProduto.sql

```sql
-- Data Mart: dimensao Produto (produto + familia + categoria, desnormalizada). SCD tipo 1 e tipo 2.
-- Data_Fim = NULL na versao corrente. Sem hashes. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Produto')
	CREATE TABLE [dbo].[Dim_Produto]
	(
		[SK_Produto] int IDENTITY(1,1) NOT NULL,
		[BK_Produto] char(18) NOT NULL,               -- products.reference
		[Designacao] nvarchar(60) NOT NULL,           -- SCD1
		[BK_Familia] varchar(18) NOT NULL,
		[Familia] nvarchar(60) NOT NULL,              -- SCD2
		[Classificacao_Familia] nvarchar(20) NULL,    -- SCD2
		[BK_Categoria] int NOT NULL,
		[Categoria] nvarchar(35) NOT NULL,            -- SCD2
		[Classificacao_Produto] nvarchar(20) NULL,    -- SCD2
		[Taxa_IVA] decimal(5,2) NULL,                 -- SCD2
		[Data_Inicio] date NOT NULL,
		[Data_Fim] date NULL,                         -- NULL = versao corrente
		[Versao_Atual] bit NOT NULL CONSTRAINT [DF_Dim_Produto_Atual] DEFAULT (1),
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Dim_Produto] PRIMARY KEY CLUSTERED ([SK_Produto]),
		CONSTRAINT [CK_Dim_Produto_Vigencia] CHECK
			((Versao_Atual = 1 AND Data_Fim IS NULL) OR (Versao_Atual = 0 AND Data_Fim IS NOT NULL AND Data_Fim >= Data_Inicio))
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Produto_BK' AND object_id = OBJECT_ID('dbo.Dim_Produto'))
	CREATE NONCLUSTERED INDEX [IX_Dim_Produto_BK] ON [dbo].[Dim_Produto] ([BK_Produto]) INCLUDE ([Versao_Atual], [Data_Inicio], [Data_Fim])
```

### CreateDimZona.sql

```sql
-- Data Mart: dimensao Zona (Norte, Centro, Sul, Ilhas, Espanha), partilhada por clientes e fornecedores.
-- Decisao de modelacao: a zona e uma dimensao propria ligada por FK (CreateFKDimZona.sql). Sem SCD: o nome so se corrige (tipo 1).
-- Pais derivado da zona. So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Dim_Zona')
	CREATE TABLE [dbo].[Dim_Zona]
	(
		[SK_Zona] int IDENTITY(1,1) NOT NULL,
		[BK_Zona] numeric(5,0) NOT NULL,              -- zones.code
		[Zona] nvarchar(50) NOT NULL,                 -- zones.zone
		[Pais] nvarchar(30) NOT NULL,                 -- Portugal / Espanha (derivado da zona)
		CONSTRAINT [PK_Dim_Zona] PRIMARY KEY CLUSTERED ([SK_Zona])
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Dim_Zona_BK' AND object_id = OBJECT_ID('dbo.Dim_Zona'))
	CREATE UNIQUE NONCLUSTERED INDEX [IX_Dim_Zona_BK] ON [dbo].[Dim_Zona] ([BK_Zona])
```

### CreateFactTaxaCambio.sql

```sql
-- Data Mart: tabela de factos de conversao de moeda (aula de modelacao: "currency conversion fact table").
-- Uma linha por dia e por par de moedas (todas as combinacoes, nos dois sentidos; EUR para EUR = 1).
-- PK = conjunto das chaves das dimensoes. Carregada uma vez por dia, depois de Dim_Data e Dim_Moeda
-- (alfabeticamente CreateDim* corre antes deste script, por isso as chaves estrangeiras ficam aqui).
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Fact_Taxa_Cambio')
	CREATE TABLE [dbo].[Fact_Taxa_Cambio]
	(
		[SK_Data] int NOT NULL,
		[SK_Moeda_Origem] smallint NOT NULL,
		[SK_Moeda_Destino] smallint NOT NULL,
		[Taxa_Cambio] decimal(18,8) NOT NULL,         -- 1 unidade da moeda de origem = X unidades da de destino
		CONSTRAINT [PK_Fact_Taxa_Cambio] PRIMARY KEY CLUSTERED ([SK_Data], [SK_Moeda_Origem], [SK_Moeda_Destino]),
		CONSTRAINT [FK_Taxa_Data] FOREIGN KEY ([SK_Data]) REFERENCES [dbo].[Dim_Data] ([SK_Data]),
		CONSTRAINT [FK_Taxa_Moeda_Origem] FOREIGN KEY ([SK_Moeda_Origem]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda]),
		CONSTRAINT [FK_Taxa_Moeda_Destino] FOREIGN KEY ([SK_Moeda_Destino]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda]),
		CONSTRAINT [CK_Taxa_Positiva] CHECK ([Taxa_Cambio] > 0)
	)

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Taxa_Moeda_Origem' AND object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio'))
	CREATE NONCLUSTERED INDEX [IX_Taxa_Moeda_Origem] ON [dbo].[Fact_Taxa_Cambio] ([SK_Moeda_Origem])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Taxa_Moeda_Destino' AND object_id = OBJECT_ID('dbo.Fact_Taxa_Cambio'))
	CREATE NONCLUSTERED INDEX [IX_Taxa_Moeda_Destino] ON [dbo].[Fact_Taxa_Cambio] ([SK_Moeda_Destino])
```

### CreateFactVendas.sql

```sql
-- Data Mart: tabela de factos de vendas. Granularidade: uma linha de fatura.
-- PK = conjunto das chaves das dimensoes (data da fatura em primeiro lugar, para a otimizacao por data);
-- a fatura e dimensao degenerada. Sem chave substituta, sem hashes, sem lote do ETL.
-- As chaves estrangeiras NAO se criam aqui: CreateFKs.sql corre depois da carga (DropFKs.sql antes).
-- So cria se nao existir; nunca apaga nem esvazia.
IF NOT EXISTS (SELECT name FROM sys.tables WHERE name = 'Fact_Vendas')
	CREATE TABLE [dbo].[Fact_Vendas]
	(
		[SK_Data_Fatura] int NOT NULL,
		[SK_Cliente] int NOT NULL,
		[SK_Produto] int NOT NULL,
		[SK_Fornecedor] int NOT NULL,                 -- -1 = produto sem fornecedor
		[SK_Funcionario] int NOT NULL,
		[SK_Moeda] smallint NOT NULL,
		[Numero_Fatura] char(25) NOT NULL,            -- dimensao degenerada
		[SK_Data_Pagamento] int NOT NULL,             -- -1 = sem data de pagamento
		[BK_Linha_Fatura] char(25) NOT NULL,          -- invoices_lines.invoice_line_stamp_id (carga incremental)
		[Quantidade] decimal(14,4) NOT NULL,          -- negativa em devolucoes
		[Preco_Unitario] decimal(19,6) NOT NULL,      -- nao aditivo
		[Valor_Liquido] decimal(19,6) NOT NULL,       -- sem IVA e sem frete, moeda original
		[Valor_IVA] decimal(19,6) NOT NULL,
		[Frete_Alocado] decimal(19,6) NOT NULL,
		[Valor_Total] decimal(19,6) NOT NULL,         -- Valor_Liquido + Valor_IVA + Frete_Alocado
		[Valor_Liquido_EUR] decimal(19,6) NOT NULL,
		[Valor_IVA_EUR] decimal(19,6) NOT NULL,
		[Frete_Alocado_EUR] decimal(19,6) NOT NULL,
		[Valor_Total_EUR] decimal(19,6) NOT NULL,
		[Data_Criacao_Origem] datetime2(0) NOT NULL,
		[Data_Atualizacao_Origem] datetime2(0) NOT NULL,
		CONSTRAINT [PK_Fact_Vendas] PRIMARY KEY CLUSTERED
			([SK_Data_Fatura], [SK_Cliente], [SK_Produto], [SK_Fornecedor], [SK_Funcionario], [SK_Moeda], [Numero_Fatura]),
		CONSTRAINT [CK_Fact_Fatura_Dia] CHECK ([SK_Data_Fatura] <> -1)
	)

-- Um indice de coluna unica em cada chave estrangeira (a data da fatura ja e coberta pela PK, que a tem em primeiro).
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Cliente' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Cliente] ON [dbo].[Fact_Vendas] ([SK_Cliente])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Produto' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Produto] ON [dbo].[Fact_Vendas] ([SK_Produto])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Fornecedor' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Fornecedor] ON [dbo].[Fact_Vendas] ([SK_Fornecedor])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Funcionario' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Funcionario] ON [dbo].[Fact_Vendas] ([SK_Funcionario])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Moeda' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Moeda] ON [dbo].[Fact_Vendas] ([SK_Moeda])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Data_Pagamento' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Data_Pagamento] ON [dbo].[Fact_Vendas] ([SK_Data_Pagamento])
-- Procura por linha na carga incremental (Lookup "ja existe?") e por fatura (reconciliacao).
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Linha_Fatura' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE UNIQUE NONCLUSTERED INDEX [IX_Fact_Linha_Fatura] ON [dbo].[Fact_Vendas] ([BK_Linha_Fatura])
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = 'IX_Fact_Numero_Fatura' AND object_id = OBJECT_ID('dbo.Fact_Vendas'))
	CREATE NONCLUSTERED INDEX [IX_Fact_Numero_Fatura] ON [dbo].[Fact_Vendas] ([Numero_Fatura])
```

### CreateFKDimZona.sql

```sql
-- Chaves estrangeiras de Dim_Cliente e Dim_Fornecedor para Dim_Zona.
-- Fica na pasta Data Mart: corre depois de todos os CreateDim* e CreateFact* (ordem alfabetica) e antes de
-- InsertUnknownMembers.sql. Nao e apagada na carga (so as FK do facto de vendas o sao). Idempotente.
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Cliente_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Cliente'))
	ALTER TABLE [dbo].[Dim_Cliente] ADD CONSTRAINT [FK_Cliente_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fornecedor_Zona' AND parent_object_id = OBJECT_ID('dbo.Dim_Fornecedor'))
	ALTER TABLE [dbo].[Dim_Fornecedor] ADD CONSTRAINT [FK_Fornecedor_Zona] FOREIGN KEY ([SK_Zona]) REFERENCES [dbo].[Dim_Zona] ([SK_Zona])
```

### InsertUnknownMembers.sql

```sql
-- Data Mart: membros "Desconhecido" (SK = -1) de cada dimensao. Idempotente: so insere os que faltam.
-- Corre depois dos CreateDim* e CreateFact* (ordem alfabetica da pasta). Versao corrente: Data_Fim NULL.
IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Data] WHERE [SK_Data] = -1)
	INSERT INTO [dbo].[Dim_Data] ([SK_Data], [Data], [Dia_Mes], [Dia_Ano], [Dia_Semana], [Nome_Dia_Semana], [Fim_Semana], [Ultimo_Dia_Mes],
		[Semana_Ano], [Ano_Semana_ISO], [Mes], [Nome_Mes], [Ano_Mes], [Trimestre], [Quadrimestre], [Semestre],
		[Estacao_Ano], [Ano], [Feriado_Nacional], [Nome_Feriado])
	VALUES (-1, '1900-01-01', 1, 1, 1, 'Sem data', 0, 0, 1, 1900, 1, 'Sem data', 190001, 1, 1, 1, 'Sem data', 1900, 0, NULL)

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Zona] WHERE [SK_Zona] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Zona] ON
	INSERT INTO [dbo].[Dim_Zona] ([SK_Zona], [BK_Zona], [Zona], [Pais]) VALUES (-1, -1, N'Desconhecida', N'Desconhecido')
	SET IDENTITY_INSERT [dbo].[Dim_Zona] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Cliente] WHERE [SK_Cliente] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Cliente] ON
	INSERT INTO [dbo].[Dim_Cliente] ([SK_Cliente], [BK_Cliente], [Nome], [NIF], [Cidade], [SK_Zona], [Tipo_Cliente], [Segmento],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, N'Desconhecido', 'N/D', N'Desconhecida', -1, N'Desconhecido', N'Desconhecido',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Cliente] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Produto] WHERE [SK_Produto] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Produto] ON
	INSERT INTO [dbo].[Dim_Produto] ([SK_Produto], [BK_Produto], [Designacao], [BK_Familia], [Familia], [BK_Categoria], [Categoria],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, 'N/D', N'Desconhecido', 'N/D', N'Desconhecida', -1, N'Desconhecida',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Produto] OFF
END

-- SK -1 = produtos sem fornecedor na origem (products.supplyer nulo)
IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Fornecedor] WHERE [SK_Fornecedor] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Fornecedor] ON
	INSERT INTO [dbo].[Dim_Fornecedor] ([SK_Fornecedor], [BK_Fornecedor], [Nome], [NIF], [Tipo_Fornecedor], [Cidade], [SK_Zona],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, N'Sem fornecedor', 'N/D', N'Desconhecido', N'Desconhecida', -1,
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Fornecedor] OFF
END

IF NOT EXISTS (SELECT 1 FROM [dbo].[Dim_Funcionario] WHERE [SK_Funcionario] = -1)
BEGIN
	SET IDENTITY_INSERT [dbo].[Dim_Funcionario] ON
	INSERT INTO [dbo].[Dim_Funcionario] ([SK_Funcionario], [BK_Funcionario], [Codigo], [Nome], [Email], [Grupo], [Departamento],
		[Data_Inicio], [Data_Fim], [Versao_Atual], [Data_Criacao_Origem], [Data_Atualizacao_Origem])
	VALUES (-1, -1, 'N/D', N'Desconhecido', NULL, N'Desconhecido', N'Desconhecido',
		'1900-01-01', NULL, 1, '1900-01-01', '1900-01-01')
	SET IDENTITY_INSERT [dbo].[Dim_Funcionario] OFF
END
```

## Queries

Consultas e *scripts* de carga chamados pelos pacotes `Carregar_*` (carga das dimensões e do calendário, chaves estrangeiras do facto).

### CargaDimCliente.sql

```sql
-- Data Mart: carga incremental de Dim_Cliente (SCD tipo 1 e tipo 2, clientes duplicados consolidados).
-- Corre sobre a base do Data Mart e le a staging pelos sinonimos dbo.syn_stg_customers, dbo.syn_dqp_customers e
-- dbo.syn_stg_customer_duplicate_groups (criados por Carregar_Dim_Cliente). A staging so traz o que mudou. Idempotente.
-- Duplicados (R01): BK_Cliente = COALESCE(sobrevivente, numero). Cada atributo usa o valor valido do sobrevivente e, se
--   faltar, o do cliente absorvido (que tem de vir no mesmo lote). Um sobrevivente que nao veio no lote nao e atualizado
--   por causa de um absorvido (limitacao conhecida, ver a seccao Melhoramentos possiveis e limitacoes do relatorio).
-- SCD1: Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento
-- SCD2: Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido
-- R02: NIF nao identificativo -> 'N/D'; email invalido -> NULL; cliente sem nome nao carrega.
-- R03: cliente sem zona (NULL ou sem correspondencia em Dim_Zona) nao carrega: fica em dqp_customers.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1) Limpeza linha a linha (valor invalido -> NULL) e ligacao ao sobrevivente
SELECT c.number,
	COALESCE(g.survivor_customer_number, c.number) AS BK_Cliente,
	CASE WHEN COALESCE(g.survivor_customer_number, c.number) = c.number THEN 0 ELSE 1 END AS Absorvido,
	c.zone AS BK_Zona,
	z.SK_Zona,
	NULLIF(LTRIM(RTRIM(c.name)), '') AS Nome,
	CASE WHEN REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', '') IN ('')
		OR REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', ''), '0', '') = '' THEN NULL
		ELSE REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.taxpayer_number)), ' ', ''), '-', ''), '.', '') END AS NIF,
	NULLIF(LTRIM(RTRIM(c.contact)), '') AS Contacto,
	CASE WHEN LTRIM(RTRIM(c.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(c.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(c.email))) - LEN(REPLACE(LTRIM(RTRIM(c.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(c.email)) END AS Email,
	NULLIF(LTRIM(RTRIM(c.phone)), '') AS Telefone,
	NULLIF(LTRIM(RTRIM(c.mobile)), '') AS Telemovel,
	NULLIF(LTRIM(RTRIM(c.address)), '') AS Morada,
	NULLIF(LTRIM(RTRIM(c.zip_code)), '') AS Codigo_Postal,
	CAST(c.days_pay_invoices AS smallint) AS Dias_Pagamento,
	NULLIF(LTRIM(RTRIM(c.clity)), '') AS Cidade,
	NULLIF(LTRIM(RTRIM(c.[type])), '') AS Tipo_Cliente,
	NULLIF(LTRIM(RTRIM(c.segment)), '') AS Segmento,
	NULLIF(c.seller, 0) AS BK_Vendedor,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, c.create_time), CAST(c.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, c.last_update_time), CAST(c.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	c.last_update_date AS Data_Alteracao
INTO #Limpo
FROM dbo.syn_stg_customers c
LEFT JOIN dbo.syn_stg_customer_duplicate_groups g ON g.source_customer_number = c.number AND g.review_status = 'ACTIVE'
LEFT JOIN dbo.Dim_Zona z ON z.BK_Zona = c.zone AND z.SK_Zona <> -1;

-- Sobreviventes presentes no lote, ou clientes sem duplicado (um absorvido sozinho nao atualiza o sobrevivente)
DELETE l FROM #Limpo l
WHERE l.Absorvido = 1 AND NOT EXISTS (SELECT 1 FROM #Limpo s WHERE s.number = l.BK_Cliente);

-- 2) Consolidacao: um registo por cliente real; cada atributo vem do sobrevivente e, se invalido, de um absorvido
SELECT b.BK_Cliente,
	(SELECT TOP 1 x.Nome FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Nome IS NOT NULL ORDER BY x.Absorvido, x.number) AS Nome,
	ISNULL((SELECT TOP 1 x.NIF FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.NIF IS NOT NULL ORDER BY x.Absorvido, x.number), 'N/D') AS NIF,
	(SELECT TOP 1 x.Contacto FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Contacto IS NOT NULL ORDER BY x.Absorvido, x.number) AS Contacto,
	(SELECT TOP 1 x.Email FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Email IS NOT NULL ORDER BY x.Absorvido, x.number) AS Email,
	(SELECT TOP 1 x.Telefone FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Telefone IS NOT NULL ORDER BY x.Absorvido, x.number) AS Telefone,
	(SELECT TOP 1 x.Telemovel FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Telemovel IS NOT NULL ORDER BY x.Absorvido, x.number) AS Telemovel,
	(SELECT TOP 1 x.Morada FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Morada IS NOT NULL ORDER BY x.Absorvido, x.number) AS Morada,
	(SELECT TOP 1 x.Codigo_Postal FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Codigo_Postal IS NOT NULL ORDER BY x.Absorvido, x.number) AS Codigo_Postal,
	b.Dias_Pagamento,
	ISNULL((SELECT TOP 1 x.Cidade FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.Cidade IS NOT NULL ORDER BY x.Absorvido, x.number), N'Desconhecida') AS Cidade,
	(SELECT TOP 1 x.SK_Zona FROM #Limpo x WHERE x.BK_Cliente = b.BK_Cliente AND x.SK_Zona IS NOT NULL ORDER BY x.Absorvido, x.number) AS SK_Zona,
	ISNULL(b.Tipo_Cliente, N'Desconhecido') AS Tipo_Cliente,
	ISNULL(b.Segmento, N'Desconhecido') AS Segmento,
	f.Nome AS Vendedor_Atribuido,
	b.Data_Criacao_Origem, b.Data_Atualizacao_Origem, b.Data_Alteracao
INTO #Todos
FROM #Limpo b
LEFT JOIN dbo.Dim_Funcionario f ON f.BK_Funcionario = b.BK_Vendedor AND f.Versao_Atual = 1
WHERE b.Absorvido = 0;

-- R03: sem zona valida o cliente nao carrega e fica em dqp_customers (uma vez por cliente e regra)
INSERT INTO dbo.syn_dqp_customers (number, name, taxpayer_number, phone, mobile, contact, email, address, clity, zip_code, zone,
	[type], seller, days_pay_invoices, BBAN, segment, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT c.number, c.name, c.taxpayer_number, c.phone, c.mobile, c.contact, c.email, c.address, c.clity, c.zip_code, c.zone,
	c.[type], c.seller, c.days_pay_invoices, c.BBAN, c.segment, c.create_date, c.create_time, c.last_update_date, c.last_update_time,
	'R03', N'Cliente sem zona valida: nao carregado no Data Mart'
FROM dbo.syn_stg_customers c
JOIN #Todos t ON t.BK_Cliente = c.number AND t.SK_Zona IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_customers q WHERE q.number = c.number AND q.DQP_Regra = 'R03');

-- R02: cliente sem nome nao tem identificacao e nao carrega
INSERT INTO dbo.syn_dqp_customers (number, name, taxpayer_number, phone, mobile, contact, email, address, clity, zip_code, zone,
	[type], seller, days_pay_invoices, BBAN, segment, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT c.number, c.name, c.taxpayer_number, c.phone, c.mobile, c.contact, c.email, c.address, c.clity, c.zip_code, c.zone,
	c.[type], c.seller, c.days_pay_invoices, c.BBAN, c.segment, c.create_date, c.create_time, c.last_update_date, c.last_update_time,
	'R02', N'Cliente sem nome: nao carregado no Data Mart'
FROM dbo.syn_stg_customers c
JOIN #Todos t ON t.BK_Cliente = c.number AND t.Nome IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_customers q WHERE q.number = c.number AND q.DQP_Regra = 'R02');

SELECT * INTO #Src FROM #Todos WHERE SK_Zona IS NOT NULL AND Nome IS NOT NULL;

-- 3) SCD1: atualiza todas as versoes do cliente quando um atributo de tipo 1 mudou
UPDATE d
SET Nome = s.Nome, NIF = s.NIF, Contacto = s.Contacto, Email = s.Email, Telefone = s.Telefone, Telemovel = s.Telemovel,
	Morada = s.Morada, Codigo_Postal = s.Codigo_Postal, Dias_Pagamento = s.Dias_Pagamento,
	Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Cliente d
JOIN #Src s ON s.BK_Cliente = d.BK_Cliente
WHERE d.BK_Cliente <> -1
	AND NOT EXISTS (SELECT s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento
		INTERSECT SELECT d.Nome, d.NIF, d.Contacto, d.Email, d.Telefone, d.Telemovel, d.Morada, d.Codigo_Postal, d.Dias_Pagamento);

-- 4) SCD2: clientes cuja versao corrente difere nos atributos historicos
SELECT d.SK_Cliente AS SK_Atual,
	s.BK_Cliente,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Cliente d ON d.BK_Cliente = s.BK_Cliente AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido
	INTERSECT SELECT d.Cidade, d.SK_Zona, d.Tipo_Cliente, d.Segmento, d.Vendedor_Atribuido);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Cliente d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Cliente;

INSERT INTO dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento,
	Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Cliente, s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento,
	s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Cliente = s.BK_Cliente;

-- 5) Clientes novos
INSERT INTO dbo.Dim_Cliente (BK_Cliente, Nome, NIF, Contacto, Email, Telefone, Telemovel, Morada, Codigo_Postal, Dias_Pagamento,
	Cidade, SK_Zona, Tipo_Cliente, Segmento, Vendedor_Atribuido,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Cliente, s.Nome, s.NIF, s.Contacto, s.Email, s.Telefone, s.Telemovel, s.Morada, s.Codigo_Postal, s.Dias_Pagamento,
	s.Cidade, s.SK_Zona, s.Tipo_Cliente, s.Segmento, s.Vendedor_Atribuido,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Cliente d WHERE d.BK_Cliente = s.BK_Cliente);

DROP TABLE #Limpo, #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
```

### CargaDimFornecedor.sql

```sql
-- Data Mart: carga incremental de Dim_Fornecedor (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a
-- staging pelos sinonimos dbo.syn_stg_suplliers e dbo.syn_dqp_suplliers (criados por Carregar_Dim_Fornecedor).
-- A staging so traz o que mudou: nunca se recarrega tudo. Idempotente.
-- SCD1: Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email, Telefone, Telemovel, Dias_Pagamento
-- SCD2: Tipo_Fornecedor, Cidade, SK_Zona
-- R03: fornecedor sem zona (NULL ou sem correspondencia em Dim_Zona) nao carrega: fica em dqp_suplliers.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Origem limpa: textos aparados, vazio passa a NULL nos atributos opcionais, NIF nao identificativo = N/D, email invalido = NULL (R02)
SELECT
	s.number AS BK_Fornecedor,
	s.zone AS BK_Zona,
	z.SK_Zona,
	LTRIM(RTRIM(s.name)) AS Nome,
	CASE WHEN REPLACE(LTRIM(RTRIM(s.taxpayer_number)), ' ', '') IN ('', '0', '00', '000000000')
		OR REPLACE(LTRIM(RTRIM(s.taxpayer_number)), '0', '') = '' THEN 'N/D'
		ELSE REPLACE(LTRIM(RTRIM(s.taxpayer_number)), ' ', '') END AS NIF,
	NULLIF(LTRIM(RTRIM(s.nationality)), '') AS Nacionalidade,
	NULLIF(LTRIM(RTRIM(s.address)), '') AS Morada,
	NULLIF(LTRIM(RTRIM(s.zip_code)), '') AS Codigo_Postal,
	NULLIF(LTRIM(RTRIM(s.contact)), '') AS Contacto,
	NULLIF(LTRIM(RTRIM(s.contact_position)), '') AS Cargo_Contacto,
	CASE WHEN LTRIM(RTRIM(s.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(s.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(s.email))) - LEN(REPLACE(LTRIM(RTRIM(s.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(s.email)) END AS Email,
	NULLIF(LTRIM(RTRIM(s.phone)), '') AS Telefone,
	NULLIF(LTRIM(RTRIM(s.mobile)), '') AS Telemovel,
	CAST(s.days_pay_invoices AS smallint) AS Dias_Pagamento,
	ISNULL(NULLIF(LTRIM(RTRIM(s.[type])), ''), N'Desconhecido') AS Tipo_Fornecedor,
	ISNULL(NULLIF(LTRIM(RTRIM(s.city)), ''), N'Desconhecida') AS Cidade,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, s.create_time), CAST(s.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, s.last_update_time), CAST(s.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	s.last_update_date AS Data_Alteracao
INTO #Todos
FROM dbo.syn_stg_suplliers s
LEFT JOIN dbo.Dim_Zona z ON z.BK_Zona = s.zone AND z.SK_Zona <> -1;

-- R03: sem zona valida o fornecedor nao carrega e fica em dqp_suplliers (uma vez por fornecedor e regra)
INSERT INTO dbo.syn_dqp_suplliers (number, name, phone, contact, address, city, zip_code, taxpayer_number, zone, [type],
	days_pay_invoices, contact_position, email, nationality, mobile, create_date, create_time, last_update_date, last_update_time,
	DQP_Regra, DQP)
SELECT s.number, s.name, s.phone, s.contact, s.address, s.city, s.zip_code, s.taxpayer_number, s.zone, s.[type],
	s.days_pay_invoices, s.contact_position, s.email, s.nationality, s.mobile, s.create_date, s.create_time, s.last_update_date, s.last_update_time,
	'R03', N'Fornecedor sem zona valida: nao carregado no Data Mart'
FROM dbo.syn_stg_suplliers s
JOIN #Todos t ON t.BK_Fornecedor = s.number AND t.SK_Zona IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_suplliers q WHERE q.number = s.number AND q.DQP_Regra = 'R03');

SELECT * INTO #Src FROM #Todos WHERE SK_Zona IS NOT NULL;

-- 1) SCD1: atualiza todas as versoes do fornecedor quando um atributo de tipo 1 mudou
UPDATE d
SET Nome = s.Nome, NIF = s.NIF, Nacionalidade = s.Nacionalidade, Morada = s.Morada, Codigo_Postal = s.Codigo_Postal,
	Contacto = s.Contacto, Cargo_Contacto = s.Cargo_Contacto, Email = s.Email, Telefone = s.Telefone,
	Telemovel = s.Telemovel, Dias_Pagamento = s.Dias_Pagamento, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Fornecedor d
JOIN #Src s ON s.BK_Fornecedor = d.BK_Fornecedor
WHERE d.BK_Fornecedor <> -1
	AND NOT EXISTS (SELECT s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
			s.Telefone, s.Telemovel, s.Dias_Pagamento
		INTERSECT SELECT d.Nome, d.NIF, d.Nacionalidade, d.Morada, d.Codigo_Postal, d.Contacto, d.Cargo_Contacto, d.Email,
			d.Telefone, d.Telemovel, d.Dias_Pagamento);

-- 2) SCD2: fornecedores cuja versao corrente difere nos atributos historicos
SELECT d.SK_Fornecedor AS SK_Atual,
	s.BK_Fornecedor,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Fornecedor d ON d.BK_Fornecedor = s.BK_Fornecedor AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Tipo_Fornecedor, s.Cidade, s.SK_Zona INTERSECT SELECT d.Tipo_Fornecedor, d.Cidade, d.SK_Zona);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Fornecedor d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Fornecedor;

INSERT INTO dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email,
	Telefone, Telemovel, Dias_Pagamento, Tipo_Fornecedor, Cidade, SK_Zona,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Fornecedor, s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
	s.Telefone, s.Telemovel, s.Dias_Pagamento, s.Tipo_Fornecedor, s.Cidade, s.SK_Zona,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Fornecedor = s.BK_Fornecedor;

-- 3) Fornecedores novos
INSERT INTO dbo.Dim_Fornecedor (BK_Fornecedor, Nome, NIF, Nacionalidade, Morada, Codigo_Postal, Contacto, Cargo_Contacto, Email,
	Telefone, Telemovel, Dias_Pagamento, Tipo_Fornecedor, Cidade, SK_Zona,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Fornecedor, s.Nome, s.NIF, s.Nacionalidade, s.Morada, s.Codigo_Postal, s.Contacto, s.Cargo_Contacto, s.Email,
	s.Telefone, s.Telemovel, s.Dias_Pagamento, s.Tipo_Fornecedor, s.Cidade, s.SK_Zona,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Fornecedor d WHERE d.BK_Fornecedor = s.BK_Fornecedor);

DROP TABLE #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
```

### CargaDimFuncionario.sql

```sql
-- Data Mart: carga incremental de Dim_Funcionario (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a
-- staging pelo sinonimo dbo.syn_stg_employees (criado por Carregar_Dim_Funcionario).
-- A staging so traz o que mudou: nunca se recarrega tudo. Idempotente (2.a execucao sem alteracoes: 0 linhas mexidas).
-- SCD1: Codigo, Nome, Email (atualiza todas as versoes do funcionario)
-- SCD2: Grupo, Departamento, BK_Chefe (fecha a versao corrente e abre outra); Nome_Chefe acompanha o nome do chefe.
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(last_update_date, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Origem limpa (R02: email vazio ou com formato invalido passa a NULL; o original fica na staging)
SELECT
	e.number AS BK_Funcionario,
	LTRIM(RTRIM(e.code)) AS Codigo,
	LTRIM(RTRIM(e.name)) AS Nome,
	CASE WHEN LTRIM(RTRIM(e.email)) LIKE '%_@_%._%' AND LTRIM(RTRIM(e.email)) NOT LIKE '% %'
			AND LEN(LTRIM(RTRIM(e.email))) - LEN(REPLACE(LTRIM(RTRIM(e.email)), '@', '')) = 1
		THEN LTRIM(RTRIM(e.email)) END AS Email,
	LTRIM(RTRIM(e.[group])) AS Grupo,
	LTRIM(RTRIM(e.departament)) AS Departamento,
	e.chief AS BK_Chefe,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, e.create_time), CAST(e.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, e.last_update_time), CAST(e.last_update_date AS datetime2(0))) AS Data_Atualizacao_Origem,
	e.last_update_date AS Data_Alteracao
INTO #Src
FROM dbo.syn_stg_employees e;

-- 1) SCD1: atualiza todas as versoes do funcionario quando um atributo de tipo 1 mudou
UPDATE d
SET Codigo = s.Codigo, Nome = s.Nome, Email = s.Email, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Funcionario d
JOIN #Src s ON s.BK_Funcionario = d.BK_Funcionario
WHERE d.BK_Funcionario <> -1
	AND NOT EXISTS (SELECT s.Codigo, s.Nome, s.Email INTERSECT SELECT d.Codigo, d.Nome, d.Email);

-- 2) SCD2: funcionarios cuja versao corrente difere nos atributos historicos
SELECT d.SK_Funcionario AS SK_Atual,
	s.BK_Funcionario,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Funcionario d ON d.BK_Funcionario = s.BK_Funcionario AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.Grupo, s.Departamento, s.BK_Chefe INTERSECT SELECT d.Grupo, d.Departamento, d.BK_Chefe);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Funcionario d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Funcionario;

INSERT INTO dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, BK_Chefe, Nome_Chefe,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Funcionario, s.Codigo, s.Nome, s.Email, s.Grupo, s.Departamento, s.BK_Chefe, NULL,
	m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Funcionario = s.BK_Funcionario;

-- 3) Funcionarios novos
INSERT INTO dbo.Dim_Funcionario (BK_Funcionario, Codigo, Nome, Email, Grupo, Departamento, BK_Chefe, Nome_Chefe,
	Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Funcionario, s.Codigo, s.Nome, s.Email, s.Grupo, s.Departamento, s.BK_Chefe, NULL,
	'1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Funcionario d WHERE d.BK_Funcionario = s.BK_Funcionario);

-- 4) Nome do chefe (auto-juncao pela BK do chefe): acompanha o nome corrente do chefe em todas as versoes
UPDATE d
SET Nome_Chefe = c.Nome
FROM dbo.Dim_Funcionario d
LEFT JOIN dbo.Dim_Funcionario c ON c.BK_Funcionario = d.BK_Chefe AND c.Versao_Atual = 1
WHERE d.BK_Funcionario <> -1
	AND NOT EXISTS (SELECT d.Nome_Chefe INTERSECT SELECT c.Nome);

DROP TABLE #Src, #Mudancas;
COMMIT TRANSACTION;
```

### CargaDimProduto.sql

```sql
-- Data Mart: carga incremental de Dim_Produto (SCD tipo 1 e tipo 2). Corre sobre a base do Data Mart e le a staging
-- pelos sinonimos dbo.syn_stg_products, syn_stg_families, syn_stg_categories e syn_dqp_products (criados por Carregar_Dim_Produto).
-- A staging so traz o que mudou (os produtos sem datas vem sempre): nunca se recarrega tudo. Idempotente.
-- SCD1: Designacao
-- SCD2: BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria, Classificacao_Produto, Taxa_IVA
-- R04: produto sem designacao, familia ou categoria nao carrega: fica em dqp_products.
-- Se uma familia ou categoria mudou mas o produto nao veio na staging, usa-se a versao corrente do produto no Data Mart
-- com os dados novos da familia ou categoria (para o SCD2 da familia e da categoria chegar a todos os produtos).
-- Vigencia: 1.a versao Data_Inicio = 1900-01-01; nova versao Data_Inicio = max(data de alteracao, Data_Inicio anterior + 1),
-- a anterior fecha com Data_Fim = Data_Inicio nova - 1.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Hoje date = CAST(GETDATE() AS date);

-- Familias e categorias: as que vieram na staging; as restantes vem da versao corrente de Dim_Produto
SELECT RTRIM(reference) AS BK_Familia, LTRIM(RTRIM(name)) AS Familia, NULLIF(LTRIM(RTRIM(classification)), '') AS Classificacao_Familia,
	last_update_date AS Data_Alteracao
INTO #Fam
FROM dbo.syn_stg_families;

SELECT Code AS BK_Categoria, LTRIM(RTRIM(Category)) AS Categoria
INTO #Cat
FROM dbo.syn_stg_categories;

-- Produtos vindos da staging
SELECT
	RTRIM(p.reference) AS BK_Produto,
	NULLIF(LTRIM(RTRIM(p.designation)), '') AS Designacao,
	NULLIF(LTRIM(RTRIM(p.family)), '') AS BK_Familia,
	p.category AS BK_Categoria,
	NULLIF(LTRIM(RTRIM(p.classification)), '') AS Classificacao_Produto,
	CAST(p.vat_rate AS decimal(5, 2)) AS Taxa_IVA,
	ISNULL(DATEADD(SECOND, DATEDIFF(SECOND, 0, p.create_time), CAST(p.create_date AS datetime2(0))), '1900-01-01') AS Data_Criacao_Origem,
	ISNULL(DATEADD(SECOND, DATEDIFF(SECOND, 0, p.last_update_time), CAST(p.last_update_date AS datetime2(0))), '1900-01-01') AS Data_Atualizacao_Origem,
	ISNULL(p.last_update_date, @Hoje) AS Data_Alteracao
INTO #Prod
FROM dbo.syn_stg_products p;

-- Produtos que nao vieram, mas cuja familia ou categoria mudou
INSERT INTO #Prod (BK_Produto, Designacao, BK_Familia, BK_Categoria, Classificacao_Produto, Taxa_IVA,
	Data_Criacao_Origem, Data_Atualizacao_Origem, Data_Alteracao)
SELECT d.BK_Produto, d.Designacao, d.BK_Familia, d.BK_Categoria, d.Classificacao_Produto, d.Taxa_IVA,
	d.Data_Criacao_Origem, d.Data_Atualizacao_Origem, ISNULL(f.Data_Alteracao, @Hoje)
FROM dbo.Dim_Produto d
LEFT JOIN #Fam f ON f.BK_Familia = d.BK_Familia
WHERE d.Versao_Atual = 1 AND d.SK_Produto <> -1
	AND (f.BK_Familia IS NOT NULL OR d.BK_Categoria IN (SELECT BK_Categoria FROM #Cat))
	AND NOT EXISTS (SELECT 1 FROM #Prod x WHERE x.BK_Produto = d.BK_Produto);

-- Resolve a familia e a categoria (staging primeiro, depois a versao corrente do Data Mart)
SELECT p.*,
	COALESCE(f.Familia, df.Familia) AS Familia,
	CASE WHEN f.BK_Familia IS NOT NULL THEN f.Classificacao_Familia ELSE df.Classificacao_Familia END AS Classificacao_Familia,
	COALESCE(c.Categoria, dc.Categoria) AS Categoria
INTO #Todos
FROM #Prod p
LEFT JOIN #Fam f ON f.BK_Familia = p.BK_Familia
OUTER APPLY (SELECT TOP (1) x.Familia, x.Classificacao_Familia FROM dbo.Dim_Produto x
	WHERE x.BK_Familia = p.BK_Familia AND x.Versao_Atual = 1 ORDER BY x.SK_Produto DESC) df
LEFT JOIN #Cat c ON c.BK_Categoria = p.BK_Categoria
OUTER APPLY (SELECT TOP (1) x.Categoria FROM dbo.Dim_Produto x
	WHERE x.BK_Categoria = p.BK_Categoria AND x.Versao_Atual = 1 ORDER BY x.SK_Produto DESC) dc;

-- R04: sem designacao, familia ou categoria o produto nao carrega e fica em dqp_products (uma vez por produto e regra)
INSERT INTO dbo.syn_dqp_products (reference, designation, family, stock, current_sell_price, supplyer, minimum_stock, category,
	classification, last_cost_price, vat_rate, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT p.reference, p.designation, p.family, p.stock, p.current_sell_price, p.supplyer, p.minimum_stock, p.category,
	p.classification, p.last_cost_price, p.vat_rate, p.create_date, p.create_time, p.last_update_date, p.last_update_time,
	'R04', N'Produto sem designacao, familia ou categoria: nao carregado no Data Mart'
FROM dbo.syn_stg_products p
JOIN #Todos t ON t.BK_Produto = RTRIM(p.reference)
	AND (t.Designacao IS NULL OR t.BK_Familia IS NULL OR t.Familia IS NULL OR t.BK_Categoria IS NULL OR t.Categoria IS NULL)
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_products q WHERE q.reference = p.reference AND q.DQP_Regra = 'R04');

SELECT * INTO #Src FROM #Todos
WHERE Designacao IS NOT NULL AND BK_Familia IS NOT NULL AND Familia IS NOT NULL AND BK_Categoria IS NOT NULL AND Categoria IS NOT NULL;

-- 1) SCD1: atualiza todas as versoes do produto quando a designacao mudou
UPDATE d
SET Designacao = s.Designacao, Data_Atualizacao_Origem = s.Data_Atualizacao_Origem
FROM dbo.Dim_Produto d
JOIN #Src s ON s.BK_Produto = d.BK_Produto
WHERE d.SK_Produto <> -1 AND d.Designacao <> s.Designacao;

-- 2) SCD2: produtos cuja versao corrente difere nos atributos historicos
SELECT d.SK_Produto AS SK_Atual,
	s.BK_Produto,
	CASE WHEN s.Data_Alteracao > d.Data_Inicio THEN s.Data_Alteracao ELSE DATEADD(DAY, 1, d.Data_Inicio) END AS Data_Inicio_Nova
INTO #Mudancas
FROM #Src s
JOIN dbo.Dim_Produto d ON d.BK_Produto = s.BK_Produto AND d.Versao_Atual = 1
WHERE NOT EXISTS (SELECT s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria, s.Classificacao_Produto, s.Taxa_IVA
	INTERSECT SELECT d.BK_Familia, d.Familia, d.Classificacao_Familia, d.BK_Categoria, d.Categoria, d.Classificacao_Produto, d.Taxa_IVA);

UPDATE d
SET Data_Fim = DATEADD(DAY, -1, m.Data_Inicio_Nova), Versao_Atual = 0
FROM dbo.Dim_Produto d
JOIN #Mudancas m ON m.SK_Atual = d.SK_Produto;

INSERT INTO dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria,
	Classificacao_Produto, Taxa_IVA, Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Produto, s.Designacao, s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria,
	s.Classificacao_Produto, s.Taxa_IVA, m.Data_Inicio_Nova, NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
JOIN #Mudancas m ON m.BK_Produto = s.BK_Produto;

-- 3) Produtos novos
INSERT INTO dbo.Dim_Produto (BK_Produto, Designacao, BK_Familia, Familia, Classificacao_Familia, BK_Categoria, Categoria,
	Classificacao_Produto, Taxa_IVA, Data_Inicio, Data_Fim, Versao_Atual, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT s.BK_Produto, s.Designacao, s.BK_Familia, s.Familia, s.Classificacao_Familia, s.BK_Categoria, s.Categoria,
	s.Classificacao_Produto, s.Taxa_IVA, '1900-01-01', NULL, 1, s.Data_Criacao_Origem, s.Data_Atualizacao_Origem
FROM #Src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Produto d WHERE d.BK_Produto = s.BK_Produto);

DROP TABLE #Fam, #Cat, #Prod, #Todos, #Src, #Mudancas;
COMMIT TRANSACTION;
```

### CargaDimZona.sql

```sql
-- Data Mart: carga de Dim_Zona (tipo 1, sem SCD: decisao de modelacao). Corre sobre a base do Data Mart e le a staging pelo
-- sinonimo dbo.syn_stg_zones (criado por Carregar_Dim_Zona). Pais derivado: Espanha se a zona for Espanha, senao Portugal.
-- Idempotente: so insere zonas novas e corrige nome/pais; nunca apaga. O membro desconhecido (SK -1) nao e tocado.
SET NOCOUNT ON;
SET XACT_ABORT ON;

MERGE dbo.Dim_Zona AS d
USING (
	SELECT z.code AS BK_Zona,
		ISNULL(NULLIF(LTRIM(RTRIM(z.zone)), ''), N'Desconhecida') AS Zona,
		CASE WHEN LTRIM(RTRIM(z.zone)) = 'Espanha' THEN N'Espanha' ELSE N'Portugal' END AS Pais
	FROM dbo.syn_stg_zones z
) AS s ON d.BK_Zona = s.BK_Zona
WHEN MATCHED AND (d.Zona <> s.Zona OR d.Pais <> s.Pais) THEN
	UPDATE SET Zona = s.Zona, Pais = s.Pais
WHEN NOT MATCHED BY TARGET THEN
	INSERT (BK_Zona, Zona, Pais) VALUES (s.BK_Zona, s.Zona, s.Pais);
```

### CargaFactVendas.sql

```sql
-- Data Mart: carga incremental de Fact_Vendas (uma linha por linha de fatura). Corre sobre a base do Data Mart e le a
-- staging pelos sinonimos dbo.syn_stg_invoices, syn_stg_invoices_lines, syn_dqp_invoices, syn_dqp_invoices_lines,
-- syn_stg_products e syn_stg_customer_duplicate_groups (criados por Carregar_Fact_Vendas). Idempotente.
-- A extracao traz a fatura inteira (cabecalho e linhas) sempre que uma das partes muda; a fatura e a unidade de carga.
-- Rejeicoes (a fatura inteira fica em dqp_invoices e dqp_invoices_lines, uma vez por fatura e regra):
--   R06 linha com quantidade x preco diferente de line_total, ou sem IVA (tolerancia 0,01)
--   R07 total de produtos do cabecalho diferente da soma das linhas (0,01)
--   R11 final_total diferente de products_total + shipping_cost + vat_value (0,01)
--   R08 referencia sem dimensao: cliente, funcionario, produto, fornecedor, moeda, taxa de cambio ou data
-- Frete_Alocado = ROUND(shipping_cost x line_total / soma das linhas, 6); o resto do arredondamento vai para a ultima linha
--   (por invoice_line_stamp_id), por isso a soma por fatura e igual a shipping_cost. Soma zero: divisao igual pelas linhas.
-- Valores em euros = ROUND(valor x taxa do dia da fatura em Fact_Taxa_Cambio, 6). Cliente: sobrevivente do mapa de duplicados.
-- Fornecedor: o de stg_products se o produto veio no lote; senao o ja gravado para a linha ou para o produto; senao -1.
--   Limitacao: o fornecedor nao se historiza (ver mappings/04_mapeamento_staging_datamart.md).
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1) Cabecalhos com as somas das linhas e as chaves das dimensoes (versao corrente)
SELECT i.invoice_stamp_id, i.invoice_date, i.customer, i.employee, i.payment_date, i.currency, i.products_total,
	i.shipping_cost, i.vat_value, i.final_total,
	ISNULL(s.soma, 0) AS soma, ISNULL(s.n, 0) AS n, ISNULL(s.r06, 0) AS r06,
	dc.SK_Cliente, dfu.SK_Funcionario, dm.SK_Moeda, t.Taxa_Cambio,
	YEAR(i.invoice_date) * 10000 + MONTH(i.invoice_date) * 100 + DAY(i.invoice_date) AS SK_Data_Fatura,
	CASE WHEN i.payment_date <= '1900-01-01' THEN -1
		ELSE YEAR(i.payment_date) * 10000 + MONTH(i.payment_date) * 100 + DAY(i.payment_date) END AS SK_Data_Pagamento
INTO #Fat
FROM dbo.syn_stg_invoices i
LEFT JOIN (SELECT invoice_stamp_id, SUM(line_total) AS soma, COUNT(*) AS n,
		SUM(CASE WHEN line_vat IS NULL OR ABS(line_total - quantity * unit_price) > 0.01 THEN 1 ELSE 0 END) AS r06
	FROM dbo.syn_stg_invoices_lines GROUP BY invoice_stamp_id) s ON s.invoice_stamp_id = i.invoice_stamp_id
LEFT JOIN dbo.syn_stg_customer_duplicate_groups g ON g.source_customer_number = i.customer AND g.review_status = 'ACTIVE'
LEFT JOIN dbo.Dim_Cliente dc ON dc.BK_Cliente = COALESCE(g.survivor_customer_number, i.customer) AND dc.Versao_Atual = 1
LEFT JOIN dbo.Dim_Funcionario dfu ON dfu.BK_Funcionario = i.employee AND dfu.Versao_Atual = 1
LEFT JOIN dbo.Dim_Moeda dm ON dm.Codigo_ISO = CASE WHEN UPPER(LTRIM(RTRIM(i.currency))) = 'EURO' THEN 'EUR' ELSE UPPER(LTRIM(RTRIM(i.currency))) END
LEFT JOIN dbo.Dim_Moeda eur ON eur.Codigo_ISO = 'EUR'
LEFT JOIN dbo.Fact_Taxa_Cambio t ON t.SK_Data = YEAR(i.invoice_date) * 10000 + MONTH(i.invoice_date) * 100 + DAY(i.invoice_date)
	AND t.SK_Moeda_Origem = dm.SK_Moeda AND t.SK_Moeda_Destino = eur.SK_Moeda;

-- 2) Linhas com produto e fornecedor
SELECT l.invoice_line_stamp_id, l.invoice_stamp_id, l.product, l.quantity, l.unit_price, l.line_total, l.line_vat,
	l.create_date, l.create_time, l.last_update_date, l.last_update_time,
	dp.SK_Produto,
	CASE WHEN p.reference IS NOT NULL AND p.supplyer IS NOT NULL AND df.SK_Fornecedor IS NULL THEN 1 ELSE 0 END AS Fornecedor_Em_Falta,
	CASE WHEN p.reference IS NOT NULL THEN ISNULL(df.SK_Fornecedor, -1)
		ELSE COALESCE(
			(SELECT x.SK_Fornecedor FROM dbo.Fact_Vendas x WHERE x.BK_Linha_Fatura = l.invoice_line_stamp_id),
			(SELECT TOP 1 x.SK_Fornecedor FROM dbo.Fact_Vendas x JOIN dbo.Dim_Produto d2 ON d2.SK_Produto = x.SK_Produto
				WHERE d2.BK_Produto = l.product ORDER BY x.SK_Data_Fatura DESC),
			-1) END AS SK_Fornecedor
INTO #Lin
FROM dbo.syn_stg_invoices_lines l
LEFT JOIN dbo.Dim_Produto dp ON dp.BK_Produto = l.product AND dp.Versao_Atual = 1
LEFT JOIN dbo.syn_stg_products p ON p.reference = l.product
LEFT JOIN dbo.Dim_Fornecedor df ON df.BK_Fornecedor = p.supplyer AND df.Versao_Atual = 1;

-- 3) Regra que rejeita cada fatura (a primeira que se aplica)
SELECT f.invoice_stamp_id,
	CASE WHEN f.r06 > 0 THEN 'R06'
		WHEN ABS(f.products_total - f.soma) > 0.01 THEN 'R07'
		WHEN ABS(f.final_total - (f.products_total + f.shipping_cost + f.vat_value)) > 0.01 THEN 'R11'
		WHEN f.SK_Cliente IS NULL OR f.SK_Funcionario IS NULL OR f.SK_Moeda IS NULL OR f.Taxa_Cambio IS NULL
			OR NOT EXISTS (SELECT 1 FROM dbo.Dim_Data d WHERE d.SK_Data = f.SK_Data_Fatura)
			OR (f.SK_Data_Pagamento <> -1 AND NOT EXISTS (SELECT 1 FROM dbo.Dim_Data d WHERE d.SK_Data = f.SK_Data_Pagamento))
			OR EXISTS (SELECT 1 FROM #Lin l WHERE l.invoice_stamp_id = f.invoice_stamp_id AND (l.SK_Produto IS NULL OR l.Fornecedor_Em_Falta = 1))
			THEN 'R08' END AS Regra
INTO #Rej
FROM #Fat f;
DELETE FROM #Rej WHERE Regra IS NULL;

-- Linhas sem cabecalho tambem nao carregam (R08)
INSERT INTO #Rej (invoice_stamp_id, Regra)
SELECT DISTINCT l.invoice_stamp_id, 'R08' FROM #Lin l WHERE NOT EXISTS (SELECT 1 FROM #Fat f WHERE f.invoice_stamp_id = l.invoice_stamp_id);

INSERT INTO dbo.syn_dqp_invoices (invoice_stamp_id, invoice_date, customer, employee, payment_date, currency, products_total,
	shipping_cost, total_for_vat, vat_value, final_total, create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT i.invoice_stamp_id, i.invoice_date, i.customer, i.employee, i.payment_date, i.currency, i.products_total,
	i.shipping_cost, i.total_for_vat, i.vat_value, i.final_total, i.create_date, i.create_time, i.last_update_date, i.last_update_time,
	r.Regra, CASE r.Regra
		WHEN 'R06' THEN N'Linha com quantidade x preco diferente do total da linha (ou sem IVA): fatura nao carregada'
		WHEN 'R07' THEN N'Total de produtos do cabecalho diferente da soma das linhas: fatura nao carregada'
		WHEN 'R11' THEN N'Total final diferente de produtos + frete + IVA: fatura nao carregada'
		ELSE N'Referencia sem dimensao (cliente, funcionario, produto, fornecedor, moeda, taxa ou data): fatura nao carregada' END
FROM dbo.syn_stg_invoices i
JOIN #Rej r ON r.invoice_stamp_id = i.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_invoices q WHERE q.invoice_stamp_id = i.invoice_stamp_id AND q.DQP_Regra = r.Regra);

INSERT INTO dbo.syn_dqp_invoices_lines (invoice_line_stamp_id, invoice_stamp_id, product, quantity, unit_price, line_total, line_vat,
	create_date, create_time, last_update_date, last_update_time, DQP_Regra, DQP)
SELECT l.invoice_line_stamp_id, l.invoice_stamp_id, l.product, l.quantity, l.unit_price, l.line_total, l.line_vat,
	l.create_date, l.create_time, l.last_update_date, l.last_update_time,
	r.Regra, N'Fatura rejeitada por ' + r.Regra + N': linha nao carregada'
FROM dbo.syn_stg_invoices_lines l
JOIN #Rej r ON r.invoice_stamp_id = l.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM dbo.syn_dqp_invoices_lines q WHERE q.invoice_line_stamp_id = l.invoice_line_stamp_id AND q.DQP_Regra = r.Regra);

-- 4) Linhas das faturas aceites, com o frete alocado e os valores em euros
SELECT l.invoice_line_stamp_id AS BK_Linha_Fatura, f.invoice_stamp_id AS Numero_Fatura,
	f.SK_Data_Fatura, f.SK_Data_Pagamento, f.SK_Cliente, l.SK_Produto, l.SK_Fornecedor, f.SK_Funcionario, f.SK_Moeda,
	l.quantity AS Quantidade, l.unit_price AS Preco_Unitario, l.line_total AS Valor_Liquido, l.line_vat AS Valor_IVA,
	CASE WHEN ROW_NUMBER() OVER (PARTITION BY f.invoice_stamp_id ORDER BY l.invoice_line_stamp_id DESC) = 1
		THEN f.shipping_cost - (SUM(ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6))
			OVER (PARTITION BY f.invoice_stamp_id) - ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6))
		ELSE ROUND(f.shipping_cost * CASE WHEN f.soma = 0 THEN 1.0 / f.n ELSE l.line_total / f.soma END, 6) END AS Frete_Alocado,
	f.Taxa_Cambio,
	DATEADD(SECOND, DATEDIFF(SECOND, 0, l.create_time), CAST(l.create_date AS datetime2(0))) AS Data_Criacao_Origem,
	CASE WHEN DATEADD(SECOND, DATEDIFF(SECOND, 0, l.last_update_time), CAST(l.last_update_date AS datetime2(0)))
			> DATEADD(SECOND, DATEDIFF(SECOND, 0, i.last_update_time), CAST(i.last_update_date AS datetime2(0)))
		THEN DATEADD(SECOND, DATEDIFF(SECOND, 0, l.last_update_time), CAST(l.last_update_date AS datetime2(0)))
		ELSE DATEADD(SECOND, DATEDIFF(SECOND, 0, i.last_update_time), CAST(i.last_update_date AS datetime2(0))) END AS Data_Atualizacao_Origem
INTO #Acc
FROM #Fat f
JOIN dbo.syn_stg_invoices i ON i.invoice_stamp_id = f.invoice_stamp_id
JOIN #Lin l ON l.invoice_stamp_id = f.invoice_stamp_id
WHERE NOT EXISTS (SELECT 1 FROM #Rej r WHERE r.invoice_stamp_id = f.invoice_stamp_id);

SELECT a.*,
	ROUND(a.Valor_Liquido * a.Taxa_Cambio, 6) AS Valor_Liquido_EUR,
	ROUND(a.Valor_IVA * a.Taxa_Cambio, 6) AS Valor_IVA_EUR,
	ROUND(a.Frete_Alocado * a.Taxa_Cambio, 6) AS Frete_Alocado_EUR
INTO #F FROM #Acc a;

-- 5) Upsert por BK_Linha_Fatura: atualiza so se algo mudou; insere as novas
UPDATE x
SET SK_Data_Fatura = n.SK_Data_Fatura, SK_Data_Pagamento = n.SK_Data_Pagamento, SK_Cliente = n.SK_Cliente, SK_Produto = n.SK_Produto,
	SK_Fornecedor = n.SK_Fornecedor, SK_Funcionario = n.SK_Funcionario, SK_Moeda = n.SK_Moeda, Numero_Fatura = n.Numero_Fatura,
	Quantidade = n.Quantidade, Preco_Unitario = n.Preco_Unitario, Valor_Liquido = n.Valor_Liquido, Valor_IVA = n.Valor_IVA,
	Frete_Alocado = n.Frete_Alocado, Valor_Total = n.Valor_Liquido + n.Valor_IVA + n.Frete_Alocado,
	Valor_Liquido_EUR = n.Valor_Liquido_EUR, Valor_IVA_EUR = n.Valor_IVA_EUR, Frete_Alocado_EUR = n.Frete_Alocado_EUR,
	Valor_Total_EUR = n.Valor_Liquido_EUR + n.Valor_IVA_EUR + n.Frete_Alocado_EUR,
	Data_Atualizacao_Origem = n.Data_Atualizacao_Origem
FROM dbo.Fact_Vendas x
JOIN #F n ON n.BK_Linha_Fatura = x.BK_Linha_Fatura
WHERE NOT EXISTS (
	SELECT n.SK_Data_Fatura, n.SK_Data_Pagamento, n.SK_Cliente, n.SK_Produto, n.SK_Fornecedor, n.SK_Funcionario, n.SK_Moeda,
		n.Numero_Fatura, n.Quantidade, n.Preco_Unitario, n.Valor_Liquido, n.Valor_IVA, n.Frete_Alocado,
		n.Valor_Liquido_EUR, n.Valor_IVA_EUR, n.Frete_Alocado_EUR
	INTERSECT
	SELECT x.SK_Data_Fatura, x.SK_Data_Pagamento, x.SK_Cliente, x.SK_Produto, x.SK_Fornecedor, x.SK_Funcionario, x.SK_Moeda,
		x.Numero_Fatura, x.Quantidade, x.Preco_Unitario, x.Valor_Liquido, x.Valor_IVA, x.Frete_Alocado,
		x.Valor_Liquido_EUR, x.Valor_IVA_EUR, x.Frete_Alocado_EUR);
DECLARE @atualizadas int = @@ROWCOUNT;

INSERT INTO dbo.Fact_Vendas (SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura,
	SK_Data_Pagamento, BK_Linha_Fatura, Quantidade, Preco_Unitario, Valor_Liquido, Valor_IVA, Frete_Alocado, Valor_Total,
	Valor_Liquido_EUR, Valor_IVA_EUR, Frete_Alocado_EUR, Valor_Total_EUR, Data_Criacao_Origem, Data_Atualizacao_Origem)
SELECT n.SK_Data_Fatura, n.SK_Cliente, n.SK_Produto, n.SK_Fornecedor, n.SK_Funcionario, n.SK_Moeda, n.Numero_Fatura,
	n.SK_Data_Pagamento, n.BK_Linha_Fatura, n.Quantidade, n.Preco_Unitario, n.Valor_Liquido, n.Valor_IVA, n.Frete_Alocado,
	n.Valor_Liquido + n.Valor_IVA + n.Frete_Alocado,
	n.Valor_Liquido_EUR, n.Valor_IVA_EUR, n.Frete_Alocado_EUR, n.Valor_Liquido_EUR + n.Valor_IVA_EUR + n.Frete_Alocado_EUR,
	n.Data_Criacao_Origem, n.Data_Atualizacao_Origem
FROM #F n
WHERE NOT EXISTS (SELECT 1 FROM dbo.Fact_Vendas x WHERE x.BK_Linha_Fatura = n.BK_Linha_Fatura);
DECLARE @inseridas int = @@ROWCOUNT;

DECLARE @rejeitadas int = (SELECT COUNT(*) FROM #Rej);
PRINT CONCAT('Fact_Vendas: ', @inseridas, ' inseridas, ', @atualizadas, ' atualizadas, ', @rejeitadas, ' faturas rejeitadas');

DROP TABLE #Fat, #Lin, #Rej, #Acc, #F;
COMMIT TRANSACTION;
```

### CreateFKs.sql

```sql
-- Cria as chaves estrangeiras de Fact_Vendas DEPOIS da carga do facto (Execute SQL Task de Carregar_Fact_Vendas).
-- Idempotente: so cria as que faltam. Falha se o facto tiver uma SK sem correspondencia na dimensao (integridade).
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Fatura' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Data_Fatura] FOREIGN KEY ([SK_Data_Fatura]) REFERENCES [dbo].[Dim_Data] ([SK_Data])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Pagamento' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Data_Pagamento] FOREIGN KEY ([SK_Data_Pagamento]) REFERENCES [dbo].[Dim_Data] ([SK_Data])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Cliente' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Cliente] FOREIGN KEY ([SK_Cliente]) REFERENCES [dbo].[Dim_Cliente] ([SK_Cliente])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Produto' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Produto] FOREIGN KEY ([SK_Produto]) REFERENCES [dbo].[Dim_Produto] ([SK_Produto])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Fornecedor' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Fornecedor] FOREIGN KEY ([SK_Fornecedor]) REFERENCES [dbo].[Dim_Fornecedor] ([SK_Fornecedor])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Funcionario' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Funcionario] FOREIGN KEY ([SK_Funcionario]) REFERENCES [dbo].[Dim_Funcionario] ([SK_Funcionario])
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Moeda' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] ADD CONSTRAINT [FK_Fact_Moeda] FOREIGN KEY ([SK_Moeda]) REFERENCES [dbo].[Dim_Moeda] ([SK_Moeda])
```

### DropFKs.sql

```sql
-- Apaga as chaves estrangeiras de Fact_Vendas ANTES da carga do facto (Execute SQL Task de Carregar_Fact_Vendas).
-- Idempotente: sem a chave, nao faz nada e nao da erro.
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Fatura' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Data_Fatura]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Data_Pagamento' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Data_Pagamento]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Cliente' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Cliente]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Produto' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Produto]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Fornecedor' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Fornecedor]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Funcionario' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Funcionario]
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Fact_Moeda' AND parent_object_id = OBJECT_ID('dbo.Fact_Vendas'))
	ALTER TABLE [dbo].[Fact_Vendas] DROP CONSTRAINT [FK_Fact_Moeda]
```

### GerarDimData.sql

```sql
-- Data Mart: gera o calendario de Dim_Data (2020 a 2035, um dia por linha) e os feriados nacionais.
-- Chamado por Carregar_Dim_Data apenas quando a dimensao esta vazia. Idempotente (so insere datas em falta).
-- Nao depende da LANGUAGE/DATEFIRST da sessao (nomes e dia da semana explicitos).
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET DATEFIRST 1;

DECLARE @Inicio date = DATEFROMPARTS(2020, 1, 1);
DECLARE @Fim date = DATEFROMPARTS(2035, 12, 31);

-- Calendario: uma linha por dia
;WITH Dias AS
(
	SELECT @Inicio AS D
	UNION ALL
	SELECT DATEADD(DAY, 1, D) FROM Dias WHERE D < @Fim
)
SELECT D INTO #Dias FROM Dias OPTION (MAXRECURSION 0);

-- Pascoa (algoritmo gregoriano de Meeus/Jones/Butcher) para cada ano
CREATE TABLE #Pascoa (A smallint PRIMARY KEY, P date NOT NULL);
INSERT INTO #Pascoa (A, P)
SELECT A,
	DATEADD(DAY, (hh + ll - 7 * mm + 114) % 31,
		DATEFROMPARTS(A, (hh + ll - 7 * mm + 114) / 31, 1))
FROM
(
	SELECT A, hh, ll, (a1 + 11 * hh + 22 * ll) / 451 AS mm
	FROM
	(
		SELECT A, a1, hh,
			(32 + 2 * (A / 100 % 4) + 2 * ((A % 100) / 4) - hh - ((A % 100) % 4)) % 7 AS ll
		FROM
		(
			SELECT A, A % 19 AS a1,
				(19 * (A % 19) + (A / 100) - (A / 100 / 4)
					- ((A / 100 - (A / 100 + 8) / 25 + 1) / 3) + 15) % 30 AS hh
			FROM (SELECT DISTINCT CAST(YEAR(D) AS smallint) AS A FROM #Dias) y
		) q1
	) q2
) q3;

-- Feriados nacionais de Portugal (fixos e moveis)
CREATE TABLE #Feriados (D date PRIMARY KEY, Nome varchar(60) NOT NULL);
INSERT INTO #Feriados (D, Nome)
SELECT DATEFROMPARTS(A, f.M, f.Dd), f.Nome
FROM #Pascoa
CROSS APPLY (VALUES
	(1, 1, 'Ano Novo'),
	(4, 25, 'Dia da Liberdade'),
	(5, 1, 'Dia do Trabalhador'),
	(6, 10, 'Dia de Portugal'),
	(8, 15, 'Assuncao de Nossa Senhora'),
	(10, 5, 'Implantacao da Republica'),
	(11, 1, 'Todos os Santos'),
	(12, 1, 'Restauracao da Independencia'),
	(12, 8, 'Imaculada Conceicao'),
	(12, 25, 'Natal')) f (M, Dd, Nome)
UNION ALL SELECT DATEADD(DAY, -2, P), 'Sexta-feira Santa' FROM #Pascoa
UNION ALL SELECT P, 'Pascoa' FROM #Pascoa
UNION ALL SELECT DATEADD(DAY, 60, P), 'Corpo de Deus' FROM #Pascoa;

INSERT INTO dbo.Dim_Data (SK_Data, Data, Dia_Mes, Dia_Ano, Dia_Semana, Nome_Dia_Semana, Fim_Semana, Ultimo_Dia_Mes,
	Semana_Ano, Ano_Semana_ISO, Mes, Nome_Mes, Ano_Mes, Trimestre, Quadrimestre, Semestre,
	Estacao_Ano, Ano, Feriado_Nacional, Nome_Feriado)
SELECT
	YEAR(d.D) * 10000 + MONTH(d.D) * 100 + DAY(d.D),
	d.D,
	DAY(d.D),
	DATEPART(DAYOFYEAR, d.D),
	w.DS,
	CHOOSE(w.DS, 'Segunda-feira', 'Terca-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sabado', 'Domingo'),
	CASE WHEN w.DS IN (6, 7) THEN 1 ELSE 0 END,
	CASE WHEN d.D = EOMONTH(d.D) THEN 1 ELSE 0 END,
	DATEPART(ISO_WEEK, d.D),
	YEAR(DATEADD(DAY, 26 - DATEPART(ISO_WEEK, d.D), d.D)),   -- ano ISO da semana
	MONTH(d.D),
	CHOOSE(MONTH(d.D), 'Janeiro', 'Fevereiro', 'Marco', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto',
		'Setembro', 'Outubro', 'Novembro', 'Dezembro'),
	YEAR(d.D) * 100 + MONTH(d.D),
	(MONTH(d.D) - 1) / 3 + 1,
	(MONTH(d.D) - 1) / 4 + 1,
	(MONTH(d.D) - 1) / 6 + 1,
	CASE                                                     -- datas fixas (ver 02_modelo_dimensional_dicionario_scd.md)
		WHEN MONTH(d.D) * 100 + DAY(d.D) BETWEEN 320 AND 620 THEN 'Primavera'
		WHEN MONTH(d.D) * 100 + DAY(d.D) BETWEEN 621 AND 922 THEN 'Verao'
		WHEN MONTH(d.D) * 100 + DAY(d.D) BETWEEN 923 AND 1220 THEN 'Outono'
		ELSE 'Inverno'
	END,
	YEAR(d.D),
	CASE WHEN fe.D IS NULL THEN 0 ELSE 1 END,
	fe.Nome
FROM #Dias d
CROSS APPLY (SELECT (DATEDIFF(DAY, '19000101', d.D) % 7) + 1 AS DS) w   -- 1900-01-01 foi segunda-feira
LEFT JOIN #Feriados fe ON fe.D = d.D
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Data x WHERE x.SK_Data = YEAR(d.D) * 10000 + MONTH(d.D) * 100 + DAY(d.D));

DROP TABLE #Dias, #Pascoa, #Feriados;
```

Total: 42 *scripts* (Staging Area: 22, Data Mart: 11, Queries: 9).

# Glossário

| Termo | Significado |
|---|---|
| BK | Chave de negócio (*business key*): a chave do registo na origem |
| SK | Chave substituta (*surrogate key*) da dimensão, gerada no Data Mart; −1 é o membro «Desconhecido» |
| SCD | *Slowly Changing Dimension*: tratamento das alterações aos atributos de uma dimensão |
| Tipo 1 / tipo 2 | Tipo 1: o valor é substituído, sem histórico. Tipo 2: abre-se uma nova versão e a anterior fecha-se, com histórico |
| Versão corrente | Versão da dimensão com `Versao_Atual = 1` e `Data_Fim` nula |
| Staging | Base de dados intermédia com a cópia da origem e as rejeições, esvaziada em cada execução |
| DQP | *Data Quality Problems*: tabela `dqp_<origem>` onde ficam os registos rejeitados, com a regra e o motivo |
| R01 a R11 | Regras de qualidade de dados (R01 duplicados, R02 valores opcionais inválidos, R03 zona em falta, R04 atributos do produto em falta, R08 fatura que aponta para um registo rejeitado, R06, R07 e R11 coerência dos valores da fatura) |
| Dimensão degenerada | Atributo do facto sem dimensão própria (o número da fatura) |
| Facto de conversão de moeda | Tabela de factos com a taxa de câmbio por dia e par de moedas (`Fact_Taxa_Cambio`) |
| Drill down / roll up | Passar a um nível mais detalhado / mais agregado de uma hierarquia |
| Idempotente | Executar duas vezes dá o mesmo resultado que uma |
| Execute SQL Task | Tarefa do SSIS que executa um *script* SQL |
| Sinónimo | Nome alternativo, na base do Data Mart, para uma tabela da Staging |
