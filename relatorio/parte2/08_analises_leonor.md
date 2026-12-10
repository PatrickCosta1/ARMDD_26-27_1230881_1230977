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

### Análise 18: faturas com o pagamento registado depois do prazo acordado, por tipo de cliente e cliente

`AN18.sql`, com agregação condicional e `ROLLUP (Tipo_Cliente, Cliente)`. Por fatura, compara-se o número de dias entre a data da fatura e a data de pagamento registada (os dois papéis da dimensão `Dim_Data`) com o prazo de pagamento acordado com o cliente (`Dias_Pagamento`), e conta-se quantas faturas e que valor ficam depois do prazo. A análise compara datas registadas na origem e não interpreta a causa: a origem só tem `payment_date`, sem indicar se é o pagamento efetivo.

| Tipo de cliente | Faturas | Prazo acordado médio (dias) | Dias médios até ao pagamento | Faturas depois do prazo | Valor depois do prazo (EUR) | Vendas com IVA (EUR) |
|---|---:|---:|---:|---:|---:|---:|
| Cliente Final | 14 | 30,0 | 152,0 | 12 | 19 999,80 | 26 559,39 |
| Funcionário | 1 | 0,0 | 8,0 | 1 | 952,02 | 952,02 |
| Revendedor | 15 | 28,0 | 135,7 | 14 | 14 452,25 | 15 956,54 |
| **Total** | 30 | 28,0 | 139,1 | 27 | 35 404,07 | 43 467,95 |

Em 27 das 30 faturas a data de pagamento registada é posterior ao prazo acordado. A fatura do funcionário tem prazo 0 e a data de pagamento 8 dias depois da data da fatura. Os valores por cliente estão na figura.

No Power BI, a matriz tem as linhas Tipo de cliente → Nome e seis medidas. As médias e as contagens de faturas fazem-se por fatura, com `LOOKUPVALUE` para obter as datas e o prazo de cada fatura, e coincidem com `AN18.sql` em todas as linhas.

![Figura – Análise 18. Matriz Tipo de cliente → Cliente com as faturas, o prazo acordado médio, os dias médios até ao pagamento, as faturas e o valor depois do prazo e as vendas com IVA. O total é igual ao de `AN18.sql`.](../img/an18.png)

*Figura – Análise 18. Matriz Tipo de cliente → Cliente com as faturas, o prazo acordado médio, os dias médios até ao pagamento, as faturas e o valor depois do prazo e as vendas com IVA. O total é igual ao de `AN18.sql`.*

### Análise 19: vendas por grupo, departamento e funcionário, com o peso no grupo

`AN19.sql`, com `ROLLUP (Grupo, Departamento, Funcionario)` e uma função de janela sobre a linha de subtotal do grupo. Usa a hierarquia da dimensão `Dim_Funcionario` (grupo, departamento e funcionário).

| Grupo | Vendas com IVA (EUR) | Quantidade | Faturas | Funcionários (peso no grupo) |
|---|---:|---:|---:|---|
| Administrador | 15 736,62 | 43 | 9 | Carminda Sofia Costa das Neves 55,93 %; Francisco Miguel Gamito 44,07 % |
| Administrativo | 15 220,02 | 119 | 10 | Elvira Cristina P. Andrade 75,69 %; Jorge Junqueira 24,31 % |
| Vendedor | 12 511,31 | 106 | 11 | Sara Sofia Ramos 57,37 %; Nuno Gama Pinto 42,63 % |
| **Total** | 43 467,95 | 268 | 30 | |

O total, as quantidades e as faturas coincidem com as outras análises. No Power BI o peso no grupo usa `ALLEXCEPT` sobre o grupo e na linha do total mostra 100 %, enquanto a consulta SQL devolve `NULL` nessa linha. Cada funcionário está num só departamento, por isso o peso do departamento no grupo é o do seu funcionário.

![Figura – Análise 19. Matriz Grupo → Departamento → Funcionário com Vendas com IVA, quantidade, faturas e peso no grupo. O total é 43 467,95 EUR, igual ao de `AN19.sql`.](../img/an19.png)

*Figura – Análise 19. Matriz Grupo → Departamento → Funcionário com Vendas com IVA, quantidade, faturas e peso no grupo. O total é 43 467,95 EUR, igual ao de `AN19.sql`.*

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

As consultas das análises 6 e 10 correm sem erros e foram validadas com filtros mais largos; devolvem 0 linhas porque a amostra (37 faturas, 82 linhas aceites) não tem vendas que cumpram o enunciado ou os casos pedidos. Os visuais do Power BI mostrarão o mesmo resultado vazio.
