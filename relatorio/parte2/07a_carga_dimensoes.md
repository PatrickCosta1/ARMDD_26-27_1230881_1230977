# ETL: carga das dimensões

## Estrutura dos pacotes

Cada dimensão tem o seu pacote `Carregar_Dim_<X>`, e a `Main` chama-os depois da extração, pela ordem do projeto: `Carregar_Dim_Data` e `Carregar_Fact_Taxa_Cambio` antes da extração; `Carregar_Dim_Zona` e a deteção de duplicados depois dela; `Carregar_Dim_Funcionario`, `Carregar_Dim_Fornecedor` e `Carregar_Dim_Produto`; por fim `Carregar_Dim_Cliente` e o facto. A Staging é esvaziada em cada execução e a extração é incremental: na 2.ª execução só vêm os registos que mudaram (por exemplo 0 faturas, 2 produtos e 0 clientes). Por isso nenhum pacote recarrega tudo: cada um faz SCD e inserção por chave de negócio.

Os pacotes de Funcionário, Fornecedor e Produto têm a mesma estrutura, de duas tarefas **Execute SQL**:

1. **Criar sinónimos da Staging:** cria, na base do Data Mart, sinónimos (`syn_stg_*` e `syn_dqp_*`) para as tabelas da Staging, com o nome da base vindo do parâmetro `StagingAreaDBName` (por expressão). Assim o *script* de carga corre sobre o Data Mart e lê e escreve a Staging sem nomes de bases de dados fixos.
2. **Carregar a dimensão:** executa o *script* `Carga<X>.sql` (em `SQL Scripts\Queries`, lido por uma ligação de ficheiro cujo caminho vem de `PackagePath`).

Optou-se por *scripts* SQL em vez de um fluxo de dados (Data Flow) com o componente Slowly Changing Dimension, Conditional Split e Lookups, que é a abordagem dos laboratórios (exercícios 4 a 6). Os motivos foram três. Primeiro, o componente SCD atualiza com tarefas *OLE DB Command*, que executam uma instrução por linha, enquanto o *script* compara e atualiza conjuntos inteiros numa só instrução, o que serve o requisito de eficiência do enunciado. Segundo, a lógica fica num ficheiro legível, dentro de uma transação, e testável por comando (os testes `scd_*.sql` alteram a *staging* e verificam o resultado), o que o assistente do componente não permite. Terceiro, a limpeza, a rejeição para `dqp_<origem>` e o SCD ficam no mesmo sítio e não repartidos por vários componentes. Os componentes dos laboratórios foram usados onde são a melhor opção: a extração (origem e destino OLE DB, *Row Count*, contentores *Sequence*), a deteção de duplicados (*Fuzzy Lookup*, *Fuzzy Grouping*, *Lookup*, *Conditional Split*, *Data Conversion*), os ciclos *Foreach* de criação das bases e a orquestração (*Execute Package*, parâmetros do projeto, catálogo `SSISDB` e Job do SQL Agent). O resultado é o do componente, e a lógica corresponde à dele: atributos de tipo 1 (*changing*) atualizados em todas as versões, atributos de tipo 2 (*historical*) que abrem nova versão.

## Lógica de cada *script*

1. **Limpeza (R02):** textos aparados (`LTRIM`/`RTRIM`), vazio passa a `NULL` nos atributos opcionais, NIF não identificativo passa a `N/D`, email vazio ou com formato inválido passa a `NULL` (o valor original fica na Staging).
2. **Rejeições (R03 e R04):** o registo que não cumpre a regra não carrega e fica na tabela `dqp_<origem>` com a regra e o motivo, uma só vez por registo e regra (R03: fornecedor sem zona válida; R04: produto sem designação, família ou categoria).
3. **Tipo 1:** se algum atributo de tipo 1 mudou, atualiza **todas** as versões da chave (sem nova versão).
4. **Tipo 2:** se algum atributo de tipo 2 da versão corrente mudou, fecha-a (`Data_Fim`, `Versao_Atual = 0`) e insere a nova versão com a data de alteração (`max(data da alteração, início anterior + 1)`).
5. **Novos:** insere a primeira versão (`Data_Inicio = 1900-01-01`).

A comparação trata `NULL` como valor (`INTERSECT`), o que evita criar versões por diferenças entre `NULL` e `NULL`. Cada *script* corre numa transação, e uma 2.ª execução sem alterações não mexe em nenhuma linha.

| Dimensão | Tipo 1 | Tipo 2 | Rejeições | Observações |
|---|---|---|---|---|
| `Dim_Funcionario` | código, nome, email | grupo, departamento, chefe | — | Nome do chefe por auto-junção (BK do chefe), acompanha o nome corrente do chefe em todas as versões; email com dois `@` (funcionários 2 e 5) passa a `NULL` |
| `Dim_Fornecedor` | nome, NIF, contactos, morada, prazo de pagamento | tipo, cidade, zona | R03 → `dqp_suplliers` | Fornecedores 3 e 13 (sem zona) não carregam; a zona vem de `Dim_Zona`, partilhada com o cliente |
| `Dim_Produto` | designação | família, categoria, classificação, taxa de IVA | R04 → `dqp_products` | `Z001` e `CORSR` não carregam; se uma família ou categoria muda de nome, todos os produtos dela ganham nova versão, mesmo os que não vieram na Staging |

`Carregar_Dim_Data` gera o calendário de 2020 a 2035 (5 844 dias, mais o membro −1) só se a dimensão estiver vazia, e carrega `Dim_Moeda` (EUR e GBP); `Carregar_Fact_Taxa_Cambio` insere, por dia e par de moedas da tabela de apoio, a taxa que ainda não existe (23 376 linhas = 5 844 dias × 4 pares; EUR→EUR = 1; as taxas GBP/EUR são ilustrativas, porque a origem só tem euros).

## Resultados

Resultados da `Main` do zero (09/12/2026), registados em `docs/evidencias_execucao.md`; a 2.ª execução, sem alterações, não mudou nenhuma linha:

| Dimensão | Registos na Staging | Carregados | Rejeitados |
|---|---:|---:|---|
| `Dim_Funcionario` | 6 | 6 | 0 (2 emails passam a `NULL`) |
| `Dim_Fornecedor` | 14 | 12 | 2 (fornecedores 3 e 13, R03) |
| `Dim_Produto` | 67 | 65 | 2 (`Z001` e `CORSR`, R04) |
| `Dim_Data` | — | 5 844 (+ membro −1) | — |
| `Fact_Taxa_Cambio` | — | 23 376 | — |
| `Dim_Zona` | — | 5 (+ desconhecido) | — |
| `Dim_Cliente` | 26 | 21 (+ desconhecido) | 2 (clientes 2 e 20, R03); 3 absorvidos como duplicados |

Em todos os pacotes a 2.ª execução não altera linhas. O desempenho depende da pesquisa da versão corrente por chave de negócio, por isso cada dimensão tem um índice não agrupado nessa chave (no laboratório, sem ele, 140 mil linhas demoraram cerca de uma hora).
