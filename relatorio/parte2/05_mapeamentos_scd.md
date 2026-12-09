# Mapeamentos e estratégia SCD final

Para cada atributo do Data Mart indica-se a origem, as operações de transformação e limpeza e a estratégia SCD (tipo 1 = substituição, tipo 2 = nova versão). A comparação para detetar alterações é feita atributo a atributo, sem *hashes*; a Staging é esvaziada em cada execução e a extração é incremental, por isso as cargas fazem SCD e inserção por chave de negócio, nunca uma recarga total.

@@include ../../mappings/04_mapeamento_staging_datamart.md from="## 1. Convenções" to="## 9. Colunas" shift=1
