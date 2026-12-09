# Taxas de câmbio (Fact_Taxa_Cambio)

A base de dados de origem só tem valores em euros, por isso não existem taxas reais para carregar.
Para o `Fact_Taxa_Cambio` ter conteúdo e o facto de vendas poder converter valores, usámos taxas
**ilustrativas e constantes** em todos os dias (2020 a 2035). Não representam cotações reais.

| Origem | Destino | Taxa | Nota |
|---|---|---:|---|
| EUR | EUR | 1 | exata |
| GBP | GBP | 1 | exata |
| GBP | EUR | 1,15 | ilustrativa |
| EUR | GBP | 0,86956522 | inverso de 1,15 |

Onde estão: tabela de apoio `stg_taxa_cambio_lookup` na Staging Area, criada e preenchida por
`SQL Scripts/Staging Area/CreateStageTableTaxaCambio_Lookup.sql` (não é esvaziada e não duplica linhas).

Como se carrega: `Carregar_Fact_Taxa_Cambio.dtsx` insere, para cada dia da `Dim_Data` e cada par da tabela de
apoio, a linha que ainda não existe no `Fact_Taxa_Cambio`. A 2.ª execução insere 0 linhas.
Resultado esperado: 5 844 dias × 4 pares = 23 376 linhas.

Para usar taxas reais basta alterar ou acrescentar linhas na tabela de apoio (melhoramento previsto no relatório).
