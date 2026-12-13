# ETL: extração, limpeza e duplicados

Esta secção descreve os pacotes que criam as bases, extraem os dados da origem, detetam os clientes duplicados e aplicam as regras de limpeza R01 a R11. A carga das dimensões e do facto é descrita nas secções seguintes. O projeto tem 13 pacotes, e a `Main` executa-os pela ordem descrita na arquitetura.

## Pacotes do projeto

| Pacote | Função |
|---|---|
| `Main` | Executa os restantes pacotes (*Execute Package Task*) com restrições de precedência |
| `Criar_SA`, `Criar_DM` | Criam a base de dados (ligação `master`) e executam, num *Foreach Loop* sobre a pasta de *scripts*, um *script* por tabela |
| `Extrair_Origem` | Abre o lote, copia as 12 tabelas de origem para a *staging area* e fecha o lote |
| `Detetar_Duplicados_Clientes` | Deteta os clientes duplicados (R01) e grava o mapa de duplicados |
| `Carregar_Dim_Data`, `Carregar_Fact_Taxa_Cambio` | Calendário, moedas e taxas de câmbio |
| `Carregar_Dim_Zona`, `_Funcionario`, `_Fornecedor`, `_Produto`, `_Cliente` | Dimensões, com SCD e rejeições |
| `Carregar_Fact_Vendas` | Facto, com alocação do frete, euros, rejeições e carga incremental |

Os *scripts* de criação não apagam dados: o das tabelas da *staging area* esvazia a tabela se ela já existir (as de dados copiados) e os do *data mart* só criam o que não existe, por isso a 2.ª execução da `Main` não perde dados.

## Extração para a Staging

O pacote `Extrair_Origem` tem 12 fluxos de dados (*Data Flow Task*), um por tabela, cada um com uma origem OLE DB sobre a base `MoreRhythm` e um destino OLE DB sobre a tabela `stg_<origem>`, agrupados em contentores: tabelas de referência, dados de negócio, e compras e stocks. Antes dos fluxos, a tarefa «Preparar» lê de `stg_load_control` o início da última execução com sucesso (variável `LastExtraction`), e a tarefa «Abrir lote» insere uma linha com o estado `RUNNING` e guarda o `load_id` (variável `LoadId`). Cada fluxo conta as linhas que copia (variáveis `Rows<tabela>`). No contentor das compras, depois da cópia de `purchases_lines`, uma tarefa Execute SQL («Rejeitar linhas de compra sem produto», regra R05) grava em `dqp_purchases_lines` as linhas sem produto, só se ainda não lá estiverem (a 2.ª execução não as duplica). A tarefa «Fechar lote» regista o fim e o total de linhas extraídas e passa o estado a `SUCCEEDED`.

![Figura – Contentor «Compras e stocks» do pacote `Extrair_Origem`, com a tarefa «Rejeitar linhas de compra sem produto» (R05) depois da cópia de `purchases_lines`.](../img/ssis_r05_tarefa.png)

A extração é incremental nas quatro tabelas de negócio com datas de auditoria (`customers`, `products`, `invoices` e `invoices_lines`). A consulta de origem devolve os registos criados ou alterados desde `LastExtraction`, e também os que não têm datas de auditoria:

```sql
SELECT ... FROM [dbo].[customers]
WHERE last_update_date >= CAST(? AS date) OR create_date >= CAST(? AS date)
   OR (create_date IS NULL AND last_update_date IS NULL)
```

O filtro corre na origem, por isso só atravessam a rede os registos que mudaram. Nas faturas, a fatura é a unidade de carga, porque o frete é alocado sobre o conjunto das linhas: as consultas de `invoices` e `invoices_lines` trazem a fatura inteira (cabeçalho e todas as linhas) sempre que uma das partes mudou, com uma subconsulta cruzada sobre a outra tabela. As restantes oito tabelas (`zones`, `categories`, `families`, `suplliers`, `employees`, `purchases`, `purchases_lines` e `stocks_movements`) copiam-se inteiras em cada execução: umas não têm datas de auditoria e outras são pequenas ou não alimentam o facto de vendas.

Na 1.ª execução não há lote concluído e extrai-se tudo (1 057 linhas). Numa 2.ª execução sem alterações na origem, as tabelas de negócio não trazem nada, a não ser os registos sem datas de auditoria (0 faturas, 0 clientes e 2 produtos, `Z001` e `CORSR`), e o lote extrai 836 linhas, as das tabelas copiadas inteiras e esses registos. Como o limite é o início da última execução com sucesso, um lote que falhe não avança o limite e é lido de novo.

## Duplicados de clientes (R01)

O pacote `Detetar_Duplicados_Clientes` segue a técnica do Exercício 8 do laboratório (*Fuzzy Lookup* e *Fuzzy Grouping*). O fluxo lê os clientes da *staging area* (número, nome, NIF, morada e cidade), limpa as colunas de comparação, e executa:

1. Lookup contra a `Dim_Cliente` por chave de negócio, para separar os clientes que já existem dos novos.
2. Fuzzy Lookup (semelhança mínima 0,77) dos clientes novos contra a `Dim_Cliente` já carregada.
3. Fuzzy Grouping (semelhança mínima 0,70) dos clientes novos entre si, sobre o nome, o NIF, a morada e a cidade, com destino na tabela de trabalho `stg_dup_inside_source`.
4. Uma tarefa Execute SQL «Gravar mapa de duplicados» passa cada grupo com mais de um membro para `stg_customer_duplicate_groups`: o sobrevivente é o registo canónico do grupo e só se inserem clientes que ainda não estão no mapa. A tarefa «Limpar tabela de trabalho» esvazia antes a `stg_dup_inside_source`.

O mapa é lido depois por `Carregar_Dim_Cliente`, onde a chave do cliente passa a ser `COALESCE(sobrevivente, número)`, e por `Carregar_Fact_Vendas`, que liga as faturas do cliente absorvido ao sobrevivente.

Calibração do limiar. Os limiares calibraram-se por tentativa e erro sobre uma amostra com duplicados conhecidos, como no laboratório: os 3 pares identificados no *profiling* da 1.ª parte (clientes 10 e 18, 8 e 22, 5 e 26).

| Limiar do Fuzzy Grouping | Pares verdadeiros agrupados | Falsos positivos | Resultado |
|---|---|---|---|
| 0,47 (valor do laboratório) | 3 de 3 | 1 (clientes 20 e 25, semelhança 0,591) | recusado |
| 0,70 | 3 de 3 | 0 | escolhido |

O falso positivo eram o cliente interno `MaisRitmo (interno)` e `MaisRitmo - Filial Porto (interno)`: entidades distintas, com nomes parecidos e quase todos os outros campos vazios. Os pares verdadeiros têm semelhança 1,000 (10 e 18), 0,865 (8 e 22) e 0,808 (5 e 26), e o falso positivo 0,591, pelo que qualquer limiar entre 0,60 e 0,80 dá o resultado certo; escolheu-se 0,70 por ficar a meio, com folga dos dois lados. O teste `ssis/tests/duplicados_esperados.sql` confirma os 3 grupos, cada par no mesmo grupo e sem falsos positivos (6 de 6 testes), e a 2.ª execução do pacote não duplica o mapa.

Limitações. O limiar foi calibrado com 26 clientes e deve ser revalidado se o volume ou os dados mudarem. O limiar do *Fuzzy Lookup* (0,77) é o do laboratório e não foi calibrado, porque a `Dim_Cliente` estava vazia na altura da calibração. As saídas dos clientes já existentes na `Dim_Cliente` (os que o *Lookup* e o *Fuzzy Lookup* encontram) não têm destino no pacote: um cliente novo que fosse duplicado de um já carregado seria detetado mas não ficaria no mapa. Nenhuma carga da amostra o exige, e fica como melhoramento (secção «Melhoramentos possíveis e limitações»).

## Regras de limpeza e rejeição

A limpeza faz-se na carga de cada dimensão e do facto, e cada registo rejeitado é copiado para a tabela `dqp_<origem>` da sua origem, com a regra violada e a descrição do problema, uma só vez por registo e regra. Os valores originais nunca se alteram na *staging area*.

| Regra | Problema | Onde se aplica | Resultado na amostra |
|---|---|---|---|
| R01 | Clientes duplicados | `Detetar_Duplicados_Clientes` | 3 grupos: 10 e 18, 8 e 22, 5 e 26 |
| R02 | Email ou telemóvel em falta, email inválido, NIF não identificativo | Carga de clientes, funcionários e fornecedores | A coluna transformada fica `NULL` (email) ou `N/D` (NIF); 2 emails de funcionários passam a `NULL` |
| R03 | Zona em falta | `Carregar_Dim_Cliente` e `Carregar_Dim_Fornecedor` | Clientes 2 e 20 em `dqp_customers`; fornecedores 3 e 13 em `dqp_suplliers` |
| R04 | Produto sem designação, família ou categoria | `Carregar_Dim_Produto` | `Z001` e `CORSR` em `dqp_products`; produto sem fornecedor carrega com o membro «Sem fornecedor» (−1) |
| R05 | Linha de compra sem produto | `Extrair_Origem` (tarefa «Rejeitar linhas de compra sem produto») | 12 linhas em `dqp_purchases_lines`, uma só vez por linha |
| R06 | Quantidade × preço diferente do total da linha (ou linha sem IVA) | `Carregar_Fact_Vendas` | 4 faturas rejeitadas |
| R07 | Total de produtos do cabeçalho diferente da soma das linhas | `Carregar_Fact_Vendas` | 1 fatura rejeitada |
| R08 | Referência sem dimensão (cliente, funcionário, produto, fornecedor, moeda, taxa ou data) | `Carregar_Fact_Vendas` | 0 faturas |
| R09 | Diferenças de representação textual | `Detetar_Duplicados_Clientes` (colunas de comparação normalizadas) | Só para comparar; o original não se altera |
| R10 | Repetição de registos em cargas sucessivas | Extração incremental e carga por chave de negócio | 2.ª execução sem linhas novas nem alteradas |
| R11 | `final_total` diferente de `products_total + shipping_cost + vat_value` | `Carregar_Fact_Vendas` | 2 faturas rejeitadas |

R06, R07, R08 e R11 rejeitam a fatura inteira, porque o sinal negativo pode ser uma devolução que os dados não permitem confirmar e porque o frete é alocado sobre o conjunto das linhas. Quando uma fatura viola mais do que uma regra, regista-se a primeira pela ordem R06, R07, R11, R08. No total, 7 faturas e as suas 11 linhas ficam nas tabelas `dqp_invoices` e `dqp_invoices_lines`, e as outras 30 faturas e 82 linhas seguem para o facto.

As regras R03, R04 e R08 interagem: uma fatura que referenciasse um cliente ou produto rejeitado seria rejeitada por R08. Na amostra isso não acontece, porque os clientes e produtos rejeitados (2 e 20, `Z001` e `CORSR`) não têm faturas.

## Limitações do processo

- Se um fluxo de `Extrair_Origem` falhar, o lote pode ficar no estado `RUNNING` em vez de `FAILED`. Não afeta a extração seguinte, porque o limite só considera lotes `SUCCEEDED`, mas deixa um lote preso em `stg_load_control`.
- A tabela de trabalho `stg_dup_inside_source` tem colunas com o nome que o componente *Data Conversion* lhes dá (`Copy of name`, ...), pelo que renomear essas colunas no pacote obriga a regenerar a tabela.
- A origem não regista eliminações, por isso os registos apagados na origem não são detetados.
- O componente *Fuzzy Lookup* cria na base do *data mart*, onde está a `Dim_Cliente` que usa como referência, quatro tabelas técnicas (`FuzzyLookupMatchIndex`, a mesma com um sufixo gerado e duas `tg_DataCleaningMaintenance_*`) para manter o índice de correspondência. Não pertencem ao modelo dimensional, que continua a ter as 9 tabelas descritas na secção «Modelo dimensional final», e não têm dados de negócio.
