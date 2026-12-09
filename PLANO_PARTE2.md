# Plano da Parte 2 (implementação do armazém de dados)

Grupo 1230881_1230977 (Patrick e Leonor). Escrito a 01/12/2026. **Entrega no Moodle: domingo 13/12/2026, 23h59**, ficheiro `1230881_1230977.zip` (relatório final + projeto Integration Services). Cada dia de atraso custa 20%. Meta interna: **submeter sábado 12/12 ao fim da tarde**; domingo fica só para emergências.

Este plano resulta da leitura do enunciado, dos 8 tutoriais de laboratório, do tutorial de Power BI, do projeto-exemplo `Data Mart.zip`, das aulas teóricas (Topics 1 a 5), dos exercícios práticos e dos apontamentos do docente à Parte 1.

---

## 1. O que os laboratórios ensinam e o que isso muda no nosso trabalho

O docente avalia a Parte 2 contra o que mostrou nas aulas de laboratório. O projeto-exemplo (`Data Mart.zip`) tem esta forma, e a nossa deve ser equivalente:

```
Main.dtsx  ->  Criar SA e tabelas  ->  Criar DM e tabelas  ->  Carregar dimensões temporais
           ->  Carregar dimensões de negócio  ->  Carregar facto  (Execute Package Tasks, DelayValidation = True)
```

| Aula | Técnica ensinada | Onde a usamos | Diferença face à Parte 1 |
|---|---|---|---|
| Ex.1 | Projeto SSIS; pastas `SQL Scripts\Staging Area` e `Data Mart`; **Execute SQL Task** que cria a BD só se não existir; **Foreach File Enumerator** que corre os `CreateXxx.sql`, um por tabela, com `File Connection` cuja `ConnectionString` vem de uma variável; scripts do staging fazem `IF NOT EXISTS ... CREATE ... ELSE TRUNCATE`; scripts do DM só `IF NOT EXISTS` | Pacotes `Criar_SA` e `Criar_DM`. DDL partido em **um script por tabela**, idempotente | Os DDL da Parte 1 são monolíticos (`03`, `05`, `04`) e não são idempotentes. Têm de ser partidos |
| Ex.2 | **Parâmetros de projeto** (`ServerName`, `StagingAreaDBName`, `DataMartDBName`, `PackagePath`); connection managers com **Expressions** (`ServerName`, `InitialCatalog`); criar BD com **ADO.NET** + `EXEC` com `@DBName` mapeado a parâmetro; `master` parametrizado | Requisito explícito do enunciado (sem paths absolutos, 5 nomes configuráveis) | Acrescentam-se `OrigemServerName` e `OrigemDBName` (origem pode estar noutro servidor) |
| Ex.2/3 | `DimTime` e `DimDate` geradas fora (Excel / SSAS wizard), exportadas para CSV, carregadas por **Flat File Source**; padrão "**Is Dim empty?**": Data Flow com Row Count para variável + precedence constraint com expressão | `Carregar_Dim_Data` | Já temos gerador SQL set-based. Mantém-se, dentro de um Execute SQL Task, com a mesma guarda "só se vazia" |
| Ex.4 | Dimensão **SCD** com o componente **Slowly Changing Dimension**: BK, atributos *changing* (tipo 1) e *historical* (tipo 2), `EffectiveDate`/`ExpiredDate` por variável de sistema, `IsCurrent` por Derived Column, **índice não agrupado na BK** (sem ele, 140 mil linhas demoraram ~1 h). Lookups a `DimDate` (SK da data). **Lookup** com `Redirect rows to error output` + **Derived Column** que acrescenta a coluna `DQP` (texto do motivo) + **Union All** + OLE DB Destination na tabela `xxxDQP`. **Conditional Split** "Valid X?" para domínio (ex.: `NumChildren`) | Todas as dimensões SCD2 e todo o tratamento de rejeições | **Sem hash** (apontamento do docente). A deteção de alterações é a do componente SCD. O estado de validação em colunas (`VALID`, `REJECTED`) deixa de ser o mecanismo principal: a rejeição acontece **dentro do fluxo de dados**, no padrão Conditional Split + DQP |
| Ex.5 | Dimensão com várias tabelas de origem: query com junções no OLE DB Source (DimItem = Item + Category + Subcategory + Brand). Dimensão simples sem SCD: **Lookup "Já existe?"** com `Redirect to no match`. **Tabela de apoio** (`StoreName_Lookup`) com script de criação e dados, usada num Lookup | `Dim_Produto` (produto + família + categoria), `Dim_Cliente` (cliente + zona), tabela de taxas de câmbio de apoio | O produto já é montado a partir de 3 tabelas na Parte 1. Passa a ser a query do OLE DB Source |
| Ex.6 | **Facto**: query de origem com junção cabeçalho+linhas; Lookups às dimensões; **para dimensões SCD2 o Lookup usa só a versão corrente** (`WHERE IsCurrent`); falhas de Lookup e `Conditional Split` (ex.: `Amount > 0`) vão para `FactSalesDQP` via Union All; **carga incremental do facto** com Lookup "Fact Already Exists?" (sem correspondência = inserir) e Lookup "Fact Equal?" (sem correspondência = `OLE DB Command` UPDATE parametrizado); **PK do facto = conjunto das chaves** (`DateKey, TimeKey, CardKey, ItemKey, StoreKey`), a fatura é dimensão degenerada; **FK criadas depois da carga e apagadas antes** (Execute SQL Tasks "Drop/Create FactSales PK-FK Constraints", com `IF EXISTS`); frete no cabeçalho é um caso de granularidades diferentes (aula teórica: **alocar**) | `Carregar_Fact_Vendas` | **Muda o facto da Parte 1**: sem `SK_Venda`, PK composta de FK, sem hash, sem ID de lote. A idempotência passa a vir dos Lookups "Já existe?" e "Igual?" |
| Ex.7 | **Implantação**: catálogo `SSISDB`, pasta `ARMDD`, *deploy* do projeto, execução com parâmetros, **Job do SQL Agent** com agenda diária (02:00) | Secção "ETL" do relatório e evidências | Não foi feito na Parte 1. Acrescenta-se |
| Ex.8 | **Duplicados**: `Lookup` (iguais) + **Fuzzy Lookup** contra os existentes (limiar 0,77) + **Fuzzy Grouping** dentro da origem (limiar 0,47), `Conditional Split` pelo sobrevivente (`_key_in = _key_out`), saídas `DuplicatesBetweenSources`, `DuplicatesInsideSource`, `NewCustomers`, colunas `_Similarity_*`. Limiar calibrado "por tentativa e erro" com amostra conhecida | `Detetar_Duplicados_Clientes` (3 pares conhecidos: 10/18, 8/22, 5/26) | Na Parte 1 a deteção foi em T-SQL (Levenshtein). Na Parte 2 tem de ser com Fuzzy Lookup/Grouping. O SQL Server local é **Developer 17.0**, por isso os componentes existem |
| Power BI | Importar tabelas do DM, ver relações, **ocultar chaves** e colunas técnicas (`EffectiveDate`, `IsCurrent`), renomear, **não somar** colunas de data/código, **ordenar** `MonthName` por `Month` e `DayOfWeek` por `DayNumberOfWeek`, **hierarquias** (Categoria > Subcategoria > Item, Ano > Semestre > Trimestre > Mês), matriz com *drill down/roll up*, slicers, treemap, etc. | As 20 análises | A matriz de requisitos da Parte 1 já indica DD/RU por análise |
| Teórica Optimization | Índice B-tree na PK do facto com a **chave de data em primeiro lugar**; índice de coluna única em cada FK do facto; particionar o facto por data; agregados | Eficiência (requisito do enunciado) e secção de melhoramentos | Reordenar a PK do facto: `SK_Data_Fatura` primeiro |
| Teórica ETL | **CRC/hash só para extração estática sem datas de auditoria**; a origem tem `create_date/last_update_date`, logo extração incremental por data. Pipeline de chaves de substituição; ordem: dimensões antes dos factos | Justifica retirar o hash | Confirma o apontamento do docente |
| Teórica Modelação | PK do facto = (sub)conjunto das FK; **resistir ao snowflake** (dimensões desnormalizadas, hierarquias dentro da dimensão); alocação de custos de cabeçalho; **moeda**: valor local + valor na moeda padrão + `DimCurrency` e **tabela de factos de conversão de moeda** | Modelo final | A `Fact_Taxa_Cambio` pedida pelo docente é a "currency conversion fact table" da aula |

### Convenções do laboratório que adotamos (e as que mantemos nossas)

- Mantemos os nomes da Parte 1 (`Dim_Cliente`, `SK_`, `BK_`, `Data_Inicio`, `Data_Fim`, `Versao_Atual`). O que importa é o mecanismo, não o nome.
- **SCD2 como no laboratório**: `Data_Inicio` preenchida na criação da versão, `Data_Fim` **NULL** na versão corrente, `Versao_Atual` preenchida por Derived Column. Isto substitui a convenção da Parte 1 (primeira versão em `1900-01-01`, fim `9999-12-31`, CHECKs e índices filtrados), que não é compatível com o assistente do componente SCD. Os factos ligam sempre à versão corrente, como no Ex.6.
- DQP: cada tabela `dqp_*` é a tabela de staging + coluna `DQP nvarchar(100)` (motivo). Já existe assim na Parte 1.

---

## 2. Apontamentos do docente à Parte 1 e o que fazer com cada um

| # | Apontamento | Ação | Dono | Ficheiros |
|---|---|---|---|---|
| A1 | `SK_Venda` como PK está mal. A PK do facto é o conjunto das FK | Remover `SK_Venda`. PK composta: `SK_Data_Fatura, SK_Cliente, SK_Produto, SK_Fornecedor, SK_Funcionario, SK_Moeda, Numero_Fatura` (dimensão degenerada). **Teste obrigatório** de unicidade na origem (na amostra, 93 linhas = 93 pares fatura+produto). Se falhar, acrescentar `Numero_Linha` | Leonor (DDL), Patrick (carga) | `CreateFactVendas.sql`, dicionário |
| A2 | Arquitetura: trocar "validação/corrigido" por **limpeza e carregamento** | Redesenhar o diagrama: Origem, Staging (extração), **Limpeza e Carregamento** (SSIS), Data Mart, **Exploração (Power BI)** | Patrick | `relatorio/diagrama_arquitetura.svg`, secção Arquitetura |
| A3 | Falta *frontend* de exploração: análises em Power BI | Acrescentar camada Power BI à arquitetura e ao relatório | Patrick | idem |
| A4 | Tirar "DQP" e "Fact Vendas" do diagrama de arquitetura | Diagrama a nível de componentes (sem nomes de tabelas) | Patrick | idem |
| A5 | `Dim_Taxa_Cambio` passa a **`Fact_Taxa_Cambio`** | FK: `SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`; medida `Taxa_Cambio`. Todas as combinações nos dois sentidos (aula). Remove-se a FK composta do facto de vendas para a taxa | Leonor | DDL, dicionário, SVG |
| A6 | Facto de vendas: remover `BK_Cliente_Origem` e `Taxa_Cambio` | Remover as duas colunas e o índice `IX_Fact_Cliente_Origem` | Leonor | DDL |
| A7 | Frete: atenção a que a **soma das proporções dá o total** | `ROUND(shipping_cost * line_total / soma, 6)` com **resíduo na última linha**; teste: soma por fatura = `shipping_cost`; caso `soma = 0`: divisão igual; arredondamento a 6 casas e aos cêntimos depois da conversão | Patrick (carga), Leonor (teste) | query de extração do facto, `Reconciliacao.sql` |
| A8 | Facto: falta **valor total** | `Valor_Total = Valor_Liquido + Valor_IVA + Frete_Alocado` e `Valor_Total_EUR`. Reconcilia com `invoices.final_total` | Leonor (DDL), Patrick (carga) | DDL, dicionário, matriz |
| A9 | Facto: remover `ID_Lote_ETL` | Remover | Leonor | DDL |
| A10 | **Hierarquias por chave estrangeira** | **Ambíguo.** Ver decisão D1 | Ambos | dimensões |
| A11 | **Não usar hash** para mudanças | Remover `Hash_SCD1`, `Hash_SCD2`, `Hash_Linha`. Deteção de alterações: componente SCD nas dimensões e Lookup "Igual?" no facto | Leonor (DDL), Patrick (facto) | DDL, dicionário, protótipo |

Consequências em cadeia: o protótipo T-SQL (`prototipo-carga/`) e o seu `README` descrevem hashes e `SK_Venda`. Passam a evidência histórica e levam uma nota no topo. Os testes `06_testes_data_mart.sql` e `03_testes_scd_e_duplicados.sql` mudam (Leonor).

---

## 3. Decisões em aberto

| Id | Decisão | Recomendação | Prazo | Quem decide |
|---|---|---|---|---|
| **D1** | "Hierarquias por chave estrangeira": **DECIDIDO a 01/12 (Patrick): avançar com a recomendação.** `Dim_Zona` separada (partilhada por clientes e fornecedores, ligada por FK); Família e Categoria ficam dentro de `Dim_Produto`. Email ao docente enviado/por enviar; se a resposta mudar o desenho, o custo é ≈ 4 h | Opção (B) só para Zona | feito | Patrick |
| D2 | Ficheiro de parametrização: parâmetros de projeto (`Project.params`) ou `.dtsConfig` | Parâmetros de projeto, como o Ex.2, mais `Project.params` versionado no repositório | já decidido | |
| D3 | Convenção SCD2 do laboratório (`Data_Fim` NULL) em vez da da Parte 1 | Laboratório (ver §1) | já decidido | |
| D4 | Onde acontece a limpeza: **DECIDIDO a 01/12.** Dentro dos fluxos de carga (Conditional Split + DQP, Ex.4/6). O staging simplifica-se ao padrão do laboratório: `stg_<origem>` = cópia exata da origem (sem colunas técnicas, sem `validation_status`, sem `raw_row_hash`), esvaziada em cada execução; `dqp_<origem>` = colunas da origem + `DQP_Regra`, `DQP`, `DQP_Data`, **não** esvaziada; `stg_load_control` (limite da extração incremental) e `stg_customer_duplicate_groups` persistentes | Simplificar | feito | Patrick |
| D5 | Tabelas `purchases`, `purchases_lines`, `stocks_movements` | A Parte 1 diz que estão no staging e a R05 usa `purchases_lines`. Extraem-se por cópia direta (esforço baixo), não alimentam o DM de vendas | já decidido | |
| D6 | Volume: a amostra tem 37 faturas e 93 linhas, o enunciado diz que o volume real é "bastante elevado" | Gerador de dados sintéticos **só numa base descartável** para medir tempos e justificar a eficiência (tarefa L17, opcional) | seg 07/12 | Leonor |

---

## 4. Arquitetura final do projeto SSIS

Pasta `ssis/MoreRhythm_DW/` (dono único dos ficheiros partilhados: **Patrick**).

| Ficheiro / pacote | Conteúdo | Dono |
|---|---|---|
| `Project.params` | `OrigemServerName`, `OrigemDBName`, `ServerName` (SA e DM), `StagingAreaDBName`, `DataMartDBName`, `PackagePath` | Patrick |
| `Origem.conmgr`, `StagingArea.conmgr`, `DataMart.conmgr`, `master.conmgr` | OLE DB/ADO.NET, `ServerName` e `InitialCatalog` por Expression | Patrick |
| `Main.dtsx` | Execute Package Tasks pela ordem abaixo, `DelayValidation = True`, restrições de precedência | Patrick |
| `Criar_SA.dtsx` | Cria a BD (ADO.NET, `@DBName`), Foreach sobre `SQL Scripts\Staging Area` | Patrick |
| `Criar_DM.dtsx` | Cria a BD, Foreach sobre `SQL Scripts\Data Mart` | Leonor |
| `Extrair_Origem.dtsx` | 12 fluxos origem para `stg_*`, extração incremental por `last_update`, registo do lote | Patrick |
| `Detetar_Duplicados_Clientes.dtsx` | Lookup, Fuzzy Lookup, Fuzzy Grouping, mapa de duplicados | Patrick |
| `Carregar_Dim_Zona.dtsx` | **Acrescentado a 08/12 (lacuna da D1).** `stg_zones` → `Dim_Zona` (tipo 1: o nome corrige-se, não há versões), `Pais` derivado (`Espanha` se a zona é Espanha, senão `Portugal`), Lookup "já existe?" na BK. Corre antes de todas as dimensões que usam `SK_Zona` | Patrick |
| `Carregar_Dim_Data.dtsx` | Guarda "está vazia?", geração do calendário, `Dim_Moeda` | Leonor |
| `Carregar_Fact_Taxa_Cambio.dtsx` | Taxas EUR/GBP em todas as combinações, por dia | Leonor |
| `Carregar_Dim_Funcionario.dtsx`, `Carregar_Dim_Fornecedor.dtsx`, `Carregar_Dim_Produto.dtsx` | SCD, DQP | Leonor |
| `Carregar_Dim_Cliente.dtsx` | SCD, DQP, cliente consolidado | Patrick |
| `Carregar_Fact_Vendas.dtsx` | Query com frete alocado, Lookups, DQP, incremental, Drop/Create FK | Patrick |
| `SQL Scripts\Staging Area\*.sql` | um por tabela, `IF NOT EXISTS ... ELSE TRUNCATE` | Patrick |
| `SQL Scripts\Data Mart\*.sql` | um por tabela, só `IF NOT EXISTS`, índice não agrupado na BK | Leonor |
| `SQL Scripts\Queries\*.sql` | queries dos OLE DB Source (versionadas para o relatório) | quem escreve o pacote |

**Ordem em `Main`:** `Criar_SA` → `Criar_DM` → `Carregar_Dim_Data` → `Carregar_Fact_Taxa_Cambio` → `Extrair_Origem` → `Carregar_Dim_Zona` ∥ `Detetar_Duplicados_Clientes` → `Carregar_Dim_Funcionario` ∥ `Carregar_Dim_Fornecedor` ∥ `Carregar_Dim_Produto` → `Carregar_Dim_Cliente` → (Drop FK) `Carregar_Fact_Vendas` (Create FK).

**Regra para evitar conflitos:** cada `.dtsx` tem um só autor. `.dtproj`, `Project.params` e `.conmgr` só o Patrick edita. No commit P02 o Patrick adiciona **todos os pacotes vazios** ao `.dtproj`, para a Leonor só substituir o conteúdo dos dela.

---

## 5. Convenções de trabalho no repositório

1. **Um commit = uma alteração lógica.** Teto: 6 ficheiros e ~400 linhas alteradas. Exceções: scripts SQL pequenos e homogéneos (até 20 ficheiros e 800 linhas) e documentos. Cada `.dtsx` vai **sozinho** num commit (é XML ilegível; a mensagem lista os componentes).
2. **Mensagem em português**, no imperativo ou descritiva, com prefixo do tema: `SSIS:`, `Modelo:`, `Testes:`, `Power BI:`, `Relatório:`, `Docs:`.
3. **Antes de cada commit:** `git pull --rebase`, abrir o projeto no Visual Studio e garantir *build* sem erros, correr o teste indicado na coluna "Verificação".
4. **Ramos curtos** `p-<tema>` e `l-<tema>`, fundidos por *pull request* no mesmo dia. A outra pessoa revê (basta ler a descrição e correr o teste). Isto deixa as revisões visíveis no histórico.
5. **Nunca** commitar: `bin/`, `obj/`, `.vs/`, `*.dtproj.user`, `*.ispac` (só no ZIP final), bases de dados, palavras-passe. O `.gitignore` é atualizado no P01.
6. **Bases só descartáveis** para testes destrutivos (`tmp_*` na instância `localhost\MSSQLSERVER26`). A `MoreRhythm` só se lê.
7. Registo diário no `ESTADO_PATRICK.md` (local, ignorado) e a Leonor no equivalente dela.

### Contagem prevista de commits

| | Patrick | Leonor |
|---|---:|---:|
| Infraestrutura e scripts | 6 | 6 |
| Pacotes SSIS | 11 | 8 |
| Testes e evidências | 3 | 6 |
| Power BI | 5 | 5 |
| Relatório e entrega | 6 | 6 |
| **Total** | **31** | **31** |

Carga estimada: Patrick ~78 h, Leonor ~82 h (por tarefa abaixo, com folga). Equilíbrio: o Patrick tem o facto e os duplicados (mais difícil em SSIS); a Leonor tem o modelo, as 3 dimensões, os testes e as análises 6 a 10 (as de roll up/drill down mais finas).

---

## 6. Calendário

| Dia | Data | Patrick | Leonor | Marco do dia |
|---|---|---|---|---|
| D1 | ter 01/12 | P01 plano e `.gitignore`; email ao docente (D1) | ler o plano; responder às decisões | Plano aceite pelos dois |
| D2 | qua 02/12 | P02 esqueleto SSIS; P03 a P05 scripts do staging | L01 a L04 modelo corrigido e scripts do DM | **Esqueleto no `main`** (a Leonor faz pull) |
| D3 | qui 03/12 | P06 `Criar_SA`; P07 e P08 extração | L05 `Criar_DM`; L06 testes DDL; L07 `Dim_Data` | **BD criadas por SSIS a partir do zero** |
| D4 | sex 04/12 | P09 lote; P10 docs; P11 duplicados | L08 `Fact_Taxa_Cambio`; L09 docs; L10 funcionário | Decisão D1; **staging carregado com dados reais** |
| D5 | sáb 05/12 | P12 limiares; P13 `Dim_Cliente` | L11 fornecedor; L12 testes SCD; L13 produto | 4 dimensões carregam |
| D6 | dom 06/12 | P14 DQP cliente; P15 query do facto | L14 testes SCD produto; L15 reconciliação | Query do facto reconcilia |
| D7 | seg 07/12 | P16 a P18 facto | L16 incremental; L17 volume; L18 implantação | **Facto carrega e é idempotente** |
| D8 | ter 08/12 (feriado) | P19 `Main`; P20 execução ponta a ponta; P21 a P22 análises 1 a 5 | L19 modelo Power BI; L20 e L21 análises 6 a 10 | **`Main` corre do zero 2 vezes**; modelo Power BI pronto |
| D9 | qua 09/12 | P23 a P25 análises livres 11 a 15; consultas | L22 a L24 análises livres 16 a 20; consultas | 20 análises feitas |
| D10 | qui 10/12 | P26 e P27 relatório (arquitetura, staging, ETL) | L25 a L27 relatório (modelo, mapeamentos, SCD, testes) | Relatório completo em rascunho |
| D11 | sex 11/12 | P28 análises no relatório; P29 revisão cruzada | L28 análises no relatório; L29 melhoramentos; L30 revisão cruzada | **Congelamento**: sem alterações a SSIS/SQL |
| D12 | sáb 12/12 | P30 ZIP; P31 verificação da entrega | L31 verificação, ensaio da discussão | **Submeter no Moodle** |
| D13 | dom 13/12 | só emergência | só emergência | Prazo 23h59 |

### Calendário revisto a 08/12 (D8)

Estado: P01 a P09 feitos (03/12). Nada novo no `main` desde então; a Leonor tem L07 e L08 em ramos (04/12) e L09 a L31 por fazer. Mantêm-se o congelamento (sex 11/12) e a submissão (sáb 12/12).

| Dia | Patrick | Depende da Leonor? |
|---|---|---|
| ter 08/12 | P11 e P12 duplicados; P13a `Dim_Zona`; P19 `Main` (já feito localmente); P09a | não |
| qua 09/12 | P13 e P14 `Dim_Cliente`; P15 frete e teste; P10 | não |
| qui 10/12 | P16 a P18 facto; P20 evidências | **sim**: dimensões Funcionário, Fornecedor, Produto, Data e Moeda carregadas |
| sex 11/12 | Power BI (análises 1 a 5 e 11 a 15); relatório; **congelamento** | sim: DM carregado |
| sáb 12/12 | ZIP e verificação; submeter | |

Se na quarta 09/12 ao fim do dia a Leonor não tiver as dimensões Funcionário, Fornecedor e Produto, o Patrick assume-as (≈ 20 h) e o plano reduz-se: sem L17 (volume) e com análises livres mais simples.

**Gates (se falhar, avisar o outro de imediato e reajustar):**

- G1 (qua 02/12 noite): esqueleto SSIS no `main`.
- G2 (qui 03/12 noite): `Main` com `Criar_SA` + `Criar_DM` cria as duas BD e todas as tabelas, duas execuções seguidas sem erro.
- G3 (sex 04/12 noite): `Extrair_Origem` enche o staging (contagens iguais à origem: 37 faturas, 93 linhas, 26 clientes...).
- G4 (dom 06/12 noite): quatro dimensões carregam, SCD testado.
- G5 (seg 07/12 noite): facto carrega, 2.ª execução não altera nada.
- G6 (qua 09/12 noite): 20 análises feitas.
- G7 (sex 11/12 noite): congelamento.

---

## 7. Plano do Patrick

### 7.1 Tarefas

| Id | Tarefa | O que fazer, em concreto | Horas |
|---|---|---|---:|
| PT1 | Esqueleto SSIS | Criar projeto *Integration Services Project* `MoreRhythm_DW` em `ssis/`. `Project.params` com 6 parâmetros (ver §4). 4 connection managers com Expressions (`ServerName`, `InitialCatalog`). Pastas `SQL Scripts\Staging Area`, `Data Mart`, `Queries`. Todos os pacotes da §4 criados vazios e adicionados ao projeto | 3 |
| PT2 | Scripts do staging | Partir `mappings/03` e `05` em 1 script por tabela (12 `stg_*`, 6 `dqp_*`, `stg_load_control`, `stg_customer_duplicate_groups`). Padrão do Ex.1: `IF NOT EXISTS(...) CREATE TABLE ... ELSE TRUNCATE TABLE`. Decidir D4 (retirar colunas de estado que o ETL não usa) e ajustar `06_testes_staging.sql` | 5 |
| PT3 | `Criar_SA` | Execute SQL Task (ADO.NET, ligação `master`) com `IF NOT EXISTS ... EXEC('CREATE DATABASE ' + @DBName)`, parâmetro mapeado a `StagingAreaDBName`. Foreach File Enumerator com `Directory` = `@[$Project::PackagePath] + "\\SQL Scripts\\Staging Area"` e `*.sql`, variável `SAScriptFilename`. Execute SQL Task com File Connection cuja `ConnectionString` usa a variável. `DelayValidation = True` | 3 |
| PT4 | `Extrair_Origem` | 1 sequência "Preparar" (Execute SQL: abrir lote em `stg_load_control`, devolver `load_id` e a data da última extração bem-sucedida para variáveis). 12 Data Flows: OLE DB Source (query com `WHERE last_update_date > ? OR create_date > ?` nas tabelas com auditoria; nas de referência sem auditoria, cópia total) → Derived Column (colunas técnicas: `load_id`, `source_pk`, `extracted_at`) → OLE DB Destination (*fast load*, *table lock*, `Rows per batch`). As 7 tabelas de referência em paralelo. Faturas e linhas: extrair as **linhas de todas as faturas cujo cabeçalho ou linha mudou** (uma mudança de frete reparte-se por todas as linhas). Row Count para variável por fluxo. Execute SQL final: fechar lote com contagens. **Acrescentado a 08/12:** se um fluxo falhar, o lote fica `FAILED` (handler `OnError` ao nível do pacote com `error_message`), nunca `RUNNING` para sempre | 10 |
| PT5 | Duplicados de clientes | Seguir o Ex.8: Source `stg_customers` → Lookup contra a `Dim_Cliente` corrente por nome normalizado (iguais) → Fuzzy Lookup (nome, NIF, morada, cidade; limiar inicial 0,77) → Conditional Split por `_Similarity`. Fuzzy Grouping dentro do lote (limiar inicial 0,47) → Conditional Split sobrevivente (`_key_in = _key_out`). Saídas: `stg_customer_duplicate_groups` (BK do duplicado → BK do sobrevivente, com `_Similarity`) e clientes novos. Como o staging é incremental e esvaziado em cada execução, o Fuzzy Grouping vê só o lote atual e o Fuzzy Lookup compara o lote com a `Dim_Cliente` corrente; a decisão fica em `stg_customer_duplicate_groups` (persistente). **Os dois componentes Fuzzy constroem-se no Visual Studio** (o XML escreve-se mal à mão); o resto é gerado. **Calibrar** os limiares para identificar **exatamente** os 3 pares conhecidos (10/18, 8/22, 5/26) e nenhum falso positivo nos 23 restantes. Guardar a evidência | 8 |
| PT6 | `Carregar_Dim_Cliente` | Source: `stg_customers` + `zones` (+ mapa de duplicados: o cliente carrega com a BK do sobrevivente). Conditional Split de domínio (R02: NIF vazio/zeros → `N/D`; R03: zona em falta → rejeitar). Lookup à zona (falha → DQP). Componente **Slowly Changing Dimension**: BK = `BK_Cliente`; *changing* (tipo 1): nome, NIF, contacto, email, telefone, telemóvel, morada, código postal, dias de pagamento; *historical* (tipo 2): cidade, zona, país, tipo de cliente, segmento, vendedor. `Data_Inicio`/`Data_Fim` por variável de sistema, `Versao_Atual` por Derived Column. Destino de erros: Derived Column `DQP` + Union All + `dqp_customers`. Índice não agrupado na BK (já no DDL da Leonor). **Acrescentado a 08/12:** antes, `Carregar_Dim_Zona` (+2 h) carrega a `Dim_Zona` | 10 |
| PT7 | `Carregar_Fact_Vendas` | **(a)** Query do OLE DB Source: faturas + linhas, frete alocado com `ROUND(shipping_cost * line_total / NULLIF(SUM(line_total) OVER(PARTITION BY fatura),0), 6)` e resíduo na última linha (`ROW_NUMBER() OVER(... ORDER BY invoice_line_stamp_id DESC)`), divisão igual se a soma for 0. **(b)** Conditional Splits: R06 (quantidade × preço ≠ total da linha, tolerância 0,01), R07 (total de produtos do cabeçalho ≠ soma das linhas), R11 (total final). **(c)** Lookups às dimensões, **só versão corrente** (`WHERE Versao_Atual = 1`): Data (fatura e pagamento), Cliente (BK consolidada), Produto, Fornecedor (do produto; `-1` se sem fornecedor), Funcionário, Moeda, e **taxa de câmbio** em `Fact_Taxa_Cambio`. Falhas → Derived Column `DQP` → Union All → `dqp_invoices_lines`. R08: fatura só carrega se todas as linhas resolverem. **(d)** Derived Column: `Valor_*_EUR = ROUND(valor * taxa, 6)`, `Valor_Total` e `Valor_Total_EUR`. **(e)** "Já existe?" Lookup por chave natural do facto (`Numero_Fatura` + `BK_Linha_Fatura`): sem correspondência → inserir (OLE DB Destination fast load). Com correspondência → "Igual?" Lookup por medidas: sem correspondência → `OLE DB Command` UPDATE parametrizado. **(f)** Execute SQL antes (apagar FK, `IF EXISTS`) e depois (criar FK). Nota: um facto já carregado **não é re-apontado** quando a dimensão muda de versão (a SK fica a da versão válida na venda) | 14 |
| PT8 | `Main` e parâmetros | Execute Package Tasks pela ordem da §4, `DelayValidation = True`, precedências, `FailPackageOnFailure`. Testar mudar os 6 parâmetros (outro servidor, outros nomes de BD) e correr do zero | 3 |
| PT9 | Execução ponta a ponta | Do zero, 2 vezes seguidas; alterar a origem (numa cópia) e voltar a correr. Registar contagens, tempos, capturas | 3 |
| PT10 | Power BI, análises 1 a 5 e livres 11 a 15 | Ver §9. Cada análise: visual, hierarquia usada, consulta SQL equivalente em `powerbi/consultas/ANxx.sql`, captura | 8 |
| PT11 | Relatório | Secções 2 (arquitetura final e diagrama), 4 (staging final), 6 (ETL extração e limpeza), 7b (carga do facto e frete), análises do Patrick, entrega. Ver §10 | 8 |
| PT12 | Entrega | `entrega/gerar_zip.ps1`, ZIP `1230881_1230977.zip`, verificação em máquina limpa (pasta nova), permissões do docente no GitHub, nome do repositório | 3 |
| | **Total** | | **78**, a repartir por 12 dias (≈ 6,5 h/dia) |

> Nota: o total de horas do Patrick (78) inclui folga para erros do Visual Studio. O mesmo vale para a Leonor (§8).

### 7.2 Commits do Patrick

Legenda do tamanho: **F** = ficheiros, **L** = linhas alteradas (aproximado; `.dtsx` entre parênteses).

| Id | Dia | Mensagem | Ficheiros | Tam. | Verificação antes de commitar |
|---|---|---|---|---|---|
| P01 | D1 | `Docs: plano da Parte 2 (análise dos laboratórios, divisão, calendário, commits) e .gitignore do projeto SSIS` | `PLANO_PARTE2.md`, `.gitignore` | 2 F, ~650 L | A Leonor leu e confirmou |
| P02 | D2 | `SSIS: esqueleto do projeto (parâmetros, ligações parametrizadas e pacotes vazios)` | `ssis/MoreRhythm_DW.slnx`, `*.dtproj`, `Project.params`, 4 `.conmgr`, 13 `.dtsx` vazios | ~20 F, (~1 500 L) | Abre no VS, *Build* OK, *Test Connection* das 4 ligações com os valores dos parâmetros |
| P03 | D2 | `SSIS: scripts do staging, tabelas de referência (zones, categories, families, suplliers, employees)` | 5 `CreateStage*.sql` | 5 F, ~220 L | Correm duas vezes seguidas sem erro (2.ª trunca) |
| P04 | D2 | `SSIS: scripts do staging, clientes, produtos, faturas e linhas, com as tabelas dqp_` | 4 stg + 4 dqp `.sql` | 8 F, ~330 L | Idem |
| P05 | D2 | `SSIS: scripts do staging, compras, stocks, controlo de lotes e mapa de duplicados` | 3 stg + `stg_load_control` + `stg_customer_duplicate_groups` + `dqp_purchases_lines` + `dqp_suplliers` | 7 F, ~250 L | Idem; `mappings/06_testes_staging.sql` adaptado e a passar |
| P06 | D3 | `SSIS: pacote Criar_SA (cria a BD por parâmetro e executa os scripts da pasta)` | `Criar_SA.dtsx` | 1 F, (~600 L) | Apagar `MoreRhythm_STG` (descartável), correr o pacote: BD e 20 tabelas criadas; correr outra vez: sem erro |
| P07 | D3 | `SSIS: Extrair_Origem, abertura do lote e tabelas de referência` | `Extrair_Origem.dtsx` | 1 F, (~2 500 L) | Contagens no staging = origem para as 7 tabelas |
| P08 | D3 | `SSIS: Extrair_Origem, clientes, produtos, faturas e linhas com extração incremental` | `Extrair_Origem.dtsx` | 1 F, (+~2 500 L) | 37 faturas, 93 linhas, 26 clientes, 67 produtos |
| P09 | D4 | `SSIS: Extrair_Origem, compras, stocks e fecho do lote com contagens` | `Extrair_Origem.dtsx` | 1 F, (+~1 500 L) | `stg_load_control` com contagens certas; 2.ª execução (sem mudanças) extrai 0 faturas |
| P10 | D4 | `Docs: mapeamento origem para staging atualizado (colunas técnicas reais, extração incremental)` | `mappings/source-to-staging.md` | 1 F, ~90 L | Colunas iguais ao DDL |
| P11 | D4 (**feito 08/12**, ver §13) | `SSIS: Detetar_Duplicados_Clientes com Lookup, Fuzzy Lookup e Fuzzy Grouping` | `Detetar_Duplicados_Clientes.dtsx` | 1 F, (~3 000 L) | Corre sem erro; produz `stg_customer_duplicate_groups` |
| P12 | D5 (**feito 08/12**) | `Duplicados: calibração dos limiares contra os 3 pares conhecidos, com evidência` | `docs/duplicados_calibracao.md`, `ssis/tests/duplicados_esperados.sql` | 2 F, ~150 L | Os 3 pares (10/18, 8/22, 5/26) e só esses |
| P13 | D5 (**feito 09/12**) | `SSIS: Carregar_Dim_Cliente com SCD (tipo 1 e 2) e cliente consolidado` | `Carregar_Dim_Cliente.dtsx` | 1 F, (~3 500 L) | 23 clientes distintos na dimensão; alterar a cidade no staging e voltar a correr: 2 versões |
| P13a | D8 (**feito 09/12**) | `SSIS: Carregar_Dim_Zona (stg_zones para Dim_Zona, tipo 1, país derivado)` | `Carregar_Dim_Zona.dtsx` (+ `Main` e `.dtproj`) | 1 F, (~900 L) | 5 zonas + membro desconhecido; 2.ª execução 0 inseridas; mudar o nome de uma zona atualiza sem duplicar |
| P09a | D8 | `SSIS: Extrair_Origem marca o lote como FAILED quando um fluxo falha` | `Extrair_Origem.dtsx` | 1 F | Forçar um erro numa cópia: lote `FAILED` com mensagem |
| P14 | D6 (**feito 09/12**) | `SSIS: Carregar_Dim_Cliente, rejeições R02 e R03 para dqp_customers (Conditional Split, DQP, Union All)` | `Carregar_Dim_Cliente.dtsx` | 1 F, (+~1 800 L) | Cliente sem zona (2 e 20) em `dqp_customers` com a mensagem |
| P15 | D6 (**feito 09/12**) | `SSIS: query de extração do facto com frete alocado (soma das partes igual ao frete)` | `ssis/MoreRhythm_DW/SQL Scripts/Queries/ExtrairFactVendas.sql`, `ssis/tests/frete_soma.sql` | 2 F, ~110 L | Para as 37 faturas, soma alocada = `shipping_cost`, diferença 0,000000 |
| P16 | D7 (**feito 09/12**) | `SSIS: Carregar_Fact_Vendas, origem, regras R06/R07/R11 e lookups das dimensões (versão corrente)` | `Carregar_Fact_Vendas.dtsx` | 1 F, (~4 000 L) | Linhas chegam ao fim do fluxo com todas as SK |
| P17 | D7 (**feito 09/12**) | `SSIS: Carregar_Fact_Vendas, valores em euros, valor total e rejeições para dqp_invoices_lines` | `Carregar_Fact_Vendas.dtsx` | 1 F, (+~2 500 L) | 82 linhas carregadas e 11 rejeitadas (resultado do protótipo da Parte 1) |
| P18 | D7 (**feito 09/12**) | `SSIS: Carregar_Fact_Vendas, carga incremental (já existe, igual, atualização) e FK criadas após a carga` | `Carregar_Fact_Vendas.dtsx` | 1 F, (+~2 500 L) | 2.ª execução: 0 inseridas, 0 atualizadas. Alterar uma quantidade no staging: 1 atualizada |
| P19 | D8 (**feito 09/12**) | `SSIS: pacote Main com a orquestração, parâmetros e precedências` | `Main.dtsx` | 1 F, (~800 L) | Apagar as duas BD, correr `Main`: tudo verde; mudar parâmetros para outro nome de BD e repetir |
| P20 | D8 (**feito 09/12**) | `Docs: evidências da execução ponta a ponta (contagens, tempos, capturas)` | `docs/evidencias_execucao.md`, `docs/img/*.png` | ≤ 6 F, ~120 L | Valores colados dos logs reais |
| P21 | D8 | `Power BI: análises 1 a 3 do enunciado (zona e categoria; frete por cidade e família; quantidades por fornecedor e funcionário)` | `powerbi/analises_patrick.pbix`, `powerbi/consultas/AN01..AN03.sql` | 4 F | Valores do visual = valores da consulta SQL |
| P22 | D8 | `Power BI: análises 4 e 5 do enunciado (cliente e funcionário; último dia do mês com drill down Categoria > Produto)` | `.pbix`, `AN04.sql`, `AN05.sql` | 3 F | Idem |
| P23 | D9 | `Power BI: análises livres 11 a 13 (dificuldade crescente, hierarquias de Data e de Produto)` | `.pbix`, `AN11..AN13.sql` | 4 F | Idem |
| P24 | D9 | `Power BI: análises livres 14 e 15 (roll up por Zona, comparação de períodos)` | `.pbix`, `AN14.sql`, `AN15.sql` | 3 F | Idem |
| P25 | D9 | `Docs: ligação do Power BI ao data mart e decisões de modelação (relações, chaves ocultas, hierarquias)` | `powerbi/LEIA-ME.md` | 1 F, ~60 L | Seguido por quem não conhece o ficheiro |
| P26 | D10 | `Relatório: arquitetura final com camada de exploração e limpeza e carregamento; staging final` | `relatorio/parte2/02_arquitetura.md`, `04_staging.md`, `relatorio/diagrama_arquitetura.svg` | 3 F, ~250 L | Diagrama sem DQP nem Fact Vendas (A4) |
| P27 | D10 | `Relatório: processo ETL de extração, limpeza, duplicados e carga do facto (com capturas)` | `relatorio/parte2/06_etl_extracao_limpeza.md`, `07b_carga_facto.md` | 2 F, ~300 L | Capturas e números iguais aos de P20 |
| P28 | D11 | `Relatório: análises 1 a 5 e 11 a 15 com consultas e resultados` | `relatorio/parte2/08a_analises_patrick.md` | 1 F, ~250 L | Consultas coladas dos ficheiros `AN*.sql` |
| P29 | D11 | `Relatório: ajuste do build para juntar as secções da Parte 2 e gerar o PDF` | `relatorio/build_relatorio.py`, `relatorio/latex/md2tex.py` | 2 F, ~80 L | PDF gerado, sem avisos |
| P30 | D12 | `Entrega: script que gera o ZIP (relatório e projeto SSIS sem bin, obj e .vs)` | `entrega/gerar_zip.ps1`, `entrega/LEIA-ME.md` | 2 F, ~70 L | ZIP aberto numa pasta nova: o projeto compila e o PDF abre |
| P31 | D12 | `Docs: estado final da Parte 2 e atualização de COMMITS_PENDENTES` | `COMMITS_PENDENTES.md` | 1 F | |

---

## 8. Plano da Leonor

### 8.1 Tarefas

| Id | Tarefa | O que fazer, em concreto | Horas |
|---|---|---|---:|
| LT1 | Modelo corrigido (Fase 0) | Aplicar A1, A5, A6, A8, A9, A11 ao dicionário (`modelo-dimensional/02`), à matriz (`01`, medida `Valor_Total`) e ao diagrama SVG. Facto com PK composta (data em primeiro lugar, aula de otimização) e `Valor_Total`/`Valor_Total_EUR`. `Fact_Taxa_Cambio` com `SK_Data`, `SK_Moeda_Origem`, `SK_Moeda_Destino`, `Taxa_Cambio`. Dimensões sem hashes. Convenção SCD2 do laboratório. Aplicar a decisão D1 | 6 |
| LT2 | Scripts do DM | Um script por tabela em `SQL Scripts\Data Mart\` (`IF NOT EXISTS`, nunca truncar): 6 dimensões, `Fact_Vendas`, `Fact_Taxa_Cambio`, membros "Desconhecido" (SK = -1), índice não agrupado na BK de cada dimensão SCD2 (obrigatório no Ex.4), índice de coluna única em cada FK do facto, scripts `DropFKs.sql` e `CreateFKs.sql` com `IF EXISTS` (Ex.6) | 6 |
| LT3 | `Criar_DM` | Igual ao `Criar_SA`, sobre `DataMartDBName` e `SQL Scripts\Data Mart`, sem truncar | 2 |
| LT4 | Testes do DM | Atualizar `06_testes_data_mart.sql` para o DDL novo (PK composta, sem hash, CHECK de SCD sem `9999-12-31`). Teste de unicidade da PK na origem (A1) | 3 |
| LT5 | `Carregar_Dim_Data` e `Dim_Moeda` | Execute SQL "Dim_Data está vazia?" (`IF NOT EXISTS`) e geração do calendário 2020 a 2035 com semana ISO, trimestre, quadrimestre, estação, fim de semana, último dia do mês, feriados (script `05` adaptado). `Dim_Moeda`: EUR e GBP | 4 |
| LT6 | `Carregar_Fact_Taxa_Cambio` | Tabela de apoio de taxas no staging (padrão `StoreName_Lookup` do Ex.5, com script de criação e dados), Data Flow: Dim_Data × pares de moeda → Lookups às SK → destino. EUR→EUR = 1 todos os dias; GBP↔EUR com valores **ilustrativos documentados** (a origem só tem euros). Incremental: Lookup "já existe?" | 5 |
| LT7 | Dimensões Funcionário e Fornecedor | SCD por atributo conforme `02_modelo...`. Funcionário: chefe por auto-junção (`chief`), email com formato inválido → NULL (R02). Fornecedor: zona obrigatória (R03 → DQP). Conditional Split + DQP + Union All em ambos | 8 |
| LT8 | Dimensão Produto | Source com `products` + `families` + `categories` (+ fornecedor). R04: produto sem designação/família/categoria → DQP. Tipo 2: família, categoria, classificações, taxa de IVA. Tipo 1: designação | 7 |
| LT9 | Testes de SCD | Por dimensão: alterar um atributo tipo 1 (1 linha, sem nova versão) e um tipo 2 (nova versão, anterior fechada, `Versao_Atual` certa). Scripts reutilizáveis e resultados guardados | 4 |
| LT10 | Reconciliação e incremental | `Reconciliacao.sql`: totais origem vs DM (valor líquido, IVA, frete, total por fatura contra `final_total`; **soma do frete alocado por fatura = `shipping_cost`**), linhas rejeitadas + carregadas = linhas de origem. `Incremental.sql`: 2.ª execução sem alterações, nova fatura, alteração de linha, alteração do frete no cabeçalho | 5 |
| LT11 | Volume e eficiência (opcional, D6) | Gerar dados sintéticos numa BD descartável (ex.: 500 mil linhas), medir tempo do facto com e sem FK, com e sem índice na BK, e registar. Serve a secção de eficiência | 4 |
| LT12 | Implantação | Catálogo `SSISDB`, pasta `ARMDD`, *deploy*, execução com parâmetros, Job do SQL Agent diário às 02:00 (Ex.7). Script `agent_job.sql` e capturas | 3 |
| LT13 | Power BI, modelo base | Importar o DM, rever relações, ocultar SK/BK/colunas técnicas, renomear, não somar colunas de data, ordenar `Nome_Mes` por `Mes` e `Nome_Dia_Semana` por `Dia_Semana`, hierarquias (Data: Ano > Semestre > Trimestre > Mês > Dia; Produto: Categoria > Família > Produto; Cliente: Zona > Cidade > Cliente; Fornecedor: Zona > Fornecedor), medidas DAX (`Vendas com IVA`, `Vendas sem IVA`, `Frete`, `Quantidade`). **O Patrick copia este ficheiro** | 4 |
| LT14 | Power BI, análises 6 a 10 e livres 16 a 20 | Ver §9 | 8 |
| LT15 | Relatório | Secções 3 (modelo final), 5 (mapeamentos e SCD), 7a (carga de dimensões), 9 (testes e eficiência), 10 (melhoramentos), análises da Leonor, anexos de scripts, divulgação de IA | 10 |
| LT16 | Revisão | Rever os PR do Patrick, ensaio da discussão oral com os dois | 3 |
| | **Total** | | **82**, a repartir por 12 dias (≈ 6,8 h/dia) |

### 8.2 Commits da Leonor

| Id | Dia | Mensagem | Ficheiros | Tam. | Verificação antes de commitar |
|---|---|---|---|---|---|
| L01 | D2 | `Modelo: correções do docente no dicionário e na matriz (PK composta, Valor_Total, Fact_Taxa_Cambio, sem hash, sem lote)` | `modelo-dimensional/01_...md`, `02_...md` | 2 F, ~160 L | Nenhuma referência a `SK_Venda`, `Hash_`, `ID_Lote_ETL`, `BK_Cliente_Origem`, `Dim_Taxa_Cambio` (`grep`) |
| L02 | D2 | `Modelo: diagrama em SVG com Fact_Taxa_Cambio e facto sem chave substituta` | `modelo-dimensional/diagrama_modelo_dimensional.svg` | 1 F, ~120 L | Abre e lê-se; igual ao dicionário |
| L03 | D2 | `Data Mart: scripts das dimensões, um por tabela, idempotentes, com índice na BK` | 6 `CreateDim*.sql` | 6 F, ~300 L | Correm duas vezes sem erro e sem apagar dados |
| L04 | D2 | `Data Mart: Fact_Vendas e Fact_Taxa_Cambio, membros desconhecidos e scripts de FK` | `CreateFactVendas.sql`, `CreateFactTaxaCambio.sql`, `InsertUnknownMembers.sql`, `DropFKs.sql`, `CreateFKs.sql` | 5 F, ~260 L | Idem; `DropFKs` sem FK não dá erro |
| L05 | D3 | `SSIS: pacote Criar_DM (cria a BD por parâmetro e executa os scripts)` | `Criar_DM.dtsx` | 1 F, (~600 L) | Apagar `MoreRhythm_DM` (descartável), correr: 8 tabelas; correr outra vez: os dados mantêm-se |
| L06 | D3 | `Testes: DDL do data mart atualizado (PK composta, SCD, FK, membros desconhecidos)` | `modelo-dimensional/06_testes_data_mart.sql` | 1 F, ~250 L | Todos OK numa BD `tmp_*` |
| L07 | D3 | `SSIS: Carregar_Dim_Data (guarda "está vazia?", calendário e Dim_Moeda)` | `Carregar_Dim_Data.dtsx`, `SQL Scripts/Queries/GerarDimData.sql` | 2 F, (~900 L) | 5 844 dias (2020 a 2035), 2.ª execução não duplica |
| L08 | D4 | `SSIS: Carregar_Fact_Taxa_Cambio com tabela de apoio de taxas (EUR e GBP)` | `Carregar_Fact_Taxa_Cambio.dtsx`, `CreateStageTableTaxaCambio_Lookup.sql` | 2 F, (~1 800 L) | Linhas = dias × pares; EUR→EUR = 1; 2.ª execução 0 inseridas |
| L09 | D4 | `Docs: mapeamento staging para data mart atualizado (SCD por atributo, sem hash, facto novo)` | `mappings/04_mapeamento_staging_datamart.md` | 1 F, ~140 L | Coerente com o DDL |
| L10 | D4 | `SSIS: Carregar_Dim_Funcionario (SCD, chefe, email inválido e rejeições)` | `Carregar_Dim_Funcionario.dtsx` | 1 F, (~2 500 L) | 6 funcionários; funcionários com email nulo certos |
| L11 | D5 | `SSIS: Carregar_Dim_Fornecedor (SCD, zona obrigatória e rejeições R03)` | `Carregar_Dim_Fornecedor.dtsx` | 1 F, (~2 500 L) | 14 fornecedores menos os 2 sem zona (3 e 13) em `dqp_suplliers` |
| L12 | D5 | `Testes: SCD de funcionário e fornecedor (tipo 1 e tipo 2) com resultados` | `ssis/tests/scd_funcionario_fornecedor.sql`, `docs/resultados_scd.md` | 2 F, ~160 L | Resultados colados |
| L13 | D5 | `SSIS: Carregar_Dim_Produto (produto, família e categoria, R04 e SCD)` | `Carregar_Dim_Produto.dtsx`, `SQL Scripts/Queries/ExtrairDimProduto.sql` | 2 F, (~3 000 L) | 67 produtos menos `Z001` e `CORSR` em `dqp_products` |
| L14 | D6 | `Testes: SCD de produto e reconciliação das dimensões com a origem` | `ssis/tests/scd_produto.sql`, `ssis/tests/dim_vs_origem.sql` | 2 F, ~180 L | OK |
| L15 | D6 | `Testes: reconciliação origem para data mart (totais, IVA, frete, total por fatura)` | `ssis/tests/Reconciliacao.sql` | 1 F, ~220 L | Frete: diferença 0; total por fatura = `final_total` nas faturas carregadas |
| L16 | D7 | `Testes: carga incremental (repetição, nova fatura, linha alterada, frete alterado no cabeçalho)` | `ssis/tests/Incremental.sql` | 1 F, ~200 L | Todos OK sobre `tmp_*` |
| L17 | D7 | `Testes: volume sintético e medição de tempos do facto (opcional)` | `ssis/tests/Volume_Gerar.sql`, `docs/eficiencia.md` | 2 F, ~150 L | Tempos medidos, não estimados |
| L18 | D7 | `Docs: implantação no SSISDB e Job do SQL Agent diário às 02:00` | `docs/implantacao.md`, `ssis/deploy/agent_job.sql`, `docs/img/*.png` | ≤ 5 F, ~120 L | Job executado uma vez com sucesso |
| L19 | D8 | `Power BI: modelo base (relações, chaves ocultas, hierarquias, ordenações e medidas)` | `powerbi/modelo_base.pbix` | 1 F | Matriz por Categoria > Família > Produto faz drill down |
| L20 | D8 | `Power BI: análises 6 a 8 do enunciado (semana 6 na zona Norte; roll up só até tipo de cliente; primavera por cidade e família)` | `powerbi/analises_leonor.pbix`, `AN06..AN08.sql` | 4 F | Visual = consulta SQL |
| L21 | D8 | `Power BI: análises 9 e 10 do enunciado (roll up de zona e de trimestre; fim de semana por zona de fornecedor e de cliente)` | `.pbix`, `AN09.sql`, `AN10.sql` | 3 F | Idem |
| L22 | D9 | `Power BI: análises livres 16 a 18 (dificuldade crescente, hierarquias de Cliente e Fornecedor)` | `.pbix`, `AN16..AN18.sql` | 4 F | Idem |
| L23 | D9 | `Power BI: análises livres 19 e 20 (histórico SCD2 do cliente e comparação em euros)` | `.pbix`, `AN19.sql`, `AN20.sql` | 3 F | Idem |
| L24 | D9 | `Docs: catálogo das 20 análises (pergunta, dimensões, hierarquia, dificuldade, ficheiro)` | `powerbi/CATALOGO_ANALISES.md` | 1 F, ~90 L | As 10 do enunciado + 10 livres; níveis de dificuldade diferentes; todas usam hierarquias |
| L25 | D10 | `Relatório: modelo dimensional final, mapeamentos e estratégia SCD por atributo` | `relatorio/parte2/03_modelo.md`, `05_mapeamentos_scd.md` | 2 F, ~320 L | Igual ao DDL real |
| L26 | D10 | `Relatório: carga das dimensões, testes, eficiência e implantação` | `relatorio/parte2/07a_carga_dimensoes.md`, `09_testes_eficiencia.md` | 2 F, ~280 L | Números dos logs |
| L27 | D10 | `Relatório: melhoramentos possíveis, limitações e utilização de ferramentas de IA` | `relatorio/parte2/10_melhoramentos.md`, `11_ia.md` | 2 F, ~120 L | Factos verificados |
| L28 | D11 | `Relatório: análises 6 a 10 e 16 a 20 com consultas e resultados` | `relatorio/parte2/08b_analises_leonor.md` | 1 F, ~260 L | Consultas coladas dos `AN*.sql` |
| L29 | D11 | `Relatório: anexo com todos os scripts SQL (gerado) e glossário` | `relatorio/parte2/12_anexo_scripts.md`, script gerador | 2 F | Contagem de scripts = ficheiros no projeto |
| L30 | D11 | `Revisão: correções ao relatório e aos testes após revisão cruzada` | variável | ≤ 6 F | |
| L31 | D12 | `Docs: checklist de entrega preenchida e ensaio da discussão` | `entrega/CHECKLIST.md` | 1 F | Todos os pontos da §11 marcados |

---

## 9. As 20 análises de Power BI

Cada análise tem: pergunta, medidas, dimensões, hierarquia/operação, visual, consulta SQL equivalente e captura. A matriz da Parte 1 (`modelo-dimensional/01_matriz_requisitos_analiticos.md`) já fixa filtros e agrupamentos das 10 do enunciado.

| Análises | Quem | Notas |
|---|---|---|
| 1, 2, 3, 4, 5 do enunciado | Patrick | 5 usa "último dia do mês" e drill down Categoria > Produto |
| 6, 7, 8, 9, 10 do enunciado | Leonor | 7: roll up **só** até tipo de cliente. 9: roll up de cliente **só** até zona e de mês **só** até trimestre, só categorias Ar, Cordas e Membranas. 10: duas hierarquias de drill down (zona do fornecedor até ao fornecedor; zona do cliente até ao cliente) |
| 11 a 15 livres | Patrick | Do fácil ao difícil. Exemplos: vendas por trimestre e por tipo de cliente; ranking de produtos por família; frete como percentagem das vendas por zona; evolução mensal em euros com linha de quantidade; treemap de categoria e família |
| 16 a 20 livres | Leonor | Exemplos: vendas por funcionário e por chefe; vendas por fornecedor e zona; devoluções (quantidades negativas); efeito do SCD2 (cliente que mudou de cidade); comparação euros vs moeda original |

Regras: todas as análises incidem sobre uma hierarquia; as 10 livres têm graus de dificuldade diferentes (documentar no catálogo L24); nenhuma depende de dados que não estejam no DM; o valor de cada visual tem de bater com o da consulta SQL.

---

## 10. Estrutura do relatório final

Parte do `relatorio/relatorio_parte1.md`. Cada secção é um ficheiro em `relatorio/parte2/` (evita conflitos) e o `build_relatorio.py` junta-os pela ordem do número.

| Ficheiro | Secção | Autor | Conteúdo novo face à Parte 1 |
|---|---|---|---|
| `01_introducao.md` | Introdução e âmbito | Patrick | Estado final, o que mudou desde a Parte 1 e porquê (apontamentos do docente) |
| `02_arquitetura.md` | Arquitetura final | Patrick | Diagrama novo (A2 a A4), camada Power BI, BUS vs CIF |
| `03_modelo.md` | Modelo dimensional final | Leonor | Facto com PK composta, `Fact_Taxa_Cambio`, justificação de cada decisão, hierarquias (D1) |
| `04_staging.md` | Staging final | Patrick | Tabelas realmente criadas, DQP, mapa de duplicados |
| `05_mapeamentos_scd.md` | Mapeamentos e SCD final | Leonor | Origem para staging e staging para DM, SCD por atributo sem hash |
| `06_etl_extracao_limpeza.md` | ETL: extração, limpeza e duplicados | Patrick | Pacotes, componentes, limiares dos Fuzzy, regras R01 a R11 implementadas |
| `07a_carga_dimensoes.md` | ETL: dimensões | Leonor | Componente SCD, DQP, índices |
| `07b_carga_facto.md` | ETL: facto | Patrick | Alocação do frete, lookups, incremental, FK, euros |
| `08a/08b_analises_*.md` | 20 análises | ambos | Consultas e resultados |
| `09_testes_eficiencia.md` | Testes, reconciliação, eficiência, implantação | Leonor | Medições reais |
| `10_melhoramentos.md` | Melhoramentos, limitações | Leonor | Partições por data, agregados mensais, colunas de armazenamento, correção tardia de duplicados, taxas reais |
| `11_ia.md` | Utilização de ferramentas de IA | Leonor | Revisto por ambos |
| `12_anexo_scripts.md` | Scripts SQL criados | Leonor | Gerado |

O relatório final deve conter, segundo o enunciado: arquitetura, modelo, staging, mapeamentos e SCD (todos finais), processos ETL, scripts SQL, análises com as consultas, justificação das opções e melhoramentos.

---

## 11. Checklist de entrega

- [ ] ZIP `1230881_1230977.zip` com o **relatório final (PDF)** e o **projeto Integration Services**, sem `bin`, `obj`, `.vs`, `.user`.
- [ ] Repositório `ARMDD_26-27_1230881_1230977` com toda a documentação e o projeto; **docente da PL com acesso**; commits dos dois visíveis.
- [ ] Sem caminhos absolutos em nenhum componente (procurar `C:\` nos `.dtsx`, `.conmgr`, `.dtproj`).
- [ ] 6 parâmetros: servidor e BD da origem, servidor do DM e SA, BD do DM, BD do SA (+ `PackagePath`).
- [ ] `Main` corre **do zero** (sem as BD) e uma 2.ª vez sem erros nem duplicados.
- [ ] Rejeições em tabelas DQP, **nenhum** registo com problema no DM.
- [ ] 3 duplicados de clientes consolidados pelos componentes Fuzzy.
- [ ] Soma do frete alocado por fatura = frete da fatura; total por fatura reconcilia com `final_total`.
- [ ] 20 análises em Power BI, cada uma com consulta e captura no relatório.
- [ ] Nenhuma referência a `SK_Venda`, hash, `ID_Lote_ETL`, `Dim_Taxa_Cambio` no relatório nem nos scripts.
- [ ] Verificado numa pasta nova (clonar, abrir no VS, *Build*, executar).
- [ ] Ambos preparados para a discussão oral: cada um sabe explicar **todo** o projeto, não só a sua parte.

---

## 12. Riscos

| Risco | Impacto | Mitigação |
|---|---|---|
| Fuzzy Lookup/Grouping não identificam exatamente os 3 pares | Duplicados mal tratados | Calibrar limiares (P12). Plano B: Fuzzy só para sinalizar e regra T-SQL da Parte 1 dentro de um Execute SQL, justificado no relatório |
| Componente SCD lento (OLE DB Command linha a linha) | Eficiência | Índice na BK (Ex.4). Mostrar medições (L17). Plano B documentado: carga em lote por `MERGE` |
| Conflitos em `.dtsx` e `.dtproj` | Perda de trabalho | Um autor por pacote; esqueleto com todos os pacotes (P02); `pull --rebase` antes de cada commit |
| Decisão D1 sem resposta do docente | Retrabalho nas dimensões | Avançar com a recomendação em sex 04/12; custo de mudar ≈ 4 h |
| Visual Studio ou SSIS instável | Dias perdidos | Guardar e commitar muitas vezes; não editar o mesmo pacote em duas máquinas |
| Atraso | 20% por dia | Gates G1 a G7; congelamento em sex 11/12; submeter sáb 12/12 |
| Amostra pequena (93 linhas) não mostra eficiência | Argumento fraco | Volume sintético (L17) em base descartável |
| Alterações à Parte 1 invalidam testes e documentos | Inconsistências | `grep` de termos proibidos (checklist) e testes atualizados (L06, L12 a L16) |

---

## 13. Registo de execução (atualizado a 08/12) e limitações a corrigir

### 13.1 Feito

| Id | Estado | Verificação real |
|---|---|---|
| P01 a P09 | feitos (01/12 a 03/12) | `Main` corre 2 vezes sem erro; staging = origem nas 12 tabelas; lote fechado em `stg_load_control` (1057 linhas) |
| P11 | feito, **com a limitação L1** | `Detetar_Duplicados_Clientes.dtsx`: Source, Data Conversion, Lookup, Fuzzy Lookup (0,77), Conditional Split, Fuzzy Grouping (**0,70**), destino, mais Execute SQL "Limpar" e "Gravar mapa". Corre sozinho e dentro da `Main`, 2 vezes |
| P12 | feito | `ssis/tests/duplicados_esperados.sql` 6 de 6 OK: pares 10/18, 8/22, 5/26, 3 grupos, sem falsos positivos. Evidência em `docs/duplicados_calibracao.md` |
| Plano | lacunas corrigidas | `Carregar_Dim_Zona` (P13a), P09a, calendário revisto (§6) |

Decisão registada: o limiar do Fuzzy Grouping é **0,70**, não os 0,47 do laboratório. Com 0,47 agrupava os clientes 20 e 25 (empresa interna e filial do Porto, similaridade 0,591). Os pares verdadeiros têm 0,808, 0,865 e 1,000.

### 13.2 Limitações conhecidas (a corrigir ou a justificar no relatório)

| Id | Limitação | Impacto | Correção | Quando |
|---|---|---|---|---|
| L1 | No `Detetar_Duplicados_Clientes`, as saídas dos clientes **encontrados** (Lookup "iguais" e Fuzzy Lookup contra a `Dim_Cliente`) não têm destino | Hoje nenhum (a `Dim_Cliente` está vazia). Depois da 1.ª carga, um cliente novo duplicado de um existente seria detetado e descartado sem registo | Destino `stg_dup_between_sources`, `Derived Column` `_Similarity = 1.0f` no *match*, Union All, e acrescentar ao "Gravar mapa" (sobrevivente = `BK_Cliente` do existente). Teste: inserir no staging um cliente quase igual a um já carregado | Depois de P13/P14 (precisa de `Dim_Cliente` com dados) |
| L2 | Limiar 0,70 calibrado com 26 clientes | Pode não servir noutros dados | Revalidar se o volume mudar; registado no relatório (secção 6) | P27 |
| L3 | A tabela de trabalho `stg_dup_inside_source` tem colunas `Copy of ...` (nomes do Data Conversion) | Se se mudar o alias do Data Conversion, o script e o destino deixam de bater | Não renomear; ou regenerar o script a partir do destino | sempre |
| L4 | Staging incremental: o Fuzzy Grouping só vê os clientes do lote | Um cliente alterado é comparado só com o lote e com a `Dim_Cliente` | Coberto por L1 | com L1 |
| L5 | `Extrair_Origem` deixa o lote em `RUNNING` se um fluxo falhar | `stg_load_control` fica com lotes presos (não afeta a data de extração, que usa só `SUCCEEDED`) | P09a: `OnError` ao nível do pacote | D8 a D9 |
| L6 | `Carregar_Dim_Zona` não existe | `Dim_Cliente` e `Dim_Fornecedor` precisam de `SK_Zona` | P13a | D8 a D9 | **Resolvido 09/12** (`Carregar_Dim_Zona`).
| L7 | `Main.dtsx` completo só existe no disco do Patrick | Não está no GitHub | Commit P19 depois de `Carregar_Dim_Zona` | D8 | **Resolvido 09/12** (`Main` no GitHub).
| L8 | A base de desenvolvimento teve lotes marcados `FAILED` à mão (08/12) para forçar recarga completa | Só afeta o histórico local | Nenhuma | |
| L9 | A Leonor sem atividade no `main` desde 03/12 (L07 e L08 em ramos sem PR; L09 a L31 por fazer) | O facto (P16 a P18) depende das dimensões dela | Regra de decisão no §6 (quarta 09/12) | 09/12 | **Resolvido 09/12**: a Leonor entregou os PR #7 a #21.
| LP10 | A chave do facto não inclui a linha: duas linhas com o mesmo produto na mesma fatura não carregam (violação da PK) | 0 casos nos dados reais (confirmado); o teste incremental foi ajustado para usar 2 produtos | Documentar no relatório; se aparecer, agregar as linhas ou rejeitar a fatura | P27 |
| LP11 | O fornecedor do facto vem de `stg_products` se o produto veio no lote; senão herda o já gravado; não se historiza | Mudança de fornecedor de um produto só se reflete em linhas novas | Documentado no script e no mapeamento | P27 |
| LP12 | `Dim_Cliente`: um cliente absorvido alterado sozinho não atualiza o sobrevivente (só se o sobrevivente vier no lote); o vendedor compara-se pelo nome da versão corrente de `Dim_Funcionario` | Edge cases da carga incremental dos duplicados | Documentado no script | P27 |
| LP13 | Faturas já carregadas mantêm o cliente com que entraram se um duplicado for detetado depois (o facto não guarda `BK_Cliente_Origem`) | Só afeta duplicados novos em cargas futuras | Assumida no modelo final; escrita em `transformacoes-limpeza.md` | P27 |
| LP14 | O teste 2.03 de `06_testes_data_mart.sql` assume `Fact_Taxa_Cambio` vazia; `scd_produto.sql` não é repetível sobre a mesma base `tmp_` | Falsos negativos | Leonor adapta o 2.03; recriar as bases `tmp_` antes de repetir o `scd_produto` | 10/12 |
| LP15 | `DTExec` não aceita `/Par` com `.ispac` fora do SSISDB | Testes em `tmp_` usam uma cópia do `.ispac` com os parâmetros trocados | Descrito em `docs/evidencias_execucao.md` | |
| LP16 | `purchases`, `purchases_lines` e `stocks_movements` são extraídas para a staging mas não há facto de compras no Data Mart; `dqp_purchases_lines` fica vazia (R05) | A rejeição R05 não é exercida | Fora do âmbito do facto de vendas; justificar no relatório | P27 |

### 13.3 Atualização de 09/12

Feito: fundidos os PR #7 a #21 da Leonor; `Carregar_Dim_Zona`, `Carregar_Dim_Cliente` (SCD1/SCD2, duplicados consolidados, R02/R03) e `Carregar_Fact_Vendas` (R06/R07/R08/R11, frete alocado, euros, upsert, FK); extração de `invoices` e `invoices_lines` passa a trazer a fatura inteira; `Main` completa no GitHub; análises AN01 a AN05; testes `frete_soma.sql` e incremental ajustado. Resultados em `docs/evidencias_execucao.md` (`Main` do zero 2 vezes, 82 linhas no facto e 11 rejeitadas, reconciliação 12/12, incremental 7/7, SCD 15/15 e 8/8).

Em aberto: L1 (destinos dos clientes encontrados no `Detetar_Duplicados_Clientes`, agora com a `Dim_Cliente` carregada), P09a (lote `FAILED`), P10 (`source-to-staging.md`), análises 11 a 15 e `.pbix`, capturas de ecrã, relatório (secções do Patrick) e ZIP.
