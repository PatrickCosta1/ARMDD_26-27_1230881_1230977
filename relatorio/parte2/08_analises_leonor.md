# Análises 6 a 10 e 16 a 20

Cada análise tem uma consulta SQL em `powerbi/consultas/` (a pergunta, a hierarquia e a medida estão em `powerbi/CATALOGO_ANALISES.md`). Os resultados abaixo saem de `MoreRhythm_DM` carregado pela `Main` (facto com 82 linhas, faturas de 31/01/2025 a 01/05/2025). *Vendas com IVA* = valor líquido + IVA, sem frete, em euros. O valor de cada visual do Power BI tem de bater com o da consulta.

> Os visuais são feitos no Power BI Desktop (`powerbi/analises_leonor.pbix`).

## Análises do enunciado

### Análise 6: semana 6 de 2025, clientes da zona Norte, por família com drill down até produto

`AN06.sql`, com `ROLLUP (Família, Produto)`: o nível família é o subtotal e o nível produto é o detalhe. A consulta devolve 0 linhas, porque a base não tem vendas na semana 6 (3 a 9 de fevereiro de 2025); as faturas começam a 31/01 (semana 5). Com a semana 5 devolve a família Part Numbers, 4,67 EUR no total, com os produtos Fusível duplo (2,46), Fusível master (1,23) e Fusível simples (0,98).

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

`AN08.sql`. 31 linhas (cidade por família). Por exemplo, em Almodena, Aparelhos Electrónicos pesa 500,25 EUR de IVA, e em A-dos-Bispos, Artigos de Pilhas 1,84 EUR. A primavera vem do atributo `Estacao_Ano` da `Dim_Data`, que usa datas fixas para as estações (limitação registada na secção «Melhoramentos possíveis e limitações»).

![Figura – Análise 8 (1/2). Valor do IVA por cidade do cliente e família, na primavera de 2025.](../img/an08_a.png)

*Figura – Análise 8 (1/2). Valor do IVA por cidade do cliente e família, na primavera de 2025.*

![Figura – Análise 8 (2/2). Fim da matriz; o total é 3 489,33 EUR, igual ao de `AN08.sql`.](../img/an08_b.png)

*Figura – Análise 8 (2/2). Fim da matriz; o total é 3 489,33 EUR, igual ao de `AN08.sql`.*

### Análise 9: valor líquido das categorias Ar, Cordas e Membranas, por cliente e mês, com roll up de cliente só até a zona e de mês só até o trimestre

`AN09.sql`, com `GROUPING SETS`. 59 linhas. Por exemplo, na zona Centro, no 1.º trimestre, o mês de janeiro tem 5 881,00 EUR (Albertino Maciel 2 002,00 e Rancho Folclórico da Beira Baixa 3 879,00), e o total por cliente e trimestre (mês nulo) aparece em cada cliente.

![Figura – Análise 9. Valor líquido de Ar, Cordas e Membranas em 2025, por zona e cliente (linhas) e trimestre e mês (colunas). Total 30 552,00 EUR, igual ao de `AN09.sql`.](../img/an09.png)

*Figura – Análise 9. Valor líquido de Ar, Cordas e Membranas em 2025, por zona e cliente (linhas) e trimestre e mês (colunas). Total 30 552,00 EUR, igual ao de `AN09.sql`.*

### Análise 10: fim de semana do 2.º trimestre, famílias Acessórios, Amplificadores e Teclados, drill down da zona do fornecedor ao fornecedor e da zona do cliente ao cliente

`AN10.sql` (10a, fornecedor; 10b, cliente). As duas consultas devolvem 0 linhas: a base não tem vendas ao fim de semana, e as famílias Amplificadores e Teclados não existem na amostra. Sem o filtro do fim de semana, devolve a zona Norte com o fornecedor MusiCarlos, Audio lda (295,20 EUR, 5 unidades) e a zona Sul com o cliente Sons e Ritmos (295,20 EUR, 5 unidades).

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
| Total | 30 | 28,0 | 139,1 | 27 | 35 404,07 | 43 467,95 |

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
| Total | 43 467,95 | 268 | 30 | |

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

## Consultas SQL das análises

As consultas das análises desta secção, tal como estão em `powerbi/consultas/`. As do Patrick estão na secção «Análises 1 a 5 e 11 a 15».

### Consulta `AN06.sql`

```sql
-- Analise 6 (enunciado): Vendas com IVA na semana 6 de 2025, clientes da zona Norte, por familia (drill down familia -> produto).
-- Vendas com IVA = valor liquido + IVA (sem frete), em euros. ROLLUP devolve o nivel Familia (subtotal) e o nivel Produto (detalhe).
SELECT
	p.Familia,
	p.Designacao AS Produto,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Semana_Ano = 6 AND z.Zona = N'Norte'
GROUP BY ROLLUP (p.Familia, p.Designacao)
HAVING GROUPING(p.Familia) = 0
ORDER BY p.Familia, GROUPING(p.Designacao) DESC, p.Designacao;
```

### Consulta `AN07.sql`

```sql
-- Analise 7 (enunciado): Quantidade no 1.o quadrimestre de 2025, por cliente e produto, com roll up de cliente SO ATE tipo de cliente.
-- GROUPING SETS: nivel Cliente (detalhe) e nivel Tipo de cliente (subtotal). Nao ha nivel acima do tipo (sem total geral).
SELECT
	p.Designacao AS Produto,
	c.Tipo_Cliente,
	c.Nome AS Cliente,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Quadrimestre = 1
GROUP BY GROUPING SETS ((p.Designacao, c.Tipo_Cliente, c.Nome), (p.Designacao, c.Tipo_Cliente))
ORDER BY p.Designacao, c.Tipo_Cliente, GROUPING(c.Nome) DESC, c.Nome;
```

### Consulta `AN08.sql`

```sql
-- Analise 8 (enunciado): Valor do IVA na primavera de 2025, por cidade do cliente e familia de produto.
SELECT
	c.Cidade,
	p.Familia,
	SUM(f.Valor_IVA_EUR) AS Valor_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Estacao_Ano = 'Primavera'
GROUP BY c.Cidade, p.Familia
ORDER BY c.Cidade, p.Familia;
```

### Consulta `AN09.sql`

```sql
-- Analise 9 (enunciado): Valor liquido (sem IVA e sem frete) em 2025, categorias Ar, Cordas e Membranas,
-- por cliente e mes, com roll up de cliente SO ATE zona e de mes SO ATE trimestre.
-- Niveis devolvidos: (cliente, mes), (zona, mes), (cliente, trimestre) e (zona, trimestre).
SELECT
	z.Zona,
	c.Nome AS Cliente,
	d.Trimestre,
	d.Mes,
	SUM(f.Valor_Liquido_EUR) AS Valor_Liquido_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND p.Categoria IN (N'Ar', N'Cordas', N'Membranas')
GROUP BY GROUPING SETS (
	(z.Zona, c.Nome, d.Trimestre, d.Mes),
	(z.Zona, d.Trimestre, d.Mes),
	(z.Zona, c.Nome, d.Trimestre),
	(z.Zona, d.Trimestre))
ORDER BY z.Zona, d.Trimestre, GROUPING(d.Mes), d.Mes, GROUPING(c.Nome), c.Nome;
```

### Consulta `AN10.sql`

```sql
-- Analise 10 (enunciado): Vendas com IVA e Quantidade ao fim de semana do 2.o trimestre de 2025, familias Acessorios,
-- Amplificadores e Teclados, com duas hierarquias de drill down: zona do fornecedor -> fornecedor e zona do cliente -> cliente.
-- 10a: zona do fornecedor e fornecedor.
SELECT
	zf.Zona AS Zona_Fornecedor,
	fo.Nome AS Fornecedor,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Fornecedor fo ON fo.SK_Fornecedor = f.SK_Fornecedor
JOIN dbo.Dim_Zona zf ON zf.SK_Zona = fo.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Trimestre = 2 AND d.Fim_Semana = 1
	AND p.Familia IN (N'Acessórios', N'Amplificadores', N'Teclados')
GROUP BY ROLLUP (zf.Zona, fo.Nome)
HAVING GROUPING(zf.Zona) = 0
ORDER BY zf.Zona, GROUPING(fo.Nome) DESC, fo.Nome;

-- 10b: zona do cliente e cliente.
SELECT
	zc.Zona AS Zona_Cliente,
	c.Nome AS Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
	SUM(f.Quantidade) AS Quantidade
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona zc ON zc.SK_Zona = c.SK_Zona
JOIN dbo.Dim_Produto p ON p.SK_Produto = f.SK_Produto
WHERE d.Ano = 2025 AND d.Trimestre = 2 AND d.Fim_Semana = 1
	AND p.Familia IN (N'Acessórios', N'Amplificadores', N'Teclados')
GROUP BY ROLLUP (zc.Zona, c.Nome)
HAVING GROUPING(zc.Zona) = 0
ORDER BY zc.Zona, GROUPING(c.Nome) DESC, c.Nome;
```

### Consulta `AN16.sql`

```sql
-- Analise 16 (livre, facil): Vendas com IVA por zona, cidade e cliente (hierarquia geografica do cliente, drill down).
-- ROLLUP devolve zona, zona+cidade e zona+cidade+cliente; a ordem coloca cada subtotal antes do seu detalhe.
SELECT
	z.Zona,
	c.Cidade,
	c.Nome AS Cliente,
	SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
JOIN dbo.Dim_Zona z ON z.SK_Zona = c.SK_Zona
GROUP BY ROLLUP (z.Zona, c.Cidade, c.Nome)
HAVING GROUPING(z.Zona) = 0
ORDER BY z.Zona, GROUPING(c.Cidade) DESC, c.Cidade, GROUPING(c.Nome) DESC, c.Nome;
```

### Consulta `AN17.sql`

```sql
-- Analise 17 (livre, media): Vendas com IVA por zona do fornecedor e fornecedor (hierarquia do fornecedor), com a
-- percentagem de cada fornecedor dentro da sua zona e o ranking dentro da zona. Produtos sem fornecedor ficam no membro "Sem fornecedor".
WITH Vendas AS
(
	SELECT
		zf.Zona AS Zona_Fornecedor,
		fo.Nome AS Fornecedor,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Fornecedor fo ON fo.SK_Fornecedor = f.SK_Fornecedor
	JOIN dbo.Dim_Zona zf ON zf.SK_Zona = fo.SK_Zona
	GROUP BY zf.Zona, fo.Nome
)
SELECT
	Zona_Fornecedor,
	Fornecedor,
	Vendas_com_IVA_EUR,
	CAST(100.0 * Vendas_com_IVA_EUR / NULLIF(SUM(Vendas_com_IVA_EUR) OVER (PARTITION BY Zona_Fornecedor), 0) AS decimal(7, 2)) AS Percentagem_da_Zona,
	RANK() OVER (PARTITION BY Zona_Fornecedor ORDER BY Vendas_com_IVA_EUR DESC) AS Posicao_na_Zona
FROM Vendas
ORDER BY Zona_Fornecedor, Posicao_na_Zona;
```

### Consulta `AN18.sql`

```sql
-- Analise 18 (livre, dificuldade 4): faturas com a data de pagamento registada depois do prazo acordado com o cliente,
-- por tipo de cliente e cliente (hierarquia do cliente). Usa os dois papeis da dimensao Data (data da fatura e data de
-- pagamento) e agregacao condicional; o ROLLUP da os subtotais por tipo de cliente e o total.
WITH Fatura AS
(
	SELECT f.Numero_Fatura, c.Tipo_Cliente, c.Nome AS Cliente, c.Dias_Pagamento AS Prazo_Acordado,
		MIN(df.Data) AS Data_Fatura, MIN(dp.Data) AS Data_Pagamento,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Cliente c ON c.SK_Cliente = f.SK_Cliente
	JOIN dbo.Dim_Data df ON df.SK_Data = f.SK_Data_Fatura
	JOIN dbo.Dim_Data dp ON dp.SK_Data = f.SK_Data_Pagamento
	WHERE f.SK_Data_Pagamento <> -1
	GROUP BY f.Numero_Fatura, c.Tipo_Cliente, c.Nome, c.Dias_Pagamento
),
Dias AS
(
	SELECT *, DATEDIFF(DAY, Data_Fatura, Data_Pagamento) AS Dias_Ate_Pagamento FROM Fatura
)
SELECT Tipo_Cliente, Cliente,
	COUNT(*) AS Faturas,
	AVG(Prazo_Acordado * 1.0) AS Prazo_Acordado_Medio,
	AVG(Dias_Ate_Pagamento * 1.0) AS Dias_Medios_Ate_Pagamento,
	SUM(CASE WHEN Dias_Ate_Pagamento > Prazo_Acordado THEN 1 ELSE 0 END) AS Faturas_Depois_do_Prazo,
	SUM(CASE WHEN Dias_Ate_Pagamento > Prazo_Acordado THEN Vendas_com_IVA_EUR ELSE 0 END) AS Valor_Depois_do_Prazo_EUR,
	SUM(Vendas_com_IVA_EUR) AS Vendas_com_IVA_EUR
FROM Dias
GROUP BY ROLLUP (Tipo_Cliente, Cliente)
ORDER BY GROUPING(Tipo_Cliente), Tipo_Cliente, GROUPING(Cliente), Cliente;
```

### Consulta `AN19.sql`

```sql
-- Analise 19 (livre, dificuldade 3): vendas por funcionario na hierarquia Grupo > Departamento > Funcionario,
-- com o peso de cada nivel no total do seu grupo. O ROLLUP da os subtotais por departamento e por grupo e o total geral;
-- o peso usa uma funcao de janela sobre a linha de subtotal do grupo.
WITH Base AS
(
	SELECT fu.Grupo, fu.Departamento, fu.Nome AS Funcionario,
		SUM(f.Valor_Liquido_EUR + f.Valor_IVA_EUR) AS Vendas_com_IVA_EUR,
		SUM(f.Quantidade) AS Quantidade,
		COUNT(DISTINCT f.Numero_Fatura) AS Faturas
	FROM dbo.Fact_Vendas f
	JOIN dbo.Dim_Funcionario fu ON fu.SK_Funcionario = f.SK_Funcionario
	GROUP BY ROLLUP (fu.Grupo, fu.Departamento, fu.Nome)
)
SELECT Grupo, Departamento, Funcionario, Vendas_com_IVA_EUR, Quantidade, Faturas,
	CAST(100.0 * Vendas_com_IVA_EUR
		/ NULLIF(MAX(CASE WHEN Grupo IS NOT NULL AND Departamento IS NULL THEN Vendas_com_IVA_EUR END) OVER (PARTITION BY Grupo), 0)
		AS decimal(7, 2)) AS Peso_no_Grupo_Pct
FROM Base
ORDER BY CASE WHEN Grupo IS NULL THEN 1 ELSE 0 END, Grupo,
	CASE WHEN Departamento IS NULL THEN 1 ELSE 0 END, Departamento,
	CASE WHEN Funcionario IS NULL THEN 1 ELSE 0 END, Funcionario;
```

### Consulta `AN20.sql`

```sql
-- Analise 20 (livre, media): comparacao em euros e na moeda original, por ano, trimestre e moeda (hierarquia da data).
-- A taxa media implicita = total em euros / total na moeda original; com todas as faturas em euros e 1, e a consulta
-- mostra o efeito assim que houver outra moeda (GBP) na origem.
SELECT
	d.Ano,
	d.Trimestre,
	m.Codigo_ISO AS Moeda,
	SUM(f.Valor_Total) AS Valor_Total_Moeda_Original,
	SUM(f.Valor_Total_EUR) AS Valor_Total_EUR,
	CAST(SUM(f.Valor_Total_EUR) / NULLIF(SUM(f.Valor_Total), 0) AS decimal(18, 6)) AS Taxa_Media_Implicita
FROM dbo.Fact_Vendas f
JOIN dbo.Dim_Data d ON d.SK_Data = f.SK_Data_Fatura
JOIN dbo.Dim_Moeda m ON m.SK_Moeda = f.SK_Moeda
GROUP BY ROLLUP (d.Ano, d.Trimestre), m.Codigo_ISO
ORDER BY d.Ano, d.Trimestre, m.Codigo_ISO;
```

## Nota sobre os resultados vazios

As consultas das análises 6 e 10 correm sem erros e foram validadas com filtros mais largos; devolvem 0 linhas porque a amostra (37 faturas, 82 linhas aceites) não tem vendas que cumpram o enunciado ou os casos pedidos. Os visuais do Power BI mostrarão o mesmo resultado vazio.
