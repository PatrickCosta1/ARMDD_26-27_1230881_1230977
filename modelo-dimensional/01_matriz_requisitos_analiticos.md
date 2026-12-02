# 01. Matriz de Requisitos Analíticos

> Responsável: Leonor (A) · Fase 1 · Base: enunciado "Trabalho Prático" (ARMD 2026-27) e BD `MoreRhythm`

## 1. Medidas base (todas ao nível da linha de fatura)

| Medida | Definição | Aditiva? | Origem |
|---|---|---|---|
| **Quantidade** | Unidades vendidas | Sim | `invoices_lines.quantity` |
| **Valor líquido** | Venda sem IVA e sem frete | Sim | `invoices_lines.line_total` |
| **Valor IVA** | IVA da linha | Sim | `invoices_lines.line_vat` |
| **Frete alocado** | Custo de expedição da fatura repartido pelas linhas | Sim | `invoices.shipping_cost` (alocado, ver «Custo de expedição») |
| **Valor total** | Valor líquido + Valor IVA + Frete alocado (o total da linha; a soma por fatura reconcilia com `invoices.final_total`) | Sim | calculado na carga e guardado (`Valor_Total` e `Valor_Total_EUR`) |
| Preço unitário | Preço de venda da linha | Não (só média) | `invoices_lines.unit_price` |

Todas as medidas de valor existem na moeda original e em euros (`*_EUR`); a conversão usa a taxa do dia da fatura, que está em `Fact_Taxa_Cambio` (o facto de vendas não guarda a taxa).

**Medidas derivadas** (calculadas, não guardadas):

| Medida derivada | Fórmula |
|---|---|
| Vendas com IVA (produtos) | Valor líquido + Valor IVA; não inclui frete |
| Vendas sem IVA com frete | Valor líquido + Frete alocado |
| Nº de faturas | `DISTINCT COUNT` de `numero_fatura` |

> Decisão da Fase 1: "com IVA" é `líquido + IVA` e não inclui frete. O frete só entra quando é pedido explicitamente; na BD, o IVA incide só sobre os produtos.

## 2. Matriz das 10 análises do enunciado

Legenda: **DD** = drill down · **RU** = roll up · Todas as análises incluem a dimensão **Data**.

| # | Medidas | Filtros | Agrupar por | Hierarquias / operações | Dimensões |
|---|---|---|---|---|---|
| 1 | Vendas com IVA | Semestre = 1, Ano = 2025 | Zona (cliente), Categoria | Data: Ano > Semestre · Geografia cliente: Zona · Produto: Categoria | Data, Cliente, Produto |
| 2 | Frete alocado | Mês = fev/2025 | Cidade (cliente), Família | Geografia cliente: Cidade · Produto: Família | Data, Cliente, Produto |
| 3 | Quantidade | Trimestre = 1, Ano = 2025 | Fornecedor, Funcionário | nível folha | Data, Fornecedor, Funcionário |
| 4 | Valor líquido, Valor IVA | Ano = 2025 | Cliente, Funcionário | nível folha | Data, Cliente, Funcionário |
| 5 | Vendas com IVA | **Último dia do mês**, Ano = 2025 | Categoria | **DD** Categoria → Produto | Data, Produto |
| 6 | Vendas com IVA | **Semana 6**, Ano = 2025; Zona cliente = Norte | Família | **DD** Família → Produto | Data, Cliente, Produto |
| 7 | Quantidade | **Quadrimestre = 1**, Ano = 2025 | Cliente, Produto | **RU** Cliente → Tipo de cliente (e só até aí) | Data, Cliente, Produto |
| 8 | Valor IVA | **Estação = Primavera**, Ano = 2025 | Cidade (cliente), Família | Geografia cliente: Cidade · Produto: Família | Data, Cliente, Produto |
| 9 | Valor líquido (sem IVA, sem frete) | Ano = 2025; Categoria ∈ {Ar, Cordas, Membranas} | Cliente e Mês | **RU** Cliente → Zona · **RU** Mês → Trimestre | Data, Cliente, Produto |
| 10 | Vendas com IVA, Quantidade | **Fim de semana**, Trimestre = 2, Ano = 2025; Família ∈ {Acessórios, Amplificadores, Teclados} | Zona/Fornecedor e Zona/Cliente | **DD** Zona fornecedor → Fornecedor · **DD** Zona cliente → Cliente | Data, Fornecedor, Cliente, Produto |

### Atributos de dimensão exigidos pelas análises

| Atributo | Dimensão | Análises |
|---|---|---|
| Semestre, Trimestre, Quadrimestre, Mês, Semana do ano, Dia, Estação, Ano | Data | 1 a 10 |
| Indicador "último dia do mês" | Data | 5 |
| Indicador "fim de semana" | Data | 10 |
| Zona, Cidade, Cliente, Tipo de cliente | Cliente | 1, 2, 4, 6 a 10 |
| Categoria, Família, Produto | Produto | 1, 2, 5, 6, 7, 8, 9, 10 |
| Fornecedor, Zona do fornecedor | Fornecedor | 3, 10 |
| Funcionário | Funcionário | 3, 4 |

## 3. Outras análises

O modelo não foi desenhado só para as 10 análises acima: como a granularidade é a mais fina, responde também a análises que não se podem prever (evolução temporal, rankings, vendas por segmento, tipo de cliente ou funcionário, peso do frete, prazo de pagamento entre as duas datas, vendas por país e em várias moedas).
