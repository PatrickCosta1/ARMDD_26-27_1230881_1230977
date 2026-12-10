# Análises 1 a 5 e 11 a 15

Cada análise tem uma consulta SQL em `powerbi/consultas/` (a pergunta, a hierarquia e a medida estão em `powerbi/CATALOGO_ANALISES.md`) e um visual no Power BI, feito sobre o modelo `powerbi/modelo_base.pbix` (ficheiro `powerbi/analises_patrick.pbix`). Os resultados saem de `MoreRhythm_DM` carregado pela `Main` (facto com 82 linhas, faturas de 31/01/2025 a 01/05/2025). *Vendas com IVA* é o valor líquido mais o IVA, sem frete, em euros. O valor de cada visual foi comparado com o da consulta correspondente, e os totais são os mesmos. As análises 6 a 10 e 16 a 20 estão na secção seguinte.

## Análises do enunciado

### Análise 1: vendas com IVA no 1.º semestre de 2025, por zona do cliente e categoria de produto

Matriz com a zona do cliente e a categoria de produto nas linhas e a medida *Vendas com IVA* nos valores, filtrada a 2025 e ao 1.º semestre (hierarquia de data Ano → Semestre). *Vendas com IVA* é o valor líquido mais o IVA, sem frete, em euros. A consulta devolve 28 pares zona-categoria e a matriz mostra os mesmos 28, com o total de **43 467,95 EUR**: Centro 18 446,31, Norte 14 832,32, Sul 6 443,97 e Espanha 3 745,35. Como a amostra acaba a 01/05/2025, o 1.º semestre só tem dados de janeiro a maio.

Consulta `AN01.sql`:

```sql
-- Analise 1 (enunciado): Vendas com IVA no 1.o semestre de 2025, por zona do cliente e categoria de produto.
-- Vendas com IVA = valor liquido + IVA (sem frete), em euros. Data: Ano > Semestre.
SELECT
	z.Zona,
	p.Categoria,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Semestre = 1
GROUP BY z.Zona, p.Categoria
ORDER BY z.Zona, p.Categoria;
```

![Figura – Análise 1. Matriz Zona → Categoria com *Vendas com IVA*, filtrada a 2025 e ao 1.º semestre. O total é 43 467,95 EUR, igual ao de `AN01.sql`.](../img/an01.png)

*Figura – Análise 1. Matriz Zona → Categoria com *Vendas com IVA*, filtrada a 2025 e ao 1.º semestre. O total é 43 467,95 EUR, igual ao de `AN01.sql`.*

### Análise 2: frete alocado em fevereiro de 2025, por cidade do cliente e família de produto

Matriz com a cidade do cliente e a família de produto nas linhas e a medida *Frete* nos valores, filtrada a 2025 e ao mês 2. O frete é o alocado a cada linha (secção «ETL: carga do facto»), em euros. A consulta devolve 18 pares cidade-família e a matriz mostra os mesmos 18, com o total de **298,40 EUR**. A cidade com mais frete é Bairro Além do Rio (113,60 EUR). A cidade «Desconhecida» é a do cliente La Cartuja Musical, que na origem não tem cidade.

Consulta `AN02.sql`:

```sql
-- Analise 2 (enunciado): Frete alocado em fevereiro de 2025, por cidade do cliente e familia de produto (em euros).
SELECT
	c.Cidade,
	p.Familia,
	SUM(f.Frete_Alocado_EUR) AS Frete_Alocado_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Mes = 2
GROUP BY c.Cidade, p.Familia
ORDER BY c.Cidade, p.Familia;
```

![Figura – Análise 2. Matriz Cidade → Família com o frete alocado em fevereiro de 2025. O total é 298,40 EUR, igual ao de `AN02.sql`.](../img/an02.png)

*Figura – Análise 2. Matriz Cidade → Família com o frete alocado em fevereiro de 2025. O total é 298,40 EUR, igual ao de `AN02.sql`.*

### Análise 3: quantidade vendida no 1.º trimestre de 2025, por fornecedor e funcionário

Matriz com o fornecedor e o funcionário nas linhas (nível folha) e a medida *Quantidade* nos valores, filtrada a 2025 e ao 1.º trimestre. A consulta devolve 18 pares fornecedor-funcionário e a matriz mostra os mesmos 18, com o total de **218 unidades**: FaroInstrumentos 89, Bruno Silva Matos 83, MusiCarlos, Audio lda 25, FaroInstrumentos II 18 e Fernando Martins 3.

Consulta `AN03.sql`:

```sql
-- Analise 3 (enunciado): Quantidade vendida no 1.o trimestre de 2025, por fornecedor e funcionario (nivel folha).
-- Fornecedor -1 = produto sem fornecedor.
SELECT
	s.Nome AS Fornecedor,
	e.Nome AS Funcionario,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Fornecedor s ON s.SK_Fornecedor = f.SK_Fornecedor
JOIN dbo.Dim_Funcionario e ON e.SK_Funcionario = f.SK_Funcionario
WHERE d.Ano = 2025 AND d.Trimestre = 1
GROUP BY s.Nome, e.Nome
ORDER BY s.Nome, e.Nome;
```

![Figura – Análise 3. Matriz Fornecedor → Funcionário com a quantidade vendida no 1.º trimestre de 2025. O total é 218 unidades, igual ao de `AN03.sql`.](../img/an03.png)

*Figura – Análise 3. Matriz Fornecedor → Funcionário com a quantidade vendida no 1.º trimestre de 2025. O total é 218 unidades, igual ao de `AN03.sql`.*

### Análise 4: valor líquido e valor do IVA em 2025, por cliente e funcionário

Tabela com o cliente e o funcionário (nível folha) e as medidas *Valor líquido* e *Valor IVA*, filtrada a 2025. A consulta devolve 28 pares cliente-funcionário e a tabela mostra os mesmos 28, com os totais de **35 339,80 EUR** de valor líquido e **8 128,15 EUR** de IVA.

Consulta `AN04.sql`:

```sql
-- Analise 4 (enunciado): Valor liquido e valor do IVA em 2025, por cliente e funcionario (nivel folha), em euros.
SELECT
	c.Nome AS Cliente,
	e.Nome AS Funcionario,
	SUM(f.Valor_Liquido_EUR) AS Valor_Liquido_EUR,
	SUM(f.Valor_IVA_EUR) AS Valor_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Funcionario e ON e.SK_Funcionario = f.SK_Funcionario
WHERE d.Ano = 2025
GROUP BY c.Nome, e.Nome
ORDER BY c.Nome, e.Nome;
```

![Figura – Análise 4. Tabela Cliente → Funcionário com o valor líquido e o IVA em 2025. Os totais, 35 339,80 EUR e 8 128,15 EUR, são iguais aos de `AN04.sql`.](../img/an04.png)

*Figura – Análise 4. Tabela Cliente → Funcionário com o valor líquido e o IVA em 2025. Os totais, 35 339,80 EUR e 8 128,15 EUR, são iguais aos de `AN04.sql`.*

### Análise 5: vendas com IVA no último dia de cada mês de 2025, por categoria, com drill down até produto

Matriz com a categoria e a designação do produto nas linhas (drill down Categoria → Produto), com a medida *Vendas com IVA*, filtrada a 2025 e a `Ultimo_Dia_Mes` verdadeiro. A consulta usa `ROLLUP (Categoria, Produto)` e `HAVING GROUPING(Categoria) = 0`: a linha de subtotal (produto nulo) é o nível categoria e as outras são o nível produto. Há 10 categorias e o total é **40 792,70 EUR**, com Cordas (16 958,01 EUR) e Ar (14 195,43 EUR) à frente. A figura 1 mostra o nível categoria e a figura 2 o drill down de Ar e de Cordas.

Consulta `AN05.sql`:

```sql
-- Analise 5 (enunciado): Vendas com IVA no ultimo dia de cada mes de 2025, por categoria, com drill down ate ao produto.
-- ROLLUP devolve o nivel Categoria (subtotal, Produto NULL) e o nivel Produto (detalhe).
SELECT
	p.Categoria,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Ultimo_Dia_Mes = 1
GROUP BY ROLLUP (p.Categoria, p.Designacao)
HAVING GROUPING(p.Categoria) = 0
ORDER BY p.Categoria, GROUPING(p.Designacao) DESC, p.Designacao;
```

![Figura – Análise 5 (1/2). Vendas com IVA por categoria nos últimos dias de cada mês de 2025. O total é 40 792,70 EUR, igual ao de `AN05.sql`.](../img/an05.png)

*Figura – Análise 5 (1/2). Vendas com IVA por categoria nos últimos dias de cada mês de 2025. O total é 40 792,70 EUR, igual ao de `AN05.sql`.*

![Figura – Análise 5 (2/2). Drill down das categorias Ar e Cordas até ao produto.](../img/an05_b.png)

*Figura – Análise 5 (2/2). Drill down das categorias Ar e Cordas até ao produto.*

## Análises livres

As cinco análises livres seguem as hierarquias de Data (Ano, Trimestre, Mês), de Produto (Categoria, Família, Produto) e de Cliente (País, Zona), com dificuldade crescente: agrupamento simples (11), função de janela ou *roll up* (12 e 13), variação face ao período anterior com `LAG` (14) e percentagens sobre o total com acumulado (15).

### Análise 11: vendas com IVA por trimestre e tipo de cliente (dificuldade 1)

Pergunta: quanto se vende por trimestre e por tipo de cliente? Gráfico de colunas agrupadas com o trimestre no eixo, o tipo de cliente na legenda e a medida *Vendas com IVA* (hierarquia de data Ano → Trimestre), filtrado a 2025. No 1.º trimestre os clientes finais compram 19 415,55 EUR e os revendedores 10 837,28 EUR; no 2.º trimestre, os clientes finais 7 143,84 EUR, os revendedores 5 119,26 EUR e os clientes do tipo Funcionário 952,02 EUR. O tipo Funcionário só tem vendas no 2.º trimestre, por isso não há barra desse tipo no 1.º.

Consulta `AN11.sql`:

```sql
-- Analise 11 (livre, dificuldade 1): Vendas com IVA por trimestre e por tipo de cliente em 2025.
-- Hierarquia de Data: Ano > Trimestre. Vendas com IVA = valor liquido + IVA (sem frete), em euros.
SELECT
	d.Ano,
	d.Trimestre,
	c.Tipo_Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
WHERE d.Ano = 2025
GROUP BY d.Ano, d.Trimestre, c.Tipo_Cliente
ORDER BY d.Trimestre, c.Tipo_Cliente;
```

![Figura – Análise 11. Vendas com IVA por trimestre e tipo de cliente em 2025. Os valores são os de `AN11.sql` (5 linhas).](../img/an11.png)

*Figura – Análise 11. Vendas com IVA por trimestre e tipo de cliente em 2025. Os valores são os de `AN11.sql` (5 linhas).*

### Análise 12: posição de cada produto dentro da sua família (dificuldade 2)

Pergunta: que posição ocupa cada produto dentro da sua família, pelas vendas com IVA? Tabela com a família, o produto, a medida *Vendas com IVA* e uma medida de ordenação (`RANKX` reiniciada em cada família), com drill down Família → Produto. A consulta usa `RANK() OVER (PARTITION BY Familia ORDER BY ... DESC)`. A tabela mostra só os produtos com vendas (filtro «não está em branco» sobre a medida), as mesmas 32 linhas da consulta, e o total é 43 467,95 EUR. Lideram cada família: Cordas para guitarras (Acessórios), Leitor de mp3 pocki v2 (Aparelhos Electrónicos), Pilha alcalina lr6 (Artigos de Pilhas), Caixa e tamboril (membrana retesada), Guitarra portuguesa (cordas), Gaita de foles (ar), Búzios (próprio corpo) e Fusível duplo (Part Numbers).

Consulta `AN12.sql`:

```sql
-- Analise 12 (livre, dificuldade 2): Ranking dos produtos por familia, pelas vendas com IVA (em euros).
-- Hierarquia de Produto: Familia > Produto. RANK com funcao de janela, reiniciado em cada familia.
SELECT
	p.Familia,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	RANK() OVER (PARTITION BY p.Familia ORDER BY SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) DESC) AS Posicao_na_Familia
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
GROUP BY p.Familia, p.Designacao
ORDER BY p.Familia, Posicao_na_Familia;
```

![Figura – Análise 12. Posição de cada produto na sua família, pelas vendas com IVA. As 32 linhas e o total (43 467,95 EUR) são os de `AN12.sql`.](../img/an12.png)

*Figura – Análise 12. Posição de cada produto na sua família, pelas vendas com IVA. As 32 linhas e o total (43 467,95 EUR) são os de `AN12.sql`.*

### Análise 13: peso do frete nas vendas, por zona do cliente (dificuldade 2)

Pergunta: que peso tem o frete nas vendas, por zona do cliente? Matriz País → Zona (*roll up* da geografia do cliente) com o frete, o valor líquido e a percentagem do frete sobre o valor líquido (medida `Frete %`). A consulta usa `ROLLUP (Pais, Zona)`. O frete é de **883,50 EUR** sobre 35 339,80 EUR de valor líquido, ou seja **2,5 %** em todas as zonas. Nas faturas carregadas o frete da origem é sempre 2,5 % do valor dos produtos, e a alocação proporcional mantém esse rácio em cada linha e, por isso, em cada zona (as duas faturas com outro rácio, 2,75 % e 3,09 %, são as rejeitadas por R11). Portugal soma 807,37 EUR de frete (Centro 374,93, Norte 301,47 e Sul 130,98) e Espanha 76,13 EUR.

Consulta `AN13.sql`:

```sql
-- Analise 13 (livre, dificuldade 2): Frete alocado como percentagem das vendas (valor liquido) por zona do cliente.
-- Roll up da geografia do cliente: Pais > Zona (ROLLUP; a linha com Pais e Zona NULL e o total geral).
SELECT
	z.Pais,
	z.Zona,
	SUM(f.Frete_Alocado_EUR) AS Frete_EUR,
	SUM(f.Valor_Liquido_EUR) AS Vendas_sem_IVA_EUR,
	CAST(100.0 * SUM(f.Frete_Alocado_EUR) / NULLIF(SUM(f.Valor_Liquido_EUR), 0) AS decimal(9,4)) AS Frete_Percentagem
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
GROUP BY ROLLUP (z.Pais, z.Zona)
ORDER BY GROUPING(z.Pais), z.Pais, GROUPING(z.Zona), z.Zona;
```

![Figura – Análise 13. Frete, valor líquido e percentagem do frete por país e zona do cliente. O frete é 2,5 % do valor líquido em todas as linhas, como em `AN13.sql`.](../img/an13.png)

*Figura – Análise 13. Frete, valor líquido e percentagem do frete por país e zona do cliente. O frete é 2,5 % do valor líquido em todas as linhas, como em `AN13.sql`.*

### Análise 14: evolução mensal das vendas e da quantidade (dificuldade 3)

Pergunta: como evoluem as vendas e a quantidade de mês para mês? Gráfico de colunas e linha com o mês no eixo (hierarquia Ano → Mês), a quantidade nas colunas e as *Vendas com IVA* na linha. A consulta calcula também a variação face ao mês anterior com `LAG`. Os valores são: janeiro 10 126,34 EUR (21 unidades), fevereiro 14 681,28 EUR (141), março 5 445,21 EUR (56), abril 10 539,87 EUR (35) e maio 2 675,25 EUR (15). Fevereiro é o mês mais forte (+44,98 % face a janeiro) e março cai 62,91 %. A amostra só tem faturas até 01/05, por isso maio é um mês incompleto.

Consulta `AN14.sql`:

```sql
-- Analise 14 (livre, dificuldade 3): Evolucao mensal das vendas com IVA (euros) e da quantidade, com a variacao face ao mes anterior.
-- Hierarquia de Data: Ano > Mes. LAG com funcao de janela ordenada por mes (a 1.a linha nao tem mes anterior).
WITH Mensal AS (
	SELECT d.Ano, d.Mes, d.Nome_Mes,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
		SUM(f.Quantidade) AS Quantidade
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
	GROUP BY d.Ano, d.Mes, d.Nome_Mes
)
SELECT Ano, Mes, Nome_Mes, Vendas_com_IVA_EUR, Quantidade,
	Vendas_com_IVA_EUR - LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes) AS Variacao_EUR,
	CAST(100.0 * (Vendas_com_IVA_EUR - LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes))
		/ NULLIF(LAG(Vendas_com_IVA_EUR) OVER (ORDER BY Ano, Mes), 0) AS decimal(9,2)) AS Variacao_Percentagem
FROM Mensal
ORDER BY Ano, Mes;
```

![Figura – Análise 14. Quantidade (colunas) e vendas com IVA (linha) por mês, de janeiro a maio de 2025. Os valores são os de `AN14.sql`.](../img/an14.png)

*Figura – Análise 14. Quantidade (colunas) e vendas com IVA (linha) por mês, de janeiro a maio de 2025. Os valores são os de `AN14.sql`.*

### Análise 15: peso e peso acumulado de cada categoria, o diagrama de Pareto (dificuldade 4)

Pergunta: que peso e que peso acumulado tem cada categoria nas vendas com IVA? Tabela com a categoria, as *Vendas com IVA*, a percentagem do total e a percentagem acumulada (medidas `Peso %` e `Peso acumulado %`), ao lado de um mapa de árvore Categoria → Família. A consulta usa a soma total por janela (`SUM(...) OVER ()`) e o acumulado ordenado por vendas. Cordas (39,01 %) e Ar (32,66 %) somam 71,67 %, e as três primeiras categorias (com Membranas, 14,78 %) chegam a 86,45 % das vendas. O total é 43 467,95 EUR e o acumulado fecha em 100,00 %.

Consulta `AN15.sql`:

```sql
-- Analise 15 (livre, dificuldade 4): Peso de cada categoria nas vendas com IVA (euros) e peso acumulado (Pareto),
-- com drill down Categoria > Familia. A percentagem usa o total geral (SUM OVER ()) e o acumulado ordena por vendas.
WITH Cat AS (
	SELECT p.Categoria, SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
	GROUP BY p.Categoria
)
SELECT Categoria, Vendas_com_IVA_EUR,
	CAST(100.0 * Vendas_com_IVA_EUR / SUM(Vendas_com_IVA_EUR) OVER () AS decimal(9,2)) AS Peso_Percentagem,
	CAST(100.0 * SUM(Vendas_com_IVA_EUR) OVER (ORDER BY Vendas_com_IVA_EUR DESC, Categoria ROWS UNBOUNDED PRECEDING)
		/ SUM(Vendas_com_IVA_EUR) OVER () AS decimal(9,2)) AS Peso_Acumulado_Percentagem
FROM Cat
ORDER BY Vendas_com_IVA_EUR DESC, Categoria;
```

![Figura – Análise 15. Peso e peso acumulado de cada categoria (tabela) e mapa de árvore das vendas com IVA por categoria. Os valores são os de `AN15.sql`.](../img/an15.png)

*Figura – Análise 15. Peso e peso acumulado de cada categoria (tabela) e mapa de árvore das vendas com IVA por categoria. Os valores são os de `AN15.sql`.*
