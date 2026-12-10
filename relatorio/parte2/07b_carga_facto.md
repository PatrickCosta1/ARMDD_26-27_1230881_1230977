# ETL: carga do facto

O pacote `Carregar_Fact_Vendas` carrega `Fact_Vendas`, com uma linha por linha de fatura. É o último pacote da `Main`, porque precisa de todas as dimensões e da tabela de taxas de câmbio já carregadas. Tem quatro tarefas **Execute SQL** em sequência:

1. **Criar sinónimos da staging:** cria, na base do *data mart*, os sinónimos `syn_stg_invoices`, `syn_stg_invoices_lines`, `syn_stg_products`, `syn_stg_customer_duplicate_groups`, `syn_dqp_invoices` e `syn_dqp_invoices_lines`, com o nome da base vindo do parâmetro `StagingAreaDBName`.
2. **Apagar FK do facto:** executa `DropFKs.sql`, que apaga as 7 chaves estrangeiras do facto (data da fatura, data de pagamento, cliente, produto, fornecedor, funcionário e moeda), se existirem.
3. **Carregar Fact_Vendas:** executa `CargaFactVendas.sql`.
4. **Criar FK do facto:** executa `CreateFKs.sql`, que recria as 7 chaves estrangeiras.

As chaves estrangeiras são apagadas antes da carga e recriadas depois, como no laboratório, para que a base não as verifique linha a linha durante a carga. Recriá-las no fim valida o resultado todo de uma vez: se alguma linha do facto apontasse para uma chave inexistente, a criação da chave falharia e a `Main` terminaria com erro.

## Porquê um *script* e não um fluxo de dados

A carga do facto é um *script* T-SQL e não um *Data Flow* com um *Lookup* por dimensão. O *script* tem de ver ao mesmo tempo o cabeçalho e todas as linhas da fatura (para a soma das linhas, a alocação do frete e as rejeições por fatura), e a rejeição de uma linha rejeita a fatura inteira, o que num *Data Flow* exigiria agregações e junções adicionais. Em T-SQL a lógica é a mesma, fica legível e testável por comando, a comparação faz-se com conjuntos em vez de linha a linha, e corre numa só transação. O *script* é idempotente: repetir a carga sem alterações não muda nenhuma linha.

## Passos do *script*

1. **Cabeçalhos.** Junta `stg_invoices` com as somas das linhas e com as chaves das dimensões: o cliente (já consolidado, ver abaixo), o funcionário, a moeda e a taxa de câmbio do dia da fatura para euros. As dimensões de tipo 2 são consultadas pela **versão corrente** (`Versao_Atual = 1`). As chaves das datas calculam-se diretamente (`aaaammdd`), e uma data de pagamento em falta (`1900-01-01`) liga ao membro «Sem data» (−1).
2. **Linhas.** Junta as linhas com o produto (versão corrente) e o fornecedor.
3. **Rejeições.** Determina a regra que rejeita cada fatura (R06, R07, R11 ou R08, pela primeira que se aplica) e copia a fatura e as suas linhas para `dqp_invoices` e `dqp_invoices_lines`, uma só vez por regra.
4. **Faturas aceites.** Calcula o frete alocado e os valores em euros das linhas das faturas que não foram rejeitadas.
5. **Carga incremental.** Atualiza as linhas que já existem e mudaram e insere as novas, por `BK_Linha_Fatura`.

### Cliente consolidado

Como `Dim_Cliente` usa `BK_Cliente = COALESCE(sobrevivente, número)`, a fatura de um cliente absorvido liga à versão corrente do sobrevivente: o *script* consulta o mapa `stg_customer_duplicate_groups` (só as decisões `ACTIVE`) e usa o sobrevivente como chave de negócio. As faturas dos clientes 10 e 18, por exemplo, ficam todas ligadas ao mesmo `SK_Cliente`.

### Alocação do frete

Na origem o frete está no cabeçalho da fatura (`shipping_cost`), mas o facto é ao nível da linha. O frete é repartido pelas linhas em proporção ao valor líquido de cada uma, com o resto do arredondamento na última linha da fatura, para que a soma seja exatamente o frete do cabeçalho:

```
Frete_Alocado(linha) = round( shipping_cost x line_total(linha) / soma de line_total das linhas da fatura , 6 )
```

Para a última linha da fatura (por `invoice_line_stamp_id`), o valor é `shipping_cost` menos a soma das restantes. Se a soma das linhas for zero, o frete divide-se igualmente pelas linhas. O valor total da linha é `Valor_Liquido + Valor_IVA + Frete_Alocado`. O teste `ssis/tests/frete_soma.sql` confirma que, nas 30 faturas carregadas, a soma do frete alocado é igual a `shipping_cost` (diferença zero).

### Valores em euros

Cada valor monetário guarda-se na moeda original e em euros: `Valor_*_EUR = round(valor × taxa do dia da fatura, 6)`, com a taxa lida de `Fact_Taxa_Cambio` para o par (moeda da fatura, EUR). Na amostra todas as faturas são em euros (a moeda `EURO` da origem corresponde a `EUR`, com taxa 1), pelo que os valores em euros são iguais aos originais. Se a taxa para a moeda e o dia não existir, a fatura é rejeitada por R08.

### Carga incremental e idempotente

A extração traz a fatura inteira quando uma das partes muda. O *script* atualiza uma linha existente só se algum atributo for diferente do já gravado (comparação com `INTERSECT`, que trata `NULL` como valor) e insere as linhas cuja `BK_Linha_Fatura` ainda não existe. Por isso a 2.ª execução, sem alterações, não insere nem atualiza nada. As datas de criação e de alteração da origem ficam em `Data_Criacao_Origem` e `Data_Atualizacao_Origem`.

O fornecedor de cada linha é o do produto no lote, se o produto veio na extração; senão mantém-se o já gravado para a linha ou, em última instância, o último fornecedor das vendas desse produto. Um produto sem fornecedor liga ao membro «Sem fornecedor» (−1).

## Resultados

Resultados da `Main` do zero (09/12/2026), registados em `docs/evidencias_execucao.md`:

| Medida | Valor |
|---|---|
| Linhas de fatura na origem | 93 (37 faturas) |
| Linhas carregadas em `Fact_Vendas` | **82** (30 faturas) |
| Linhas rejeitadas | **11** (7 faturas: R06 em 4, R07 em 1, R11 em 2) |
| Chaves estrangeiras criadas no fim | 7 |
| 2.ª execução, sem alterações | 0 inseridas, 0 atualizadas |

As 82 linhas mais as 11 rejeitadas dão as 93 da origem, o mesmo resultado do protótipo da 1.ª parte.

## Testes

- `ssis/tests/reconciliacao_facto.sql` (12 de 12): as linhas e as faturas da origem são iguais às do facto mais as rejeitadas; o valor líquido, o IVA, o frete e o total final do cabeçalho batem com a soma do facto; aceites mais rejeitadas dão o total da origem; `Valor_Total` é igual a líquido mais IVA mais frete em todas as linhas; os valores em euros são iguais aos originais; não há linhas de fatura duplicadas nem linhas do facto que não existam na origem; nenhuma linha tem cliente, produto ou funcionário desconhecido.
- `ssis/tests/frete_soma.sql`: a soma do frete alocado é igual ao frete do cabeçalho em todas as 30 faturas.
- `ssis/tests/incremental_facto.sql`, sobre bases descartáveis: uma fatura nova é inserida, uma fatura com data de pagamento alterada é atualizada sem duplicar, e repetir a carga não altera nada (5 de 5 testes nas fases 1 a 3 e 2 de 2 na verificação de idempotência).

## Limitações

- **Uma linha por produto e fatura.** A chave primária do facto (`SK_Data_Fatura`, `SK_Cliente`, `SK_Produto`, `SK_Fornecedor`, `SK_Funcionario`, `SK_Moeda`, `Numero_Fatura`) não inclui a linha, pelo que duas linhas da mesma fatura com o mesmo produto violam a chave. Nos dados reais há 0 casos; se aparecessem, teriam de se agregar ou a fatura rejeitar-se.
- **Fornecedor não historiado.** O facto fixa o fornecedor no momento da carga, e a origem não guarda a relação produto-fornecedor no tempo: uma mudança de fornecedor de um produto só se reflete em linhas novas.
- **Faturas já carregadas mantêm o cliente.** Se um duplicado só for detetado depois de as faturas dos dois clientes estarem carregadas, o facto não é reapontado, porque não guarda o cliente de origem.
- **Sem facto de compras.** `purchases`, `purchases_lines` e `stocks_movements` são copiadas para a *staging area*, mas não há facto de compras nem de stock no *data mart*. Estão fora do âmbito do trabalho, centrado nas vendas. As 12 linhas de compra sem produto (R05) ficam, ainda assim, em `dqp_purchases_lines`.
