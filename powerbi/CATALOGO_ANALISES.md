# Catálogo das 20 análises

Cada análise tem a pergunta, as medidas, as dimensões, a hierarquia ou operação OLAP, o grau de dificuldade e a consulta SQL equivalente (em `powerbi/consultas/`). O valor de cada visual do Power BI tem de bater com o da consulta. As 10 primeiras seguem a [matriz de requisitos](../modelo-dimensional/01_matriz_requisitos_analiticos.md); as 10 livres usam o mesmo modelo.

Medidas: *Vendas com IVA* = valor líquido + IVA, sem frete; valores em euros (`*_EUR`); *DD* = drill down, *RU* = roll up.

## Análises do enunciado

| # | Pergunta | Medidas | Dimensões | Hierarquia / operação | Dif. | Consulta | Autor |
|---|---|---|---|---|---|---|---|
| 1 | Vendas com IVA no 1.º semestre de 2025 por zona do cliente e categoria | Vendas com IVA | Data, Cliente, Produto | Data: Ano > Semestre | 1 | `AN01.sql` | Patrick |
| 2 | Frete alocado em fevereiro de 2025 por cidade do cliente e família | Frete alocado | Data, Cliente, Produto | Geografia do cliente; Produto | 1 | `AN02.sql` | Patrick |
| 3 | Quantidade no 1.º trimestre de 2025 por fornecedor e funcionário | Quantidade | Data, Fornecedor, Funcionário | nível folha | 1 | `AN03.sql` | Patrick |
| 4 | Valor líquido e IVA em 2025 por cliente e funcionário | Valor líquido, IVA | Data, Cliente, Funcionário | nível folha | 1 | `AN04.sql` | Patrick |
| 5 | Vendas com IVA no último dia de cada mês de 2025 por categoria, com drill down até produto | Vendas com IVA | Data, Produto | DD Categoria → Produto | 2 | `AN05.sql` | Patrick |
| 6 | Vendas com IVA na semana 6 de 2025 nos clientes da zona Norte, por família, com drill down até produto | Vendas com IVA | Data, Cliente, Produto | DD Família → Produto | 2 | [`AN06.sql`](consultas/AN06.sql) | Leonor |
| 7 | Quantidade no 1.º quadrimestre de 2025 por cliente e produto, com roll up de cliente só até o tipo de cliente | Quantidade | Data, Cliente, Produto | RU Cliente → Tipo de cliente (e só até aí) | 3 | [`AN07.sql`](consultas/AN07.sql) | Leonor |
| 8 | Valor do IVA na primavera de 2025 por cidade do cliente e família | Valor IVA | Data, Cliente, Produto | Geografia do cliente (cidade); Produto (família) | 1 | [`AN08.sql`](consultas/AN08.sql) | Leonor |
| 9 | Valor líquido em 2025 das categorias Ar, Cordas e Membranas por cliente e mês, com roll up de cliente só até a zona e de mês só até o trimestre | Valor líquido | Data, Cliente, Produto | RU Cliente → Zona; RU Mês → Trimestre | 3 | [`AN09.sql`](consultas/AN09.sql) | Leonor |
| 10 | Vendas com IVA e quantidade ao fim de semana do 2.º trimestre de 2025 nas famílias Acessórios, Amplificadores e Teclados, com drill down da zona do fornecedor ao fornecedor e da zona do cliente ao cliente | Vendas com IVA, Quantidade | Data, Fornecedor, Cliente, Produto | DD Zona fornecedor → Fornecedor; DD Zona cliente → Cliente | 3 | [`AN10.sql`](consultas/AN10.sql) (10a e 10b) | Leonor |

## Análises livres

| # | Pergunta | Medidas | Dimensões | Hierarquia / operação | Dif. | Consulta | Autor |
|---|---|---|---|---|---|---|---|
| 11 | Quanto se vende por trimestre e por tipo de cliente? | Vendas com IVA | Data, Cliente | Data: Ano > Trimestre | 1 | [`AN11.sql`](consultas/AN11.sql) | Patrick |
| 12 | Que posição ocupa cada produto dentro da sua família? | Vendas com IVA | Produto | DD Família → Produto; RANK por família | 2 | [`AN12.sql`](consultas/AN12.sql) | Patrick |
| 13 | Que peso tem o frete nas vendas, por zona do cliente? | Frete alocado, valor líquido | Cliente, Zona | RU Zona → País (ROLLUP) | 2 | [`AN13.sql`](consultas/AN13.sql) | Patrick |
| 14 | Como evoluem as vendas e a quantidade de mês para mês? | Vendas com IVA, quantidade | Data | Data: Ano > Mês; variação face ao mês anterior (LAG) | 3 | [`AN14.sql`](consultas/AN14.sql) | Patrick |
| 15 | Que peso e que peso acumulado (Pareto) tem cada categoria nas vendas? | Vendas com IVA | Produto | DD Categoria → Família; percentagem do total e acumulado | 4 | [`AN15.sql`](consultas/AN15.sql) | Patrick |
| 16 | Quanto se vende por zona, cidade e cliente? | Vendas com IVA | Cliente, Zona | DD Zona → Cidade → Cliente (ROLLUP) | 1 | [`AN16.sql`](consultas/AN16.sql) | Leonor |
| 17 | Que peso tem cada fornecedor na sua zona e que posição ocupa? | Vendas com IVA | Fornecedor, Zona | DD Zona do fornecedor → Fornecedor; percentagem e ranking por janela | 2 | [`AN17.sql`](consultas/AN17.sql) | Leonor |
| 18 | Que faturas têm a data de pagamento registada depois do prazo acordado com o cliente, por tipo de cliente e cliente? | Faturas, dias até ao pagamento, valor depois do prazo | Data (fatura e pagamento), Cliente | DD Tipo de cliente → Cliente (ROLLUP); agregação condicional | 4 | [`AN18.sql`](consultas/AN18.sql) | Patrick |
| 19 | Que peso tem cada funcionário, departamento e grupo nas vendas? | Vendas com IVA, quantidade, faturas | Funcionário | DD Grupo → Departamento → Funcionário (ROLLUP); peso no grupo por janela | 3 | [`AN19.sql`](consultas/AN19.sql) | Patrick |
| 20 | Qual é o valor em euros e na moeda original por ano, trimestre e moeda? | Valor total, valor total em EUR | Data, Moeda | RU Trimestre → Ano; taxa média implícita | 2 | [`AN20.sql`](consultas/AN20.sql) | Leonor |

Graus de dificuldade: 1 = agrupamento simples com filtros; 2 = drill down ou funções de janela; 3 = vários níveis de roll up controlados (`GROUPING SETS`); 4 = agregação condicional ou análise do histórico SCD2.

## Estado (10/12/2026)

- As 20 análises estão feitas no Power BI sobre o Data Mart carregado: `analises_patrick.pbix` (análises 1 a 5 e 11 a 15) e `analises_leonor.pbix` (6 a 10 e 16 a 20), os dois sobre o modelo de `modelo_base.pbix`. O parâmetro `ServidorSQL` indica o servidor; para abrir noutra máquina, alterá-lo em *Transformar dados > Gerir parâmetros*.
- Cada visual foi comparado com a consulta SQL correspondente (`consultas/ANxx.sql`) e os totais coincidem. As capturas estão em `docs/img/` (análises do Patrick) e em `relatorio/img/` (todas), e entram nas secções 9 e 10 do relatório.
- Resultados vazios por falta de dados na amostra (explicados na secção final deste catálogo e no relatório): análises 6 e 10.
- Nota para as consultas com `sqlcmd`: ler os ficheiros em UTF-8 (`-f 65001`), senão os filtros com acentos (por exemplo `Acessórios`) não encontram linhas.

## Verificação das análises 6 a 10 e 16 a 20 no Data Mart carregado (09/12/2026)

As dez consultas correm sem erros sobre `MoreRhythm_DM` (facto com 82 linhas, de 31/01/2025 a 01/05/2025). Duas devolvem 0 linhas (6 e 10) porque os dados não têm vendas que cumpram o filtro, não por erro:

| Análise | Resultado | Porquê |
|---|---|---|
| AN06 | 0 linhas | Não há vendas na semana 6 de 2025 (3 a 9 de fevereiro). Com a semana 5 a mesma consulta devolve a família e os produtos (por exemplo Part Numbers, 4,67 EUR) |
| AN10 (10a e 10b) | 0 linhas | Não há vendas ao fim de semana e as famílias Amplificadores e Teclados não existem na amostra. Sem o filtro do fim de semana devolve zona e fornecedor (Norte, 295,20 EUR) e zona e cliente (Sul, 295,20 EUR) |
| AN18 | 21 linhas (com subtotais) | 30 faturas, 27 com a data de pagamento depois do prazo acordado; vendas com IVA 43 467,95 EUR. A análise compara datas registadas e não interpreta a causa dos prazos |
| AN19 | 15 linhas (com subtotais) | 6 funcionários em 3 grupos; total 43 467,95 EUR, 268 unidades, 30 faturas |
| AN07, AN08, AN09, AN16, AN17, AN20 | com dados | AN20: total 44 351,45 EUR em EUR, igual à reconciliação; AN17: 5 fornecedores em 3 zonas, a soma de cada zona dá 100 % |

Nota de execução: com `sqlcmd` os ficheiros têm de ser lidos em UTF-8 (`-f 65001`), senão os filtros com acentos (por exemplo `Acessórios`) não encontram linhas.
