# Análises 6 a 10 e 16 a 20

Cada análise tem uma consulta SQL em `powerbi/consultas/` (a pergunta, a hierarquia e a medida estão em `powerbi/CATALOGO_ANALISES.md`). Os resultados abaixo saem de `MoreRhythm_DM` carregado pela `Main` (facto com 82 linhas, faturas de 31/01/2025 a 01/05/2025). *Vendas com IVA* = valor líquido + IVA, sem frete, em euros. O valor de cada visual do Power BI tem de bater com o da consulta.

> **[Capturas dos visuais do Power BI: por juntar.]** O modelo e os visuais são feitos no Power BI Desktop.

## Análises do enunciado

### Análise 6: semana 6 de 2025, clientes da zona Norte, por família com drill down até produto

`AN06.sql`, com `ROLLUP (Família, Produto)`: o nível família é o subtotal e o nível produto é o detalhe. **A consulta devolve 0 linhas**, porque a base não tem vendas na semana 6 (3 a 9 de fevereiro de 2025); as faturas começam a 31/01 (semana 5). Com a semana 5 devolve a família Part Numbers, 4,67 EUR no total, com os produtos Fusível duplo (2,46), Fusível master (1,23) e Fusível simples (0,98).

### Análise 7: quantidade no 1.º quadrimestre, por cliente e produto, com roll up de cliente só até o tipo de cliente

`AN07.sql`, com `GROUPING SETS`. Cada produto aparece por cliente e com o subtotal do tipo de cliente (Cliente Final e Revendedor), sem subir acima do tipo. 130 linhas. Por exemplo, as Cordas para guitarras vendem 18 unidades a revendedores, e os Búzios 2 a clientes finais e 7 a revendedores.

### Análise 8: valor do IVA na primavera de 2025, por cidade do cliente e família

`AN08.sql`. 31 linhas (cidade por família). Por exemplo, em Almodena, Aparelhos Electrónicos pesa 500,25 EUR de IVA, e em A-dos-Bispos, Artigos de Pilhas 1,84 EUR. A primavera vem do atributo `Estacao_Ano` da `Dim_Data`, que usa datas fixas para as estações (limitação registada em `10_melhoramentos.md`).

### Análise 9: valor líquido das categorias Ar, Cordas e Membranas, por cliente e mês, com roll up de cliente só até a zona e de mês só até o trimestre

`AN09.sql`, com `GROUPING SETS`. 59 linhas. Por exemplo, na zona Centro, no 1.º trimestre, o mês de janeiro tem 5 881,00 EUR (Albertino Maciel 2 002,00 e Rancho Folclórico da Beira Baixa 3 879,00), e o total por cliente e trimestre (mês nulo) aparece em cada cliente.

### Análise 10: fim de semana do 2.º trimestre, famílias Acessórios, Amplificadores e Teclados, drill down da zona do fornecedor ao fornecedor e da zona do cliente ao cliente

`AN10.sql` (10a, fornecedor; 10b, cliente). **As duas consultas devolvem 0 linhas**: a base não tem vendas ao fim de semana, e as famílias Amplificadores e Teclados não existem na amostra. Sem o filtro do fim de semana, devolve a zona Norte com o fornecedor MusiCarlos, Audio lda (295,20 EUR, 5 unidades) e a zona Sul com o cliente Sons e Ritmos (295,20 EUR, 5 unidades).

## Análises livres

### Análise 16: vendas por zona, cidade e cliente (roll up)

`AN16.sql`, com `ROLLUP (Zona, Cidade, Cliente)`. 36 linhas. A zona Centro vende 18 446,31 EUR, repartidos por Santarém (5 691,21), Bairro Boa Esperança (4 771,17), A-dos-Bispos (3 535,02) e outras cidades; a Espanha vende 3 745,35.

### Análise 17: peso de cada fornecedor na sua zona (ranking)

`AN17.sql`, com percentagem da zona e posição (`RANK`).

| Zona do fornecedor | Fornecedor | Vendas com IVA (EUR) | % da zona | Posição |
|---|---|---:|---:|---:|
| Centro | Bruno Silva Matos | 102,09 | 100,00 | 1 |
| Norte | FaroInstrumentos II | 5 302,53 | 66,60 | 1 |
| Norte | MusiCarlos, Audio lda | 2 654,34 | 33,34 | 2 |
| Norte | Fernando Martins | 4,67 | 0,06 | 3 |
| Sul | FaroInstrumentos | 35 404,32 | 100,00 | 1 |

A soma das percentagens de cada zona é 100 %.

### Análise 18: devoluções por categoria, família e produto

`AN18.sql`, com `ROLLUP` e agregação condicional sobre quantidades negativas. **Devolve 0 linhas**: o facto não tem quantidades negativas, porque as faturas com sinais negativos foram rejeitadas por R06 (não se pode confirmar se são devoluções).

### Análise 19: efeito do SCD tipo 2 no cliente

`AN19.sql`: vendas de cada versão de um cliente com mais de uma versão (cada venda fica com a descrição do cliente da altura). **Devolve 0 linhas**, porque nenhum cliente mudou de atributo de tipo 2 nas cargas feitas. Com `HAVING COUNT(*) >= 1` mostra os clientes e as suas vendas, por exemplo Albertino Maciel (Centro, A-dos-Bispos), 2 faturas e 3 535,02 EUR.

### Análise 20: vendas por moeda e trimestre, com a taxa média implícita

`AN20.sql`, com `ROLLUP (Ano, Trimestre)`.

| Ano | Trimestre | Moeda | Valor na moeda original | Valor em EUR | Taxa média |
|---|---|---|---:|---:|---:|
| (total) | | EUR | 44 351,45 | 44 351,45 | 1,000000 |
| 2025 | (total) | EUR | 44 351,45 | 44 351,45 | 1,000000 |
| 2025 | 1 | EUR | 30 867,73 | 30 867,73 | 1,000000 |
| 2025 | 2 | EUR | 13 483,72 | 13 483,72 | 1,000000 |

O total em euros é igual ao total final das faturas aceites da reconciliação. A origem só tem euros, por isso a taxa implícita é 1.

## Nota sobre os resultados vazios

As consultas das análises 6, 10, 18 e 19 correm sem erros e foram validadas com filtros mais largos; devolvem 0 linhas porque a amostra (37 faturas, 82 linhas aceites) não tem vendas que cumpram o enunciado ou os casos pedidos. Os visuais do Power BI mostrarão o mesmo resultado vazio.
