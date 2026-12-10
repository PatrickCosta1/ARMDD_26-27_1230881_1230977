# Power BI

| Ficheiro | Conteúdo |
|---|---|
| `modelo_base.pbix` | Modelo ligado ao data mart `MoreRhythm_DM` (relações, hierarquias e medidas), partilhado pelos dois ficheiros de análises |
| `analises_patrick.pbix` | Análises 1 a 5 e 11 a 15 |
| `analises_leonor.pbix` | Análises 6 a 10 e 16 a 20 |
| `consultas/ANxx.sql` | Consulta SQL equivalente a cada análise; os totais do visual e da consulta coincidem |
| `CATALOGO_ANALISES.md` | Pergunta, medidas, dimensões, hierarquia, dificuldade e estado de cada análise |

## Abrir os ficheiros

1. O data mart `MoreRhythm_DM` tem de estar carregado (executar a `Main` do projeto SSIS).
2. Abrir o `.pbix`. O servidor vem do parâmetro `ServidorSQL`: se for outro, alterá-lo em *Transformar dados > Gerir parâmetros* e *Atualizar*. A ligação usa autenticação Windows.
3. Cada análise está numa página; os nomes das páginas seguem a numeração do catálogo.

## Medidas

*Vendas com IVA* = valor líquido + IVA, sem frete. Os valores são em euros (`*_EUR`). Outras medidas: *Valor líquido*, *Valor IVA*, *Frete*, *Quantidade* e, nas análises livres, *Posição na família*, *Frete %*, *Peso %* e *Peso acumulado %*.

Há análises sem linhas porque a amostra de dados não tem vendas que cumpram o filtro (6 e 10); a explicação está no catálogo e no relatório.
