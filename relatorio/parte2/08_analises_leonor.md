# Análises 6 a 10 e 16 a 20

Cada análise tem uma consulta SQL em `powerbi/consultas/` (a pergunta, a hierarquia e a medida estão em `powerbi/CATALOGO_ANALISES.md`). Os resultados abaixo saem de `MoreRhythm_DM` carregado pela `Main` (facto com 82 linhas, faturas de 31/01/2025 a 01/05/2025). *Vendas com IVA* = valor líquido + IVA, sem frete, em euros. O valor de cada visual do Power BI tem de bater com o da consulta.

> Os visuais são feitos no Power BI Desktop (`powerbi/analises_leonor.pbix`).

## Análises do enunciado

### Análise 6: semana 6 de 2025, clientes da zona Norte, por família com drill down até produto

`AN06.sql`, com `ROLLUP (Família, Produto)`: o nível família é o subtotal e o nível produto é o detalhe. **A consulta devolve 0 linhas**, porque a base não tem vendas na semana 6 (3 a 9 de fevereiro de 2025); as faturas começam a 31/01 (semana 5). Com a semana 5 devolve a família Part Numbers, 4,67 EUR no total, com os produtos Fusível duplo (2,46), Fusível master (1,23) e Fusível simples (0,98).

![Figura – Análise 6. Matriz Família → Designação com *Vendas com IVA*, filtrada a 2025, semana 6 e zona Norte. Fica vazia, como `AN06.sql` (0 linhas): a base não tem vendas na semana 6.](../img/an06.png)

*Figura – Análise 6. Matriz Família → Designação com *Vendas com IVA*, filtrada a 2025, semana 6 e zona Norte. Fica vazia, como `AN06.sql` (0 linhas): a base não tem vendas na semana 6.*

### Análise 7: quantidade no 1.º quadrimestre, por cliente e produto, com roll up de cliente só até o tipo de cliente

`AN07.sql`, com `GROUPING SETS`. Cada produto aparece por cliente e com o subtotal do tipo de cliente (Cliente Final e Revendedor), sem subir acima do tipo. 130 linhas. Por exemplo, as Cordas para guitarras vendem 18 unidades a revendedores, e os Búzios 2 a clientes finais e 7 a revendedores.

![Figura – Análise 7 (1/3). Quantidade por produto e tipo de cliente em 2025, 1.º quadrimestre, com o roll up de cliente só até ao tipo.](../img/an07_a.png)

*Figura – Análise 7 (1/3). Quantidade por produto e tipo de cliente em 2025, 1.º quadrimestre, com o roll up de cliente só até ao tipo.*

![Figura – Análise 7 (2/3). Continuação da matriz.](../img/an07_b.png)

*Figura – Análise 7 (2/3). Continuação da matriz.*

![Figura – Análise 7 (3/3). Fim da matriz; o total é 253 unidades, igual à soma de `AN07.sql`.](../img/an07_c.png)

*Figura – Análise 7 (3/3). Fim da matriz; o total é 253 unidades, igual à soma de `AN07.sql`.*

### Análise 8: valor do IVA na primavera de 2025, por cidade do cliente e família

`AN08.sql`. 31 linhas (cidade por família). Por exemplo, em Almodena, Aparelhos Electrónicos pesa 500,25 EUR de IVA, e em A-dos-Bispos, Artigos de Pilhas 1,84 EUR. A primavera vem do atributo `Estacao_Ano` da `Dim_Data`, que usa datas fixas para as estações (limitação registada em `10_melhoramentos.md`).

![Figura – Análise 8 (1/2). Valor do IVA por cidade do cliente e família, na primavera de 2025.](../img/an08_a.png)

*Figura – Análise 8 (1/2). Valor do IVA por cidade do cliente e família, na primavera de 2025.*

![Figura – Análise 8 (2/2). Fim da matriz; o total é 3 489,33 EUR, igual ao de `AN08.sql`.](../img/an08_b.png)

*Figura – Análise 8 (2/2). Fim da matriz; o total é 3 489,33 EUR, igual ao de `AN08.sql`.*

### Análise 9: valor líquido das categorias Ar, Cordas e Membranas, por cliente e mês, com roll up de cliente só até a zona e de mês só até o trimestre

`AN09.sql`, com `GROUPING SETS`. 59 linhas. Por exemplo, na zona Centro, no 1.º trimestre, o mês de janeiro tem 5 881,00 EUR (Albertino Maciel 2 002,00 e Rancho Folclórico da Beira Baixa 3 879,00), e o total por cliente e trimestre (mês nulo) aparece em cada cliente.

![Figura – Análise 9. Valor líquido de Ar, Cordas e Membranas em 2025, por zona e cliente (linhas) e trimestre e mês (colunas). Total 30 552,00 EUR, igual ao de `AN09.sql`.](../img/an09.png)

*Figura – Análise 9. Valor líquido de Ar, Cordas e Membranas em 2025, por zona e cliente (linhas) e trimestre e mês (colunas). Total 30 552,00 EUR, igual ao de `AN09.sql`.*

### Análise 10: fim de semana do 2.º trimestre, famílias Acessórios, Amplificadores e Teclados, drill down da zona do fornecedor ao fornecedor e da zona do cliente ao cliente

`AN10.sql` (10a, fornecedor; 10b, cliente). **As duas consultas devolvem 0 linhas**: a base não tem vendas ao fim de semana, e as famílias Amplificadores e Teclados não existem na amostra. Sem o filtro do fim de semana, devolve a zona Norte com o fornecedor MusiCarlos, Audio lda (295,20 EUR, 5 unidades) e a zona Sul com o cliente Sons e Ritmos (295,20 EUR, 5 unidades).

![Figura – Análise 10. Zona do fornecedor (esquerda) e zona do cliente (direita) com *Vendas com IVA* e Quantidade, filtradas a 2025, 2.º trimestre, fim de semana e família Acessórios. As duas ficam vazias, como `AN10.sql` (0 linhas).](../img/an10.png)

*Figura – Análise 10. Zona do fornecedor (esquerda) e zona do cliente (direita) com *Vendas com IVA* e Quantidade, filtradas a 2025, 2.º trimestre, fim de semana e família Acessórios. As duas ficam vazias, como `AN10.sql` (0 linhas).*

## Análises livres

### Análise 16: vendas por zona, cidade e cliente (roll up)

`AN16.sql`, com `ROLLUP (Zona, Cidade, Cliente)`. 36 linhas. A zona Centro vende 18 446,31 EUR, repartidos por Santarém (5 691,21), Bairro Boa Esperança (4 771,17), A-dos-Bispos (3 535,02) e outras cidades; a Espanha vende 3 745,35.

![Figura – Análise 16 (1/2). Vendas com IVA por zona, cidade e cliente. A zona Centro soma 18 446,31 EUR.](../img/an16_a.png)

*Figura – Análise 16 (1/2). Vendas com IVA por zona, cidade e cliente. A zona Centro soma 18 446,31 EUR.*

![Figura – Análise 16 (2/2). Fim da matriz; o total é 43 467,95 EUR, igual ao de `AN16.sql`.](../img/an16_b.png)

*Figura – Análise 16 (2/2). Fim da matriz; o total é 43 467,95 EUR, igual ao de `AN16.sql`.*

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

![Figura – Análise 17. Vendas com IVA por zona e fornecedor; o total é 43 467,95 EUR e os valores são os da tabela acima.](../img/an17.png)

*Figura – Análise 17. Vendas com IVA por zona e fornecedor; o total é 43 467,95 EUR e os valores são os da tabela acima.*

### Análise 18: devoluções por categoria, família e produto

`AN18.sql`, com `ROLLUP` e agregação condicional sobre quantidades negativas. **Devolve 0 linhas**: o facto não tem quantidades negativas, porque as faturas com sinais negativos foram rejeitadas por R06 (não se pode confirmar se são devoluções).

![Figura – Análise 18. Matriz Categoria → Família → Designação com a quantidade, filtrada a quantidades negativas. Fica vazia, como `AN18.sql` (0 linhas).](../img/an18.png)

*Figura – Análise 18. Matriz Categoria → Família → Designação com a quantidade, filtrada a quantidades negativas. Fica vazia, como `AN18.sql` (0 linhas): o facto não tem devoluções.*

### Análise 19: efeito do SCD tipo 2 no cliente

`AN19.sql`: vendas de cada versão de um cliente com mais de uma versão (cada venda fica com a descrição do cliente da altura). **Devolve 0 linhas**, porque nenhum cliente mudou de atributo de tipo 2 nas cargas feitas. Com `HAVING COUNT(*) >= 1` mostra os clientes e as suas vendas, por exemplo Albertino Maciel (Centro, A-dos-Bispos), 2 faturas e 3 535,02 EUR.

![Figura – Análise 19. Matriz de clientes (nome, data de início, cidade e tipo) com *Vendas com IVA*, filtrada às versões antigas (Data_Fim preenchida). Fica vazia, como `AN19.sql` (0 linhas): nenhum cliente tem mais de uma versão.](../img/an19.png)

*Figura – Análise 19. Matriz de clientes (nome, data de início, cidade e tipo) com *Vendas com IVA*, filtrada às versões antigas (Data_Fim preenchida). Fica vazia, como `AN19.sql` (0 linhas): nenhum cliente tem mais de uma versão.*

### Análise 20: vendas por moeda e trimestre, com a taxa média implícita

`AN20.sql`, com `ROLLUP (Ano, Trimestre)`.

| Ano | Trimestre | Moeda | Valor na moeda original | Valor em EUR | Taxa média |
|---|---|---|---:|---:|---:|
| (total) | | EUR | 44 351,45 | 44 351,45 | 1,000000 |
| 2025 | (total) | EUR | 44 351,45 | 44 351,45 | 1,000000 |
| 2025 | 1 | EUR | 30 867,73 | 30 867,73 | 1,000000 |
| 2025 | 2 | EUR | 13 483,72 | 13 483,72 | 1,000000 |

O total em euros é igual ao total final das faturas aceites da reconciliação. A origem só tem euros, por isso a taxa implícita é 1.

![Figura – Análise 20. Vendas por moeda e trimestre, com os valores da tabela acima.](../img/an20.png)

*Figura – Análise 20. Vendas por moeda e trimestre, com os valores da tabela acima.*

## Nota sobre os resultados vazios

As consultas das análises 6, 10, 18 e 19 correm sem erros e foram validadas com filtros mais largos; devolvem 0 linhas porque a amostra (37 faturas, 82 linhas aceites) não tem vendas que cumpram o enunciado ou os casos pedidos. Os visuais do Power BI mostrarão o mesmo resultado vazio.
