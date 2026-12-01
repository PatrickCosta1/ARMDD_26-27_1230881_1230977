# Introdução

O trabalho consiste em construir um *data mart* com as vendas (faturação) da More Rhythm, SA, empresa do Porto que distribui instrumentos musicais em Portugal e, pontualmente, em Espanha. A gestão quer analisar o histórico das vendas a clientes, e o enunciado exige que isso seja possível ao nível de detalhe mais elementar. Este relatório corresponde à 1.ª parte: arquitetura, modelo dimensional, estruturas da *staging area*, mapeamentos (com a estratégia SCD de cada atributo) e regras de transformação e limpeza.

Os dados são uma amostra da base `MoreRhythm`: 12 tabelas, 1 057 registos, dos quais 37 faturas e 93 linhas, emitidas entre 31/01/2025 e 01/05/2025. Como a amostra acaba em maio, as análises da primavera e do 2.º trimestre só têm dados de parte do período; é uma limitação da amostra e não do modelo.

Nesta fase fizeram-se o *profiling*, o modelo dimensional, a *staging area*, os mapeamentos e as regras de limpeza, e as estruturas do *data mart* e da *staging area* foram criadas e testadas em SQL Server. O processo no *Integration Services Project*, as consultas e as 20 análises em Power BI ficam para a 2.ª parte, pelo que a secção sobre o ETL é uma especificação e não descreve um processo já executado. A lógica de carga foi experimentada em T-SQL sobre a amostra (pasta `prototipo-carga`), só para fixar regras e resultados esperados. Os *scripts* e os documentos de trabalho estão no repositório do projeto.

# Arquitetura do armazém de dados

![Arquitetura do armazém de dados](diagrama_arquitetura.svg)

A arquitetura tem quatro camadas, ligadas por um processo ETL num *Integration Services Project* do Visual Studio.

| Camada | Base de dados | Função | Justificação |
|---|---|---|---|
| Sistema operacional | `MoreRhythm` | Origem. É só lida, nunca alterada | Continua a servir a empresa; as colunas de auditoria permitem extrair só o que mudou |
| Staging Area | `MoreRhythm_STG` | Guarda os registos extraídos, valida-os, normaliza-os, consolida os clientes duplicados e isola os que têm problemas de qualidade | O enunciado manda guardar aqui o que não se corrige automaticamente; os utilizadores não lhe acedem |
| Data Mart | `MoreRhythm_DM` | Esquema em estrela com uma tabela de factos e as dimensões | A estrela é simples de consultar; o detalhe atómico permite análises imprevistas |
| Análise | Power BI | As 20 análises pedidas | Requisito do enunciado; só lê o *data mart* |

A *staging area* e o *data mart* estão no mesmo servidor, em duas bases de dados, como o enunciado indica. Adotou-se a arquitetura BUS de Kimball e não a *Corporate Information Factory*: o trabalho é um único *data mart*, de um só processo de negócio, e a BUS é *bottom-up*, com menos complexidade e custo iniciais, enquanto a *Corporate Information Factory* exigiria antes um armazém central normalizado. Na terminologia de Kimball, a *back room* é a *staging area* com o ETL (incluindo o controlo das execuções em `stg_load_control`), a área de apresentação é o *data mart* atómico, e a *front room* é o Power BI. As dimensões podem ser reutilizadas por outros processos de negócio, como as compras e os movimentos de stock, cujas tabelas a *staging area* já copia: a arquitetura BUS permite juntar mais tarde factos de compras e de stock sem refazer o que existe. Ficam fora por restrição do âmbito do enunciado e não por impossibilidade de modelação.

Cada lote de carga segue estes passos:

1. Extração de cada tabela de origem para a *staging area*, com o identificador do lote e o instante da extração. Só se leem registos novos ou alterados quando as colunas de auditoria são fiáveis; nas restantes compara-se um valor de resumo (*hash*).
2. Validação e limpeza segundo as regras R01 a R11. Cada registo fica `VALID`, `CORRIGIDO`, `PENDING` ou `REJECTED`, e o valor original nunca se perde.
3. Rejeição: os registos não corrigíveis são copiados para tabelas `dqp_<origem>` com a regra violada e a descrição do problema, e não seguem para o *data mart*.
4. Consolidação dos clientes duplicados num sobrevivente, com o mapa guardado na *staging area*.
5. Carga das dimensões e depois do facto, só com registos `VALID` ou `CORRIGIDO`. A carga é incremental e idempotente.
6. O frete, que na origem está na fatura, é repartido pelas linhas na validação, e os valores são convertidos para euros na transformação.

O projeto SSIS não tem caminhos absolutos: os servidores e as bases de dados do sistema operacional, do *data mart* e da *staging area* vêm de parâmetros do projeto (secção «Processo ETL»).

# Data Profiling

O *profiling* foi feito com sete *scripts* SQL de leitura (inventário, chaves e relações, valores em falta, duplicados de clientes, inconsistências financeiras, integridade referencial, e domínio com duplicados aproximados). O detalhe está em `data-profiling/`.

## Modelo relacional da origem

A origem tem 12 tabelas e 16 chaves estrangeiras declaradas, iguais às do diagrama do enunciado.

| Tabela | Registos | Referências |
|---|---:|---|
| `zones` | 5 | |
| `categories` | 11 | |
| `families` | 17 | |
| `employees` | 6 | `chief` → `employees` |
| `suplliers` | 14 | `zone` → `zones` |
| `customers` | 26 | `zone` → `zones` |
| `products` | 67 | `category`, `family`, `supplyer` |
| `invoices` | 37 | `customer`, `employee` |
| `invoices_lines` | 93 | `invoice_stamp_id` → `invoices`; `product` |
| `purchases` | 18 | `supplier`, `employee`, `zone` |
| `purchases_lines` | 77 | `purchase_stamp`, `product` |
| `stocks_movements` | 686 | `product` |

Existe ainda a relação não declarada `customers.seller` → `employees`. Nenhuma das relações tem registos órfãos. O custo de expedição das vendas (`shipping_cost`) só existe no cabeçalho da fatura, o que obriga a alocá-lo às linhas.

## Problemas encontrados

| Problema | Evidência | Tratamento |
|---|---|---|
| Clientes duplicados | 3 pares: 10 e 18 (iguais), 8 e 22 e 5 e 26 (aproximados); 9 de 37 faturas, 12 831,12 (26,0 % do valor) | Consolidados no sobrevivente (R01) |
| NIF de cliente não identificativo | 4 clientes: vazio, `0`, `00` e `000000000` | `N/D`; fora da deteção de duplicados (R02) |
| Zona em falta | Clientes 2 e 20, fornecedores 3 e 13 | Não se infere; o registo é rejeitado (R03). Nenhuma fatura é afetada |
| Atributos de produto em falta | 2 produtos sem designação, família nem categoria (`Z001`, `CORSR`); 12 produtos sem fornecedor | Os 2 produtos são rejeitados (R04); o fornecedor em falta usa o membro «Sem fornecedor» |
| Email e telemóvel | Email ausente em 12 clientes e inválido em 1; telemóvel ausente em 21; 2 emails de funcionários com dois `@` | `NULL` (R02) |
| Datas de auditoria invertidas | `last_update` anterior à criação em 8 de 67 produtos e 8 de 14 fornecedores | A carga incremental usa também o *hash* |
| Linhas de compra sem produto | 12 linhas, valor 12 615,30 | Rejeitadas; fora do âmbito de um *data mart* de vendas (R05) |
| `line_total` ≠ quantidade × preço | 4 linhas (2 com quantidade negativa, 2 com preço negativo) | Fatura rejeitada (R06) |
| Cabeçalho ≠ soma das linhas | 2 faturas, diferenças de +5,00 e −5,00 | Fatura rejeitada (R07) |
| Frete incoerente | 2 faturas com `shipping_cost` superior em 2,50 e 5,00 ao frete incluído no total | Fatura rejeitada (R11) |

Há uma única taxa de IVA (23 %), e o IVA incide sobre os produtos e não sobre o frete. Quanto às dimensões de qualidade, há problemas de unicidade (duplicados), completude (NIF, zona, produtos, contactos), validade (emails, NIF), consistência (linhas, cabeçalhos, frete, datas de auditoria) e nenhum de integridade referencial.

## Duplicados de clientes

A igualdade exata de NIF e nome só encontra o par 10 e 18. Como o enunciado admite repetições não rigorosamente iguais, compararam-se todos os pares de clientes por semelhança: o nome (distância de Levenshtein normalizada, mínimo 0,80) tem de ser acompanhado por pelo menos dois de seis atributos corroborantes (código postal, morada, telefone, email, BBAN, NIF com diferença até duas posições). O critério encontra os três pares e nenhum outro; a semelhança mais alta entre os restantes é 0,59, excluindo os clientes internos 24 e 25, que têm 0,85 mas nenhum atributo corroborante. Nos pares 8 e 22 e 5 e 26 os NIF diferem em duas posições e o dígito de controlo não permite saber qual está certo, porque os quatro falham a verificação, como a maioria dos NIF da amostra. Os fornecedores 8 e 14 têm o mesmo NIF mas localidade, zona e produtos diferentes, e não se consideram duplicados.

## Impacto das rejeições

As regras que rejeitam faturas (R06, R07 e R11) afetam 7 das 37 faturas, 11 das 93 linhas e 4 989,88 dos 49 341,33 faturados (10,1 % do valor).

| Regra | Faturas | Valor |
|---|---:|---:|
| R06: linha com valor diferente de quantidade × preço | 4 | 2 362,02 |
| R07: cabeçalho diferente da soma das linhas | 2 | 475,65 |
| R11: frete incoerente (só esta regra) | 2 | 2 333,05 |
| Total, sem repetir faturas | 7 | 4 989,88 |

A rejeição é a opção prudente: o enunciado exclui do *data mart* o que não se corrige automaticamente, e carregar estas faturas contaminaria as medidas com valores que não reconciliam. Não se trata de diferenças de cêntimos, mas de sinais negativos e de fretes que diferem em 2,50 e 5,00. Em produção, as tabelas DQP deviam servir para devolver estes casos à origem, que os corrige, e as faturas entrariam na carga seguinte; a correção está fora do âmbito deste trabalho. Uma fatura é apanhada por R06 e R07 ao mesmo tempo, pelo que a soma por regra excede o total. As linhas de compra sem produto e os clientes e produtos rejeitados por R03 e R04 não afetam nenhuma fatura.

# Modelo dimensional

## Metodologia, requisitos e granularidade

O modelo segue os quatro passos de Kimball. O processo de negócio é a faturação. A granularidade é uma linha de fatura, isto é, um produto numa fatura: é o nível mais baixo na origem (`invoices_lines`) e o único em que coexistem produto, quantidade e valor. Qualquer agregação superior obtém-se somando linhas, mas o detalhe de uma linha não se recupera a partir de totais; um facto ao nível da fatura perderia o produto e impediria as análises por família, categoria e produto que o enunciado pede. Não se guarda a hora da transação, porque nenhuma análise a usa.

As dez análises do enunciado foram decompostas em medidas, filtros, atributos de agrupamento e operações de *drill down* e *roll up* (Anexo A). Daqui saem os requisitos: um calendário completo (semestre, trimestre, quadrimestre, mês, semana ISO, estação, fim de semana, último dia do mês), as hierarquias de produto (família e categoria) e a geografia do cliente e do fornecedor, e o tipo de cliente como nível de *roll up* distinto da geografia. Como as dez análises são indicativas, o modelo inclui também atributos adicionais (segmento, grupo e chefia do funcionário, nacionalidade do fornecedor, prazo de pagamento) que suportam outras consultas.

## Esquema em estrela

![Esquema em estrela do Data Mart](../modelo-dimensional/diagrama_modelo_dimensional.svg)

O esquema é uma estrela sem *snowflaking*: os níveis das hierarquias ficam desnormalizados em cada dimensão, o que evita junções. O dicionário completo, com tipos, chaves e nulabilidade, está no Anexo B.

| Tabela | Conteúdo principal | Justificação |
|---|---|---|
| `Fact_Vendas` | Quantidade, valor líquido, IVA e frete alocado (em moeda original e em euros), taxa de câmbio, número da fatura (dimensão degenerada) | Uma linha por linha de fatura; só guarda medidas, e as chaves das dimensões dão-lhes contexto |
| `Dim_Data` | Data da fatura e de pagamento (dois papéis), semestre, trimestre, quadrimestre, mês, semana ISO, estação, fim de semana, último dia do mês, feriados | Responde a «quando». Constrói-se antecipadamente (2020 a 2035) com chave `yyyymmdd` |
| `Dim_Cliente` | Cliente, cidade, zona, país, tipo, segmento, vendedor atribuído | Responde a «quem comprou». Geografia, tipo e segmento são critérios das análises 1, 2, 4 e 6 a 10 |
| `Dim_Produto` | Produto, família, categoria, classificação, taxa de IVA | Responde a «o que se vendeu». Família e categoria são as duas hierarquias das análises 1, 2 e 5 a 10 |
| `Dim_Fornecedor` | Fornecedor, tipo, cidade, zona, nacionalidade | Pedida nas análises 3 e 10; associa-se à linha pelo produto, porque a fatura não tem fornecedor |
| `Dim_Funcionario` | Funcionário, grupo, departamento, chefe | Pedida nas análises 3 e 4 |
| `Dim_Moeda` | Moeda original da fatura | Medidas na moeda original e em euros, com uma dimensão para identificar a moeda |
| `Dim_Taxa_Cambio` | Taxa para euros por moeda e dia (chave primária composta) | Permite uniformizar em euros, como o enunciado exige |

As medidas aditivas são a quantidade, o valor líquido, o IVA e o frete alocado; o preço unitário só se agrega por média. As medidas de gestão são calculadas e não guardadas: as vendas com IVA são o valor líquido mais o IVA (sem frete, porque na origem o IVA incide só sobre os produtos) e o total faturado acrescenta o frete. Todas as dimensões usam chaves substitutas e guardam a chave de negócio. A chave primária do facto é uma chave substituta da linha (`SK_Venda`), porque a origem não impede que o mesmo produto apareça em mais de uma linha da mesma fatura; a unicidade da linha de negócio garante-se por `BK_Linha_Fatura`. Os 12 produtos sem fornecedor ligam ao membro «Sem fornecedor» (SK −1), para que a venda não desapareça.

As hierarquias de produto e de cliente são paralelas e não aninhadas, porque família e categoria são atributos independentes do produto, tal como geografia, tipo e segmento o são do cliente.

| Dimensão | Hierarquias |
|---|---|
| Data | Ano > Semestre > Trimestre > Mês > Dia; Ano > Quadrimestre > Mês; Ano > Semana > Dia; Ano > Estação > Dia |
| Produto | Classificação > Família > Produto; Categoria > Produto |
| Cliente | País > Zona > Cidade > Cliente; Tipo > Cliente; Segmento > Cliente |
| Fornecedor | Zona > Cidade > Fornecedor |
| Funcionário | Departamento > Grupo > Funcionário; Chefe > Funcionário |

Estas hierarquias suportam o *drill down* até ao produto ou ao cliente e o *roll up* até ao tipo de cliente, à zona ou ao trimestre, que as análises pedem.

## Custo de expedição

O frete só existe no cabeçalho, pelo que não se pode somar por produto ou família. Para o tornar aditivo à granularidade escolhida, reparte-se por cada linha proporcionalmente ao valor líquido, com o resto do arredondamento na última linha, de modo que a soma do frete alocado das linhas é igual ao frete da fatura (verificado em cada carga). Foram rejeitadas quatro alternativas: repetir o frete em todas as linhas (duplicaria o valor ao somar), manter o facto só ao nível da fatura (impediria analisar o frete por família), repartir por quantidade (penalizaria os artigos baratos) e repartir por igual (um artigo barato ficaria com o frete de um caro). A repartição proporcional reflete a origem: em 35 das 37 faturas o frete incluído no total é exatamente 2,5 % dos produtos, pelo que cada linha fica com 2,5 % do seu valor.

## Slowly Changing Dimensions

A origem regista a criação e cada alteração, mas não guarda os valores antigos; o histórico do *data mart* começa por isso na primeira carga. As alterações detetam-se comparando um valor de resumo (SHA-256) dos atributos de cada tipo com o da versão corrente. A estratégia depende do papel do atributo:

- Tipo 1 (substituição) para atributos que só se corrigem ou que não explicam resultados passados: nome, NIF, contactos, morada, prazos de pagamento e designação do produto.
- Tipo 2 (nova versão) para atributos que classificam as vendas e cuja alteração mudaria relatórios passados: zona, cidade, tipo e segmento do cliente; família, categoria, classificação e taxa de IVA do produto; tipo, cidade e zona do fornecedor; grupo, departamento e chefe do funcionário.

Se um cliente passar do Centro para o Norte, as vendas anteriores devem continuar atribuídas ao Centro; com tipo 1, as análises históricas por zona mudariam retroativamente. Cada versão tem data de início, data de fim e indicador de versão corrente. A primeira começa em 1900-01-01 (a origem não guarda o passado) e, ao abrir uma nova, a anterior fecha no dia anterior, sem sobreposição; um índice único garante uma só versão corrente por chave de negócio. Cada linha do facto aponta para a versão corrente no momento da carga, que é a vigente na data da fatura porque as faturas se carregam quando existem; uma alteração retroativa a um atributo de tipo 2 não reaponta factos já carregados. `Dim_Data` e as taxas de câmbio são imutáveis. Para o vendedor do cliente e o chefe do funcionário a deteção usa o número e não o nome, de modo que uma mudança de nome da mesma pessoa só atualiza as versões existentes.

## Clientes duplicados

Os três pares afetam 9 das 37 faturas e cerca de 26 % do valor; se ficassem separados, as vendas de um mesmo cliente apareceriam divididas por dois registos. São por isso consolidados num cliente sobrevivente, o registo atualizado mais recentemente (18, 8 e 5). A dimensão tem uma linha por cliente real; cada atributo toma o valor do sobrevivente quando é válido, ou o do registo absorvido quando o do sobrevivente falta ou é inválido (o email correto do cliente 26 no par 5 e 26, por exemplo). Quando os dois valores são válidos e diferentes, como os NIF dos pares 5 e 26 e 8 e 22, prevalece o do sobrevivente e a divergência fica registada em `review_note`.

O mapa entre cada cliente de origem e o seu sobrevivente fica na *staging area* e é persistente: só se desfaz por revisão explícita. O protótipo da carga mostrou porquê. Se o mapa fosse recalculado em cada carga, uma simples alteração a um atributo de um dos clientes podia dissolver o par e partir o histórico, deixando as faturas novas numa versão diferente das antigas. O facto guarda ainda o cliente de origem (`BK_Cliente_Origem`), o que permite reapontar faturas já carregadas se um duplicado só for detetado mais tarde.

## Valores em falta e registos rejeitados

Um atributo descritivo opcional em falta, como o fornecedor de um produto, carrega-se com o membro «Desconhecido» para a venda continuar visível. Os clientes e fornecedores sem zona e os produtos sem designação, família ou categoria, de que as análises dependem, não se carregam, e uma fatura que aponte para eles também fica de fora (R08); na amostra isto não afeta nenhuma venda. Um problema na identificação, nas medidas ou numa relação leva à rejeição, e o registo fica em tabelas próprias da *staging area*, como o enunciado exige. Rejeita-se sempre a fatura inteira e não só a linha, porque o frete é repartido pelo conjunto das linhas: retirar uma deixaria o frete das restantes sobrestimado e a soma deixaria de reconciliar.

## Implementação física

O esquema foi criado em SQL Server (`04_ddl_data_mart.sql`) e validado com 34 testes automáticos (chaves, restrições, tipos, calendário e SCD2), todos aprovados numa base descartável. A `Dim_Data` cobre 2020 a 2035, com feriados nacionais (incluindo os móveis, calculados a partir da Páscoa), e as taxas de câmbio têm EUR = 1. As restrições principais são a chave estrangeira composta do facto para a tabela de taxas (impede carregar uma linha sem taxa no dia da fatura), a vigência dos atributos de tipo 2 e o índice único da versão corrente.

# Staging Area

A *staging area* está na base `MoreRhythm_STG`, no mesmo servidor do *data mart*. É onde os dados extraídos são guardados, validados e separados antes de chegarem ao esquema dimensional, e onde ficam os registos com problemas de qualidade.

![Estruturas da Staging Area](diagrama_staging.svg)

Tem 20 tabelas, descritas no Anexo C.

| Tabela | Função |
|---|---|
| `stg_<origem>` (12) | Cópia de cada tabela de origem, com os mesmos nomes de coluna, tipos, precisão e nulabilidade, mais nove colunas técnicas (Anexo C.2) e algumas auxiliares de validação |
| `dqp_<origem>` (6) | Registos rejeitados, no padrão DQP (*Data Quality Problems*) das aulas práticas: atributos do registo de origem, regra violada e descrição do problema. Existem para clientes, fornecedores, produtos, faturas, linhas de fatura e linhas de compra |
| `stg_load_control` | Uma linha por execução: origem, início e fim, contagens (extraídas, validadas, rejeitadas), estado (`RUNNING`, `SUCCEEDED`, `FAILED`) e erro |
| `stg_customer_duplicate_groups` | Um cliente de origem por linha, com grupo, sobrevivente, semelhança do nome, atributos corroborantes, estado da decisão (`ACTIVE`, `DISMISSED`) e carga em que foi tomada |

As colunas auxiliares calculam-se na *staging area* e não existem na origem: `frete_alocado` (linhas de fatura), `line_sum` e `header_line_difference` (faturas), `normalised_name`, `normalised_taxpayer`, `normalised_email` e `normalised_address` (clientes, só para comparação) e `classification_fallback` (produtos).

O enunciado pede as «estruturas de dados (tabelas; ficheiros)». Nas aulas práticas os dados chegavam em ficheiros `.dat`; aqui a origem é uma base SQL Server, pelo que a extração é feita diretamente para tabelas e a *staging area* não tem ficheiros de dados. Os ficheiros do projeto são os *scripts* SQL de criação e o ficheiro de parâmetros do projeto SSIS (`Project.params`).

As principais decisões de desenho:

- Cópia sem conversão: os valores guardam-se com o mesmo tipo e um `NULL` continua `NULL`. As normalizações usam colunas auxiliares.
- Histórico por carga: as tabelas não se esvaziam em cada execução. A mesma chave de origem pode existir em cargas diferentes mas não duas vezes na mesma (`UNIQUE (load_id, source_pk)`), o que permite comparar com a carga seguinte.
- Rejeitados em tabelas DQP: o registo rejeitado é copiado para a tabela DQP da sua origem e mantém-se em `stg_<origem>` com o estado `REJECTED`. Corrigi-los e carregá-los depois está fora do âmbito do trabalho.
- Rejeição por fatura: uma violação de R06, R07 ou R11 marca a fatura inteira, porque o frete é alocado sobre o conjunto das linhas.
- Decisão persistente nos duplicados, pelas razões já apresentadas.

As estruturas foram criadas e testadas em SQL Server (`mappings/03_ddl_staging_area.sql`, `05_ddl_staging_tabelas_tipadas.sql` e `06_testes_staging.sql`). Os 39 testes verificam as tabelas, a igualdade de tipo, tamanho e nulabilidade de cada coluna de negócio face à origem (143 colunas), as colunas técnicas, as chaves e restrições e o comportamento com dados de teste (valores por omissão, duplicados, estados inválidos, rejeitados e grupos de duplicados). Todos foram aprovados.

# Mapeamentos

## Origem para Staging

A cópia é 1:1: cada tabela de origem tem a sua `stg_<origem>`, com as mesmas colunas, tipos, precisão e nulabilidade, e nenhuma conversão é destrutiva. A tabela técnica `sysdiagrams` não se copia. A validação e a limpeza (regras R01 a R11, secção seguinte) fazem-se já na *staging area*, sobre colunas auxiliares ou sobre o estado de cada registo, sem alterar o valor copiado. O quadro mostra o percurso de cada tabela.

| Tabela de origem | Tabela da Staging | Destino no Data Mart |
|---|---|---|
| `customers` | `stg_customers` | `Dim_Cliente` (com o mapa de duplicados) |
| `zones` | `stg_zones` | Zona e país em `Dim_Cliente`; zona em `Dim_Fornecedor` |
| `employees` | `stg_employees` | `Dim_Funcionario`; vendedor atribuído em `Dim_Cliente` |
| `families`, `categories` | `stg_families`, `stg_categories` | Família, categoria e classificação em `Dim_Produto` |
| `products` | `stg_products` | `Dim_Produto`; fornecedor da linha em `Fact_Vendas` |
| `suplliers` | `stg_suplliers` | `Dim_Fornecedor` |
| `invoices`, `invoices_lines` | `stg_invoices`, `stg_invoices_lines` | `Fact_Vendas` |
| `purchases`, `purchases_lines`, `stocks_movements` | `stg_purchases`, `stg_purchases_lines`, `stg_stocks_movements` | Não carregadas: o enunciado pede um *data mart* de vendas, e em Kimball cada *data mart* trata um só processo de negócio. As linhas de compra sem produto são rejeitadas (R05) |

## Staging para Data Mart

O *data mart* só recebe registos `VALID` ou `CORRIGIDO`. As tabelas seguintes dão, para cada atributo, a origem, a transformação e a estratégia SCD.

@@include ../mappings/04_mapeamento_staging_datamart.md from="## 1. Convenções" to="## 8. Algoritmo" shift=1

# Regras de transformação, limpeza e rejeição

A limpeza segue quatro princípios: não alterar a origem nem perder o valor original, corrigir automaticamente só o que tem regra inequívoca, não inventar valores que os dados não suportam, e manter fora do *data mart*, em estruturas próprias, o que não se pode corrigir. Um atributo opcional em falta não rejeita a venda; uma chave, medida ou relação inválida rejeita-a.

@@include ../mappings/transformacoes-limpeza.md from="## 2. Regras de tratamento" to="## 3. Classificação" shift=1 drop_heading=1

## Duplicados de clientes (R01)

O critério de deteção é o do *profiling*. Para a comparação, o nome passa para maiúsculas, sem pontuação nem as formas jurídicas `LDA` e `SA`; a morada para maiúsculas, sem pontuação e com `R` inicial expandido para `RUA`; o NIF só conta se tiver 9 dígitos e não for só zeros; o email só conta com formato válido; o telefone junta os dígitos de `phone` e `mobile`. Um par é duplicado quando a semelhança do nome é pelo menos 0,80 e há pelo menos dois atributos corroborantes. O dígito de controlo do NIF não se usa, porque a maioria dos NIF da amostra falha a verificação.

O sobrevivente é o membro com a atualização mais recente (em empate, o menor número de cliente). Em cada carga só se avaliam pares em que pelo menos um dos clientes ainda não tem decisão; um cliente já absorvido não é reavaliado, e uma decisão só se desfaz por revisão explícita. O sobrevivente fica fixo enquanto a decisão estiver `ACTIVE`: se o seu registo mudar ou se provar que o agrupamento foi errado, a decisão desfaz-se por revisão (`DISMISSED`) e o par volta a ser avaliado. Esta imutabilidade evita partir o histórico, mas aceita o risco de um falso agrupamento inicial; com 26 clientes a amostra é pequena para calibrar o limiar. Na implementação em SSIS a deteção usa o componente *Fuzzy Grouping*, com o limiar calibrado sobre os mesmos pares; o resultado esperado é o mesmo mapa.

## Tratamento dos problemas financeiros

Os sinais negativos podem ser devoluções, e as diferenças entre cabeçalho e linhas podem ter outras causas, mas os dados não confirmam nenhuma explicação. Por isso não se alteram quantidades, preços nem totais: calculam-se os indicadores de discrepância na validação, registam-se a fatura, a regra e a diferença, e a fatura é rejeitada.

## Decisões fechadas para a 1.ª parte

- Vendas com IVA são `Valor_Liquido + Valor_IVA`, sem frete; o frete só entra no total faturado.
- O frete aloca-se proporcionalmente ao valor líquido, arredondado a 6 casas, com o resíduo na última linha por ordem de `invoice_line_stamp_id`.
- O membro desconhecido só se usa para o fornecedor em falta e para atributos descritivos opcionais. Nunca substitui a zona do cliente, a designação, a família ou a categoria do produto, nem uma referência, quantidade, preço ou total inválidos.
- A taxa de câmbio é a do dia da fatura; sem taxa, o registo é rejeitado e não se usa a do dia anterior.
- Idempotência: `source_table + source_pk + load_id` identifica a extração; o *data mart* usa chaves de negócio e *lookups*, pelo que repetir um lote não cria factos adicionais.

# Processo ETL

Esta secção especifica o ETL a implementar na 2.ª parte, com os componentes usados nas aulas práticas. Nada foi ainda construído em SSIS.

## Parâmetros e ordem de execução

O projeto tem um pacote, `Data Mart ETL Package`, organizado em *Sequence Container*. Nenhum componente tem servidores, bases de dados ou caminhos fixos: tudo vem de parâmetros do projeto (`Project.params`), ligados às propriedades `ServerName` e `InitialCatalog` dos gestores de ligação por expressões.

| Parâmetro | Conteúdo |
|---|---|
| `Origem_Servidor` | Servidor da base do sistema operacional |
| `Origem_BD` | Base do sistema operacional (`MoreRhythm`) |
| `DW_Servidor` | Servidor do *data mart* e da *staging area* (o mesmo) |
| `DM_BD` | Base do *data mart* (`MoreRhythm_DM`) |
| `STG_BD` | Base da *staging area* (`MoreRhythm_STG`) |
| `Caminho_Pacote` | Pasta do projeto, onde estão os *scripts* SQL de criação |

| Ordem | Componente | Função |
|---|---|---|
| 1 | *Execute SQL Task* (2) e *Foreach Loop Container* (2) | Criar as bases e as tabelas que ainda não existam |
| 2 | *Execute SQL Task* | Abrir o lote em `stg_load_control` (`RUNNING`) e guardar o `load_id` |
| 3 | *Sequence Container* «Load Temporal Dimensions» | Carregar `Dim_Data` e `Dim_Taxa_Cambio`, só se estiverem vazias |
| 4 | *Sequence Container* «Extract to Staging» | 12 *Data Flow Task*, um por tabela de origem |
| 5 | *Execute SQL Task* | Validação, limpeza, alocação do frete e preenchimento das tabelas DQP |
| 6 | *Data Flow Task* «Customer Duplicates» | Deteção de clientes duplicados (R01) |
| 7 | *Sequence Container* «Load Business Dimensions» | 4 *Data Flow Task*: cliente, produto, fornecedor e funcionário |
| 8 | *Execute SQL Task* e *Data Flow Task* «Load Fact_Vendas» | Apagar as chaves estrangeiras do facto, carregá-lo e recriá-las |
| 9 | *Execute SQL Task* | Reconciliação e fecho do lote (`SUCCEEDED`) |

Uma restrição de precedência de falha leva a uma *Execute SQL Task* que marca o lote `FAILED` com a mensagem de erro. As dimensões só carregam depois da deteção de duplicados, porque a chave do cliente depende do mapa.

## Extração para a Staging

Cada tabela de origem tem um *Data Flow Task*: *OLE DB Source* → *Derived Column* (`load_id`, `extraction_timestamp`, `source_pk`) → *OLE DB Destination*. A 1.ª carga extrai tudo; as seguintes são incrementais.

- Em `customers`, `employees`, `families`, `invoices`, `invoices_lines`, `purchases`, `purchases_lines` e `stocks_movements`, as datas de auditoria são fiáveis: a consulta devolve só os registos com `last_update` igual ou posterior ao maior já guardado em lotes `SUCCEEDED`. O filtro corre na origem, pelo que só atravessam a rede os registos novos ou alterados.
- Em `zones` e `categories` (sem datas de auditoria) e em `products` e `suplliers` (8 de 67 e 8 de 14 registos com `last_update` anterior à criação) a extração é estática e compara-se com a *staging area* por valor de resumo, a técnica do CRC das aulas. Calcula-se `raw_row_hash` (`SHA2_256`), um *Lookup* procura o último registo com a mesma chave e um *Conditional Split* separa novos, alterados e iguais, que se descartam.

## Validação e limpeza

As regras aplicam-se em *Execute SQL Task* sobre o lote, e cada registo rejeitado é copiado para a tabela DQP da sua origem com a regra e a descrição do problema.

1. Normalização (R02, R09): preencher as colunas `normalised_*` e tratar como ausente o valor vazio, só com espaços ou com formato inválido.
2. Atributos em falta (R03, R04): rejeitar clientes e fornecedores sem zona e produtos sem designação, família ou categoria.
3. Linhas e faturas (R05, R06, R07, R11): marcar a linha de compra sem produto; comparar `line_total` com `quantity × unit_price`; calcular `line_sum` e `header_line_difference`; comparar `final_total` com `products_total + shipping_cost + vat_value`, com tolerância de 0,01.
4. Integridade (R08): rejeitar a fatura cujo cliente ou produto não existe ou foi rejeitado.
5. Frete: nas faturas não rejeitadas, `frete_alocado` é proporcional ao valor da linha.
6. Estado: os restantes registos passam a `VALID` ou `CORRIGIDO` e são os únicos que a carga lê.

## Duplicados, dimensões e facto

A deteção de duplicados passa o nome normalizado pelo *Fuzzy Grouping*, que só mede a semelhança do nome. O critério completo de R01 (dois atributos corroborantes) aplica-se depois, numa *Execute SQL Task* sobre os pares candidatos, que também escolhe o sobrevivente.

As quatro dimensões seguem o mesmo padrão num *Data Flow Task*:

1. *OLE DB Source* com os registos `VALID` ou `CORRIGIDO` do lote (na dimensão do cliente, só os sobreviventes).
2. *Derived Column* com as transformações do mapeamento e os resumos `Hash_SCD1` e `Hash_SCD2`.
3. *Lookup* da versão corrente (`Versao_Atual = 1`) pela chave de negócio.
4. *Conditional Split*: sem correspondência, insere-se a 1.ª versão (início em 1900-01-01); `Hash_SCD1` diferente, atualizam-se os atributos de tipo 1 em todas as versões; `Hash_SCD2` diferente, fecha-se a versão corrente e insere-se outra; resumos iguais, não se faz nada, pelo que repetir o lote é inofensivo.

É a lógica do componente *Slowly Changing Dimension* das aulas, mas com *Lookup* e *Conditional Split*, porque aquele componente consulta a dimensão linha a linha e só é rápido com índice na chave de negócio; o *Lookup* guarda a dimensão em memória e o resumo evita comparar atributo a atributo. O índice existe na mesma (`IX_Dim_*_Atual`).

O *Data Flow Task* «Load Fact_Vendas» junta `stg_invoices_lines` e `stg_invoices` (só faturas não rejeitadas, com o cliente passado pelo mapa de duplicados) e faz um *Lookup* por dimensão, limitado à versão corrente nas de tipo 2. As linhas sem correspondência vão para a saída de erro e seguem para `dqp_invoices_lines`. Um *Lookup* por `BK_Linha_Fatura` separa as linhas novas (inserção) das existentes, e um segundo compara `Hash_Linha` para atualizar só as que mudaram. O `Hash_Linha` resume a linha e o cabeçalho, porque uma alteração ao frete no cabeçalho muda a alocação de todas as linhas sem as alterar. Os valores em euros são o valor original vezes a taxa do dia da fatura, a seis casas decimais.

## Reconciliação e eficiência

No fim de cada carga verificam-se os controlos seguintes, e se algum falhar o lote fica `FAILED`.

| Controlo | Resultado esperado na amostra |
|---|---|
| Faturas e linhas carregadas igual às válidas da Staging | 30 de 37 faturas e 82 de 93 linhas |
| `Σ Frete_Alocado` por fatura igual a `shipping_cost` | diferença zero |
| `Σ (Valor_Liquido + Valor_IVA + Frete_Alocado)` por fatura igual a `final_total` (tolerância 0,01) | diferença zero |
| Faturas dos clientes de cada par duplicado com o mesmo `SK_Cliente` | sim; `BK_Cliente_Origem` guarda os dois |
| Repetir a carga | 0 linhas inseridas, 0 atualizadas |

O processo é incremental e idempotente: dimensões e facto só inserem o que não existe e só atualizam o que mudou, e a marca de extração só considera lotes `SUCCEEDED`, pelo que um lote falhado é lido de novo. Para a eficiência exigida pelo enunciado, a extração filtra na origem, as consultas escolhem só as colunas necessárias e fazem as junções na base de dados, os *Lookup* mantêm as dimensões em memória e as chaves estrangeiras do facto são apagadas antes da carga e recriadas depois. Não se fizeram medições de desempenho, por a amostra ser pequena; ficam para a 2.ª parte.

# Moeda única em euros

O enunciado prevê a expansão para outros países da União Europeia e uma sucursal no Reino Unido, pelo que o modelo tem de permitir somar vendas em moedas diferentes usando o euro como moeda de uniformização. Os valores monetários do facto guardam-se na moeda original e em euros, com a taxa aplicada; assim mantém-se o valor original e agrega-se em euros sem recalcular. A taxa é a do dia da fatura e fica numa tabela com uma linha por moeda e dia (a tabela de conversão de moeda das aulas, com chave primária composta; o nome `Dim_Taxa_Cambio` é só uma convenção do projeto). Se não houver taxa para a moeda e o dia, o registo é rejeitado, e a própria base impõe isto através de uma chave estrangeira composta do facto.

A amostra só tem a moeda `EURO`, mapeada para `EUR`. A estrutura e a moeda `GBP` já estão previstas, pelo que a sucursal britânica não obriga a alterar o modelo; a carga de cotações de outras moedas e a regra para dias sem cotação ficam como extensão futura.

# Limitações

A amostra tem três clientes «Interno» (a empresa e as filiais), sem faturas, e um «Funcionário», com uma fatura de 971,37. Os internos não afetam as análises; a venda ao funcionário é real e entra no *data mart*, e o tipo de cliente permite excluí-la se a gestão quiser.

Limitações conhecidas:

- As estações usam datas fixas (20/03, 21/06, 23/09 e 21/12). Em 2025 só o equinócio de setembro (22/09) difere, por um dia, e a análise que usa estações (a 8, primavera) não é afetada.
- A origem não regista eliminações, pelo que os registos apagados não são detetados, e não guarda os valores antigos, pelo que o histórico das dimensões começa na primeira carga.
- Se um duplicado só for detetado depois de os dois clientes estarem carregados, é preciso reapontar as faturas: os factos do cliente absorvido (`BK_Cliente_Origem`) passam à versão corrente do sobrevivente num só `UPDATE` e as linhas absorvidas saem da dimensão. Fica especificado mas não implementado.
- A origem não guarda o histórico da relação produto-fornecedor. O facto fixa o `SK_Fornecedor` no momento da carga, pelo que as vendas já carregadas não mudam se o produto passar para outro fornecedor, mas uma mudança anterior à carga não se capta. É uma restrição do sistema operacional e não do desenho do *data mart*.

# Utilização de ferramentas de IA

Durante o trabalho usou-se o Claude Code, um assistente de inteligência artificial, para escrever e rever os *scripts* SQL e os testes, e para organizar e corrigir o texto dos documentos e deste relatório. As decisões de modelação, as regras de limpeza e as opções justificadas ao longo do texto são do grupo, que as escolheu a partir da análise da base de dados e do enunciado. O que a ferramenta produziu foi conferido contra a origem: os valores citados vêm de consultas à `MoreRhythm` e as estruturas foram criadas e testadas em SQL Server. O grupo leu e reviu todo o conteúdo e responde por ele.

# Anexo A: Matriz de requisitos analíticos

@@include ../modelo-dimensional/01_matriz_requisitos_analiticos.md shift=0

# Anexo B: Dicionário de dados e estratégias SCD

@@include ../modelo-dimensional/02_modelo_dimensional_dicionario_scd.md from="## 3. Dicionário" to="## 4. Hierarquias" shift=0

@@include anexo_c_staging.md shift=0
