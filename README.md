# Data Mart de vendas da More Rhythm, SA (ARMDD 2026-2027)

Trabalho prático de Armazéns de Dados (ISEP, Mestrado em Engenharia Informática). Grupo 1230881_1230977: Patrick Costa (1230881) e Leonor (1230977).

Data mart sobre as vendas (faturação) da More Rhythm, SA: base operacional `MoreRhythm` → *staging area* `MoreRhythm_STG` → data mart `MoreRhythm_DM`, com processo ETL num *Integration Services Project* (Visual Studio) e 20 análises em Power BI.

O documento de referência é o **relatório final** (`relatorio/relatorio_final.pdf`, que se gera com `relatorio/build_relatorio.py final`). O relatório da 1.ª parte está em `relatorio/relatorio_parte1.pdf`.

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `ssis/MoreRhythm_DW` | Projeto Integration Services: 13 pacotes (`Main` orquestra os restantes), *scripts* SQL em `SQL Scripts`, parâmetros do projeto |
| `ssis/tests` | Testes automáticos: reconciliação, frete, duplicados, SCD e carga incremental |
| `ssis/deploy` | `agent_job.sql`: Job do SQL Agent diário às 02:00 (ver `docs/implantacao.md`) |
| `modelo-dimensional` | Matriz de requisitos, modelo dimensional, dicionário de dados, DDL do data mart e testes do esquema |
| `mappings` | Mapeamentos origem → *staging* → data mart, regras de limpeza e testes da *staging* (`source-to-staging.md` é da 1.ª parte e está assinalado como histórico) |
| `data-profiling` | Consultas e resultados do *data profiling* |
| `powerbi` | Modelo base, os dois `.pbix` com as 20 análises, as consultas SQL equivalentes (`consultas/`) e o catálogo (`CATALOGO_ANALISES.md`) |
| `docs` | Evidências de execução, calibração dos duplicados, taxas de câmbio, resultados SCD e implantação, com capturas em `docs/img` |
| `relatorio` | Fontes do relatório (Markdown), construtor do PDF e imagens |
| `prototipo-carga` | Protótipo em T-SQL da 1.ª parte (anterior ao projeto SSIS) |

## Como executar

Requisitos: SQL Server 2017 ou superior com a base `MoreRhythm` anexada, Visual Studio com a extensão SQL Server Integration Services Projects e a autenticação Windows.

1. Em `ssis/MoreRhythm_DW`, copiar `Project.params.exemplo` para `Project.params` (este ficheiro não vai para o Git porque depende da máquina) e preencher os seis parâmetros:
   - `OrigemServerName` e `OrigemDBName`: servidor e base de dados do sistema operacional (`MoreRhythm`);
   - `ServerName`: servidor do data mart e da *staging area* (o mesmo para ambas);
   - `StagingAreaDBName` e `DataMartDBName`: nomes das duas bases (`MoreRhythm_STG`, `MoreRhythm_DM`);
   - `PackagePath`: pasta do projeto SSIS, que contém `SQL Scripts` (os pacotes leem daí os *scripts*). Não há outros caminhos no projeto.
2. Abrir `MoreRhythm_DW.slnx`, fazer *Rebuild Solution* e executar `Main.dtsx`. As bases `MoreRhythm_STG` e `MoreRhythm_DM` são criadas pelos pacotes `Criar_SA` e `Criar_DM` se não existirem. Uma 2.ª execução não cria duplicados nem altera dados que não mudaram.
3. Implantação no catálogo `SSISDB` e Job do SQL Agent: ver `docs/implantacao.md`. Na execução pelo catálogo, `PackagePath` aponta para a pasta onde estão os *scripts* no servidor.
4. Testes: ver o cabeçalho de cada ficheiro em `ssis/tests` (os que alteram dados só correm em bases `tmp_*`), `modelo-dimensional/06_testes_data_mart.sql` e `mappings/06_testes_staging.sql`.
5. Power BI: abrir os `.pbix` de `powerbi/` e, se for preciso, alterar o parâmetro `ServidorSQL` (ver `powerbi/LEIA-ME.md`).

Os resultados da execução ponta a ponta, com as contagens de linhas, estão em `docs/evidencias_execucao.md`.
