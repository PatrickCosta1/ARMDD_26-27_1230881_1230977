# 07. Data Mart físico: instalação, validação e testes

> Responsável: Leonor (A) · Fase 2 e Parte 2 · Esquema dimensional executável

## 1. Scripts e ordem de execução

No projeto SSIS (`ssis/MoreRhythm_DW/SQL Scripts/`) o DDL está **partido em um script por tabela**, todos idempotentes (só `IF NOT EXISTS`, nunca apagam nem esvaziam), como no laboratório. O pacote `Criar_DM` corre a pasta `Data Mart` por ordem alfabética:

| Ordem | Script | Função |
|---|---|---|
| 1 | `Data Mart\CreateDimCliente.sql`, `CreateDimData.sql`, `CreateDimFornecedor.sql`, `CreateDimFuncionario.sql`, `CreateDimMoeda.sql`, `CreateDimProduto.sql`, `CreateDimZona.sql` | Uma dimensão por script; as quatro com SCD têm um índice não agrupado na chave de negócio. `Dim_Zona` é partilhada por clientes e fornecedores (decisão D1) |
| 2 | `Data Mart\CreateFactTaxaCambio.sql`, `CreateFactVendas.sql` | Tabelas de factos. `Fact_Taxa_Cambio` leva as suas FK; `Fact_Vendas` não (ver abaixo) e tem os índices de coluna única |
| 3 | `Data Mart\CreateFKDimZona.sql` | FK de `Dim_Cliente` e `Dim_Fornecedor` para `Dim_Zona` (corre depois de todas as tabelas; não é apagada na carga) |
| 4 | `Data Mart\InsertUnknownMembers.sql` | Membros "Desconhecido" (SK −1), a zona primeiro |
| fora de `Criar_DM` | `Queries\DropFKs.sql`, `Queries\CreateFKs.sql` | `Carregar_Fact_Vendas` apaga as FK de `Fact_Vendas` antes da carga e cria-as depois (Execute SQL Tasks, com `IF EXISTS`) |

Para testar fora do SSIS há três ficheiros nesta pasta:

| Ordem | Ficheiro | Função |
|---|---|---|
| 1 | [04_ddl_data_mart.sql](04_ddl_data_mart.sql) | **Gerado** a partir dos scripts acima por [gerar_ddl_dm.py](gerar_ddl_dm.py) (não editar à mão). Cria `MoreRhythm_DM`, tudo, as FK e as moedas EUR/GBP |
| 2 | [05_carga_dim_data_moeda.sql](05_carga_dim_data_moeda.sql) | Popula `Dim_Data` (2020 a 2035, feriados nacionais, Páscoa calculada) e `Fact_Taxa_Cambio` (EUR para EUR = 1). Idempotente |
| 3 | [06_testes_data_mart.sql](06_testes_data_mart.sql) | 50 testes de chaves, restrições, tipos, calendário e SCD2; os dados de teste são revertidos (`ROLLBACK`) |

Exemplo de execução (SQL Server, autenticação Windows). O nome da base de dados e o intervalo de anos são parâmetros SQLCMD; nada tem caminhos absolutos:

```bash
sqlcmd -S <servidor> -E -b -i 04_ddl_data_mart.sql
sqlcmd -S <servidor> -E -b -v DM_DB=MoreRhythm_DM ANO_INICIO=2020 ANO_FIM=2035 -i 05_carga_dim_data_moeda.sql
sqlcmd -S <servidor> -E -b -v DM_DB=MoreRhythm_DM -i 06_testes_data_mart.sql
```

O `04_ddl_data_mart.sql` cria `MoreRhythm_DM` por omissão; o nome é configurável no projeto SSIS (parâmetro `DataMartDBName`) e, nos scripts, basta substituí-lo.

## 2. Estruturas criadas

- 6 dimensões (`Dim_Data`, `Dim_Zona`, `Dim_Cliente`, `Dim_Produto`, `Dim_Fornecedor`, `Dim_Funcionario`), mais `Dim_Moeda`. `Dim_Cliente` e `Dim_Fornecedor` ligam a `Dim_Zona` por `SK_Zona` (atributo de tipo 2).
- 2 tabelas de factos: `Fact_Vendas`, à granularidade de linha de fatura, com 7 chaves estrangeiras e chave primária composta pelas chaves das dimensões (a data da fatura em primeiro lugar) e pela fatura (dimensão degenerada); e `Fact_Taxa_Cambio` (tabela de factos de conversão de moeda), com 3 chaves estrangeiras (`SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`) e a medida `Taxa_Cambio`.
- Estruturas SCD: `Data_Inicio`, `Data_Fim` (NULL na versão corrente, convenção do laboratório), `Versao_Atual`, restrição de vigência e índice não agrupado na chave de negócio. **Sem hashes**: a deteção de alterações é do componente Slowly Changing Dimension (ver [02, §5](02_modelo_dimensional_dicionario_scd.md)).

## 3. Alterações ao DDL na Parte 2 (e porquê)

Resposta aos apontamentos do docente à primeira parte e às aulas de laboratório:

| Alteração | Motivo |
|---|---|
| Sem `SK_Venda`; PK do facto composta pelas chaves das dimensões e `Numero_Fatura` | A chave do facto é o conjunto das FK (aula de modelação). Unicidade verificada na origem (93 linhas, 93 pares fatura + produto) |
| Retirados do facto: `BK_Cliente_Origem` (e o seu índice), a taxa de câmbio, o identificador de lote e o resumo da linha | Apontamento do docente: o facto de vendas não guarda a taxa nem metadados do ETL; a idempotência vem dos Lookups da carga |
| Acrescentados `Valor_Total` e `Valor_Total_EUR` | Valor total = líquido + IVA + frete; a soma por fatura reconcilia com `invoices.final_total` |
| `Dim_Taxa_Cambio` passa a `Fact_Taxa_Cambio` (`SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`, `Taxa_Cambio`) | Apontamento do docente; é a *currency conversion fact table* da aula. Todas as combinações nos dois sentidos. Já não há FK composta do facto de vendas para a taxa |
| Retirados os resumos das dimensões | Apontamento do docente (a aula de ETL reserva o *hash* para extrações sem datas de auditoria) |
| `Data_Fim` NULL na versão corrente; sem `1900-01-01` nem `9999-12-31` | Convenção do laboratório, exigida pelo assistente do componente SCD. `CK_Dim_*_Vigencia` impõe versão corrente ⇔ `Data_Fim` NULL |
| Índice não agrupado na BK de cada dimensão SCD (em vez dos índices filtrados) | Obrigatório no laboratório (sem ele, 140 mil linhas demoraram cerca de uma hora). Os índices filtrados também falhavam quando corridos por ferramentas que têm `QUOTED_IDENTIFIER` desligado |
| Nova `Dim_Zona` (`SK_Zona`, `BK_Zona`, `Zona`, `Pais`), partilhada; `Dim_Cliente` e `Dim_Fornecedor` trocam `Zona` e `Pais` por `SK_Zona` com FK | Decisão D1 do grupo, resposta ao apontamento do docente sobre hierarquias por chave estrangeira; resolve também «zona do cliente» contra «zona do fornecedor» |
| Um índice de coluna única por FK do facto; o da data da fatura é a própria PK | Aula de otimização |
| FK de `Fact_Vendas` criadas depois da carga e apagadas antes (`CreateFKs.sql`, `DropFKs.sql`) | Padrão do laboratório (carga mais rápida) |
| Um script por tabela, idempotente, sem `GO` nem `USE` | Padrão do laboratório (Execute SQL Task dentro de um Foreach File Enumerator) |
| `Dim_Funcionario.Email` aceita `NULL` | Os funcionários 2 e 5 têm emails com dois `@`; a regra R02 trata-os como ausentes |
| `Dim_Fornecedor.Zona` é `NOT NULL` | Um fornecedor sem zona é rejeitado (R03), como um cliente sem zona; a análise 10 depende dela. Na amostra são os fornecedores 3 e 13, sem produtos nem vendas |
| `BK_Cliente` e `BK_Fornecedor` para `numeric(10,0)`; `BK_Funcionario` e `BK_Chefe` para `numeric(6,0)` | Alinhar com os tipos da origem |
| `CK_Fact_Fatura_Dia`, `CK_Taxa_Positiva` | A data da fatura é sempre uma data real; a taxa é positiva |

## 4. Resultados dos testes

Executados em SQL Server local, numa base de dados descartável (criada, testada e removida). Resultado: **50 de 50 testes OK**. A segunda execução do script 05 não duplica linhas (5 845 datas e 5 844 taxas EUR para EUR), e o `04_ddl_data_mart.sql` e os scripts da pasta `Data Mart` correm duas vezes seguidas sem erro e sem apagar dados.

| Grupo | O que valida |
|---|---|
| 1. `Dim_Data` | 5 845 linhas (2020 a 2035 + SK −1), sem lacunas; Páscoa de 2024, 2025 e 2026, Sexta-feira Santa e Corpo de Deus de 2025; 13 feriados nacionais em 2025; semana ISO (2025-02-03 a 02-09 é a semana 6 de 2025); ano ISO nas viragens de ano; 12 últimos dias de mês; 26 dias de fim de semana no 2.º trimestre; Primavera de 2025 com 93 dias; semestre, trimestre e quadrimestre |
| 2. Moeda | EUR e GBP existem; EUR para EUR = 1 em todos os dias; sem taxas com GBP até o ETL as carregar |
| 3. SCD2, facto e taxas | A pesquisa por data da fatura devolve a versão certa (Centro em 15/03, Norte em 01/04); uma só versão corrente, com `Data_Fim` NULL; vendas por zona histórica corretas; `SK_Data_Pagamento = −1` resolve para "Sem data"; `Valor_Total` = líquido + IVA + frete; `Fact_Taxa_Cambio` aceita GBP para EUR e o inverso |
| 4. Violações | São rejeitados: PK composta repetida, cliente ou fornecedor com zona inexistente, BK de zona repetida, linha de fatura duplicada, FK inexistente (cliente, data), data de fatura −1, taxa ≤ 0, taxa repetida, moeda de destino inexistente, vigência incoerente nas quatro dimensões SCD (corrente com `Data_Fim`, fechada sem `Data_Fim`, `Data_Fim < Data_Inicio`), data repetida |
| 5. Estrutura | Precisões e escalas da `Fact_Vendas`; 7 FK; nenhuma coluna nulável no facto; PK com 7 colunas e a data primeiro; sem as colunas retiradas; índice na BK das 4 dimensões; índice em cada FK do facto; PK e FK de `Fact_Taxa_Cambio`; FK de cliente e fornecedor para `Dim_Zona` e sem `Zona`/`Pais` nessas dimensões |

## 5. Limitações e pontos em aberto

- As **estações do ano** usam datas fixas (20/03, 21/06, 23/09, 21/12), como no dicionário. Os equinócios e solstícios reais variam um dia entre anos; para as análises (Primavera de 2025) a diferença é nula.
- Os **feriados municipais e a Terça-feira de Carnaval** não estão em `Feriado_Nacional` (não são feriados nacionais obrigatórios).
- `Fact_Taxa_Cambio` só tem EUR para EUR no script 05. As combinações com GBP são carregadas por `Carregar_Fact_Taxa_Cambio` com valores ilustrativos documentados, porque a origem só tem euros.
- Os testes foram escritos contra o DDL, não contra dados reais da `MoreRhythm`. A validação com dados reais (contagens, reconciliação financeira) é feita sobre a carga do SSIS.
